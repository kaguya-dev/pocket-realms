class_name HudResults
extends ColorRect
## The end of a mission: what happened, and everything you bring home, one prize at a time.

const CELL := 118.0
var _card := Note.panel(Vector2(26, 38))
var _col := LobbyKit.column(12)
var _gold := UiKit.sign_text("+0", 38, UiKit.GOLD)
var _tape := HudTape.new(200, 24)
var _badge := HudBadge.new(1, 56)
var _xp_note := UiKit.label("", UiKit.BODY, UiKit.MUTED)
var _verdict: Label
var _prizes: Array[Control] = []
var _grid := GridContainer.new()
var _scroll: ScrollContainer
var _show: Tween
var _first: Button
var _popup: LobbyPopup
var _center := CenterContainer.new()

func _init(victory: bool) -> void:
	color = Color(UiKit.INK if victory else Color("1e1636"), 0.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = LobbyKit.theme()
	var safe := Control.new()
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe)
	Handheld.keep_safe(safe)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.offset_top = 38      # the ribbon stands out above the note
	safe.add_child(_center)
	_card.get_theme_stylebox("panel").content_margin_bottom = 20
	_center.add_child(_card)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_col)
	_add_title(victory)
	_col.add_child(_centred(_where(), UiKit.BODY, UiKit.MUTED))
	_verdict = _centred(_words(victory), UiKit.BODY)
	_col.add_child(_verdict)
	_col.add_child(_score_row())
	_add_prizes()
	_add_notes()
	_col.add_child(_buttons())
	_center.resized.connect(_fit)

func _words(victory: bool) -> String:
	if victory:
		return "Every toy made it home with full pockets."
	if int(Net.mission.difficulty) == 0:      # there is nothing easier
		return "It happens to every toy. New gear and perks will help next time!"
	return "It happens to every toy. Try again, or pick an easier mission!"

## The world and how hard it was.
func _where() -> String:
	return "%s · %s" % [tr(GameData.world(Net.mission.world).name), tr(GameData.DIFFICULTIES[int(Net.mission.difficulty)])]

func _centred(words: String, size_px: int, tint := UiKit.INK) -> Label:
	var l := UiKit.label(words, size_px, tint)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

## The prizes take the height that is left. Short screens skip the verdict; the ribbon says it already.
func _fit() -> void:
	var wide := clampf(_center.size.x - 48.0, 400.0, 940.0)
	_card.custom_minimum_size.x = wide
	_verdict.visible = _center.size.y > 600.0
	if _scroll == null:
		return
	_grid.columns = clampi(int((wide - 100.0) / (CELL + 8.0)), 1, maxi(_prizes.size(), 1))
	var need := _scroll.get_child(0).get_combined_minimum_size() as Vector2
	var rest := _card.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	_scroll.custom_minimum_size = Vector2(need.x + 14.0, minf(need.y, clampf(_center.size.y - rest - 22.0, 110.0, 330.0)))

## The ribbon hangs over the top edge of the note.
func _add_title(victory: bool) -> void:
	var words := "Mission complete!" if victory else "The toys wound down"
	var ribbon := HudArt.panel(HudPlate.Kind.RIBBON, UiKit.CORAL if victory else HudArt.PLUM, Vector2(38, 7))
	ribbon.add_child(UiKit.sign_text(words, UiKit.TITLE, Color("ffe08a") if victory else Color("d9c8f0")))
	var holder := Node2D.new()      # a container would push it into the column
	holder.add_child(ribbon)
	_card.add_child(holder)
	var place := func(): holder.position = Vector2(_card.size.x / 2.0 - ribbon.size.x / 2.0, -36)
	_card.resized.connect(place)
	ribbon.resized.connect(place)

