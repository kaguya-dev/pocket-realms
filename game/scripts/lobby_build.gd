class_name LobbyBuild
extends LobbyPage
## The saved builds, three at a time, and what is in the chosen one: the skill tree, class paths, gadgets, and what it
## all adds up to. This script has the cards and tabs; every tab has a script of its own.

const TABS := [["perks", "Perks"], ["paths", "Class path"], ["gadgets", "Gadgets"], ["sum", "Totals"]]

var tree := LobbyTree.new()
var paths := LobbyPaths.new()
var gadgets := LobbyGadgets.new()
var totals := LobbyTotals.new()
var tab := ""
var _builds: Array = []       # {button, name, icons, change}
var _flip: Button             # to the other three
var _half := 0
var _half_of := -1            # the build that was in use when that was chosen
var _tabs: LobbyKit.Chips
var _badges := {}             # tab -> Badge
var _frame: Control
var _window := ScrollContainer.new()
var _line: Label              # beside the tabs: points left, or what comes next
var _reset: Button
var _more: Button      # on the gadgets tab of a class with gadgets of its own: the other half
var _ult: Button
var _golden: Button

func build_page() -> void:
	_frame = tray.get_parent()
	var short := is_short()
	var stack := LobbyKit.column(6 if short else 10)
	tray.add_child(stack)
	var top := LobbyKit.row(8)
	stack.add_child(top)
	for i in Profile.BUILDS:
		top.add_child(_build_card(i))
	_flip = LobbyKit.sign_button("right", UiKit.SAND, 68, "More builds")
	_flip.pressed.connect(func():
		_half = 1 - _half
		refresh())
	top.add_child(_flip)
	stack.add_child(_tab_row())
	# Class paths and gadgets only move when the screen is too short for them. The tree has a window of its own.
	_window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_window.follow_focus = true
	_window.clip_contents = short      # rings and buttons that swell may reach outside when all of it fits
	stack.add_child(_window)
	var both := MarginContainer.new()
	LobbyKit.grow(both)
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if short:
		for side in ["left", "top", "right", "bottom"]:
			both.add_theme_constant_override("margin_" + side, 6)
	_window.add_child(both)
	paths.setup(lobby, short)
	gadgets.setup(self, short)
	both.add_child(paths)
	both.add_child(gadgets)
	tree.setup(lobby, short)
	stack.add_child(tree)
	totals.setup(self, short)
	add_child(totals)
	totals.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for changed: Signal in [resized, _frame.resized]:
		changed.connect(_place_totals)
	show_tab("perks")

func _build_card(i: int) -> Control:
	var b := LobbyKit.button("", UiKit.SAND, 22, "ui_equip")
	b.custom_minimum_size.y = 68 if is_short() else 76
	LobbyKit.grow(b)
	b.pressed.connect(func(): _press_card(_half * Profile.BUILDS + i))
	var inside := LobbyKit.column(-1 if is_short() else 1)
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	LobbyKit.fill(b, inside, Vector4(11, 3, 8, 9))
	var first := LobbyKit.row(6)
	inside.add_child(first)
	var label := LobbyKit.as_is(LobbyKit.trimmed(LobbyKit.title("", 19)))
	first.add_child(label)
	var change := LobbyKit.row(3)
	first.add_child(change)
	var icons := LobbyKit.row(1)
	inside.add_child(icons)
	_builds.append({"button": b, "name": label, "icons": icons, "change": change})
	return b

## The one in use gets a name, another one is put to use, and the place after the last is for sale.
func _press_card(index: int) -> void:
	if index == Profile.data.build:
		lobby.popup(Rename.new())
	elif index < Profile.data.builds.size():
		Profile.use_build(index)
	else:
		lobby.popup(OneMore.new(func(): lobby.popup(Rename.new())))

