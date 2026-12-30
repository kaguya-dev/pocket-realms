class_name LobbyTotals
extends Control
## What a build adds up to: your toy in the middle with its gear around it, damage and gadgets on the
## left, defence on the right. The toy is the real one on its stand, seen between the two boards.

const ATTACK := ["power", "phys", "magic", "crit", "haste", "range"]
const DEFENCE := ["lifesteal", "healing", "speed", "dodge", "luck"]
const GADGETS := ["focus", "cooldown", "ult", "gold_find"]
const TINTS := {"attack": Color("ff8a5c"), "defence": Color("5fb7f0"), "gadgets": Color("ffc53d")}

var numbers := {}             ## stat, or "hit" -> Number
var gear := {}                ## worn on the left, used on the right: slot, "ability_0", "ability_1" or "ult" -> Button
var _page: LobbyBuild
var _boards := {}             # "left" | "right" -> board
var _groups := {}             # group -> {box, stats}
var _wrong: Label
var _note: Note
var _threads := Control.new()
var _low := 0.0               # where the tray with the tabs ends

func setup(page: LobbyBuild, short: bool) -> void:
	_page = page
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_threads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_threads.draw.connect(_draw_threads)
	add_child(_threads)
	for side in ["left", "right"]:
		var board := LobbyKit.board(LobbyKit.OAK, 4, 20)
		add_child(board)
		var window := ScrollContainer.new()      # moves only on a short screen
		window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		window.follow_focus = true
		board.add_child(window)
		var stack := LobbyKit.column(4)
		LobbyKit.grow(stack)
		stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
		window.add_child(LobbyKit.inset(stack, 6, 5))
		_boards[side] = {"board": board, "stack": stack, "window": window}
	var left: Control = _boards.left.stack
	var right: Control = _boards.right.stack
	left.add_child(_big("hit", "Damage per hit", short))
	_wrong = LobbyKit.wrapped(UiKit.sign_text("", UiKit.SMALL, UiKit.GOLD))
	left.add_child(_wrong)
	left.add_child(_group("attack", "", ATTACK))
	left.add_child(_group("gadgets", "Gadgets", GADGETS))
	right.add_child(_big("max_hp", "Health", short))
	var pair := LobbyKit.row(6)
	right.add_child(pair)
	for stat in LobbySums.PROTECTION:
		pair.add_child(_big(stat, {"armor": "Physical", "ward": "Magic"}[stat], short, true))
	right.add_child(_group("defence", "Defence and luck", DEFENCE))
	for slot in Profile.SLOTS + ["ability_0", "ability_1", "ult"]:
		gear[slot] = _gear_button(slot)
		add_child(gear[slot])
	_note = Note.new()
	add_child(_note)

func _big(stat: String, words: String, short: bool, half := false) -> Control:
	var n := Number.new(stat, words, 1 if half else 2, short)
	n.pressed.connect(_tell.bind(stat))
	numbers[stat] = n
	return n

func _group(id: String, words: String, stats: Array) -> Control:
	var box := LobbyKit.column(3)
	if words != "":            # under the big damage number a title says nothing new
		box.add_child(UiKit.sign_text(words, 19))
	for stat in stats:
		var n := Number.new(stat, GameData.item_rules().stats[stat].name, 0, false, TINTS[id])
		n.pressed.connect(_tell.bind(stat))
		numbers[stat] = n
		box.add_child(n)
	_groups[id] = {"box": box, "stats": stats}
	return box

func _gear_button(slot: String) -> Button:
	var b := LobbyKit.button("", UiKit.SAND)
	b.custom_minimum_size = Vector2.ONE * LobbyKit.tap(72 if LobbyKit.tap() < 50.0 else 44)
	b.pressed.connect(func(): _open(slot))
	return b

func _open(slot: String) -> void:
	if slot == "ult":
		_page.pick_ultimate()
	elif slot.begins_with("ability"):
		_page.show_tab("gadgets")
	else:
		var uid: String = Profile.build().equip[slot]
		_page.lobby.open_page("gear")
		if uid != "":
			_page.lobby._pages.gear.pick(uid)

