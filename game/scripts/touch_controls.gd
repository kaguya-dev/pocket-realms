class_name TouchControls
extends Control
## Two thumbs on a phone. Left: a joystick that appears wherever the thumb lands. Right: the HUD's own
## gadget, ultimate and belt pictures, big enough to press, around an attack button. It presses the
## same actions a gamepad does. Aimed things wait for the finger: drag to aim, let go to use; a plain
## tap picks the nearest enemy. Dragging back onto the button calls it off. The face opens the emotes, or is dragged
## onto a foe or a place to point at it for everybody (HudPointers).

const ATTACK := 150.0
const STICK := 82.0           ## how far the joystick's knob travels
const DRAG := 26.0            ## a finger moving less than this is only pressing
const PULL := 130.0           ## drag this far for the longest throw
const MOVES := ["move_left", "move_right", "move_up", "move_down"]
const SEEN_FLAT := 0.656      ## the camera looks down, so distances up the screen look shorter
const THROWS := {"bomb": 9.0, "leap": 6.0, "firecracker": 9.0, "tinker": 13.0,
	"tinker_train": 13.0, "tinker_coil": 8.0, "guard_parade": 8.0, "brawler_punch": 8.0, "archer": 9.0, "archer_pegs": 9.0}      ## what needs aiming, and how far it goes

var hud: Hud
var _buttons := {}            # action -> {at, r, node, throw}
var _fingers := {}            # finger index -> {what, start, now, dragged}
var _aims := {}               # action -> where it points, or zero for the nearest enemy
var _let_go: Array = []       # [action, physics frames until it is released]
var _stick_at := Vector2.ZERO
var _was_busy := false
var _attack := IconView.new("item", Profile.equipped("weapon").id, ATTACK * 0.62, 0)
var over := Control.new()    ## drawn over the pictures

func _init(the_hud: Hud) -> void:
	hud = the_hud
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_attack.size = Vector2.ONE * ATTACK * 0.62
	add_child(_attack)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.z_index = 1
	over.draw.connect(_drawover)
	add_child(over)
	resized.connect(arrange)

func _exit_tree() -> void:
	drop_all()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		drop_all()

# --- Layout --------------------------------------------------------------------------

## Puts the HUD's pictures where the right thumb reaches them.
func arrange() -> void:
	if not is_inside_tree() or hud.gadgets.is_empty():
		return
	_buttons.clear()
	var f := Handheld.finger(get_window())
	var c := size - Vector2(96, 98)
	_place("attack", c, ATTACK / 2.0, _attack, 0.0, "")
	_place("dodge", c + Vector2.from_angle(PI * 1.03) * (ATTACK * 0.5 + f * 0.62), f / 2.0, null)
	for i in 2:
		_place("ability_%d" % (i + 1), c + Vector2.from_angle(PI * [1.29, 1.55][i]) * (ATTACK * 0.5 + f * 0.62), f / 2.0, hud.gadgets[i], HudGadget.SIZE, hud.gadgets[i].id)
	_place("ultimate", c + Vector2.from_angle(PI * 1.415) * (ATTACK * 0.5 + f * 1.68), 58.0, hud.ultimate, HudUltimate.SIZE, hud.ultimate.cls)
	_place("together", c + Vector2.from_angle(PI * 1.2) * (ATTACK * 0.5 + f * 1.85), f / 2.0 + 4.0, hud.together, HudFinisher.SIZE)
	var wide := f * 0.9
	var shown := hud.belt.filter(func(slot): return slot.visible)
	for i in shown.size():
		var x := c.x - ATTACK * 0.5 - f * 1.22 - wide * 0.5 - (shown.size() - 1 - i) * (wide + 8.0)
		_place("belt_%d" % (i + 1), Vector2(x, size.y - wide * 0.5 - 14.0), wide / 2.0, hud.belt[i], HudBeltSlot.SIZE, hud.belt[i].id)
	_place("pause", Vector2(size.x - 14 - 37, 14 + 37), 40.0, null)
	_place("emote", Vector2(52, size.y - 50), 34.0, null)
	hud.place_touch_map()
	var paper := hud.mini.size * Hud.ON_PHONE
	_buttons.map = {"at": hud.mini.position + paper / 2.0, "r": paper.y / 2.0, "node": hud.mini, "throw": 0.0}
	hud.fit_touch()
	queue_redraw()