func _tab_row() -> Control:
	var row := LobbyKit.row(10)
	_tabs = LobbyKit.Chips.new(TABS, "perks", 19)
	for id in _tabs.buttons:
		_tabs.buttons[id].custom_minimum_size.x = 96
		_badges[id] = LobbyKit.badge(_tabs.buttons[id])
		_badges[id].position += Vector2(6, -4)
	_tabs.picked.connect(show_tab)
	row.add_child(_tabs)
	_line = LobbyKit.trimmed(UiKit.sign_text("", 18, UiKit.GOLD))
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_line)
	_reset = LobbyKit.SignedButton.new("turn", "Reset", UiKit.SAND, 19)
	_reset.pressed.connect(_ask_reset)
	row.add_child(_reset)
	_more = LobbyKit.sign_button("swap", UiKit.TEAL, 54, "Gadgets everybody can carry")
	_more.pressed.connect(func():
		gadgets.others = not gadgets.others
		_refresh_more())
	row.add_child(_more)
	_ult = LobbyKit.button("", UiKit.GOLD, 18)
	_ult.custom_minimum_size = Vector2(150, LobbyKit.tap())
	_ult.tooltip_text = "Choose your ultimate"
	LobbyKit.grow(_ult)
	_ult.pressed.connect(pick_ultimate)
	row.add_child(_ult)
	_golden = LobbyKit.button("", UiKit.SAND, 18)
	_golden.custom_minimum_size = Vector2(80, LobbyKit.tap())
	_golden.size_flags_horizontal = Control.SIZE_SHRINK_END
	_golden.tooltip_text = "Golden Toy"
	_golden.pressed.connect(func(): lobby.popup(LobbyMastery.new()))
	row.add_child(_golden)
	return row

func show_tab(id: String) -> void:
	tab = id
	_tabs.chosen = id
	_window.scroll_vertical = 0
	_window.visible = id in ["paths", "gadgets"]
	paths.visible = id == "paths"
	gadgets.visible = id == "gadgets"
	tree.visible = id == "perks"
	totals.visible = id == "sum"
	_reset.visible = id == "perks"
	_ult.visible = id == "gadgets"
	_refresh_more()
	_line.visible = id != "gadgets"
	# On the Totals page the tray shrinks to the cards and tabs, and the toy stands in the open space below.
	_frame.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if id == "sum" else Control.PRESET_FULL_RECT)
	refresh()
	if lobby.page == "build" and lobby._pages.get("build") == self:
		placed()
		lobby._fill_footer()

func _place_totals() -> void:
	if tab == "sum":
		totals.place(_frame.get_combined_minimum_size().y)
		if visible:
			_show_toy()

## The camera follows: beside the tray, or between the two boards.
func placed() -> void:
	if tab == "sum":
		_place_totals()
	else:
		lobby.stage.view(true, 1.0 - (width + 24.0) / get_viewport_rect().size.x)

func _show_toy() -> void:
	var room := totals.toy_room()
	lobby.stage.view_between(room.x, room.y)

func opened() -> void:
	if not Profile.paths_waiting().is_empty():      # the biggest choice there is; as a small number on a tab it was overlooked
		show_tab("paths")
	if tab == "sum":
		placed()

func covers() -> float: return get_viewport_rect().size.x if tab == "sum" else width

## Which ultimate this build uses. One that isn't known yet leads to where it is learned.
func pick_ultimate() -> void:
	lobby.popup(LobbyUltPicker.new(func(id: String):
		show_tab("perks")
		tree.explain(id)
		tree.first_focus().grab_focus.call_deferred(true)))

func _ask_reset() -> void:
	var box := LobbyPopup.new("Take every point back?")
	var price := Profile.reset_price()
	var words := "It's free, and you can spend them again right away."
	if price > 0:
		words = "A new spring for every trick is a lot of work, so this is expensive. You can spend the points again right away."
	elif not Profile.build().firm.is_empty():
		words = "Once it's free, because the tricks have changed. After that it costs a lot of gold."
	var text := LobbyKit.wrapped(UiKit.label(words, 20))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.body.add_child(text)
	if price > 0:
		box.body.add_child(LobbyKit.price(price, 30))
	if price > Profile.data.gold:
		var poor := LobbyKit.wrapped(UiKit.label(LobbyKit.t("You need %d more gold.") % (price - int(Profile.data.gold)), 18))
		poor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.body.add_child(poor)
		box.buttons([["Not now", UiKit.SAND, "ui_back", null]])
	else:
		box.buttons([["Not now", UiKit.SAND, "ui_back", null], ["Reset", UiKit.CORAL, "ui_back", func(): Profile.reset_talents()]])
	lobby.popup(box)

