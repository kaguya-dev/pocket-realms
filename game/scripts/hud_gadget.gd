class_name HudGadget
extends Control
## A gadget button. Ready: a bright badge in a cream rim. Waiting: pushed in, grey, the seconds in big
## numbers and the rim growing back around it.

const SIZE := 78.0
const PRESSED := 0.8           ## how small a waiting badge is
const GREY := Color(0.5, 0.45, 0.6)
var id := ""
var _icon: IconView
var _rim := Control.new()  # behind the badge
var _shade := Control.new()
var _key: HudKeycap
var _mouse: Control
var _left := 0.0           # seconds
var _part := 0.0           # 1 = just used, 0 = ready
var _shine := 0.0
var _rim_at := -1.0
var _seconds := -1
var stopped := false           ## for good, so no seconds are counted, see Prologue
var _more: More              # only while a second press does something

func _init(ability: String, action: String) -> void:
	id = ability
	custom_minimum_size = Vector2(SIZE, SIZE + 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rim.draw.connect(_draw_rim)
	add_child(_rim)
	_icon = IconView.new("ability", ability, SIZE)
	_icon.size = Vector2.ONE * SIZE
	add_child(_icon)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.size = Vector2.ONE * SIZE
	_shade.draw.connect(_draw_shade)
	add_child(_shade)
	_key = HudKeycap.new(action, 17)
	_key.position.y = SIZE - 13
	add_child(_key)
	if action == "ability_1":      # the right mouse button works too
		_mouse = Control.new()
		_mouse.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mouse.position = Vector2(SIZE / 2.0 + 14, SIZE)
		_mouse.draw.connect(_draw_mouse.bind(_mouse))
		add_child(_mouse)
	add_to_group("input_mode")
	input_mode_changed()

func input_mode_changed() -> void:
	_key.refresh()
	var both := _mouse != null and InputMode.is_mouse() and "mouse:2" in KeyMap.all("ability_1", "desk").slice(1)
	if _mouse:
		_mouse.visible = both
	_key.position.x = (SIZE - _key.size.x) / 2.0 - (13.0 if both else 0.0)

func _draw_mouse(on: Control) -> void:
	var body := HudArt.rounded(Rect2(-8, -11, 16, 22), 8)
	HudArt.begin(on.get_canvas_item())
	HudArt.enamel(on.get_canvas_item(), body, UiKit.CREAM, 2.5, 2)
	HudArt.fill_inside(on.get_canvas_item(), body, PackedVector2Array([Vector2(0, -12), Vector2(9, -12), Vector2(9, -1), Vector2(0, -1)]), UiKit.CORAL)
	HudArt.bar(on.get_canvas_item(), Vector2(0, -11), Vector2(0, -1), 2.0, UiKit.INK)
	HudArt.bar(on.get_canvas_item(), Vector2(-8, -1), Vector2(8, -1), 2.0, UiKit.INK)
	HudArt.end()

func is_ready() -> bool: return _part <= 0.0

func show_wait(left: float, cooldown: float) -> void:
	var part := clampf(left / maxf(cooldown, 0.01), 0.0, 1.0)
	var was := _part
	var seconds := ceili(left)
	if part <= 0.0 and was > 0.0:
		_icon.modulate = Color.WHITE
		HudArt.bounce(_icon, 1.35)
		_shine = 1.0
	elif part > 0.0 and (was <= 0.0 or part > was + 0.3):
		_icon.modulate = GREY
		_icon.pivot_offset = Vector2.ONE * SIZE * 0.5
		_icon.create_tween().tween_property(_icon, "scale", Vector2.ONE * PRESSED, 0.12).set_ease(Tween.EASE_OUT)
	_part = part
	_left = left
	# The rim moves in steps nobody can tell apart, so a long wait costs next to nothing.
	if absf(part - _rim_at) > 0.012 or (part <= 0.0) != (_rim_at <= 0.0) or _shine > 0.0:
		_rim_at = part
		_rim.queue_redraw()
	if seconds != _seconds or _shine > 0.0:
		_seconds = seconds
		_shine = move_toward(_shine, 0.0, get_process_delta_time() * 2.2)
		_shade.queue_redraw()

func _middle() -> Vector2: return Vector2(SIZE * 0.5, SIZE * 0.48)

func _draw_rim() -> void:
	var ci := _rim.get_canvas_item()
	HudArt.begin(ci)
	HudArt.disc(ci, _middle() + Vector2(0, 3), SIZE * 0.53, UiKit.INK)
	HudArt.disc(ci, _middle(), SIZE * 0.53, UiKit.INK)
	HudArt.disc(ci, _middle(), SIZE * 0.487, UiKit.CREAM if _part <= 0.0 else Color("5b4468"))
	if _part > 0.0 and _part < 0.985:
		HudArt.fill(ci, HudArt.moved(HudArt.pie(Vector2.ZERO, SIZE * 0.487, 1.0 - _part), _middle()), UiKit.GOLD)
	if _part > 0.0:
		HudArt.disc(ci, _middle(), SIZE * 0.41, UiKit.INK)
	HudArt.end()

func _draw_shade() -> void:
	var ci := _shade.get_canvas_item()
	HudArt.begin(ci)
	if _part > 0.0 and not stopped:
		HudArt.text(_shade, str(_seconds), _middle(), 34)
	if _shine > 0.0:
		HudArt.fill(ci, HudArt.arc(_middle(), SIZE * (0.72 - 0.24 * _shine), maxf(7.0 * _shine, 0.5), 0.0, TAU), Color(1, 0.96, 0.7, _shine))
	HudArt.end()

## For `left` seconds the same button does something more: the badge is bright again, in a gold rim that runs down.
func show_again(left: float) -> void:
	if left <= 0.0:
		if _more:
			_more.queue_free()
			_more = null
			HudArt.bounce(_icon, 0.9)
		return
	if _more == null:
		_more = More.new(id, left)
		add_child(_more)
		move_child(_more, _shade.get_index() + 1)      # under the key
	_more.show_left(left)

class More extends Control:
	var _most := 1.0
	var _left := 1.0
	func _init(ability: String, seconds: float) -> void:
		_most = seconds
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2.ONE * SIZE
		pivot_offset = size * Vector2(0.5, 0.48)
		var badge := IconView.new("ability", ability, SIZE)
		badge.size = size
		add_child(badge)
	func show_left(left: float) -> void:
		_left = left
		scale = Vector2.ONE * (1.06 + 0.06 * sin(left * 11.0))
		queue_redraw()
	func _draw() -> void:
		var ci := get_canvas_item()
		var c := pivot_offset
		HudArt.begin(ci)
		HudArt.disc(ci, c, SIZE * 0.6, UiKit.INK)
		HudArt.disc(ci, c, SIZE * 0.56, Color("7d6b99"))
		if _left < _most * 0.985:
			HudArt.fill(ci, HudArt.moved(HudArt.pie(Vector2.ZERO, SIZE * 0.56, _left / _most), c), UiKit.GOLD)
		else:
			HudArt.disc(ci, c, SIZE * 0.56, UiKit.GOLD)
		HudArt.end()
