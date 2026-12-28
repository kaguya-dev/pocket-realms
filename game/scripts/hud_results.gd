class_name HudResults
extends ColorRect
## The end of a mission: the party on its stage (ResultsStage), and beside it the sheet with everything
## you bring home. Prizes first, then the goals: finished ones large, the others small and last.

const WIDE := 508.0            ## of the sheet
const SHORT := 640.0           ## screens lower than this get smaller prizes
const BIG := 3                 ## so many prizes are shown large
const SMALL_CELL := 58.0
const STAGE_FIRST := 2.1       ## seconds before the sheet comes in

var stage: ResultsStage
var _card := Note.panel(Vector2(22, 36))
var _col := LobbyKit.column(9)
var _gold := UiKit.sign_text("+0", 34, UiKit.GOLD)
var _tape := HudTape.new(136, 22)
var _badge := HudBadge.new(1, 50)
var _xp_note := UiKit.label("", UiKit.SMALL, UiKit.MUTED)
var _prizes: Array[Control] = []
var _scroll := ScrollContainer.new()
var _inside := LobbyKit.column(9)
var _show: Tween
var _first: Button
var _buttons_row: Control
var _photo_button: Button
var _vote: SkipVote = Net.world.mission.vote if Net.world else null
var _votes: Control            ## who wants to go on, and when that happens by itself
var _heads := Control.new()
var _when := UiKit.label("", UiKit.SMALL)
var _stay: Button
var _voted := false
var _popup: LobbyPopup
var _frame := Control.new()
var _victory := true
var _short := false
var _came := 0.0               ## how far the sheet has slid in
var _photo: PhotoMode

func _init(victory: bool, the_stage: ResultsStage) -> void:
	_victory = victory
	stage = the_stage
	color = Color(UiKit.INK, 0.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = LobbyKit.theme()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	Handheld.keep_safe(_frame)
	_card.get_theme_stylebox("panel").content_margin_bottom = 18
	_card.visible = false
	_frame.add_child(_card)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_col)

func _ready() -> void:
	Profile.run.seen = true
	_short = get_viewport_rect().size.y < SHORT
	stage.open(_victory, Net.world.mission.state if Net.world else {})
	get_tree().root.disable_3d = true      # the arena is out of sight; nobody needs to draw it
	resized.connect(_fit)
	_run()

func _exit_tree() -> void: get_tree().root.disable_3d = false

## The curtain, the toys and their titles; then the sheet, a piece per frame so nothing stutters.
func _run() -> void:
	var tree := get_tree()
	for part: Callable in [_add_title, _add_score, _add_scroll, _add_news, _add_prizes, _add_notes, _add_goals, _add_buttons]:
		await tree.process_frame
		if not is_inside_tree():
			return
		part.call()
	_show = create_tween()
	_show.tween_interval(ResultsStage.OPENS + 0.3)
	for plate in stage.make_plates():
		_show.tween_callback(func():
			plate.visible = true
			UiKit.pop_in(plate))
		_show.tween_interval(0.16)
	_show.tween_interval(STAGE_FIRST - ResultsStage.OPENS)
	_show.tween_callback(_come_in)
	_show.tween_interval(0.55)
	_play()

