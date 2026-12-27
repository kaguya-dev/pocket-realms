class_name LobbyKit
## Toymaker's-workshop pieces for the menu and lobby: wood, felt, paper and tin on top of UiKit.

const OAK := Color("d9964f")
const DARK_OAK := Color("a8653a")
const PAPER := Color("fff0cf")
const GOOD := Color("24752e")
const BAD := Color("bd2f23")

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
	size = tap(size)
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

## fill() for a button with sentences in it: it grows with them, so no language can ever run out of it.
static func hold(b: Control, content: Control, margins := Vector4(12, 8, 12, 13)) -> void:
	fill(b, content, margins)
	var least := b.custom_minimum_size.y
	var fit := func(): b.custom_minimum_size.y = maxf(least, ceilf(content.get_combined_minimum_size().y + margins.y + margins.w))
	content.minimum_size_changed.connect(fit)
	content.resized.connect(fit)
	fit.call()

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

static func focus_ring(radius: int) -> StyleBox: return UiKit.Ring.new(radius)

# --- The same everywhere -------------------------------------------------------------
# Teal goes on and is used once per screen, gold is chosen, coral loses something and asks first,
# sand is everything else. Going on sits bottom right, going back bottom left.

## Large interface: made for thumbs, and for tired eyes.
static func large() -> bool: return Settings.get_value("ui_size") == "large"

## Played with fingers, so there are no keys to name.
static func touch() -> bool: return InputMode.is_touch()

## The least height and width of anything you press. `small` is enough for a mouse.
static func tap(small := 44.0) -> float: return maxf(small, 68.0) if large() or touch() else small

## The one button that goes on.
static func go_button(text: String, size := UiKit.BUTTON, sound := "") -> Button:
	var b := button(text, UiKit.TEAL, size, sound)
	b.custom_minimum_size.y = tap(58)
	return b

## For losing something or leaving. Its popup still has to ask.
static func danger_button(text: String, size := UiKit.BUTTON, sound := "") -> SignedButton:
	var b := SignedButton.new("cross", text, UiKit.CORAL, size, sound)
	b.custom_minimum_size.y = tap(48)
	return b

## Which buttons do what here: [["back", "Back"], ["pages", "Pages"]], names from HudKeycap.KEYS.
static func footer(prompts: Array) -> HBoxContainer:
	var line := row(18)
	line.visible = not touch()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for prompt in prompts:
		var pair := row(6)
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(centered(HudKeycap.new(prompt[0], UiKit.SMALL)))
		pair.add_child(UiKit.sign_text(prompt[1], UiKit.SMALL))
		line.add_child(pair)
	return line

## A number on the corner of something, until it is 0.
static func badge(on: Control, count := 0) -> Badge:
	var b := Badge.new()
	on.add_child(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	b.count = count
	return b

static func title(text: String, size := 26, color := UiKit.INK) -> Label:
	var l := UiKit.label(text, size, color)
	l.add_theme_font_override("font", UiKit.title_font())
	return l

## Text that takes smaller letters when it doesn't fit, and only then shortens itself with "...", instead of
## pushing the layout apart.
static func trimmed(l: Label) -> Label:
	l.draw.connect(_shrink.bind(l))
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func _shrink(l: Label) -> void:
	var text := l.tr(l.text) if l.can_auto_translate() else l.text
	var now := [text, floorf(l.size.x)]
	if not l.clip_text or l.size.x < 8.0 or l.get_meta("fitted", []) == now:
		return
	l.set_meta("fitted", now)
	var most: int = l.get_meta("letters", l.get_theme_font_size("font_size"))
	l.set_meta("letters", most)
	var fits := most
	while fits > UiKit.SMALL and l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fits).x > l.size.x:
		fits -= 1
	if fits != l.get_theme_font_size("font_size"):
		l.add_theme_font_size_override.call_deferred("font_size", fits)

