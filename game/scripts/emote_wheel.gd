class_name EmoteWheel
extends Control
## Twelve faces in a circle. Hold the key, point and let go; or tap the key and then click one.
## Movement stays yours the whole time. It also plays what everybody else shows.

const TAP := 0.24              ## seconds; a shorter press leaves the wheel open
const PATIENCE := 1.6          ## seconds a choice waits for a toy that is still walking

static var _showing: EmoteWheel
static var _clicked := false   ## the click that chose something is still held down

var open := false
var chosen := -1
var _toys: Callable            # peer id -> CharacterVisual or null
var _can: Callable             # may the wheel be used right now?
var _still: Callable           # does your own toy stand still?
var _lobby := false
var _held := 0.0
var _center := Vector2.ZERO
var _from := Vector2.ZERO      # where the mouse was when it opened
var _pointed := false
var _grow := 0.0
var _want := -1                # chosen while walking
var _want_left := 0.0
var _ready_at := 0             # ms
var _down := false             # the key is held

func _init(toys: Callable, can: Callable, still: Callable, lobby := false) -> void:
	_toys = toys
	_can = can
	_still = still
	_lobby = lobby
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 5

func _ready() -> void:
	Net.emoted.connect(_on_emoted)

func _exit_tree() -> void:
	if _showing == self:
		_showing = null

## Clicks belong to the wheel, not to your weapon.
static func takes_clicks() -> bool:
	_clicked = _clicked and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	return _showing != null or _clicked

func _on_emoted(id: int, which: int) -> void:
	var toy: CharacterVisual = _toys.call(id)
	if toy and (id != Net.my_id() or _still.call()):
		toy.show_emote(Emotes.ids()[which])
		if id == Net.my_id() and not _lobby:       # friends should see its face; the others hear of the turn as of any other
			var to := toy.rotation.y + angle_difference(toy.rotation.y, GameCamera.YAW)
			toy.create_tween().tween_property(toy, "rotation:y", to, 0.18)

func show_wheel(at := size / 2.0) -> void:
	if open or not _can.call():
		return
	open = true
	_showing = self
	chosen = -1
	_held = 0.0
	_grow = 0.0
	_pointed = false
	_from = get_local_mouse_position()
	var room := Vector2.ONE * (_radius() + _badge() * 1.5 + 6.0)
	_center = at.clamp(room, (size - room).max(room))
	Sound.play("ui_click")
	queue_redraw()

func close() -> void:
	open = false
	if _showing == self:
		_showing = null
	queue_redraw()

## Shows one now, or as soon as your toy stands still.
func pick(index: int) -> void:
	close()
	if index >= 0:
		_want = index
		_want_left = PATIENCE

func _process(delta: float) -> void:
	if _want >= 0:
		_want_left -= delta
		if _still.call() and Time.get_ticks_msec() >= _ready_at:
			_ready_at = Time.get_ticks_msec() + int(Emotes.WAIT * 1000.0) + 100
			Net.submit_emote.rpc_id(1, _want)
			_want = -1
		elif _want_left <= 0.0:
			_want = -1
	if not open:
		return
	if not _can.call():
		close()
		return
	_held += delta
	_grow = move_toward(_grow, 1.0, delta * 8.0)
	if InputMode.is_pad():
		var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		if _lobby and stick.length() < 0.5:
			stick = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if stick.length() > 0.5:
			chosen = _by_angle(stick)
	elif InputMode.is_mouse():
		var at := get_local_mouse_position()
		_pointed = _pointed or at.distance_to(_from) > 14.0
		if _pointed:
			chosen = _at(at)
	queue_redraw()

