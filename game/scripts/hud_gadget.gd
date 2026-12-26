class_name HudGadget
extends Control
## A gadget button: its badge, the key to press, and a clock-like shade while it winds up.

const SIZE := 80.0
var id := ""
var _icon: IconView
var _shade := Control.new()
var _key: HudKeycap
var _mouse: Control
var _left := 0.0           # seconds
var _part := 0.0           # 1 = just used, 0 = ready
var _shine := 0.0
var _more: More              # only while a second press does something

func _init(ability: String, action: String) -> void:
	id = ability
	custom_minimum_size = Vector2(SIZE, SIZE + 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	HudArt.enamel(on.get_canvas_item(), body, UiKit.CREAM, 2.5, 2)
	HudArt.fill_inside(on.get_canvas_item(), body, PackedVector2Array([Vector2(0, -12), Vector2(9, -12), Vector2(9, -1), Vector2(0, -1)]), UiKit.CORAL)
	on.draw_line(Vector2(0, -11), Vector2(0, -1), UiKit.INK, 2.0)
	on.draw_line(Vector2(-8, -1), Vector2(8, -1), UiKit.INK, 2.0)

func show_wait(left: float, cooldown: float) -> void:
	var part := clampf(left / maxf(cooldown, 0.01), 0.0, 1.0)
	if part > _part + 0.3:
		HudArt.bounce(_icon, 0.75)
	elif part <= 0.0 and _part > 0.0:
		HudArt.bounce(_icon, 1.35)
		_shine = 1.0
	if part != _part or _shine > 0.0:
		_shine = move_toward(_shine, 0.0, get_process_delta_time() * 2.2)
		_shade.queue_redraw()
	_part = part
	_left = left

func _draw_shade() -> void:
	var ci := _shade.get_canvas_item()
	var c := Vector2(SIZE * 0.5, SIZE * 0.48)
	if _part > 0.0:
		HudArt.disc(ci, c, SIZE * 0.435, Color(UiKit.INK, 0.45))
		HudArt.fill(ci, HudArt.moved(HudArt.pie(Vector2.ZERO, SIZE * 0.435, _part), c), Color(UiKit.INK, 0.5))
		var hand := c + Vector2.from_angle(-PI / 2 + TAU * _part) * SIZE * 0.41
		_shade.draw_line(c, hand, UiKit.CREAM, 3.0, true)
		HudArt.text(_shade, str(ceili(_left)), c, 30)
	if _shine > 0.0:
		_shade.draw_arc(c, SIZE * (0.72 - 0.24 * _shine), 0, TAU, 40, Color(1, 0.96, 0.7, _shine), 7.0 * _shine, true)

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
		HudArt.disc(ci, c, SIZE * 0.6, UiKit.INK)
		HudArt.disc(ci, c, SIZE * 0.56, Color("7d6b99"))
		if _left < _most * 0.985:
			HudArt.fill(ci, HudArt.moved(HudArt.pie(Vector2.ZERO, SIZE * 0.56, _left / _most), c), UiKit.GOLD)
		else:
			HudArt.disc(ci, c, SIZE * 0.56, UiKit.GOLD)
