class_name PrologueSign
extends Control
## What the evening asks for, in one line and with the button of the device in use, and a ring around the place on the
## screen that button has. Words and rings are gone while nothing is asked. Whoever has done it gets their colour below.

const WIDEST := 560.0
const RING := Color("ffe27a")
## step -> [the action whose key is shown, the button a finger finds, words with keys, words for fingers]
const ASKS := {
	"walk": ["move", "stick", "Walk to them", "Walk with your left thumb"],
	"hit": ["attack", "attack", "Hit", "Tap to hit"],
	"roll": ["dodge", "dodge", "Roll out of its way", "Roll out of its way"],
	"gadget": ["gadgets", "ability_1", "Use a gadget", "Use a gadget"],
	"ult": ["ultimate", "ultimate", "Let your ultimate go", "Let your ultimate go"],
	"shield": ["", "", "Your shield broke. Step back and it returns", "Your shield broke. Step back and it returns"],
	"friend": ["", "", "Stand close and wind up", "Stand close and wind up"]}

var pro: Prologue
var _card := HudArt.panel(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(22, 9))
var _line := UiKit.label("", 20)
var _row := HBoxContainer.new()
var _key: HudKeycap
var _verb := LobbyKit.title("", 26)
var _step := ""
var _time := 0.0
var _here := 0.0

func _init(prologue: Prologue) -> void:
	pro = prologue
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_to_group("input_mode")
	_card.modulate.a = 0.0
	add_child(_card)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 5)
	_card.add_child(col)
	_line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_line)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 10)
	col.add_child(_row)
	_row.add_child(_verb)

func _ready() -> void: refresh()

func input_mode_changed() -> void:
	_step = ""
	refresh.call_deferred()

## Where the space below it begins, for whatever else hangs along the top.
func bottom() -> float: return _card.position.y + _card.size.y * _card.scale.y + 8.0 if _here > 0.0 else 0.0

func _asks() -> bool: return ASKS.has(pro.state.pro.step) and not Cinema.is_on() and not pro.world.hud.pause_menu.visible

func refresh() -> void:
	var step: String = pro.state.pro.step
	if step == _step:
		return
	_step = step
	if not ASKS.has(step):
		return
	var ask: Array = ASKS[step]
	var said: Array = Story.data().prologue.say[step]
	_line.text = "%s: %s" % [tr(said[0]), tr(said[1])]
	var wide := UiKit.text_font().get_string_size(_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 8.0
	var room := minf(WIDEST, size.x * 0.42) if size.x > 0.0 else WIDEST
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > room else TextServer.AUTOWRAP_OFF
	_line.custom_minimum_size.x = minf(wide, room)
	if _key:
		_key.queue_free()
		_key = null
	if ask[0] != "" and not InputMode.is_touch():
		_key = HudKeycap.new(ask[0], 22)
		_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(_key)
		_row.move_child(_key, 0)
	_verb.text = ask[3] if InputMode.is_touch() else ask[2]
	_card.reset_size.call_deferred()
	_time = 0.0
	if _here > 0.0:
		_card.pivot_offset = _card.size / 2.0
		HudArt.bounce(_card, 1.08)

func _process(delta: float) -> void:
	_time += delta
	_here = move_toward(_here, 1.0 if _asks() else 0.0, delta * 4.0)
	_card.modulate.a = _here
	_card.visible = _here > 0.0
	# In the middle, unless a thumb's own life bar and pause button leave less room there.
	var left: float = -4.0 + (pro.world.hud._own.right() if pro.world.hud._own else 380.0) * 0.85 + 14.0 if InputMode.is_touch() else 0.0
	var right := size.x - (110.0 if InputMode.is_touch() else 0.0)
	_card.position = Vector2(clampf((size.x - _card.size.x) / 2.0, left, maxf(right - _card.size.x, left)), lerpf(-20.0, 14.0, _here)).round()
	queue_redraw()

func _draw() -> void:
	if _here <= 0.0:
		return
	var step: String = pro.state.pro.step
	_draw_done()
	if step == "friend" and pro.state.pro.wind > 0.0:
		var c := Vector2(_card.position.x + _card.size.x / 2.0, _card.position.y + _card.size.y + 22.0)
		draw_circle(c, 17.0, UiKit.INK, true, -1, true)
		draw_arc(c, 11.0, -PI / 2, -PI / 2 + TAU * pro.state.pro.wind, 32, RING, 7.0, true)
	if step == "shield":
		_draw_ring(pro.world.hud._own._life if pro.world.hud._own else null, Vector2.ZERO, 0.0)
	elif ASKS.has(step) and ASKS[step][1] != "" and not Net.my_id() in pro.state.pro.did:
		_point_at(ASKS[step][1])

## With friends: who has done it.
func _draw_done() -> void:
	var people := Bots.people()
	if people.size() < 2 or pro.state.pro.step in ["walk", "hit", "friend"]:
		return
	for i in people.size():
		var c := Vector2(_card.position.x + _card.size.x / 2.0 + (i - (people.size() - 1) / 2.0) * 26.0, _card.position.y + _card.size.y + 14.0)
		var did: bool = people[i] in pro.state.pro.did
		draw_circle(c, 11.0, UiKit.INK, true, -1, true)
		draw_circle(c, 8.0, GameData.SLOT_COLORS[Net.players[people[i]].slot] if did else Color(UiKit.CREAM, 0.25), true, -1, true)

func _point_at(what: String) -> void:
	var hud: Hud = pro.world.hud
	if hud._touch:
		if what == "stick":      # where it waits for a thumb
			_draw_ring(null, get_global_transform().affine_inverse() * (hud._touch.get_global_transform() * Vector2(150, hud._touch.size.y - 150)), TouchControls.STICK + 10.0)
		else:
			for one in ([what, "ability_2"] if what == "ability_1" else [what]):
				_draw_ring(null, get_global_transform().affine_inverse() * hud._touch.spot(one), hud._touch.radius(one) + 8.0)
	elif what == "ability_1":
		for gadget in hud.gadgets:
			_draw_ring(gadget, Vector2.ZERO, 0.0)
	elif what == "ultimate":
		_draw_ring(hud.ultimate, Vector2.ZERO, 0.0)

## Around something on the display, or around a spot.
func _draw_ring(around: Control, at: Vector2, r: float) -> void:
	if around:
		var box := get_global_transform().affine_inverse() * around.get_global_rect()
		if around is LifeBar:      # with the shield on it
			draw_polyline(HudArt.rounded(box.grow(7.0 + 3.0 * sin(_time * 5.0)), 12.0) + HudArt.rounded(box.grow(7.0 + 3.0 * sin(_time * 5.0)), 12.0).slice(0, 1), Color(RING, 0.95 * _here), 4.0, true)
			return
		at = box.get_center()
		r = maxf(box.size.x, box.size.y) * 0.56
	var beat := fposmod(_time * 1.1, 1.0)
	draw_arc(at, r, 0, TAU, 48, Color(RING, 0.95 * _here), 5.0, true)
	draw_arc(at, r * (1.0 + beat * 0.45), 0, TAU, 48, Color(RING, (1.0 - beat) * 0.8 * _here), 4.0, true)
