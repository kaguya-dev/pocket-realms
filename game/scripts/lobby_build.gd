class_name LobbyBuild
extends LobbyPage
## Three saved builds: two gadgets, the ultimate, perks, and what it all adds up to.

const KEYS := ["Q", "E"]

var _builds: Array = []       # {button, name, box, icons}
var _sockets: Array = []      # {button, icon, name}
var _gadgets := {}            # id -> {button, lock}
var _perks := {}              # id -> {pips, minus, plus}
var _perks_of := ""           # the class the rows were made for
var _own_list := LobbyKit.column(6)
var _shared_list := LobbyKit.column(6)
var _sum_list := LobbyKit.column(0)
var _lists := {}              # tab -> list
var _tabs := {}               # tab -> Button
var _tab := "own"
var _scroll := ScrollContainer.new()
var _totals := {}             # stat -> Label
var _slot := 0                # gadget slot being filled
var _about: Label
var _points: Label
var _reset: Button
var _ult_name: Label
var _ult_text: Label

func build_page() -> void:
	var stack := LobbyKit.column(9)
	tray.add_child(stack)
	var top := LobbyKit.row(10)
	stack.add_child(top)
	for i in Profile.BUILDS:
		top.add_child(_build_card(i))
	var halves := LobbyKit.row(14)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(halves)
	var left := LobbyKit.column(7)
	left.custom_minimum_size.x = 344
	halves.add_child(left)
	_gadget_side(left)
	var right := LobbyKit.column(8)
	LobbyKit.grow(right)
	halves.add_child(right)
	_perk_side(right)

func _build_card(i: int) -> Control:
	var b := LobbyKit.button("", UiKit.SAND, 22, "ui_equip")
	b.custom_minimum_size.y = 92
	LobbyKit.grow(b)
	b.pressed.connect(func(): Profile.use_build(i))
	var inside := LobbyKit.column(4)
	LobbyKit.fill(b, inside, Vector4(12, 7, 12, 13))
	var label := LobbyKit.trimmed(LobbyKit.title("", 21))
	inside.add_child(label)
	var box := LineEdit.new()             # the chosen build's name can be typed over
	box.max_length = 14
	box.tooltip_text = "Click to rename"
	box.add_theme_font_override("font", UiKit.title_font())
	box.add_theme_font_size_override("font_size", 20)
	for state in ["normal", "focus"]:
		var style := UiKit.block(LobbyKit.PAPER if state == "normal" else Color.WHITE, 8, 2, 2)
		style.set_border_width_all(2)
		style.content_margin_left = 8
		box.add_theme_stylebox_override(state, style)
	box.text_submitted.connect(func(_t): box.release_focus())
	box.focus_exited.connect(_rename.bind(i, box))
	inside.add_child(box)
	var pencil := LobbyGlyph.new("pencil", 16, UiKit.MUTED)
	box.add_child(pencil)
	pencil.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 7)
	var icons := LobbyKit.row(5)
	inside.add_child(icons)
	_builds.append({"button": b, "name": label, "box": box, "icons": icons})
	return b

func _rename(i: int, box: LineEdit) -> void:
	var wanted := box.text.strip_edges()
	if wanted != "" and wanted != Profile.data.builds[i].name:
		Profile.data.builds[i].name = wanted
		Profile.save()
	else:
		box.text = Profile.data.builds[i].name