func first_focus() -> Control: return numbers.hit

## Puts the boards beside the toy. `low` is where the tray with the tabs ends, in this control's space.
func place(low: float) -> void:
	_low = low
	var screen: float = _page.get_parent().size.x
	var tray_left := screen - _page.width - 16.0
	var wide := clampf((screen - 32.0) * 0.31, 312.0, 390.0)
	var x := 16.0 - tray_left                    # the left edge of the screen, seen from the page
	var full := tray_left > wide + 24.0          # beside the tray there is room up to the beam
	_board(_boards.left, Vector2(x, 0.0 if full else low + 8.0), wide)
	_board(_boards.right, Vector2(_page.width - wide, low + 8.0), wide)
	var from := x + wide
	var to := _page.width - wide
	var side: float = gear.weapon.custom_minimum_size.x
	var worn := Profile.SLOTS.size()
	for i in gear.size():
		var here := i < worn
		var many := worn if here else gear.size() - worn
		var step := minf((size.y - low - 4.0) / many, side + 26.0)
		var top := low + 3.0 + (size.y - low - 4.0 - step * many + step - side) / 2.0
		_put(gear.values()[i], Rect2(from + 14.0 if here else to - side - 14.0, top + (i if here else i - worn) * step, side, side))
	_put(_threads, Rect2(from, low, to - from, size.y - low))
	_note.place(Rect2(from + side + 20.0, low, maxf(to - from - 2.0 * side - 40.0, 0.0), maxf(size.y - low - 6.0, 0.0)))

## A board is as tall as what is on it. With room to spare its lines get a bit taller first.
func _board(side: Dictionary, at: Vector2, wide: float) -> void:
	var lines: Array = numbers.values().filter(func(n): return n.small and n.visible and side.stack.is_ancestor_of(n))
	for n in lines:
		n.custom_minimum_size.y = n.least
	var room := size.y - at.y
	var need: float = side.stack.get_parent().get_combined_minimum_size().y + side.board.get_theme_stylebox("panel").get_minimum_size().y
	if lines:      # a little too much on it is squeezed, more than that scrolls
		var more := clampf((room - need) / lines.size(), 0.0 if LobbyKit.large() or room - need < -8.0 * lines.size() else -8.0, 14.0)
		for n in lines:
			n.custom_minimum_size.y = n.least + floorf(more)
		need += floorf(more) * lines.size()
	_put(side.board, Rect2(at, Vector2(wide, minf(need, room))))

func _put(node: Control, box: Rect2) -> void:
	node.position = box.position
	node.size = box.size.max(Vector2.ZERO)

## Which part of the screen's height the toy has for itself.
func toy_room() -> Vector2:
	var tall: float = _page.lobby._root.size.y
	return Vector2(LobbyPage.TOP + _low, LobbyPage.TOP + size.y) / tall

func _draw_threads() -> void:
	var middle := Vector2(_threads.size.x / 2.0, _threads.size.y * 0.55)
	for slot in gear:
		var b: Button = gear[slot]
		var at := b.position - _threads.position + b.size / 2.0
		var end := at.lerp(middle, 0.52)
		LobbySketch.thread(_threads, [at + Vector2(0, 2), end + Vector2(0, 2)], Color(UiKit.INK, 0.6), 5.0)
		LobbySketch.thread(_threads, [at, end], UiKit.CREAM, 3.5)
		_threads.draw_circle(end, 6.5, UiKit.INK, true, -1, true)
		_threads.draw_circle(end, 4.0, UiKit.GOLD, true, -1, true)