func _place(what: String, at: Vector2, r: float, node: Control, drawn := 0.0, throws := "") -> void:
	_buttons[what] = {"at": at, "r": r, "node": node, "throw": THROWS.get(throws, 0.0)}
	if node == null:
		return
	if drawn > 0.0:
		node.scale = Vector2.ONE * r * 2.0 / drawn
		node.position = at - Vector2(0.5, 0.48) * r * 2.0
	else:
		node.position = at - node.size / 2.0

## Where a button is on the screen; tests press there.
func spot(what: String) -> Vector2:
	return get_global_transform() * Vector2(_buttons[what].at)

func radius(what: String) -> float:
	return _buttons[what].r

# --- Fingers -------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag) or not is_visible_in_tree():
		return
	var at: Vector2 = get_global_transform().affine_inverse() * event.position
	if event is InputEventScreenDrag:
		if _fingers.has(event.index):
			_moved(_fingers[event.index], at)
			get_viewport().set_input_as_handled()
	elif event.pressed:
		if not _busy() and _down(event.index, at):
			get_viewport().set_input_as_handled()
	elif _fingers.has(event.index):
		_up(event.index, event.canceled)
		get_viewport().set_input_as_handled()

## The break menu and the results are ordinary menus.
func _busy() -> bool:
	return hud.pause_menu.visible or hud.showing_results()

func _down(index: int, at: Vector2) -> bool:
	if hud.big.unrolled and Rect2(hud.big.position, hud.big.size).has_point(at):
		_send("map", true)
		_let_go.append(["map", 2])
		return true
	var what := _hit(at)
	if what == "":
		if at.x > size.x * 0.45 or at.y < size.y * 0.25 or _finger_on("stick"):
			return false
		what = "stick"
		_stick_at = at
	elif _finger_on(what):
		return false
	_fingers[index] = {"what": what, "start": at, "now": at, "dragged": false}
	_aims[what] = Vector3.ZERO
	if _is_plain(what) and what != "stick":
		_send(what, true)
		if what == "attack":
			HudArt.bounce(_attack, 0.8)
	return true

## Pressed as soon as the finger lands. The rest wait for it to let go.
func _is_plain(what: String) -> bool: return what == "stick" or what != "emote" and _buttons[what].throw == 0.0

func _hit(at: Vector2) -> String:
	var best := ""
	var near := 1.15
	for what in _buttons:
		var b: Dictionary = _buttons[what]
		if b.node and not b.node.visible:
			continue
		var far: float = at.distance_to(b.at) / b.r
		if far < near:
			near = far
			best = what
	return best

func _finger_on(what: String) -> bool:
	return _fingers.values().any(func(f): return f.what == what)

func _moved(finger: Dictionary, at: Vector2) -> void:
	finger.now = at
	if finger.what == "stick":
		# The joystick comes along when the thumb wanders off.
		_stick_at = at + (_stick_at - at).limit_length(STICK)
		_steer((at - _stick_at) / STICK)
		return
	var pull: Vector2 = at - finger.start
	finger.dragged = finger.dragged or pull.length() > DRAG
	if finger.what != "emote" and finger.dragged and pull.length() > DRAG * 0.6:
		var reach: float = _buttons[finger.what].throw if finger.what != "attack" else 8.0
		var dir := Vector3(pull.x, 0, pull.y / SEEN_FLAT).normalized().rotated(Vector3.UP, GameCamera.YAW)
		_aims[finger.what] = dir * reach * clampf(pull.length() / PULL, 0.25, 1.0)

func _up(index: int, canceled: bool) -> void:
	var finger: Dictionary = _fingers[index]
	_fingers.erase(index)
	if finger.what == "stick":
		_steer(Vector2.ZERO)
	elif _is_plain(finger.what):
		_let_go.append([finger.what, 2])
	elif finger.what == "emote" and finger.dragged:
		if not canceled and not _called_off(finger):
			hud._pointers.point_at(_pointed(finger) + global_position - hud._pointers.global_position)
	elif not canceled and not _called_off(finger):
		_send(finger.what, true)
		_let_go.append([finger.what, 2])