# --- Input -------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		_down = false
		return
	if _is_key(event):
		if not event.is_echo() and event.is_pressed() != _down:      # a trigger tells its way down in many small steps
			_down = event.is_pressed()
			_press(_down)
		get_viewport().set_input_as_handled()
		return
	if not open:
		return
	if event is InputEventScreenTouch and event.pressed:
		_tap(get_global_transform_with_canvas().affine_inverse() * event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		_clicked = true
		_tap(get_local_mouse_position())
	elif event.is_action_pressed("pause") or (_lobby and event.is_action_pressed("ui_cancel")):
		close()
		get_viewport().set_input_as_handled()
	elif _lobby and event.is_action_pressed("ui_accept"):
		pick(chosen)
		get_viewport().set_input_as_handled()
	elif _lobby and _steers(event):
		get_viewport().set_input_as_handled()      # the buttons behind the wheel keep still
	elif not _lobby and ["dodge", "ability_1", "ability_2", "ultimate"].any(func(a): return event.is_action_pressed(a)):
		close()

func _tap(at: Vector2) -> void:
	pick(_at(at))
	get_viewport().set_input_as_handled()

## In the workshop the shoulder buttons turn pages, so a stick is pressed instead; and names may contain a G.
## In a mission it is whatever the player chose.
func _is_key(event: InputEvent) -> bool:
	if _lobby:
		if event is InputEventJoypadButton:
			return event.button_index == JOY_BUTTON_LEFT_STICK
		return event is InputEventKey and event.physical_keycode == KEY_G and not get_viewport().gui_get_focus_owner() is LineEdit
	return event is InputEventAction and event.is_action("emote") or KeyMap.all("emote", "pad" if event is InputEventJoypadButton or event is InputEventJoypadMotion else "desk").any(
		func(code): return KeyMap.to_event(code).is_match(event, false))

func _steers(event: InputEvent) -> bool:
	for action in ["ui_left", "ui_right", "ui_up", "ui_down"]:
		if event.is_action_pressed(action):
			if not event is InputEventJoypadMotion:
				var by := 1 if action in ["ui_right", "ui_down"] else -1
				chosen = posmod(chosen + by, Emotes.KINDS.size()) if chosen >= 0 else 0
				_pointed = false
				_from = get_local_mouse_position()
			return true
	return false

func _press(down: bool) -> void:
	if down:
		if open:
			close()
		else:
			show_wheel(get_local_mouse_position() if InputMode.is_mouse() else size / 2.0)
	elif open:
		if chosen >= 0:
			pick(chosen)
		elif _held > TAP or (InputMode.is_pad() and not _lobby):
			close()

func _by_angle(way: Vector2) -> int:
	return posmod(roundi((way.angle() + PI / 2.0) / TAU * Emotes.KINDS.size()), Emotes.KINDS.size())

## The face at a point: the nearest one, unless that is in the middle or far away.
func _at(at: Vector2) -> int:
	var far := at.distance_to(_center)
	return _by_angle(at - _center) if far > _radius() * 0.42 and far < _radius() + _badge() * 2.2 else -1

# --- Drawing -------------------------------------------------------------------------------

func _badge() -> float: return 36.0 * _fit()
func _radius() -> float: return 162.0 * _fit()
func _fit() -> float: return minf(1.2 if InputMode.is_touch() else 1.0, (minf(size.x, size.y) - 24.0) / 440.0)

func place(index: int) -> Vector2:
	return _center + Vector2.from_angle(TAU * index / Emotes.KINDS.size() - PI / 2.0) * _radius()

func _draw() -> void:
	if not open:
		return
	var ci := get_canvas_item()
	var grow := 1.0 - pow(1.0 - _grow, 3.0)
	HudArt.disc(ci, _center, (_radius() + _badge() * 1.35) * grow, Color(UiKit.INK, 0.30))
	var ids := Emotes.ids()
	for i in ids.size():
		if i != chosen:
			_draw_badge(ids[i], _center.lerp(place(i), grow), _badge() * grow, false)
	if chosen >= 0:
		_draw_badge(ids[chosen], _center.lerp(place(chosen), grow), _badge() * 1.22 * grow, true)
	HudArt.text(self, tr(Emotes.title(ids[chosen]) if chosen >= 0 else "Emotes"), _center, roundi(27 * _fit()), UiKit.GOLD if chosen >= 0 else UiKit.CREAM)

func _draw_badge(id: String, at: Vector2, r: float, lit: bool) -> void:
	HudArt.enamel(get_canvas_item(), HudArt.ellipse(at, r, r, 36), UiKit.GOLD if lit else UiKit.CREAM, 3.5, 3.5)
	EmoteArt.face(self, id, at, r * 0.70)