## Room round the content of a list, or the frame of the focused button is cut at its edge.
static func inset(inside: Control, room := 6, ends := 6) -> MarginContainer:
	var out := MarginContainer.new()
	for edge in ["left", "right"]:
		out.add_theme_constant_override("margin_" + edge, room)
	for edge in ["top", "bottom"]:
		out.add_theme_constant_override("margin_" + edge, ends)
	grow(out)
	grow(inside)
	out.add_child(inside)
	return out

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
			_drop_to((10.0 if low else 20.0) if chosen else 0.0)
	var low := false                 ## hangs shorter, inside a beam 76 tall
	var count := 0:                  ## something waits for you on that page
		set(value):
			if _badge == null:
				_badge = LobbyKit.badge(self)
				_badge.position += Vector2(9, 1)      # clear of the word
			count = value
			_badge.count = value
	var _badge: Badge
	var _drop := 0.0

	func _init(label: String, sign_name: String, color: Color, hangs_low := false) -> void:
		low = hangs_low
		text = label
		glyph = sign_name
		paint = color
		material = LobbyKit.surface("paper")
		custom_minimum_size = Vector2(110, 76 if low else 84)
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
		var top := (4.0 if low else 8.0) + _drop * 0.6
		var bottom := (56.0 if low else 64.0) + _drop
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

## A button with a drawn sign before its words. Change `words` or `glyph` at any time.
class SignedButton extends Button:
	var words := "":
		set(value): words = value; _label.text = value
	var glyph := "":
		set(value): glyph = value; _sign.kind = value
	var _label: Label
	var _sign: LobbyGlyph
	var _line := LobbyKit.row(8)

	func _init(sign_name: String, text_shown: String, color := UiKit.SAND, size_px := UiKit.BUTTON, sound := "") -> void:
		var bright := color in [UiKit.CORAL, UiKit.TEAL]
		_sign = LobbyGlyph.new(sign_name, size_px * 1.1, Color.WHITE if bright else UiKit.INK)
		_label = UiKit.sign_text("", size_px, Color.WHITE) if bright else LobbyKit.title("", size_px)
		_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		glyph = sign_name
		words = text_shown
		material = LobbyKit.surface("wood")
		custom_minimum_size.y = LobbyKit.tap()
		_line.alignment = BoxContainer.ALIGNMENT_CENTER
		_line.add_child(_sign)
		_line.add_child(_label)
		LobbyKit.recolor(self, color)
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(18))
		LobbyKit.fill(self, _line, Vector4(14, 4, 14, 9))
		if sound != "":
			set_meta("sfx", sound)
		draw.connect(func(): _line.modulate.a = 0.45 if disabled else 1.0)
		_line.minimum_size_changed.connect(_widen)
		for change: Signal in [ready, theme_changed]:      # letters have their real size only inside a window
			change.connect(func(): _widen.call_deferred())
		_widen()
		UiKit.juice(self)

	func _widen() -> void: custom_minimum_size.x = _line.get_combined_minimum_size().x + 28.0

## Tabs or filters side by side: [[id, "Name"], ...]. The chosen one is gold.
class Chips extends HBoxContainer:
	signal picked(id: String)
	var chosen := "":
		set(value):
			chosen = value
			for id in buttons:
				LobbyKit.recolor(buttons[id], UiKit.GOLD if id == value else UiKit.SAND)
	var buttons := {}            ## id -> Button

	func _init(list: Array, first := "", size_px := UiKit.BODY, stretch := false) -> void:
		add_theme_constant_override("separation", 12 if LobbyKit.tap() > 44.0 else 8)
		for entry in list:
			var b := LobbyKit.button(entry[1], UiKit.SAND, size_px)
			b.custom_minimum_size = Vector2.ONE * LobbyKit.tap()
			if stretch:
				LobbyKit.grow(b)
			b.pressed.connect(func(): chosen = entry[0]; picked.emit(entry[0]))
			add_child(b)
			buttons[entry[0]] = b
		chosen = first

	## The tab before or after, going round.
	func step(by: int) -> void:
		var ids := buttons.keys()
		chosen = ids[posmod(ids.find(chosen) + by, ids.size())]
		picked.emit(chosen)

class Badge extends Control:
	var count := 0:
		set(value):
			if value > count and is_inside_tree():
				UiKit.pop_in(self)
			count = value
			visible = value > 0
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func _draw() -> void:
		var text := str(mini(count, 99))
		var font := UiKit.title_font()
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL).x
		var box := Rect2(-maxf(wide, 12.0) - 16.0, -4, maxf(wide, 12.0) + 16.0, 28)
		draw_style_box(UiKit.block(UiKit.CORAL, 14, 0, 5), box)
		var at := Vector2(box.get_center().x - wide / 2.0, 15.5)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL, 6, UiKit.INK)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL, Color.WHITE)