func _called_off(finger: Dictionary) -> bool:
	return finger.dragged and finger.now.distance_to(finger.start) <= (DRAG * 0.6 if finger.what != "emote" else _buttons.emote.r * 1.3)

## A little above the finger, or it would hide what it points at.
static func _pointed(finger: Dictionary) -> Vector2: return finger.now - Vector2(0, 46)

func drop_all() -> void:
	for finger in _fingers.values():
		if finger.what != "stick" and _is_plain(finger.what):
			_send(finger.what, false)
	for entry in _let_go:
		_send(entry[0], false)
	_fingers.clear()
	_let_go.clear()
	_steer(Vector2.ZERO)

# --- Pressing ------------------------------------------------------------------------

func _send(action: String, on: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	Input.parse_input_event(e)

func _steer(to: Vector2) -> void:
	var push := to.limit_length(1.0)
	# The actions ignore the first quarter of a stick, which a thumb on glass doesn't need.
	var dead := InputMap.action_get_deadzone("move_left")
	push = push.normalized() * lerpf(dead, 1.0, push.length()) if push.length() > 0.12 else Vector2.ZERO
	for pair in [[0, -push.x], [1, push.x], [2, -push.y], [3, push.y]]:
		if pair[1] > 0.0: Input.action_press(MOVES[pair[0]], pair[1])
		else: Input.action_release(MOVES[pair[0]])

func _physics_process(_delta: float) -> void:
	for entry in _let_go:
		entry[1] -= 1
		if entry[1] <= 0:
			_send(entry[0], false)
	_let_go = _let_go.filter(func(entry): return entry[1] > 0)

func _process(_delta: float) -> void:
	if not _fingers.is_empty() and _busy():
		drop_all()
	# Drawing costs a phone some time, so only while something changes.
	var me: Player = hud.world.local_player()
	var busy := not _fingers.is_empty() or (me != null and me.dodge_cooldown > 0.0)
	if busy or _was_busy:
		queue_redraw()
		over.queue_redraw()
	_was_busy = busy

## The player asks where a button points. Zero means straight ahead.
func aim(what: String) -> Vector3:
	var dragged: Vector3 = _aims.get(what, Vector3.ZERO)
	if dragged != Vector3.ZERO:
		return dragged
	var me: Player = hud.world.local_player()
	if what == "attack":
		return _nearest(me, me.moves[0].range)
	var throws: float = _buttons[what].throw if _buttons.has(what) else 0.0
	if throws == 0.0:
		return Vector3.ZERO
	if throws == THROWS.leap and what.begins_with("ability") and _finger_on("stick"):
		return Vector3.ZERO      # jumping is mostly for getting away
	return _nearest(me, throws)

func _nearest(me: Player, reach: float) -> Vector3:
	var foe := AimHelp.nearest(me.global_position, reach, me.visual.basis.z)
	return (foe - me.global_position) * Vector3(1, 0, 1) if foe.is_finite() else Vector3.ZERO

# --- Drawing -------------------------------------------------------------------------

func _draw() -> void:
	if _buttons.is_empty():
		return
	var ci := get_canvas_item()
	HudArt.begin(ci)
	_draw_stick(ci)
	_draw_plate(ci, "attack", UiKit.CORAL)
	_draw_plate(ci, "dodge", UiKit.TEAL)
	_draw_plate(ci, "pause", UiKit.SAND)
	_draw_plate(ci, "emote", UiKit.CREAM)
	HudArt.flush()
	EmoteArt.face(self, "wave", _buttons.emote.at, _buttons.emote.r * 0.52)
	var p: Vector2 = _buttons.pause.at
	for side in [-9.0, 9.0]:
		HudArt.fill(ci, HudArt.rounded(Rect2(p + Vector2(side - 5, -15), Vector2(10, 30)), 4), UiKit.INK)
	var d: Vector2 = _buttons.dodge.at
	var s: float = _buttons.dodge.r * 0.42
	for i in 2:      # two arrowheads: off you go
		var tip := PackedVector2Array([Vector2(0.95, 0), Vector2(0, 1.05), Vector2(-0.5, 1.05), Vector2(0.3, 0), Vector2(-0.5, -1.05), Vector2(0, -1.05)])
		tip = HudArt.moved(tip, d + Vector2((i - 0.62) * s * 1.1, 0), s)
		HudArt.fill(ci, HudArt.grown(tip, 3.5), UiKit.INK)
		HudArt.fill(ci, tip, UiKit.CREAM)
	HudArt.end()

func _draw_plate(ci: RID, what: String, color: Color) -> void:
	var b: Dictionary = _buttons[what]
	var held := _finger_on(what)
	HudArt.enamel(ci, HudArt.ellipse(b.at + Vector2(0, 3 if held else 0), b.r - 6, b.r - 6, 40), color.lightened(0.15) if held else color, 4.0, 1.0 if held else 4.0)

func _draw_stick(ci: RID) -> void:
	var used := _finger_on("stick")
	var at := _stick_at if used else Vector2(150, size.y - 150)
	var knob := at
	for finger in _fingers.values():
		if finger.what == "stick":
			knob = at + (finger.now - at).limit_length(STICK)
	var strength := 1.0 if used else 0.55
	HudArt.disc(ci, at, STICK + 6, Color(UiKit.INK, 0.28 * strength))
	HudArt.fill(ci, HudArt.arc(at, STICK + 4, 4.0, 0.0, TAU), Color(UiKit.CREAM, 0.6 * strength))
	HudArt.disc(ci, knob, 38, Color(UiKit.INK, 0.8 * strength))
	HudArt.disc(ci, knob, 33, Color(UiKit.CREAM, 0.95 * strength))

func _drawover() -> void:
	var me: Player = hud.world.local_player()
	if me == null or _buttons.is_empty():
		return
	if me.dodge_cooldown > 0.0:
		var b: Dictionary = _buttons.dodge
		var part := me.dodge_cooldown / (Player.DODGE_COOLDOWN * me.dodge_part())
		HudArt.fill(over.get_canvas_item(), HudArt.moved(HudArt.pie(Vector2.ZERO, b.r - 6, clampf(part, 0.0, 1.0)), b.at), Color(UiKit.INK, 0.5))
	for finger in _fingers.values():
		if finger.what == "emote" and finger.dragged:
			_draw_pointing(finger)
		elif finger.what != "stick" and finger.dragged:
			_draw_aim(me, finger)

## The arrow everybody will see, over the finger that carries it.
func _draw_pointing(finger: Dictionary) -> void:
	var tint: Color = Color("a99aa8") if _called_off(finger) else GameData.SLOT_COLORS[int(Net.players.get(Net.my_id(), {}).get("slot", 0))]
	var shape := HudArt.moved(PackedVector2Array([Vector2(36, 0), Vector2(2, -34), Vector2(2, -15), Vector2(-30, -15), Vector2(-24, 0), Vector2(-30, 15), Vector2(2, 15), Vector2(2, 34)]), _pointed(finger) - Vector2(0, 26), 0.7, PI / 2.0)
	HudArt.enamel(over.get_canvas_item(), HudArt.grown(shape, 2.0), tint, 5, 4)

## A dotted line on the ground from the toy to where it will go, and the finger's own pull.
func _draw_aim(me: Player, finger: Dictionary) -> void:
	var ranged: bool = me.moves[0].has("bolt")
	if finger.what == "attack" and not ranged:
		return
	var off := _called_off(finger)
	var ci := over.get_canvas_item()
	var knob: Vector2 = finger.start + (finger.now - finger.start).limit_length(PULL)
	HudArt.disc(ci, knob, 25, UiKit.INK)
	HudArt.disc(ci, knob, 20, Color("a99aa8") if off else UiKit.GOLD)
	if off:
		return
	var to: Vector3 = _aims[finger.what]
	var here := get_global_transform().affine_inverse()
	for i in range(1, 9):
		var at: Vector2 = here * hud.world.camera.unproject_position(hud.world.bent(me.global_position + to * i / 8.0 + Vector3.UP * 0.1))
		var r := 14.0 if i == 8 else 5.0
		HudArt.disc(ci, at, r + 3, UiKit.INK)
		HudArt.disc(ci, at, r, UiKit.GOLD)