func _gadget_side(left: VBoxContainer) -> void:
	var sockets := LobbyKit.row(8)
	left.add_child(sockets)
	for i in 2:
		var b := LobbyKit.button("", UiKit.SAND)
		b.custom_minimum_size.y = 64
		LobbyKit.grow(b)
		b.pressed.connect(func(): _slot = i; refresh())
		var line := LobbyKit.row(8)
		var icon := CenterContainer.new()
		line.add_child(icon)
		var words := LobbyKit.column(-3)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		LobbyKit.grow(words)
		line.add_child(words)
		words.add_child(UiKit.label(LobbyKit.t("Gadget %d") % (i + 1) if InputMode.is_touch() else LobbyKit.t("Gadget on %s") % KEYS[i], 14, UiKit.INK.lightened(0.15)))
		var label := LobbyKit.trimmed(LobbyKit.title("", 17))
		words.add_child(label)
		LobbyKit.fill(b, line, Vector4(8, 3, 5, 8))
		sockets.add_child(b)
		_sockets.append({"button": b, "icon": icon, "name": label})
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	left.add_child(grid)
	for id in GameData.abilities():
		var kind: Dictionary = GameData.abilities()[id]
		var b := LobbyKit.button("", UiKit.SAND, 20, "ui_equip")
		b.custom_minimum_size.y = 84
		LobbyKit.grow(b)
		var inside := LobbyKit.column(-1)
		inside.alignment = BoxContainer.ALIGNMENT_CENTER
		inside.add_child(LobbyKit.centered(IconView.new("ability", id, 42)))
		var label := LobbyKit.trimmed(UiKit.label(kind.name, 14))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inside.add_child(label)
		LobbyKit.fill(b, inside, Vector4(4, 3, 4, 9))
		var lock := LobbyKit.row(4)
		lock.alignment = BoxContainer.ALIGNMENT_CENTER
		lock.add_child(LobbyGlyph.new("lock", 20, UiKit.CREAM))
		lock.add_child(LobbyKit.centered(UiKit.sign_text(LobbyKit.t("Level %d") % kind.level, 18)))
		LobbyKit.fill(b, lock, Vector4(3, 3, 3, 27))
		b.pressed.connect(_choose.bind(id))
		b.mouse_entered.connect(_tell.bind(id))
		b.focus_entered.connect(_tell.bind(id))
		grid.add_child(b)
		_gadgets[id] = {"button": b, "lock": lock, "inside": inside}
	var note := LobbyKit.paper(LobbyKit.PAPER, 6)
	left.add_child(note)
	_about = LobbyKit.wrapped(UiKit.label("", 15))
	_about.add_theme_constant_override("line_spacing", -2)
	_about.custom_minimum_size.y = 40
	_about.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_child(_about)

	var prize := LobbyKit.paper(Color("ffe39a"), 7)
	prize.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(prize)
	var line := LobbyKit.row(9)
	prize.add_child(line)
	line.add_child(LobbyKit.centered(LobbyClasses.keycap("R")))
	var words := LobbyKit.column(-2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	LobbyKit.grow(words)
	line.add_child(words)
	_ult_name = LobbyKit.title("", 18)
	_ult_text = LobbyKit.wrapped(UiKit.label("", 14))
	_ult_text.add_theme_constant_override("line_spacing", -3)
	words.add_child(_ult_name)
	words.add_child(_ult_text)

func _perk_side(right: VBoxContainer) -> void:
	var top := LobbyKit.row(6)
	right.add_child(top)
	for entry in [["own", "Class"], ["shared", "Shared"], ["sum", "Totals"]]:
		var b := LobbyKit.button(entry[1], UiKit.SAND, 17)
		b.pressed.connect(show_tab.bind(entry[0]))
		top.add_child(b)
		_tabs[entry[0]] = b
	_points = LobbyKit.trimmed(heading("", 18))
	_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_points.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_points)
	_reset = LobbyKit.button("Reset", UiKit.SAND, 17, "ui_back")
	_reset.tooltip_text = "Take every point back, for free"
	_reset.pressed.connect(Profile.reset_talents)
	top.add_child(_reset)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	right.add_child(_scroll)
	var inset := MarginContainer.new()      # room for buttons that swell
	inset.add_theme_constant_override("margin_right", 8)
	inset.add_theme_constant_override("margin_top", 2)
	LobbyKit.grow(inset)
	_scroll.add_child(inset)
	_lists = {"own": _own_list, "shared": _shared_list, "sum": _sum_list}
	for key in _lists:
		inset.add_child(_lists[key])
	for id in Stats.SHARED:
		_shared_list.add_child(_perk_row(id, Stats.SHARED[id]))
	_sum_list.add_child(_totals_tape())
	show_tab(_tab)

func show_tab(id: String) -> void:
	_tab = id
	_scroll.scroll_vertical = 0
	for key in _lists:
		_lists[key].visible = key == id
		LobbyKit.recolor(_tabs[key], UiKit.GOLD if key == id else UiKit.SAND)

func _perk_row(id: String, perk: Dictionary) -> Control:
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 5)
	var row := LobbyKit.row(8)
	sheet.add_child(row)
	var minus := LobbyKit.sign_button("minus", UiKit.SAND, 40, "One point less", "ui_back")
	var plus := LobbyKit.sign_button("plus", UiKit.TEAL, 40, "One point more", "perk")
	minus.pressed.connect(func(): Profile.change_talent(id, -1))
	plus.pressed.connect(func(): Profile.change_talent(id, 1))
	var words := LobbyKit.column(-1)
	LobbyKit.grow(words)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var first := LobbyKit.row(8)
	first.add_child(LobbyKit.title(perk.name, 18))
	first.add_child(LobbyKit.space())
	var pips := Pips.new(int(perk.max))
	first.add_child(pips)
	words.add_child(first)
	var text := LobbyKit.wrapped(UiKit.label(perk.text, 15))
	text.add_theme_constant_override("line_spacing", -3)
	words.add_child(text)
	for part in [minus, words, plus]:
		if part is Button:
			part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(part)
	_perks[id] = {"pips": pips, "minus": minus, "plus": plus, "max": int(perk.max)}
	return sheet