# --- Showing the build -----------------------------------------------------------------

func first_focus() -> Control: return _builds[Profile.data.build % Profile.BUILDS].button if _half == Profile.data.build / Profile.BUILDS else _flip

func prompts() -> Array: return [["tidy", "Take a point back"]] if tab == "perks" else []

func shortcut(what: String) -> bool:
	if what != "tidy" or tab != "perks":
		return false
	tree.take_back(tree.shown)
	return true

func refresh() -> void:
	if _half_of != Profile.data.build:      # the one in use is always among the three you see first
		_half_of = Profile.data.build
		_half = _half_of / Profile.BUILDS
	for i in _builds.size():
		_refresh_card(i)
	LobbyKit.clear(_flip)
	LobbyKit.fill(_flip, LobbyGlyph.new("left" if _half else "right", 1), Vector4(18, 15, 18, 21))
	_flip.tooltip_text = "The first three builds" if _half else "More builds"
	var free := Profile.talent_points_free()
	var waiting := Profile.paths_waiting().size()
	_badges.perks.count = maxi(free, 0)
	_badges.paths.count = waiting
	match tab:
		"perks":
			tree.refresh()
			_line.text = ("" if LobbyKit.large() else _next_point()) if free <= 0 else LobbyKit.t("1 point left") if free == 1 else LobbyKit.t("%d points left") % free
			LobbyKit.enable(_reset, free < Profile.data.level - 1)
		"paths":
			paths.refresh()
			_line.text = LobbyPaths.coming_up()
		"gadgets":
			gadgets.refresh()
			_refresh_more()
			_refresh_ult()
		"sum":
			totals.refresh()
			_line.text = ""
	_refresh_golden()

## Says what the other half has.
func _refresh_more() -> void:
	_more.visible = tab == "gadgets" and LobbyGadgets.has_own()
	_golden.visible = not _more.visible      # both would leave no room for the name of the ultimate
	_more.tooltip_text = "Things only this class can build" if gadgets.others else "Gadgets everybody can carry"

## A crown, and how many of the feats are done.
func _refresh_golden() -> void:
	for child in _golden.get_children():
		_golden.remove_child(child)
		child.queue_free()
	var done := LobbyMastery.done_count()
	var all := Mastery.list(Profile.data["class"]).size()
	var line := LobbyKit.row(5)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(LobbyGlyph.new("crown", 22, Color("b87a00")))
	line.add_child(LobbyKit.centered(LobbyKit.title("%d/%d" % [done, all], 18)))
	LobbyKit.fill(_golden, line, Vector4(6, 2, 6, 8))
	LobbyKit.recolor(_golden, UiKit.GOLD if done == all else UiKit.SAND)

func _refresh_ult() -> void:
	for child in _ult.get_children():
		_ult.remove_child(child)
		child.queue_free()
	var id: String = Profile.build().ult
	var line := LobbyKit.row(8)
	line.add_child(LobbyKit.centered(IconView.new("ultimate", id, 30)))
	var called := LobbyKit.title(GameData.ultimate(id).name if GameData.ult_class(id) != "" else "", 18)
	if LobbyKit.tap() > 60.0:      # a tall button has room for two lines
		called.add_theme_font_size_override("font_size", 17)
		called.add_theme_constant_override("line_spacing", -4)
		called.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(LobbyKit.wrapped(called))
	else:
		line.add_child(LobbyKit.trimmed(called))
	line.add_child(LobbyKit.centered(HudKeycap.new("ultimate", UiKit.SMALL)))
	LobbyKit.fill(_ult, line, Vector4(6, 2, 7, 8))

func _next_point() -> String: return LobbyKit.t("Next point at level %d") % (Profile.data.level + 1) if Profile.data.level < Stats.MAX_LEVEL else ""

## A build you never named is called after its number, in your language.
static func shown_name(i: int) -> String:
	var called: String = Profile.data.builds[i].name
	return LobbyKit.t("Build %d") % (i + 1) if called == "Build %d" % (i + 1) else called