func _come_in() -> void:
	_card.visible = true
	Sound.music("results")      # the jingle of the end pushes it down until it is over
	_fit()
	stage.free = _free()
	var tw := create_tween()
	if Telemetry.alpha and Telemetry.is_on():
		var questions := TelemetryQuestions.new()
		questions.home = func(): return _first
		_frame.add_child(questions)
	tw.tween_method(_slide, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _slide(part: float) -> void:
	_came = part
	_place()

func _free() -> float: return clampf(1.0 - (_wide() + 26.0) / maxf(size.x, 1.0), 0.3, 1.0)

func _wide() -> float: return minf(WIDE + (40.0 if _short else 0.0), _frame.size.x * 0.48)

## At the right edge, as tall as it needs to be.
func _place() -> void:
	var high := minf(_card.get_combined_minimum_size().y, _frame.size.y - 40.0)
	_card.size = Vector2(_wide(), high)
	_card.position = Vector2(_frame.size.x - (_wide() + 14.0) * _came, maxf((_frame.size.y - high) / 2.0 + 12.0, 34.0))

## Everything that is not a button may scroll, but only once it really doesn't fit any more.
func _fit() -> void:
	if not _card.visible:
		return
	_card.custom_minimum_size.x = _wide()
	var need := _inside.get_combined_minimum_size().y + 2.0
	var rest := _card.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = minf(need, maxf(_frame.size.y - 52.0 - rest, 110.0))
	stage.free = _free()
	_place()

# --- The sheet ---------------------------------------------------------------------------------

func _centred(words: String, size_px: int, tint := UiKit.INK) -> Label:
	var l := LobbyKit.wrapped(UiKit.label(words, size_px, tint))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

## The world and how hard it was.
func _where() -> String:
	var bots := Bots.ids().size()
	return "%s · %s" % [tr(GameData.world(Net.mission.world).name), tr(GameData.DIFFICULTIES[int(Net.mission.difficulty)])] \
		+ ("" if bots == 0 else " · " + (tr("With %d bot") if bots == 1 else tr("With %d bots")) % bots)

func _comfort() -> String:
	if int(Net.mission.difficulty) == 0:      # there is nothing easier
		return "It happens to every toy. New gear and perks will help next time!"
	return "It happens to every toy. Try again, or pick an easier mission!"

## The ribbon hangs over the top edge of the note.
func _add_title() -> void:
	var ribbon := HudArt.panel(HudPlate.Kind.RIBBON, UiKit.CORAL if _victory else HudArt.PLUM, Vector2(30, 6))
	ribbon.add_child(UiKit.sign_text("Mission complete!" if _victory else "The toys wound down", 30, Color("ffe08a") if _victory else Color("d9c8f0")))
	var holder := Node2D.new()      # a container would push it into the column
	holder.add_child(ribbon)
	_card.add_child(holder)
	var place := func(): holder.position = Vector2(_card.size.x / 2.0 - ribbon.size.x / 2.0, -32)
	_card.resized.connect(place)
	ribbon.resized.connect(place)
	_col.add_child(LobbyKit.as_is(_centred(_where(), UiKit.SMALL, UiKit.MUTED)))
	if not _victory:
		_col.add_child(_centred(_comfort(), UiKit.SMALL if _short else UiKit.BODY))
		if Profile.run.has("hardcore"):
			_col.add_child(_centred("Hardcore: the double XP is only for a win.", UiKit.SMALL, UiKit.MUTED))

func _add_score() -> void:
	var row := LobbyKit.row(6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(IconView.new("gold", "", 40))
	row.add_child(_steady(_gold, "+%d" % Profile.run.gold, 34))
	if Profile.run.gems > 0:
		row.add_child(IconView.new("gem", "", 36))
		row.add_child(UiKit.sign_text("+%d" % Profile.run.gems, 32, Color("8ff0ff")))
	if Profile.run.springs > 0:
		row.add_child(IconView.new("spring", "", 40))
		row.add_child(UiKit.sign_text("+%d" % Profile.run.springs, 32, Color("ffcf8a")))
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_badge)
	var col := LobbyKit.column(1)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_xp_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # beside gems there is no room for one long line
	_xp_note.custom_minimum_size.x = 136.0
	_xp_note.add_theme_constant_override("line_spacing", -3)
	col.add_child(_xp_note)
	col.add_child(_tape)
	row.add_child(col)
	_col.add_child(row)
	_set_xp(0.0)

## Room for the final number from the start, so nothing jumps while it counts.
static func _steady(label: Label, last: String, size_px: int) -> Label:
	label.custom_minimum_size.x = UiKit.title_font().get_string_size(last, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + 12.0
	return label

func _add_scroll() -> void:
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_style_bar(_scroll.get_v_scroll_bar())
	_inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LobbyKit.grow(_inside)
	_scroll.add_child(_inside)
	_col.add_child(_scroll)
	_inside.minimum_size_changed.connect(_fit)

## New globes and feats: rare, so they come before anything else.
func _add_news() -> void:
	if _victory and Profile.run.has("hardcore"):
		_inside.add_child(HudMedals.hardcore(Profile.run.hardcore, Profile.run.get("skull", "")))
	for id in Profile.run.opened:
		_inside.add_child(HudMedals._opened(id))
	for feat in Profile.run.feats:
		_inside.add_child(HudMedals._feat(feat[0], feat[1]))
	if not Profile.paths_waiting().is_empty():
		_inside.add_child(HudMedals.path_waits())

func _sold(item: Dictionary) -> bool: return Profile.run.sold.any(func(s): return s.uid == item.uid)

## Things stronger than what you wear come first, then the rarest. The best few are large.
func _add_prizes() -> void:
	var order: Array = []
	for item in Profile.run.items:
		if not _sold(item):
			order.append([item, Profile.better(item)])
	order.sort_custom(func(a, b): return a[0].rarity > b[0].rarity if a[1] == b[1] else a[1])
	var large := LobbyKit.row(6)
	large.alignment = BoxContainer.ALIGNMENT_CENTER
	var small := HFlowContainer.new()
	small.alignment = FlowContainer.ALIGNMENT_CENTER
	for gap in ["h_separation", "v_separation"]:
		small.add_theme_constant_override(gap, 5)
	for i in order.size():
		var item: Dictionary = order[i][0]
		var icon := IconView.new("item", item.id, 66 if i < BIG and not _short else 46, item.rarity)
		var grade := GameData.rarity(item.rarity)
		if i < BIG:
			_prizes.append(_large_prize(icon, GameData.items()[item.id].name, grade.name, Color(grade.color), order[i][1]))
			large.add_child(_prizes[-1])
		else:
			_prizes.append(_small_prize(icon, GameData.items()[item.id].name, "", Color(grade.color), order[i][1]))
			small.add_child(_prizes[-1])
	for id in Profile.run.consumables:
		_prizes.append(_small_prize(IconView.new("consumable", id, 46), GameData.consumables()[id].name, "x%d" % Profile.run.consumables[id], UiKit.SAND))
		small.add_child(_prizes[-1])
	if order.is_empty():
		_inside.add_child(_centred("No items this time. Chests and big enemies carry the best ones.", UiKit.SMALL, UiKit.MUTED))
	for box: Container in [large, small]:
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if box.get_child_count():
			_inside.add_child(box)
		else:
			box.free()

## An icon that is only drawn when its turn comes; the place is kept.
func _icon_spot(icon: IconView, stronger: bool) -> Control:
	var spot := Control.new()
	spot.custom_minimum_size = icon.custom_minimum_size
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size = icon.custom_minimum_size
	icon.visible = false
	spot.add_child(icon)
	if stronger:
		var up := Up.new()
		icon.add_child(up)
		up.position = Vector2(-10, 0)
	return spot

func _large_prize(icon: IconView, words: String, grade: String, tint: Color, stronger: bool) -> Control:
	var wide := (_wide() - 74.0) / BIG
	var cell: BoxContainer = LobbyKit.row(6) if _short else LobbyKit.column(2)
	cell.custom_minimum_size.x = wide
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.set_meta("icon", icon)
	cell.add_child(_icon_spot(icon, stronger))
	var col := LobbyKit.column(1)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	LobbyKit.grow(col)
	cell.add_child(col)
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if _short else Control.SIZE_SHRINK_CENTER
	var look := UiKit.block(tint, 8, 0, 3)
	look.set_border_width_all(2)
	look.content_margin_left = 8
	look.content_margin_right = 8
	pill.add_theme_stylebox_override("panel", look)
	pill.add_child(UiKit.label(grade, 13 if _short else UiKit.SMALL))
	col.add_child(pill)
	var called := LobbyKit.wrapped(UiKit.label(words, 13 if _short else UiKit.SMALL))
	called.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _short else HORIZONTAL_ALIGNMENT_CENTER
	called.add_theme_constant_override("line_spacing", -3)
	called.max_lines_visible = 2
	col.add_child(called)
	LobbyKit.ignore_mouse(cell)
	return cell

## Only the picture on its colour. The name comes with the pointer; the bag has it, too.
func _small_prize(icon: IconView, words: String, count: String, tint: Color, stronger := false) -> Control:
	var cell := PanelContainer.new()
	cell.custom_minimum_size = Vector2(SMALL_CELL, SMALL_CELL)
	var look := UiKit.block(tint.lerp(UiKit.CREAM, 0.45), 10, 2, 3)
	look.set_border_width_all(2)
	cell.add_theme_stylebox_override("panel", look)
	cell.set_meta("icon", icon)
	cell.add_child(_icon_spot(icon, stronger))
	if count:
		var many := UiKit.sign_text(count, 17, UiKit.CREAM)
		many.size_flags_horizontal = Control.SIZE_SHRINK_END
		many.size_flags_vertical = Control.SIZE_SHRINK_END
		cell.add_child(many)
	LobbyKit.ignore_mouse(cell)
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	cell.tooltip_text = words
	return cell

## What the green arrow means, and what became of things that didn't fit in the bag.
func _add_notes() -> void:
	if Profile.run.items.any(func(item): return not _sold(item) and Profile.better(item)):
		var line := LobbyKit.row(8)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(LobbyKit.centered(Up.new()))
		line.add_child(UiKit.label("Stronger than what you wear", UiKit.SMALL, LobbyKit.GOOD))
		_inside.add_child(line)
	var sold: Array = Profile.run.sold
	if sold:
		var gold := 0
		for item in sold:
			gold += Stats.sell_value(item)
		var words := LobbyKit.t("Your bag was full, so %d things were sold for %d gold.") % [sold.size(), gold]
		if sold.size() == 1:
			words = LobbyKit.t("Your bag was full, so your %s was sold for %d gold.") % [LobbyKit.t(GameData.items()[sold[0].id].name), gold]
		_inside.add_child(LobbyKit.as_is(_centred(words, UiKit.SMALL)))

## What was reached is worth reading; the rest is only a reminder.
func _add_goals() -> void:
	var rule := Modifiers.info(Modifiers.current())
	var goals: Array = Net.world.mission.state.get("goals", []) if Net.world else []
	if goals.is_empty() and rule.is_empty():
		return
	var col := LobbyKit.column(3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if rule:
		var line := LobbyKit.row(8)
		line.add_child(LobbyKit.centered(RulePopup.Token.new(Modifiers.current(), 28)))
		line.add_child(LobbyKit.title(rule.name, 18))
		LobbyKit.ignore_mouse(line)
		col.add_child(line)
	for goal in goals.filter(func(g): return g.done):
		var row := HudGoals.goal_row(goal, 17 if _short else 19, _wide() - 130.0)
		row.get_child(1).modulate.a = 1.0
		col.add_child(row)
	for goal in goals.filter(func(g): return not g.done):
		var row := HudGoals.goal_row(goal, UiKit.SMALL, _wide() - 130.0)
		row.modulate.a = 0.62
		col.add_child(row)
	_inside.add_child(LobbyKit.centered(col))

func _style_bar(bar: ScrollBar) -> void:
	var rail := UiKit.block(UiKit.SAND, 6, 5, 2)
	rail.set_border_width_all(2)
	bar.add_theme_stylebox_override("scroll", rail)
	for part in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var bead := UiKit.block(UiKit.CORAL, 6, 5, 3)
		bead.set_border_width_all(2)
		bar.add_theme_stylebox_override(part, bead)

## Going on is at the bottom right. Friends vote on it, see SkipVote; who leaves the party does so alone.
func _add_buttons() -> void:
	_add_votes()
	var row := LobbyKit.row(12)
	_buttons_row = row
	_photo_button = LobbyKit.sign_button("camera", UiKit.SAND, 56.0, "Take a photo")
	_photo_button.pressed.connect(_take_photo)
	if not Net.is_host():
		var leave := LobbyKit.sign_button("door", UiKit.CORAL, 56.0, "Leave party")
		leave.pressed.connect(_ask_leave)
		row.add_child(leave)
	row.add_child(_photo_button)
	_first = LobbyKit.go_button("Back to the lobby", 24)
	LobbyKit.as_is_button(_first)
	_first.pressed.connect(func():
		NextMission.wish = {}
		if _vote: _vote.press())
	row.add_child(LobbyKit.grow(_first))
	var next := NextMission.offer(_victory)
	if next:
		var on := LobbyKit.button(next.text, UiKit.GOLD, 24)
		on.pressed.connect(func():
			NextMission.wish = {} if NextMission.wish else next
			LobbyKit.recolor(on, UiKit.TEAL if NextMission.wish else UiKit.GOLD)
			if _vote and _vote.is_mine() == NextMission.wish.is_empty(): _vote.press())
		row.add_child(LobbyKit.grow(on))
	_col.add_child(row)
	if _vote:
		_vote.changed.connect(_show_votes)
	_show_votes()

## Who wants to go on, above the buttons. It takes no room before somebody does.
func _add_votes() -> void:
	_votes = LobbyKit.row(10)
	_votes.alignment = BoxContainer.ALIGNMENT_CENTER
	_votes.visible = false
	_heads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heads.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_heads.draw.connect(func():
		if _vote:
			SkipVoteSign.heads(_heads, _vote.voters(), _vote.now.of, Vector2(0, _heads.size.y / 2.0)))
	_when.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	LobbyKit.wrapped(_when)
	LobbyKit.grow(_when)
	_when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stay = LobbyKit.button("Stay a bit", UiKit.SAND, 18)
	_stay.pressed.connect(func(): _vote.keep())
	for part: Control in [_when, _heads, _stay]:
		_votes.add_child(part)
	_col.add_child(_votes)

func _show_votes() -> void:
	var shared := _vote != null and _vote.is_shared()
	var many: int = _vote.voters().size() if shared else 0
	_first.text = tr("Back to the lobby") if not shared else tr("Back to the lobby %d/%d") % [many, _vote.now.of]
	var mine := shared and _vote.is_mine()
	if mine != _voted:
		_voted = mine
		LobbyKit.recolor(_first, UiKit.GOLD if mine else UiKit.TEAL)
	var had: bool = _stay.has_focus()
	_stay.visible = shared and _vote.may_keep()
	if had and not _stay.visible:
		_first.grab_focus()
	if shared:
		_heads.custom_minimum_size = Vector2(SkipVoteSign._heads_wide(_vote.now.of), 40)
		_heads.queue_redraw()
	if _votes.visible != (many > 0):
		_votes.visible = many > 0
		_fit.call_deferred()

func _process(_delta: float) -> void:
	if _votes and _votes.visible:
		var left := _vote.left()
		_when.text = tr("Everybody goes back in %d") % ceili(left) if left >= 0.0 else tr("Ready to go back:")

func _ask_leave() -> void:
	_popup = HudPause.ask_leave()
	_popup.open(self, _frame)

func _take_photo() -> void:
	_photo = PhotoMode.on_stage(stage)
	_frame.visible = false
	stage.show_plates(false)
	_photo.closed.connect(func():
		_frame.visible = true
		stage.show_plates(true)
		_photo = null
		_photo_button.grab_focus(InputMode.is_touch()))
	add_child(_photo)

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(_popup) and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_popup.close()

# --- Showing it ----------------------------------------------------------------------------------

## Counts the gold, fills the tape, then pops in the prizes.
func _play() -> void:
	var run := Profile.run
	for prize in _prizes:
		prize.modulate.a = 0.0
	_show.tween_method(func(v: float): _gold.text = "+%d" % roundi(v), 0.0, float(run.gold), 0.7 if run.gold > 0 else 0.01)
	_show.tween_method(_set_xp, 0.0, 1.0, 0.8)
	for prize: Control in _prizes:
		_show.tween_callback(_reveal.bind(prize))
		_show.tween_interval(0.2 if _prizes.find(prize) < BIG else 0.09)
	_show.tween_callback(_settle)

func _reveal(prize: Control) -> void:
	var icon := _show_prize(prize)
	HudArt.bounce(prize, 0.4)
	if _prizes.find(prize) < BIG:      # the small ones only make a ripple of pictures, not of noise
		Sound.play("item_rare" if icon.rarity >= 2 else "item")

func _show_prize(prize: Control) -> IconView:
	prize.modulate.a = 1.0
	var icon: IconView = prize.get_meta("icon")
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
		for plate: Control in stage.plates():
			plate.visible = true
			plate.scale = Vector2.ONE
		if not _card.visible:
			_come_in()
		_gold.text = "+%d" % Profile.run.gold
		_set_xp(1.0)
		var rest := create_tween()      # two a frame, so skipping doesn't stutter
		for i in _prizes.size():
			_prizes[i].scale = Vector2.ONE
			rest.tween_callback(_show_prize.bind(_prizes[i]))
			if i % 2:
				rest.tween_interval(0.01)
		_settle()

## The button waits a moment before keys can press it, because people are still hammering dodge and
## attack when a mission ends.
func _settle() -> void:
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(func():
		if _photo == null and not is_instance_valid(_popup):
			_first.grab_focus())

## Any button hurries it along, unless it was aimed at something on the note.
func _input(event: InputEvent) -> void:
	if _show and _show.is_running() and event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		if event is InputEventMouseButton and _card.visible and _buttons_row.get_global_rect().has_point(event.position):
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
