class_name LobbyBuild
extends LobbyPage
## Three saved builds, and what is in the chosen one: perks, gadgets, and what it all adds up to.

const KEYS := ["Q", "E"]

var _builds: Array = []       # {button, name, icons}
var _pencil: Button
var _sockets: Array = []      # {button, icon, name}
var _gadgets := {}            # id -> {button, lock, inside}
var _perks := {}              # id -> {count, minus, plus, max}
var _perks_of := ""           # the class the rows were made for
var _own_list := LobbyKit.column(8)
var _shared_list := LobbyKit.column(8)
var _lists := {}              # tab -> what it shows
var _tabs: LobbyKit.Chips
var _scroll := ScrollContainer.new()
var _totals := {}             # stat -> Label
var _slot := 0                # gadget slot being filled
var _points: Label
var _reset: Button
var _ult_name: Label
var _ult_text: Label

func build_page() -> void:
	var stack := LobbyKit.column(5 if is_short() else 10)
	tray.add_child(stack)
	var top := LobbyKit.row(8)
	stack.add_child(top)
	for i in Profile.BUILDS:
		top.add_child(_build_card(i))
	_pencil = LobbyKit.sign_button("pencil", UiKit.SAND, 68, "Rename this build")
	_pencil.pressed.connect(func(): lobby.popup(Rename.new()))
	top.add_child(_pencil)
	stack.add_child(_tab_row())
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	stack.add_child(_scroll)
	var inset := MarginContainer.new()      # room for rings and for buttons that swell
	for side in [["left", 6], ["top", 6], ["right", 12], ["bottom", 6]]:
		inset.add_theme_constant_override("margin_" + side[0], side[1])
	LobbyKit.grow(inset)
	_scroll.add_child(inset)
	_lists = {"perks": _perk_side(), "gadgets": _gadget_side(), "sum": _totals_tape()}
	for key in _lists:
		inset.add_child(_lists[key])
	show_tab("perks")

func _build_card(i: int) -> Control:
	var b := LobbyKit.button("", UiKit.SAND, 22, "ui_equip")
	b.custom_minimum_size.y = 68 if is_short() else 76
	LobbyKit.grow(b)
	b.pressed.connect(func(): Profile.use_build(i))
	var inside := LobbyKit.column(-1 if is_short() else 1)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	LobbyKit.fill(b, inside, Vector4(12, 3, 8, 9))
	var label := LobbyKit.as_is(LobbyKit.trimmed(LobbyKit.title("", 20)))
	inside.add_child(label)
	var icons := LobbyKit.row(4)
	inside.add_child(icons)
	_builds.append({"button": b, "name": label, "icons": icons})
	return b

func _tab_row() -> Control:
	var row := LobbyKit.row(10)
	_tabs = LobbyKit.Chips.new([["perks", "Perks"], ["gadgets", "Gadgets"], ["sum", "Totals"]], "perks", 20)
	for id in _tabs.buttons:
		_tabs.buttons[id].custom_minimum_size.x = 116
	_tabs.picked.connect(show_tab)
	row.add_child(_tabs)
	_points = LobbyKit.trimmed(UiKit.sign_text("", 24, UiKit.GOLD))
	_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_points.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_points)
	_reset = LobbyKit.SignedButton.new("turn", "Reset", UiKit.SAND, 20)
	_reset.pressed.connect(_ask_reset)
	row.add_child(_reset)
	return row

func show_tab(id: String) -> void:
	_tabs.chosen = id
	_scroll.scroll_vertical = 0
	for key in _lists:
		_lists[key].visible = key == id
	_points.modulate.a = 1.0 if id == "perks" else 0.0
	_reset.visible = id == "perks"

func _ask_reset() -> void:
	var box := LobbyPopup.new("Take every point back?")
	var text := LobbyKit.wrapped(UiKit.label("It's free, and you can spend them again right away.", 20))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.body.add_child(text)
	box.buttons([["Not now", UiKit.SAND, "ui_back", null], ["Reset", UiKit.CORAL, "ui_back", Profile.reset_talents]])
	lobby.popup(box)

# --- Perks: your class on the left, for everyone on the right --------------------------

func _perk_side() -> Control:
	var halves := LobbyKit.row(14)
	for half in [["Your class", _own_list], ["For every class", _shared_list]]:
		var side := LobbyKit.column(6)
		LobbyKit.grow(side)
		side.custom_minimum_size.x = 100
		side.size_flags_stretch_ratio = 1.0
		side.add_child(heading(half[0], 20))
		side.add_child(half[1])
		halves.add_child(side)
	for id in Stats.SHARED:
		_shared_list.add_child(_perk_row(id, Stats.SHARED[id]))
	return halves