func _totals_tape() -> Control:
	var tape := LobbyKit.paper(Color("ffe39a"), 12)
	var sums := LobbyKit.column(1)
	tape.add_child(sums)
	sums.add_child(LobbyKit.title("Everything together", 20))
	for stat in Stats.NAMES:
		var entry := LobbyItems.stat_line(GameData.item_rules().stats[stat].name, 17)
		var value := LobbyKit.title("", 18)
		entry.add_child(value)
		sums.add_child(entry)
		_totals[stat] = value
	return tape

## The class can change while the lobby is open, when you switch toys.
func _fit_class() -> void:
	var cls: String = Profile.data["class"]
	if cls == _perks_of:
		return
	_perks_of = cls
	LobbyKit.clear(_own_list)
	for id in _perks.keys():
		if not Stats.SHARED.has(id):
			_perks.erase(id)
	var kind: Dictionary = GameData.classes().get(cls, {})
	for id in kind.get("perks", {}):
		_own_list.add_child(_perk_row(id, kind.perks[id]))
	_ult_name.text = kind.ultimate.name if kind else ""
	_ult_text.text = kind.ultimate.text if kind else ""

func first_focus() -> Control: return _builds[Profile.data.build].button

func opened() -> void: _tell(Profile.build().abilities[_slot])

func _tell(id: String) -> void:
	var kind: Dictionary = GameData.abilities()[id]
	_about.text = LobbyKit.t("%s: %s Ready again after %d seconds.") % [LobbyKit.t(kind.name), LobbyKit.t(kind.text), kind.cooldown]
	if kind.level > Profile.data.level:
		_about.text += " " + LobbyKit.t("Unlocks at level %d.") % kind.level

func _choose(id: String) -> void:
	_tell(id)
	if GameData.abilities()[id].level > Profile.data.level:
		LobbyKit.wiggle(_gadgets[id].button)
	else:
		Profile.set_ability(_slot, id)

func refresh() -> void:
	_fit_class()
	for i in _builds.size():
		_refresh_card(i)
	var chosen: Array = Profile.build().abilities
	for i in 2:
		var kind: Dictionary = GameData.abilities()[chosen[i]]
		LobbyKit.clear(_sockets[i].icon)
		_sockets[i].icon.add_child(IconView.new("ability", chosen[i], 44))
		_sockets[i].name.text = kind.name
		LobbyKit.recolor(_sockets[i].button, UiKit.GOLD if i == _slot else UiKit.SAND)
	for id in _gadgets:
		var locked: bool = GameData.abilities()[id].level > Profile.data.level
		var g: Dictionary = _gadgets[id]
		g.lock.visible = locked
		g.inside.modulate.a = 0.4 if locked else 1.0
		g.button.set_meta("sfx", "ui_error" if locked else "ui_equip")
		LobbyKit.recolor(g.button, Color("b39a86") if locked else UiKit.GOLD if chosen[_slot] == id else Color("ffe9b8") if id in chosen else UiKit.SAND)
	var free := Profile.talent_points_free()
	_points.text = LobbyKit.t("%d to spend") % free if free > 0 else ""
	_points.add_theme_color_override("font_color", UiKit.GOLD)
	_reset.disabled = free >= Profile.data.level - 1
	for id in _perks:
		var row: Dictionary = _perks[id]
		var now := Profile.talent(id)
		row.pips.count = now
		row.minus.disabled = now == 0
		row.plus.disabled = free <= 0 or now >= row.max
	var total := Stats.compute(Profile.loadout())
	for stat in _totals:
		_totals[stat].text = str(roundi(total[stat])) if stat == "max_hp" else LobbyItems.amount(stat, total[stat])
		_totals[stat].modulate.a = 1.0 if absf(total[stat]) > 0.004 else 0.4

func _refresh_card(i: int) -> void:
	var card: Dictionary = _builds[i]
	var build: Dictionary = Profile.data.builds[i]
	var on: bool = i == Profile.data.build
	LobbyKit.recolor(card.button, UiKit.GOLD if on else UiKit.SAND)
	card.name.text = build.name
	card.name.visible = not on
	card.box.visible = on
	if not card.box.has_focus():
		card.box.text = build.name
	LobbyKit.clear(card.icons)
	for slot in Profile.SLOTS:
		card.icons.add_child(LobbyItems.icon(Profile.find(build.equip.get(slot, "")), 38))
	for id in build.abilities:
		card.icons.add_child(LobbyKit.centered(IconView.new("ability", id, 38)))
	LobbyKit.ignore_mouse(card.icons)

## Little pegs, filled as you spend points.
class Pips extends Control:
	const GAP := 17.0
	var count := 0:
		set(value): count = value; queue_redraw()
	var _most := 1

	func _init(most: int) -> void:
		_most = most
		custom_minimum_size = Vector2(GAP * most, 18)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in _most:
			var c := Vector2(GAP * (i + 0.5), size.y / 2)
			draw_circle(c, 7.5, UiKit.INK, true, -1, true)
			draw_circle(c, 5.0, UiKit.CORAL if i < count else UiKit.SAND.darkened(0.1), true, -1, true)
