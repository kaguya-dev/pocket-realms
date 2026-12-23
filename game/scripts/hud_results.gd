class_name HudResults
extends ColorRect
## The end of a mission: what happened, and everything you bring home, one prize at a time.

const COLUMNS := 7
const CELL := 106.0
var _card := HudArt.panel(HudPlate.Kind.NOTE, UiKit.CREAM, Vector2(28, 40))
var _gold := UiKit.sign_text("+0", 40, UiKit.GOLD)
var _tape := HudTape.new(220, 24)
var _badge := HudBadge.new(1, 58)
var _xp_note := UiKit.label("", 18, UiKit.MUTED)
var _prizes: Array[Control] = []
var _scroll: ScrollContainer
var _show: Tween
var _first: Button

func _init(victory: bool) -> void:
	color = Color(UiKit.INK if victory else Color("1e1636"), 0.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_card.custom_minimum_size.x = 860
	_card.get_theme_stylebox("panel").content_margin_bottom = 22      # the ribbon only needs room on top
	center.add_child(_card)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 12)
	_card.add_child(col)
	_add_title(victory)
	col.add_child(_centred(_where(), 20, UiKit.MUTED))
	col.add_child(_centred("Every toy made it home with full pockets." if victory else "Nobody could wind the last spring. Try again, or pick an easier mission!", 19))
	col.add_child(_score_row())
	_add_prizes(col)
	col.add_child(_centred("All of it is saved to your character already.", 18, UiKit.MUTED))
	col.add_child(_buttons())

## The world and how hard it was.
func _where() -> String:
	return "%s · %s" % [tr(GameData.world(Net.mission.world).name), tr(GameData.DIFFICULTIES[int(Net.mission.difficulty)])]

func _centred(words: String, size_px: int, tint := UiKit.INK) -> Label:
	var l := UiKit.label(words, size_px, tint)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

## The ribbon hangs over the top edge of the note.
func _add_title(victory: bool) -> void:
	var words := "Mission complete!" if victory else "The toys wound down"
	var ribbon := HudArt.panel(HudPlate.Kind.RIBBON, UiKit.CORAL if victory else HudArt.PLUM, Vector2(38, 9))
	ribbon.add_child(UiKit.sign_text(words, 46, Color("ffe08a") if victory else Color("d9c8f0")))
	var holder := Node2D.new()      # a container would push it into the column
	holder.add_child(ribbon)
	_card.add_child(holder)
	_card.resized.connect(func(): holder.position = Vector2(_card.size.x / 2.0 - ribbon.size.x / 2.0, -46))
	ribbon.resized.connect(func(): holder.position.x = _card.size.x / 2.0 - ribbon.size.x / 2.0)

func _score_row() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	var cls: String = Profile.data["class"]
	row.add_child(IconView.new("class", cls, 66))
	var who := VBoxContainer.new()
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_theme_constant_override("separation", -4)
	who.custom_minimum_size.x = 150
	who.add_child(HudArt.name_sign(Profile.data.name, 24, UiKit.CREAM))
	who.add_child(UiKit.label(GameData.classes().get(cls, {}).get("name", ""), 17, UiKit.MUTED))
	row.add_child(who)
	row.add_child(IconView.new("gold", "", 62))
	_gold.custom_minimum_size.x = 112
	row.add_child(_gold)
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_badge)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 3)
	col.add_child(_xp_note)
	col.add_child(_tape)
	row.add_child(col)
	return row

func _add_prizes(col: VBoxContainer) -> void:
	var best_first: Array = Profile.run.items.duplicate()
	best_first.sort_custom(func(a, b): return a.rarity > b.rarity)
	for item in best_first:
		var grade := GameData.rarity(item.rarity)
		_prizes.append(_prize(IconView.new("item", item.id, 76, item.rarity), GameData.items()[item.id].name, grade.name, Color(grade.color)))
	for id in Profile.run.consumables:
		_prizes.append(_prize(IconView.new("consumable", id, 76), GameData.consumables()[id].name, "x%d" % Profile.run.consumables[id], UiKit.SAND))
	if _prizes.is_empty():
		col.add_child(_centred("No items this time. Chests and big enemies carry the best ones.", 18, UiKit.MUTED))
		return
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var grid := GridContainer.new()
	grid.columns = mini(COLUMNS, _prizes.size())
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for prize in _prizes:
		grid.add_child(prize)
	var margin := MarginContainer.new()      # sunburst tips reach outside their icons
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_child(grid)
	_scroll.add_child(margin)
	_style_bar(_scroll.get_v_scroll_bar())
	# Two rows fit on the note. More than that scrolls.
	margin.resized.connect(func(): _scroll.custom_minimum_size = Vector2(margin.get_minimum_size().x, minf(margin.get_minimum_size().y, 280.0)))
	col.add_child(_scroll)