func _score_row() -> Control:
	var row := LobbyKit.row(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cls: String = Profile.data["class"]
	row.add_child(IconView.new("class", cls, 62))
	var who := LobbyKit.column(-3)
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.custom_minimum_size.x = 150
	who.add_child(HudArt.name_sign(Profile.data.name, 24, UiKit.CREAM))
	who.add_child(UiKit.label(GameData.classes().get(cls, {}).get("name", ""), UiKit.BODY, UiKit.MUTED))
	row.add_child(who)
	row.add_child(IconView.new("gold", "", 58))
	_gold.custom_minimum_size.x = 112
	row.add_child(_gold)
	if Profile.run.gems > 0:
		row.add_child(IconView.new("gem", "", 52))
		var gems := UiKit.sign_text("+%d" % Profile.run.gems, 34, Color("8ff0ff"))
		gems.custom_minimum_size.x = 72
		row.add_child(gems)
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_badge)
	var col := LobbyKit.column(3)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_xp_note)
	col.add_child(_tape)
	row.add_child(col)
	return row

func _sold(item: Dictionary) -> bool: return Profile.run.sold.any(func(s): return s.uid == item.uid)

## Things stronger than what you wear come first, then the rarest.
func _add_prizes() -> void:
	var order: Array = []
	for item in Profile.run.items:
		if not _sold(item):
			order.append([item, Profile.better(item)])
	order.sort_custom(func(a, b): return a[0].rarity > b[0].rarity if a[1] == b[1] else a[1])
	for entry in order:
		var item: Dictionary = entry[0]
		var grade := GameData.rarity(item.rarity)
		_prizes.append(_prize(IconView.new("item", item.id, 72, item.rarity), GameData.items()[item.id].name, grade.name, Color(grade.color), entry[1]))
	for id in Profile.run.consumables:
		_prizes.append(_prize(IconView.new("consumable", id, 72), GameData.consumables()[id].name, "x%d" % Profile.run.consumables[id], UiKit.SAND))
	if _prizes.is_empty():
		_col.add_child(_centred("No items this time. Chests and big enemies carry the best ones.", UiKit.BODY, UiKit.MUTED))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	for prize in _prizes:
		_grid.add_child(prize)
	var margin := MarginContainer.new()      # sunburst tips reach outside their icons
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	var medals := HudMedals.new(Net.world.mission.state if Net.world else {})
	var inside := LobbyKit.column(12)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(medals)
	inside.add_child(LobbyKit.centered(_grid))
	margin.add_child(inside)
	_scroll.add_child(margin)
	_style_bar(_scroll.get_v_scroll_bar())
	margin.minimum_size_changed.connect(_fit)
	_col.add_child(_scroll)

## What the green arrow means, and what became of things that didn't fit in the bag.
func _add_notes() -> void:
	if Profile.run.items.any(func(item): return not _sold(item) and Profile.better(item)):
		var line := LobbyKit.row(8)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(LobbyKit.centered(Up.new()))
		line.add_child(UiKit.label("Stronger than what you wear", UiKit.BODY, LobbyKit.GOOD))
		_col.add_child(line)
	var sold: Array = Profile.run.sold
	if sold:
		var gold := 0
		for item in sold:
			gold += Stats.sell_value(item)
		var words := LobbyKit.t("Your bag was full, so %d things were sold for %d gold.") % [sold.size(), gold]
		if sold.size() == 1:
			words = LobbyKit.t("Your bag was full, so your %s was sold for %d gold.") % [LobbyKit.t(GameData.items()[sold[0].id].name), gold]
		_col.add_child(LobbyKit.wrapped(_centred(words, UiKit.BODY)))

func _style_bar(bar: ScrollBar) -> void:
	var rail := UiKit.block(UiKit.SAND, 6, 5, 2)
	rail.set_border_width_all(2)
	bar.add_theme_stylebox_override("scroll", rail)
	for part in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var bead := UiKit.block(UiKit.CORAL, 6, 5, 3)
		bead.set_border_width_all(2)
		bar.add_theme_stylebox_override(part, bead)

