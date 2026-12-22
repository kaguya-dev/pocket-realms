class_name LobbyKit
## Toymaker's-workshop pieces for the menu and lobby: wood, felt, paper and tin on top of UiKit.

const OAK := Color("d9964f")
const DARK_OAK := Color("a8653a")
const PAPER := Color("fff0cf")
const GOOD := Color("2f8f3a")
const BAD := Color("cf3a2c")

static var _materials := {}

## Translates a sentence that is about to be filled in with numbers or names.
static func t(text: String) -> String: return TranslationServer.translate(text)

## For names people typed: never translated.
static func as_is(l: Label) -> Label:
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l

static func as_is_button(b: Button) -> Button:
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return b

static func surface(kind: String, plank := 0.0) -> ShaderMaterial:
	var key := "%s%d" % [kind, int(plank)]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ui_%s.gdshader" % kind)
		if plank > 0.0:
			m.set_shader_parameter("plank", plank)
		_materials[key] = m
	return _materials[key]

## The shared toy-box theme plus chunky scroll bars and sliders.
static func theme() -> Theme:
	var t := UiKit.theme()
	var groove := UiKit.block(UiKit.INK.lightened(0.12), 9, 0, 4)
	groove.content_margin_left = 9
	groove.content_margin_right = 9
	t.set_stylebox("scroll", "VScrollBar", groove)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", UiKit.block(UiKit.GOLD if state == "grabber" else UiKit.GOLD.lightened(0.3), 9, 0, 6))
	t.set_stylebox("panel", "TooltipPanel", UiKit.block(PAPER, 10, 10, 6))
	t.set_color("font_color", "TooltipLabel", UiKit.INK)
	t.set_font_size("font_size", "TooltipLabel", 17)
	return t

static func board(color := OAK, pad := 16, radius := 24) -> PanelContainer:
	return _panel(UiKit.block(color, radius, pad, 13), surface("wood", 46.0))

static func paper(color := PAPER, pad := 14) -> PanelContainer:
	var style := UiKit.block(color, 12, pad, 7)
	style.content_margin_left = maxf(pad, 11)
	style.content_margin_right = maxf(pad, 11)
	return _panel(style, surface("paper"))

static func _panel(style: StyleBox, material: Material) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	p.material = material
	return p

static func felt(color: Color, pad := 16) -> Felt:
	return Felt.new(color, pad)

## Wooden button. `sound` replaces the normal click.
static func button(text: String, color := UiKit.SAND, size := 22, sound := "") -> Button:
	var b := UiKit.button(text, color, size)
	b.material = surface("wood")
	b.add_theme_stylebox_override("focus", focus_ring(22))
	if sound != "":
		b.set_meta("sfx", sound)
	return b

## A square button with a drawn sign.
static func sign_button(glyph: String, color := UiKit.GOLD, size := 48.0, hint := "", sound := "") -> Button:
	var b := button("", color, 20, sound)
	b.custom_minimum_size = Vector2(size, size)
	b.tooltip_text = hint
	var edge := size * 0.26
	fill(b, LobbyGlyph.new(glyph, 1), Vector4(edge, edge - 3, edge, edge + 3))
	return b

## Lays content over a button without stealing its clicks. Margins: left, top, right, bottom.
static func fill(b: Control, content: Control, margins := Vector4(12, 8, 12, 13)) -> void:
	ignore_mouse(content)
	b.add_child(content)
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = margins.x
	content.offset_top = margins.y
	content.offset_right = -margins.z
	content.offset_bottom = -margins.w

static func ignore_mouse(node: Node) -> void:
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		ignore_mouse(child)

static func recolor(b: Button, color: Color) -> void:
	UiKit._button_styles(func(n, v):
		if n != "focus":
			b.add_theme_stylebox_override(n, v), color)

## Greyed-out text without the thick outline that would smear it.
static func enable(b: Button, on: bool) -> void:
	b.disabled = not on
	b.add_theme_constant_override("outline_size", 8 if on else 0)

static func focus_ring(radius: int) -> StyleBoxFlat:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color.WHITE
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(radius + 3)
	ring.set_expand_margin_all(5)
	ring.shadow_color = UiKit.INK
	ring.shadow_size = 3
	return ring

static func title(text: String, size := 26, color := UiKit.INK) -> Label:
	var l := UiKit.label(text, size, color)
	l.add_theme_font_override("font", UiKit.title_font())
	return l