func _perk_row(id: String, perk: Dictionary) -> Control:
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 5)
	var row := LobbyKit.row(8)
	sheet.add_child(row)
	var minus := LobbyKit.sign_button("minus", UiKit.SAND, 44, "One point less", "ui_back")
	var plus := LobbyKit.sign_button("plus", UiKit.SAND, 44, "One point more", "perk")
	minus.pressed.connect(func(): Profile.change_talent(id, -1))
	plus.pressed.connect(func(): Profile.change_talent(id, 1))
	var words := LobbyKit.column(-1)
	LobbyKit.grow(words)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var first := LobbyKit.row(6)
	first.add_child(LobbyKit.trimmed(LobbyKit.title(perk.name, 18)))
	var count := LobbyKit.title("", 18)
	first.add_child(count)
	words.add_child(first)
	var text := LobbyKit.wrapped(UiKit.label(perk.text, UiKit.SMALL))
	text.add_theme_constant_override("line_spacing", -3)
	words.add_child(text)
	for part in [minus, words, plus]:
		if part is Button:
			part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(part)
	_perks[id] = {"count": count, "minus": minus, "plus": plus, "max": int(perk.max)}
	return sheet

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
	_ult_name.text = GameData.ultimate(Profile.build().ult).name if kind else ""
	_ult_text.text = GameData.ultimate(Profile.build().ult).text if kind else ""

# --- Gadgets: two pockets on the left, what fits in them on the right ------------------

func _gadget_side() -> Control:
	var halves := LobbyKit.row(14)
	var left := LobbyKit.column(8)
	left.custom_minimum_size.x = 252
	halves.add_child(left)
	for i in 2:
		left.add_child(_socket(i))
	var prize := LobbyKit.paper(Color("ffe39a"), 10)
	left.add_child(prize)
	var words := LobbyKit.column(0)
	prize.add_child(words)
	var top := LobbyKit.row(8)
	words.add_child(top)
	_ult_name = LobbyKit.trimmed(LobbyKit.title("", 19))
	top.add_child(_ult_name)
	top.add_child(LobbyKit.centered(HudKeycap.new("ultimate", UiKit.SMALL)))
	_ult_text = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL))
	_ult_text.add_theme_constant_override("line_spacing", -2)
	words.add_child(_ult_text)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	LobbyKit.grow(grid)
	halves.add_child(grid)
	for id in GameData.abilities():
		grid.add_child(_gadget_card(id, GameData.abilities()[id]))
	return halves