func refresh() -> void:
	var loadout := Profile.loadout()
	var stats := Stats.compute(loadout)
	var big := LobbySums.big(loadout)
	numbers.hit.words.text = "Magic damage per hit" if stats.type == "magic" else "Physical damage per hit"
	numbers.hit.picture("stat", stats.type)
	numbers.hit.show_value(str(roundi(big.hit)))
	numbers.max_hp.show_value(str(roundi(big.max_hp)))
	for stat in LobbySums.PROTECTION:
		numbers[stat].show_value("%d%%" % roundi(big[stat] * 100.0))
	_wrong.text = "" if stats.type in stats.own else LobbyKit.t("Your class is better with the other type, so it hits 15% softer.")
	_wrong.visible = _wrong.text != ""
	for id in _groups:
		var some := false
		for stat in _groups[id].stats:
			var here := absf(stats[stat]) > 0.004
			numbers[stat].visible = here
			some = some or here
			numbers[stat].show_value(LobbyItems.amount(stat, stats[stat]), stats[stat] / Stats.CAPS.get(stat, 1.0))
		_groups[id].box.visible = some
	for slot in gear:
		_fill_gear(slot)
	_note.visible = false
	if _low > 0.0:
		place(_low)
	_threads.queue_redraw()

func _fill_gear(slot: String) -> void:
	var b: Button = gear[slot]
	for child in b.get_children():
		b.remove_child(child)
		child.queue_free()
	var side := b.custom_minimum_size.x - 14.0
	var icon: Control
	if slot == "ult":
		icon = IconView.new("ultimate", Profile.build().ult, side)
		b.tooltip_text = GameData.ultimate(Profile.build().ult).name
	elif slot.begins_with("ability"):
		var id: String = Profile.build().abilities[int(slot.right(1))]
		icon = IconView.new("ability", id, side)
		b.tooltip_text = GameData.abilities()[id].name
	else:
		var item := Profile.equipped(slot)
		icon = LobbyItems.icon(item, side) if item else LobbyKit.centered(LobbyGlyph.new("plus", 28, UiKit.MUTED))
		b.tooltip_text = LobbyItems.full_name(item) if item else LobbyItems.SLOT_NAMES[slot]
	LobbyKit.fill(b, icon, Vector4(7, 4, 7, 10))

## Says where a number comes from, on a note at the toy's feet. Pressing it again puts the note away.
func _tell(stat: String) -> void:
	if _note.visible and _note.stat == stat:
		_note.visible = false
		return
	var loadout := Profile.loadout()
	var lines := LobbySums.hit_sources(loadout) if stat == "hit" else LobbySums.sources(loadout, stat).map(func(l): return [l[0], LobbyItems.amount(stat, l[1])])
	_note.tell(stat, numbers[stat].words.text if stat not in LobbySums.PROTECTION else GameData.item_rules().stats[stat].name, lines)

