class_name RulePopup
extends LobbyPopup
## Picks the house rule of the next mission. Every rule says what it changes and what it pays.

func _init(chosen: String, pick: Callable) -> void:
	super("House rules", 780)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)
	var first: Button
	for id in [""] + Modifiers.all().keys():
		var b := _card(id, id == chosen)
		b.pressed.connect(func(): close(); pick.call(id))
		grid.add_child(b)
		if id == chosen:
			first = b
	first.ready.connect(func(): first.grab_focus(true), CONNECT_DEFERRED)

func _card(id: String, on: bool) -> Button:
	var rule := Modifiers.info(id)
	var b := LobbyKit.button("", UiKit.GOLD if on else UiKit.SAND)
	LobbyKit.grow(b)
	b.custom_minimum_size = Vector2(372, 98)
	var line := LobbyKit.row(12)
	line.add_child(LobbyKit.centered(Token.new(id, 54)))
	var words := LobbyKit.column(-2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	LobbyKit.grow(words)
	line.add_child(words)
	words.add_child(LobbyKit.title(rule.get("name", "No rule"), 21))
	var text := LobbyKit.wrapped(UiKit.label(rule.get("text", "The mission as it is."), UiKit.SMALL))
	text.add_theme_constant_override("line_spacing", -3)
	words.add_child(text)
	if rule:
		words.add_child(LobbyKit.wrapped(UiKit.label(rule.reward, UiKit.SMALL, LobbyKit.GOOD if id != "easy" else LobbyKit.BAD)))
	LobbyKit.hold(b, line, Vector4(14, 7, 12, 13))
	return b

## The round sign of a rule.
class Token extends Control:
	var id := "":
		set(value): id = value; queue_redraw()

	func _init(rule: String, size_px: float) -> void:
		id = rule
		custom_minimum_size = Vector2.ONE * size_px
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var rule := Modifiers.info(id)
		var r := size.y / 2.0
		HudArt.enamel(get_canvas_item(), HudArt.ellipse(Vector2(size.x / 2.0, r), r - 4.0, r - 4.0), Color(rule.get("color", "fff0cf")), 3.0, 2.0)
		LobbyGlyph.paint(self, rule.get("glyph", "minus"), Rect2(Vector2(size.x / 2.0, r) - Vector2.ONE * r * 0.55, Vector2.ONE * r * 1.1), UiKit.INK)