func _refresh_card(place: int) -> void:
	var card: Dictionary = _builds[place]
	var i := _half * Profile.BUILDS + place
	card.button.visible = i <= Profile.data.builds.size() and i < Profile.most_builds()
	if i >= Profile.data.builds.size():
		if card.button.visible:
			_show_price(card)
		return
	var build: Dictionary = Profile.data.builds[i]
	LobbyKit.recolor(card.button, UiKit.GOLD if i == Profile.data.build else UiKit.SAND)
	card.name.text = shown_name(i)
	LobbyKit.clear(card.icons)
	var side := 25      # four worn things, two gadgets and an ultimate
	for slot in Profile.SLOTS:
		card.icons.add_child(LobbyItems.icon(Profile.find(build.equip.get(slot, "")), side))
	for id in build.abilities:
		card.icons.add_child(LobbyKit.centered(IconView.new("ability", id, side - 1)))
	if GameData.ult_class(build.ult) != "":
		card.icons.add_child(LobbyKit.centered(IconView.new("ultimate", build.ult, side)))
	_compare(card, i)
	LobbyKit.ignore_mouse(card.icons)
	LobbyKit.ignore_mouse(card.change)

## The place after the last build.
func _show_price(card: Dictionary) -> void:
	LobbyKit.recolor(card.button, UiKit.CREAM)
	card.button.tooltip_text = ""
	card.name.text = LobbyKit.t("One more build")
	LobbyKit.clear(card.change)
	card.change.add_child(LobbyGlyph.new("plus", 20))
	LobbyKit.clear(card.icons)
	card.icons.add_child(LobbyKit.price(Profile.build_price(), 20))
	LobbyKit.ignore_mouse(card.icons)
	LobbyKit.ignore_mouse(card.change)

## Arrows for what this build does better or worse than the one in use.
func _compare(card: Dictionary, i: int) -> void:
	LobbyKit.clear(card.change)
	card.button.tooltip_text = ""
	if i == Profile.data.build:
		card.change.add_child(LobbyGlyph.new("check", 20, LobbyKit.GOOD))
		card.change.add_child(LobbyGlyph.new("pencil", 20))
		card.button.tooltip_text = "Rename this build"
		return
	var to := LobbySums.loadout_of(i)
	var change := LobbySums.change(Profile.loadout(), to)
	var told := []
	for what in [["hit", Stats.compute(to).type, "Damage"], ["max_hp", "max_hp", "Health"], ["guard", "armor", "Protection"]]:
		if not change.has(what[0]):
			continue
		var by: float = change[what[0]]
		if told.size() < 2:      # the name needs the room more than a third one
			var pair := LobbyKit.row(0)
			pair.add_child(LobbyKit.centered(IconView.new("stat", what[1], 19)))
			pair.add_child(LobbyGlyph.new("up" if by > 0.0 else "down", 12, LobbyKit.GOOD if by > 0.0 else LobbyKit.BAD))
			card.change.add_child(pair)
		told.append("%s %s" % [LobbyKit.t(what[2]), "%+d" % roundi(by) if what[0] == "max_hp" else "%+d%%" % roundi(by * 100.0)])
	card.button.tooltip_text = "\n".join(told)

## What one more build is, and what it costs.
class OneMore extends LobbyPopup:
	func _init(bought: Callable) -> void:
		super("One more build?", 480)
		var price := Profile.build_price()
		var missing: int = price - int(Profile.data.gold)
		for words in ["It starts as a copy of the one you use now, and all its points are free to move.", LobbyKit.t("You need %d more gold.") % missing if missing > 0 else ""]:
			if words != "":
				var line := LobbyKit.wrapped(UiKit.label(words, 20))
				line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				body.add_child(line)
		body.add_child(LobbyKit.price(price, 30))
		if missing > 0:
			buttons([["Not now", UiKit.SAND, "ui_back", null]])
		else:
			buttons([["Not now", UiKit.SAND, "ui_back", null], ["Buy", UiKit.TEAL, "ui_buy", func():
				if Profile.buy_build():
					bought.call()]])

## A sign of its own, because a phone's keyboard needs the room.
class Rename extends LobbyPopup:
	var box := LineEdit.new()

	func _init() -> void:
		super("Name this build", 420)
		box.max_length = Profile.NAME_LONG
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
		if box.text != LobbyBuild.shown_name(Profile.data.build):      # "Build 2" stays a number in every language
			Profile.rename_build(box.text)
