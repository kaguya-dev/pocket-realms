class_name LobbyMastery
extends LobbyPopup
## The way to a Golden Toy: six feats of this class, and how far each one is.

const GOLD := Color("ffd860")

func _init() -> void:
	super("Golden Toy", 560)
	body.add_theme_constant_override("separation", 7)
	var hero: Dictionary = Profile.data
	var golden := Mastery.is_golden(hero)
	var words := LobbyKit.wrapped(UiKit.label("All six are done. This toy is pure gold!" if golden else "Do all six and this toy turns gold, for everybody to see.", 19))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(words)
	for feat in Mastery.list(hero["class"]):
		body.add_child(_line(hero, feat))
	var buttons_wanted := [["Close", UiKit.SAND, "ui_back", null]]
	if golden:
		var on: bool = hero.gold_toy
		buttons_wanted.append(["Show my own colours" if on else "Shine in gold", UiKit.TEAL, "ui_equip", func():
			Profile.data.gold_toy = not on
			Profile.save()])
	buttons(buttons_wanted)

func _line(hero: Dictionary, feat: Dictionary) -> Control:
	var done := Mastery.done(hero, feat)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiKit.block(GOLD if done else Color("f3dcae"), 10, 8, 5))
	var line := LobbyKit.row(12)
	sheet.add_child(line)
	line.add_child(LobbyGlyph.new("check" if done else "star", 24, LobbyKit.GOOD if done else Color(UiKit.INK, 0.35)))
	var stack := LobbyKit.column(3)
	LobbyKit.grow(stack)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(stack)
	var text := LobbyKit.wrapped(UiKit.label(LobbyKit.t(feat.text) + (" (%s)" % LobbyKit.t("with bots") if done and hero.feats.has("bots:" + feat.id) else ""), 17))
	text.add_theme_constant_override("line_spacing", -3)
	stack.add_child(text)
	if not done and feat.goal > 1:
		var now := Mastery.progress(hero, feat)
		stack.add_child(Bar.new(now / feat.goal))
		line.add_child(LobbyKit.centered(LobbyKit.title("%d/%d" % [floori(now), int(feat.goal)], 18)))
	return sheet

static func done_count() -> int:
	return Mastery.list(Profile.data["class"]).filter(func(f): return Mastery.done(Profile.data, f)).size()

class Bar extends Control:
	var _part := 0.0

	func _init(part: float) -> void:
		_part = part
		custom_minimum_size.y = 10
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		HudArt.fill(get_canvas_item(), HudArt.rounded(Rect2(Vector2.ZERO, size), 5.0), UiKit.INK)
		var inner := Rect2(Vector2.ZERO, size).grow(-2.0)
		HudArt.fill(get_canvas_item(), HudArt.rounded(inner, 3.0), Color("cdb890"))
		if _part > 0.0:
			inner.size.x = maxf(6.0, inner.size.x * _part)
			HudArt.fill(get_canvas_item(), HudArt.rounded(inner, 3.0), UiKit.GOLD)
