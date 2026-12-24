class_name HudGoals
extends PanelContainer
## The mission's extra goals as a short checklist under the purse, with the house rule on top.
## Where thumbs need the room only a line with the count stays, until the big map is open.

const WIDE := 290.0

var full := true:
	set(value):
		if full != value:
			full = value
			_shown = []
var _col := VBoxContainer.new()
var _shown: Array = []

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_END
	add_theme_stylebox_override("panel", HudPlate.new(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(11, 5)))
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_theme_constant_override("separation", 2)
	add_child(_col)
	visible = false

func show_goals(goals: Array) -> void:
	var now := goals.map(func(g): return [g.id, int(g.have), g.done, g.lost])
	now.append(TranslationServer.get_locale())
	if now == _shown or (goals.is_empty() and Modifiers.current() == ""):
		return
	var news := []      # goals that were just finished
	for i in mini(goals.size(), _shown.size() - 1):
		if now[i][2] and not _shown[i][2]:
			news.append(i)
	_shown = now
	visible = true
	LobbyKit.clear(_col)
	var rule := Modifiers.info(Modifiers.current())
	if rule:
		var line := _row(rule.glyph, UiKit.INK, tr(rule.name), UiKit.BODY)
		(line.get_child(1) as Label).add_theme_font_override("font", UiKit.title_font())
		_col.add_child(line)
	if not full:
		if goals:
			_col.add_child(_row("star", UiKit.INK, tr("Goals: %d of %d") % [goals.filter(func(g): return g.done).size(), goals.size()], UiKit.SMALL))
	else:
		for i in goals.size():
			_col.add_child(goal_row(goals[i], UiKit.SMALL))
			if i in news:
				HudArt.bounce(_col.get_child(-1), 1.25)
	reset_size()

## Also used by the results.
static func goal_row(goal: Dictionary, size_px: int, wide := WIDE) -> HBoxContainer:
	var words := Goals.words(goal)
	if Goals.counts(goal) and not goal.done and not goal.lost:
		words += "\u00a0\u00a0%d/%d" % [goal.have, goal.need]
	var line := _row("check" if goal.done else "cross" if goal.lost else "", LobbyKit.GOOD if goal.done else LobbyKit.BAD, words, size_px, wide)
	if goal.done or goal.lost:
		line.get_child(1).modulate.a = 0.75 if goal.done else 0.5
	if int(goal.gems) > 0:
		line.add_child(LobbyKit.centered(IconView.new("gem", "", size_px * 1.5)))
	LobbyKit.ignore_mouse(line)
	return line

static func _row(glyph: String, tint: Color, words: String, size_px: int, wide := WIDE) -> HBoxContainer:
	var line := LobbyKit.row(6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(Box.new(glyph, tint, size_px + 3.0))
	var label := UiKit.label(words, size_px)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_constant_override("line_spacing", -3)
	var needs := UiKit.text_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + 4.0
	label.custom_minimum_size.x = minf(needs, wide)
	if needs > wide:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_child(label)
	return line

## A sign, or an empty box that waits for its tick.
class Box extends Control:
	var _glyph := ""
	var _tint: Color

	func _init(glyph: String, tint: Color, size_px: float) -> void:
		_glyph = glyph
		_tint = tint
		custom_minimum_size = Vector2.ONE * size_px
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2((size - custom_minimum_size) / 2.0, custom_minimum_size)
		if _glyph in ["", "check", "cross"]:
			HudArt.fill(get_canvas_item(), HudArt.rounded(r, 4), Color(UiKit.INK, 0.75))
			HudArt.fill(get_canvas_item(), HudArt.rounded(r.grow(-2), 3), Color.WHITE)
		if _glyph != "":
			LobbyGlyph.paint(self, _glyph, r.grow(-2.5) if _glyph in ["check", "cross"] else r, _tint)