func _prize(icon: IconView, words: String, grade: String, tint: Color, stronger := false) -> Control:
	var cell := LobbyKit.column(2)
	cell.custom_minimum_size.x = CELL
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spot := Control.new()      # keeps the place; the icon is only drawn when its turn comes
	spot.custom_minimum_size = icon.custom_minimum_size
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size = icon.custom_minimum_size
	icon.visible = false
	spot.add_child(icon)
	cell.add_child(spot)
	if stronger:
		var up := Up.new()
		icon.add_child(up)
		up.position = Vector2(-10, -4)
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var look := UiKit.block(tint, 8, 0, 3)
	look.set_border_width_all(2)
	look.content_margin_left = 8
	look.content_margin_right = 8
	pill.add_theme_stylebox_override("panel", look)
	pill.add_child(UiKit.label(grade, UiKit.SMALL))
	cell.add_child(pill)
	var name_label := _centred(words, UiKit.SMALL)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	name_label.custom_minimum_size = Vector2(CELL, 0)
	cell.add_child(name_label)
	return cell

## Going on is at the bottom right. Guests wait for the host, or leave.
func _buttons() -> Control:
	var row := LobbyKit.row(18)
	if Net.is_host():
		row.add_child(_side_note("All of it is saved already."))
		_first = LobbyKit.go_button("Back to the lobby", 26)
		_first.pressed.connect(func(): Net.return_to_lobby())
		row.add_child(_first)
	else:
		_first = LobbyKit.danger_button("Leave party")
		_first.glyph = "door"
		_first.pressed.connect(_ask_leave)
		row.add_child(_first)
		var note := _side_note("Waiting for the host to go back to the lobby…")
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(note)
	_first.custom_minimum_size.x = maxf(_first.custom_minimum_size.x, 220.0)
	return row

func _side_note(words: String) -> Label:
	var l := LobbyKit.wrapped(UiKit.label(words, UiKit.BODY, UiKit.MUTED))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

func _ask_leave() -> void:
	_popup = HudPause.ask_leave()
	_popup.open(self, _center)

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_popup) and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_popup.close()

func _ready() -> void:
	Profile.run.seen = true
	create_tween().tween_property(self, "color:a", 0.62, 0.5)
	_fit()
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
	var icon := _show_prize(prize)
	HudArt.bounce(prize, 0.4)
	Sound.play("item_rare" if icon.rarity >= 2 else "item")
	_scroll.ensure_control_visible(prize)

func _show_prize(prize: Control) -> IconView:
	prize.modulate.a = 1.0
	var icon: IconView = prize.get_child(0).get_child(0)
	icon.visible = true
	return icon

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
		var rest := create_tween()      # two a frame, so skipping doesn't stutter
		for i in _prizes.size():
			_prizes[i].scale = Vector2.ONE
			rest.tween_callback(_show_prize.bind(_prizes[i]))
			if i % 2:
				rest.tween_interval(0.01)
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

## The mark of something better than what you wear: an arrow, so it never depends on the colour alone.
class Up extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2.ONE * 26
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(Vector2(13, 14), 14.0, UiKit.INK, true, -1, true)
		draw_circle(Vector2(13, 13), 11.5, LobbyKit.GOOD, true, -1, true)
		LobbyGlyph.paint(self, "up", Rect2(5, 4, 16, 16), Color.WHITE)

## The big sheet with pinked edges. Its hundred little points get sharp corners instead of round
## ones: rounding each of them cost a tenth of a second every time the sheet changed size.
class Note extends HudPlate:
	static func panel(pad: Vector2) -> PanelContainer:
		var p := HudArt.panel(HudPlate.Kind.NOTE, UiKit.CREAM, pad)
		p.add_theme_stylebox_override("panel", Note.new(HudPlate.Kind.NOTE, UiKit.CREAM, pad))
		return p

	func _paper(ci: RID, shape: PackedVector2Array, line: float, depth: float) -> void:
		var out := Geometry2D.offset_polygon(HudArt.moved(shape, Vector2.ZERO, 100.0), line * 100.0, Geometry2D.JOIN_MITER)
		var edge := HudArt.moved(out[0], Vector2.ZERO, 0.01) if out else shape
		HudArt.fill(ci, HudArt.moved(edge, Vector2(0, depth)), UiKit.INK)
		HudArt.fill(ci, edge, UiKit.INK)
		HudArt.fill(ci, shape, _color)