## A number you can press. Big ones (`large` 1 or 2) have a picture and large letters, small ones a bar.
class Number extends Button:
	var words: Label
	var small := false
	var least := 0.0              # how flat it may be
	var _value: Label
	var _bar: Control             # only small ones have it
	var _holder := CenterContainer.new()
	var _part := 0.0
	var _tint: Color
	var _icon_size := 30.0

	func _init(stat: String, name: String, large: int, short: bool, tint := Color.WHITE) -> void:
		_tint = tint
		LobbyKit.recolor(self, LobbyKit.PAPER)
		material = LobbyKit.surface("paper")
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(18))
		LobbyKit.grow(self)
		words = LobbyKit.trimmed(UiKit.label(name, UiKit.SMALL))
		if large > 0:
			custom_minimum_size.y = LobbyKit.tap((74.0 if short else 92.0) if large == 2 else 74.0)
			_icon_size = (50.0 if short else 62.0) if large == 2 else 40.0
			_value = LobbyKit.title("", (34 if short else 46) if large == 2 else 30)
			_value.add_theme_constant_override("line_spacing", 0)
			var line := LobbyKit.row(12 if large == 2 else 6)
			line.add_child(_holder)
			var stack := LobbyKit.column(-8 if large == 2 else -4)
			stack.alignment = BoxContainer.ALIGNMENT_CENTER
			LobbyKit.grow(stack)
			line.add_child(stack)
			stack.add_child(_value)
			stack.add_child(words)
			LobbyKit.fill(self, line, Vector4(14 if large == 2 else 9, 3, 6, 9))
		else:
			small = true
			least = LobbyKit.tap(46)
			custom_minimum_size.y = least
			_value = LobbyKit.title("", 20)
			var line := LobbyKit.row(8)
			line.add_child(_holder)
			var stack := LobbyKit.column(2)
			stack.alignment = BoxContainer.ALIGNMENT_CENTER
			LobbyKit.grow(stack)
			line.add_child(stack)
			if LobbyKit.tap() > 44.0:      # tall enough for a second line
				words.clip_text = false
				words.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING      # or it says it needs no height at all
				LobbyKit.wrapped(words).add_theme_constant_override("line_spacing", -6)
			stack.add_child(words)
			_bar = Control.new()
			_bar.custom_minimum_size.y = 9
			_bar.draw.connect(_draw_bar)
			stack.add_child(_bar)
			_value.custom_minimum_size.x = 58
			_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			line.add_child(LobbyKit.centered(_value))
			LobbyKit.fill(self, line, Vector4(9, 2, 10, 8))
		picture("stat", stat)
		UiKit.juice(self)

	func picture(kind: String, id: String) -> void:
		LobbyKit.clear(_holder)
		_holder.add_child(IconView.new(kind, id, _icon_size))

	func show_value(text: String, part := 0.0) -> void:
		_value.text = text
		_value.add_theme_color_override("font_color", LobbyKit.BAD if part < 0.0 else UiKit.INK)
		_part = part
		if small:
			_bar.queue_redraw()

	func _draw_bar() -> void:
		var r := Rect2(Vector2.ZERO, _bar.size)
		_bar.draw_style_box(_pill(UiKit.INK), r)
		var inner := r.grow(-2.0)
		_bar.draw_style_box(_pill(Color("d9c9b0")), inner)
		if absf(_part) > 0.0:
			inner.size.x = maxf(inner.size.y, inner.size.x * clampf(absf(_part), 0.0, 1.0))
			_bar.draw_style_box(_pill(LobbyKit.BAD if _part < 0.0 else _tint), inner)

	func _pill(color: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = color
		s.set_corner_radius_all(5)
		return s

## Paper at the toy's feet with everything that gives one number.
class Note extends PanelContainer:
	var stat := ""
	var _room := Rect2()
	var _lines := LobbyKit.column(-1)

	func _init() -> void:
		add_theme_stylebox_override("panel", UiKit.block(LobbyKit.PAPER, 12, 12, 7))
		material = LobbyKit.surface("paper")
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		add_child(_lines)
		minimum_size_changed.connect(_fit)

	func place(room: Rect2) -> void:
		_room = room
		_fit()

	func _fit() -> void:
		size = Vector2(minf(_room.size.x, 330.0), 0)
		position = Vector2(_room.get_center().x - size.x / 2.0, _room.end.y - size.y)

	func tell(the_stat: String, heading: String, lines: Array) -> void:
		stat = the_stat
		LobbyKit.clear(_lines)
		_lines.add_child(LobbyKit.title(heading, 20))
		if lines.is_empty():
			_lines.add_child(UiKit.label("Nothing gives you this yet.", UiKit.SMALL))
		var most := maxi(3, int((_room.size.y - 60.0) / 23.0))
		for line in lines.slice(0, most if lines.size() <= most else most - 1):
			var row := LobbyItems.stat_line(line[0], UiKit.SMALL)
			row.add_child(LobbyKit.title(line[1], 17, LobbyKit.BAD if line[1].begins_with("-") else UiKit.INK))
			_lines.add_child(row)
		if lines.size() > most:
			_lines.add_child(UiKit.label(LobbyKit.t("and %d more") % (lines.size() - most + 1), UiKit.SMALL, UiKit.MUTED))
		LobbyKit.ignore_mouse(self)
		visible = true
		_fit.call_deferred()
		UiKit.pop_in(self)