func _style_bar(bar: ScrollBar) -> void:
	var rail := UiKit.block(UiKit.SAND, 6, 5, 2)
	rail.set_border_width_all(2)
	bar.add_theme_stylebox_override("scroll", rail)
	for part in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var bead := UiKit.block(UiKit.CORAL, 6, 5, 3)
		bead.set_border_width_all(2)
		bar.add_theme_stylebox_override(part, bead)

func _prize(icon: IconView, words: String, grade: String, tint: Color) -> Control:
	var cell := VBoxContainer.new()
	cell.custom_minimum_size.x = CELL
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_theme_constant_override("separation", 2)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cell.add_child(icon)
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var look := UiKit.block(tint, 8, 0, 3)
	look.set_border_width_all(2)
	look.content_margin_left = 8
	look.content_margin_right = 8
	pill.add_theme_stylebox_override("panel", look)
	pill.add_child(UiKit.label(grade, 13))
	cell.add_child(pill)
	var name_label := _centred(words, 15)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	name_label.custom_minimum_size = Vector2(CELL, 0)
	cell.add_child(name_label)
	return cell

func _buttons() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	if Net.is_host():
		_first = UiKit.button("Back to the lobby", UiKit.TEAL, 26)
		_first.pressed.connect(func(): Sound.play("ui_click"); Net.return_to_lobby())
		row.add_child(_first)
	else:
		row.add_child(UiKit.label("Waiting for the host…", 21))
		_first = UiKit.button("Leave party")
		_first.pressed.connect(func(): Sound.play("ui_click"); Net.leave())
		row.add_child(_first)
	_first.custom_minimum_size.x = 260
	return row

func _ready() -> void:
	create_tween().tween_property(self, "color:a", 0.62, 0.5)
	UiKit.pop_in(_card, 0.5)
	_play()

## Counts the gold, fills the tape, then pops in the prizes.
func _play() -> void:
	var run := Profile.run
	_set_xp(0.0)
	for prize in _prizes:
		prize.modulate.a = 0.0
	_show = create_tween()
	_show.tween_interval(1.0)
	_show.tween_method(func(v: float): _gold.text = "+%d" % roundi(v), 0.0, float(run.gold), 0.8 if run.gold > 0 else 0.01)
	_show.tween_method(_set_xp, 0.0, 1.0, 1.0)
	for prize: Control in _prizes:
		_show.tween_callback(_reveal.bind(prize))
		_show.tween_interval(0.28)
	_show.tween_callback(_settle)

func _reveal(prize: Control) -> void:
	prize.modulate.a = 1.0
	HudArt.bounce(prize, 0.4)
	var icon: IconView = prize.get_child(0)
	Sound.play("item_rare" if icon.rarity >= 2 else "item")
	_scroll.ensure_control_visible(prize)

## Walks from the level you started at to the one you have now.
func _set_xp(t: float) -> void:
	var level: int = Profile.run.level_before
	var now: int = Profile.data.level
	var end: float = Profile.data.xp / float(Profile.xp_needed())
	var start := _start_part()
	var at := lerpf(level + start, now + end, t)
	_badge.number = mini(int(at), now)
	_tape.part = at - floorf(at) if at < now + end or end < 1.0 else 1.0
	_xp_note.text = tr("+%d experience") % Profile.run.xp if now == level or t < 1.0 else tr("+%d experience. Level up!") % Profile.run.xp

func _start_part() -> float:
	var total: int = Profile.data.xp
	for level in range(Profile.run.level_before, Profile.data.level):
		total += Profile.xp_needed(level)
	return clampf((total - Profile.run.xp) / float(Profile.xp_needed(Profile.run.level_before)), 0.0, 1.0)

func skip() -> void:
	if _show and _show.is_running():
		_show.kill()
		_gold.text = "+%d" % Profile.run.gold
		_set_xp(1.0)
		for prize: Control in _prizes:
			prize.modulate.a = 1.0
			prize.scale = Vector2.ONE
		_settle()

## Back to the best prizes. The button waits a moment before keys can press it, because
## people are still hammering dodge and attack when a mission ends.
func _settle() -> void:
	var tw := create_tween()
	tw.tween_interval(0.8)
	if _scroll:
		tw.tween_property(_scroll, "scroll_vertical", 0, 0.4)
	tw.tween_callback(_first.grab_focus)

## Any button hurries it along, unless it was aimed at something on the note.
func _input(event: InputEvent) -> void:
	if _show and _show.is_running() and event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		if event is InputEventMouseButton and _first.get_global_rect().has_point(event.position):
			return
		if _show.get_total_elapsed_time() > 0.9:
			skip()
		get_viewport().set_input_as_handled()
