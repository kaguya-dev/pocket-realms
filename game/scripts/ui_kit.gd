class_name UiKit
## The toy-box look shared by every menu: thick ink outlines, cream card, chunky blocks.

const INK := Color("3b2140")
const CREAM := Color("fff3d9")
const SAND := Color("f1d9ab")
const CORAL := Color("ff6b52")
const TEAL := Color("22b5ad")
const GOLD := Color("ffc53d")
const MUTED := Color("6e5566")

# Letter sizes for every menu. Nothing is smaller than SMALL.
const TITLE := 40
const HEAD := 28
const BUTTON := 22
const BODY := 18
const SMALL := 16

static var _text_font: FontVariation

static func title_font() -> Font:
	return preload("res://assets/fonts/LilitaOne-Regular.ttf")

static func text_font() -> Font:
	if _text_font == null:
		_text_font = FontVariation.new()
		_text_font.base_font = preload("res://assets/fonts/Fredoka.ttf")
		_text_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	return _text_font

## A block with an ink outline and a thick bottom edge, like a wooden toy.
static func block(color: Color, radius := 18, pad := 14, depth := 9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = INK
	s.set_border_width_all(4)
	s.border_width_bottom = depth
	s.set_corner_radius_all(radius)
	s.corner_detail = 12
	s.set_content_margin_all(pad)
	s.content_margin_bottom = pad + depth - 4
	return s

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = text_font()
	t.default_font_size = BODY
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "PanelContainer", block(CREAM, 26, 22, 12))
	_button_styles(func(n, v): t.set_stylebox(n, "Button", v), SAND)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.45))
	var field := block(Color.WHITE, 16, 12, 4)
	t.set_stylebox("normal", "LineEdit", field)
	var focus := field.duplicate()
	focus.border_color = CORAL
	t.set_stylebox("focus", "LineEdit", focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", CORAL)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.45))
	return t

static func _button_styles(put: Callable, color: Color) -> void:
	put.call("normal", block(color, 18, 12, 9))
	put.call("hover", block(color.lightened(0.2), 18, 12, 9))
	var down := block(color.darkened(0.06), 18, 12, 4)
	down.expand_margin_top = -5
	down.content_margin_top = 17
	put.call("pressed", down)
	put.call("disabled", block(color.lerp(CREAM, 0.6), 18, 12, 4))
	put.call("focus", Ring.new(18))

static func button(text: String, color := SAND, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", title_font())
	b.add_theme_font_size_override("font_size", size)
	_button_styles(func(n, v): b.add_theme_stylebox_override(n, v), color)
	if color == CORAL or color == TEAL:
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(state, Color.WHITE)
		b.add_theme_color_override("font_outline_color", INK)
		b.add_theme_constant_override("outline_size", 8)
	juice(b)
	return b

## Buttons swell when pointed at and squash when pressed.
static func juice(b: Control) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2)
	b.mouse_entered.connect(_bounce.bind(b, Vector2(1.05, 1.05)))
	b.mouse_exited.connect(_bounce.bind(b, Vector2.ONE))
	if b is BaseButton:
		b.button_down.connect(_bounce.bind(b, Vector2(1.06, 0.9)))
		b.button_up.connect(_bounce.bind(b, Vector2.ONE))

static func _bounce(node: Control, to: Vector2) -> void:
	if node.is_inside_tree():
		node.create_tween().tween_property(node, "scale", to, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

static func pop_in(node: Control, delay := 0.0) -> void:
	node.scale = Vector2.ONE * 0.01
	node.resized.connect(func(): node.pivot_offset = node.size / 2)
	node.pivot_offset = node.size / 2
	var tw := node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(node, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func label(text: String, size := 19, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

## Bold sign lettering with an ink outline, readable on top of the 3D view.
static func sign_text(text: String, size: int, color := CREAM) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", title_font())
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", int(size * 0.36))
	return l

## Marks what a key or gamepad would press: white inside ink, so it shows on any colour.
class Ring extends StyleBox:
	var _white := StyleBoxFlat.new()
	var _ink := StyleBoxFlat.new()

	func _init(radius: int) -> void:
		for part in [[_white, Color.WHITE, 5], [_ink, INK, 9]]:
			var line: StyleBoxFlat = part[0]
			line.draw_center = false
			line.border_color = part[1]
			line.set_border_width_all(5)
			line.set_corner_radius_all(radius + part[2])
			line.set_expand_margin_all(part[2])
			line.corner_detail = 12

	func _draw(to: RID, rect: Rect2) -> void:
		_ink.draw(to, rect)
		_white.draw(to, rect)