## Text that shortens itself with "..." instead of pushing the layout apart.
static func trimmed(l: Label) -> Label:
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func wrapped(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func row(gap := 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	return box

static func column(gap := 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	return box

static func grow(node: Control) -> Control:
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node

static func space() -> Control:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap

static func price(amount: int, size := 22) -> HBoxContainer:
	var box := row(6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(centered(IconView.new("gold", "", size * 1.35)))
	box.add_child(title(str(amount), size))
	return box

static func centered(node: Control) -> Control:
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return node

static func clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

static func wiggle(node: Control) -> void:
	node.pivot_offset = node.size / 2
	var tw := node.create_tween()
	for angle: float in [0.05, -0.05, 0.03, -0.02, 0.0]:
		tw.tween_property(node, "rotation", angle, 0.06)

## Felt lining with a stitched edge.
class Felt extends PanelContainer:
	var _thread: Color

	func _init(color: Color, pad: int) -> void:
		add_theme_stylebox_override("panel", UiKit.block(color, 16, pad, 4))
		material = LobbyKit.surface("felt")
		_thread = color.lightened(0.42)
		resized.connect(queue_redraw)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-10)
		var bend := 9.0
		var ends := [[Vector2(r.position.x + bend, r.position.y), Vector2(r.end.x - bend, r.position.y)],
			[Vector2(r.end.x, r.position.y + bend), Vector2(r.end.x, r.end.y - bend)],
			[Vector2(r.end.x - bend, r.end.y), Vector2(r.position.x + bend, r.end.y)],
			[Vector2(r.position.x, r.end.y - bend), Vector2(r.position.x, r.position.y + bend)]]
		for pair in ends:
			draw_dashed_line(pair[0], pair[1], _thread, 2.5, 9.0, true, true)

## A cardboard tag on a string. The chosen one hangs lower and is painted.
class Tag extends Button:
	var glyph := ""
	var paint := UiKit.CORAL
	var chosen := false:
		set(value):
			chosen = value
			_drop_to(20.0 if chosen else 0.0)
	var _drop := 0.0

	func _init(label: String, sign_name: String, color: Color) -> void:
		text = label
		glyph = sign_name
		paint = color
		material = LobbyKit.surface("paper")
		custom_minimum_size = Vector2(110, 84)
		for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			add_theme_color_override(state, Color.TRANSPARENT)    # drawn by hand, so it follows the tag
		pivot_offset = Vector2(55, 0)
		mouse_entered.connect(_swing.bind(0.09))
		focus_entered.connect(_swing.bind(0.06))
		focus_exited.connect(queue_redraw)
		button_down.connect(_swing.bind(-0.12))

	func _swing(angle: float) -> void:
		queue_redraw()
		rotation = angle
		create_tween().tween_property(self, "rotation", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	func _drop_to(goal: float) -> void:
		if is_inside_tree():
			create_tween().tween_method(func(v: float): _drop = v; queue_redraw(), _drop, goal, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_drop = goal

	func _draw() -> void:
		var w := size.x
		var top := 8.0 + _drop * 0.6
		var bottom := 64.0 + _drop
		draw_line(Vector2(w / 2, -30), Vector2(w / 2, top + 10), UiKit.INK, 7.0, true)
		draw_line(Vector2(w / 2, -30), Vector2(w / 2, top + 10), Color("e8d3a4"), 3.0, true)
		var shape := PackedVector2Array([Vector2(18, top), Vector2(w - 18, top), Vector2(w - 3, top + 15), Vector2(w - 3, bottom - 6),
			Vector2(w - 9, bottom), Vector2(9, bottom), Vector2(3, bottom - 6), Vector2(3, top + 15)])
		var edge := shape.duplicate()
		edge.append(shape[0])
		edge.append(shape[1])
		if has_focus(true):
			draw_polyline(edge, UiKit.INK, 14.0, true)
			draw_polyline(edge, Color.WHITE, 10.0, true)
		var below := Transform2D(0, Vector2(0, 5))
		draw_colored_polygon(below * shape, UiKit.INK)
		draw_polyline(below * edge, UiKit.INK, 4.0, true)
		draw_colored_polygon(shape, paint if chosen else Color("f3dcae"))
		draw_polyline(edge, UiKit.INK, 4.0, true)
		draw_circle(Vector2(w / 2, top + 9), 5.0, UiKit.INK, true, -1, true)
		var font := UiKit.title_font()
		var ink := Color.WHITE if chosen else UiKit.INK
		var word := tr(text)
		var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var x := (w - wide - 28.0) / 2.0
		var y := bottom - 13.0
		if chosen:
			draw_string_outline(font, Vector2(x + 28, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, UiKit.INK)
		draw_string(font, Vector2(x + 28, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
		LobbyGlyph.paint(self, glyph, Rect2(x, y - 18, 21, 21), ink)