func _socket(i: int) -> Control:
	var b := LobbyKit.button("", UiKit.SAND)
	b.custom_minimum_size.y = 70
	b.pressed.connect(func(): _slot = i; refresh())
	var line := LobbyKit.row(8)
	var icon := CenterContainer.new()
	line.add_child(icon)
	var words := LobbyKit.column(-2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	LobbyKit.grow(words)
	line.add_child(words)
	words.add_child(UiKit.label(LobbyKit.t("Gadget %d") % (i + 1) if InputMode.is_touch() else LobbyKit.t("Gadget on %s") % HudKeycap.label("ability_%d" % (i + 1)), UiKit.SMALL))
	var label := LobbyKit.trimmed(LobbyKit.title("", 18))
	words.add_child(label)
	LobbyKit.fill(b, line, Vector4(10, 3, 6, 8))
	_sockets.append({"button": b, "icon": icon, "name": label})
	return b

func _gadget_card(id: String, kind: Dictionary) -> Control:
	var b := LobbyKit.button("", UiKit.SAND, 20, "ui_equip")
	b.custom_minimum_size = Vector2(100, 86 if is_short() else 104)
	LobbyKit.grow(b)
	var inside := LobbyKit.row(8)
	inside.add_child(LobbyKit.centered(IconView.new("ability", id, 48)))
	var words := LobbyKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	LobbyKit.grow(words)
	inside.add_child(words)
	words.add_child(LobbyKit.trimmed(LobbyKit.title(kind.name, 18)))
	var text := LobbyKit.wrapped(UiKit.label(kind.text, UiKit.SMALL))
	text.add_theme_constant_override("line_spacing", -3)
	words.add_child(text)
	LobbyKit.fill(b, inside, Vector4(8, 3, 8, 9))
	var lock := LobbyKit.row(6)
	lock.alignment = BoxContainer.ALIGNMENT_CENTER
	lock.add_child(LobbyGlyph.new("lock", 22, UiKit.CREAM))
	lock.add_child(LobbyKit.centered(UiKit.sign_text(LobbyKit.t("Level %d") % kind.level, 20)))
	LobbyKit.fill(b, lock, Vector4(3, 3, 3, 9))
	b.pressed.connect(_choose.bind(id))
	_gadgets[id] = {"button": b, "lock": lock, "inside": inside}
	return b

func _choose(id: String) -> void:
	if GameData.abilities()[id].level > Profile.data.level:
		LobbyKit.wiggle(_gadgets[id].button)
	else:
		Profile.set_ability(_slot, id)

# --- Totals ----------------------------------------------------------------------------

func _totals_tape() -> Control:
	var tape := LobbyKit.paper(Color("ffe39a"), 14)
	var sums := GridContainer.new()
	sums.columns = 2
	sums.add_theme_constant_override("h_separation", 36)
	sums.add_theme_constant_override("v_separation", 4)
	tape.add_child(sums)
	for stat in Stats.NAMES:
		var entry := LobbyItems.stat_line(GameData.item_rules().stats[stat].name, 18)
		LobbyKit.grow(entry)
		var value := LobbyKit.title("", 19)
		entry.add_child(value)
		sums.add_child(entry)
		_totals[stat] = value
	return tape

# --- Showing the build -----------------------------------------------------------------

func first_focus() -> Control: return _builds[Profile.data.build].button

func refresh() -> void:
	_fit_class()
	for i in _builds.size():
		_refresh_card(i)
	_refresh_gadgets()
	var free := Profile.talent_points_free()
	_points.text = _next_point() if free <= 0 else LobbyKit.t("1 point to spend") if free == 1 else LobbyKit.t("%d points to spend") % free
	LobbyKit.enable(_reset, free < Profile.data.level - 1)
	for id in _perks:
		var row: Dictionary = _perks[id]
		var now := Profile.talent(id)
		row.count.text = "%d/%d" % [now, row.max]
		row.count.modulate.a = 1.0 if now > 0 else 0.75
		_allow(row.minus, now > 0)
		_allow(row.plus, free > 0 and now < row.max)
	var total := Stats.compute(Profile.loadout())
	for stat in _totals:
		_totals[stat].text = str(roundi(total[stat])) if stat == "max_hp" else LobbyItems.amount(stat, total[stat])
		_totals[stat].get_parent().modulate.a = 1.0 if absf(total[stat]) > 0.004 else 0.5

func _next_point() -> String: return LobbyKit.t("Next point at level %d") % (Profile.data.level + 1) if Profile.data.level < 30 else ""

func _allow(b: Button, on: bool) -> void:
	b.disabled = not on
	b.modulate.a = 1.0 if on else 0.35

func _refresh_gadgets() -> void:
	var chosen: Array = Profile.build().abilities
	for i in 2:
		LobbyKit.clear(_sockets[i].icon)
		_sockets[i].icon.add_child(IconView.new("ability", chosen[i], 46))
		_sockets[i].name.text = GameData.abilities()[chosen[i]].name
		LobbyKit.recolor(_sockets[i].button, UiKit.GOLD if i == _slot else UiKit.SAND)
	for id in _gadgets:
		var locked: bool = GameData.abilities()[id].level > Profile.data.level
		var g: Dictionary = _gadgets[id]
		g.lock.visible = locked
		g.inside.modulate.a = 0.25 if locked else 1.0
		g.button.set_meta("sfx", "ui_error" if locked else "ui_equip")
		LobbyKit.recolor(g.button, Color("b39a86") if locked else UiKit.GOLD if chosen[_slot] == id else UiKit.SAND)

## A build you never named is called after its number, in your language.
static func shown_name(i: int) -> String:
	var called: String = Profile.data.builds[i].name
	return LobbyKit.t("Build %d") % (i + 1) if called == "Build %d" % (i + 1) else called

func _refresh_card(i: int) -> void:
	var card: Dictionary = _builds[i]
	var build: Dictionary = Profile.data.builds[i]
	LobbyKit.recolor(card.button, UiKit.GOLD if i == Profile.data.build else UiKit.SAND)
	card.name.text = shown_name(i)
	LobbyKit.clear(card.icons)
	for slot in Profile.SLOTS:
		card.icons.add_child(LobbyItems.icon(Profile.find(build.equip.get(slot, "")), 30 if is_short() else 34))
	for id in build.abilities:
		card.icons.add_child(LobbyKit.centered(IconView.new("ability", id, 28 if is_short() else 32)))
	LobbyKit.ignore_mouse(card.icons)

## A sign of its own, because a phone's keyboard needs the room.
class Rename extends LobbyPopup:
	var box := LineEdit.new()

	func _init() -> void:
		super("Name this build", 420)
		box.max_length = 14
		box.text = LobbyBuild.shown_name(Profile.data.build)
		box.custom_minimum_size.y = LobbyKit.tap(56)
		box.alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_theme_font_override("font", UiKit.title_font())
		box.add_theme_font_size_override("font_size", 26)
		box.select_all_on_focus = true
		box.text_submitted.connect(func(_t): _save(); close())
		body.add_child(box)
		buttons([["Cancel", UiKit.SAND, "ui_back", null], ["Save", UiKit.TEAL, "ui_equip", _save]])
		box.ready.connect(func(): box.grab_focus.call_deferred(), CONNECT_DEFERRED)

	func _save() -> void:
		var wanted := box.text.strip_edges()
		if wanted != "":
			Profile.build().name = wanted
			Profile.save()
