class_name LobbyGear
extends LobbyPage
## What you wear, the bag, and a card that compares the two.

const COLUMNS := 6

var _slots := {}              # slot -> {button, icon, name}
var _filters := {}            # "" or slot -> Button
var _filter := ""
var _count: Label
var _grid := GridContainer.new()
var _scroll := ScrollContainer.new()
var _cells: Array = []
var _shown := ""              # what the grid was built from
var _picked := ""             # uid
var _card := LobbyKit.column(4)
var _equip: Button
var _sell: Button
var _why: Label
var _sure := false
var _stats := LobbyKit.column(3)
var _show_it: Button
var _hidden := {}             # slot -> the closed eye on its card

func build_page() -> void:
	var stack := LobbyKit.column(12)
	tray.add_child(stack)
	var top := LobbyKit.row(10)
	stack.add_child(top)
	for slot in Profile.SLOTS:
		var b := LobbyKit.button("", UiKit.SAND)
		b.custom_minimum_size = Vector2(0, 82)
		LobbyKit.grow(b)
		b.pressed.connect(_pick_slot.bind(slot))
		var line := LobbyKit.row(10)
		var icon := CenterContainer.new()
		line.add_child(icon)
		var words := LobbyKit.column(-2)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		LobbyKit.grow(words)
		line.add_child(words)
		words.add_child(UiKit.label(LobbyItems.SLOT_NAMES[slot], 15, UiKit.INK.lightened(0.15)))
		var label := UiKit.label("", 18)
		label.add_theme_constant_override("line_spacing", -4)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible = 2
		words.add_child(label)
		LobbyKit.fill(b, line, Vector4(12, 6, 8, 11))
		top.add_child(b)
		_hidden[slot] = LobbyGlyph.new("eye_off", 24)
		_hidden[slot].visible = false
		line.add_child(_hidden[slot])
		_slots[slot] = {"button": b, "icon": icon, "name": label}

	var halves := LobbyKit.row(16)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(halves)
	var left := LobbyKit.column(10)
	halves.add_child(left)
	var chips := LobbyKit.row(6)
	left.add_child(chips)
	for entry in [["", "All"], ["weapon", "Weapons"], ["armor", "Armour"], ["charm", "Charms"]]:
		var chip := LobbyKit.button(entry[1], UiKit.SAND, 17)
		chip.pressed.connect(func(): _filter = entry[0]; refresh())
		chips.add_child(chip)
		_filters[entry[0]] = chip
	chips.add_child(LobbyKit.space())
	_count = heading("", 19)
	chips.add_child(_count)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size.x = COLUMNS * 66 + 5 * 5 + 36
	_scroll.follow_focus = true
	left.add_child(_scroll)
	var inset := MarginContainer.new()       # room for rings and for buttons that swell
	for side in ["left", "top", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 7)
	_scroll.add_child(inset)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 5)
	_grid.add_theme_constant_override("v_separation", 5)
	inset.add_child(_grid)

	var sheet := LobbyKit.paper()
	LobbyKit.grow(sheet)
	halves.add_child(sheet)
	var right := LobbyKit.column(8)
	sheet.add_child(right)
	right.add_child(_card)
	var window := ScrollContainer.new()       # two masterworks can differ in a dozen ways
	window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(window)
	var clear := MarginContainer.new()       # keeps numbers clear of the scroll bar
	clear.add_theme_constant_override("margin_right", 10)
	LobbyKit.grow(clear)
	clear.add_child(_stats)
	window.add_child(clear)
	_show_it = LobbyKit.button("", UiKit.SAND, 18, "ui_equip")
	_show_it.custom_minimum_size.y = 46
	_show_it.pressed.connect(func():
		var slot := LobbyItems.slot_of(Profile.find(_picked))
		Profile.set_hidden(slot, not Profile.data.look.hide[slot]))
	right.add_child(_show_it)
	_why = LobbyKit.wrapped(UiKit.label("", 16, UiKit.MUTED))
	right.add_child(_why)
	var actions := LobbyKit.row(8)
	right.add_child(actions)
	_equip = LobbyKit.button("Equip", UiKit.TEAL, 23, "ui_equip")
	_sell = LobbyKit.button("Sell", UiKit.SAND, 19, "ui_sell")
	for b in [_equip, _sell]:
		b.custom_minimum_size.y = 58
		LobbyKit.grow(b)
		actions.add_child(b)
	_equip.pressed.connect(_equip_picked)
	_sell.pressed.connect(_sell_picked)

func opened() -> void:
	_picked = Profile.build().equip.weapon if Profile.find(_picked).is_empty() else _picked
	_sure = false
	_show_picked.call_deferred()

func _show_picked() -> void:
	await get_tree().process_frame      # the grid needs a frame to lay itself out
	var cell := first_focus()
	if _scroll.is_ancestor_of(cell):
		_scroll.ensure_control_visible(cell)

func first_focus() -> Control:
	for cell in _cells:
		if cell.item.uid == _picked:
			return cell
	return _slots.weapon.button

func _pick_slot(slot: String) -> void:
	_filter = slot
	_picked = Profile.build().equip.get(slot, "")
	_sure = false
	refresh()
	_try_picked()

func pick(uid: String) -> void:
	_picked = uid
	_sure = false
	refresh()
	_try_picked()

## The toy in front of you puts it on right away, so you see it before you decide.
func _try_picked() -> void:
	var item := Profile.find(_picked)
	var worn: bool = not item.is_empty() and Profile.build().equip.get(LobbyItems.slot_of(item), "") == _picked
	lobby.stage.try_on({} if worn else item)
	lobby._refresh_plates()

func refresh() -> void:
	if not visible:
		return
	for slot in _slots:
		var worn := Profile.equipped(slot)
		LobbyKit.clear(_slots[slot].icon)
		_slots[slot].icon.add_child(LobbyItems.icon(worn, 58))
		_slots[slot].name.text = LobbyItems.full_name(worn) if worn else "Nothing yet"
		_hidden[slot].visible = Profile.data.look.hide.get(slot, false) and not worn.is_empty()
		LobbyKit.recolor(_slots[slot].button, UiKit.GOLD if _filter == slot else UiKit.SAND)
	for key in _filters:
		LobbyKit.recolor(_filters[key], UiKit.GOLD if key == _filter else UiKit.SAND)
	_count.text = "%d/%d" % [Profile.data.bag.size(), Profile.BAG_SIZE]
	_count.add_theme_color_override("font_color", Color("ffb09e") if Profile.data.bag.size() >= Profile.BAG_SIZE else UiKit.CREAM)
	_fill_grid()
	_fill_card()

func _fill_grid() -> void:
	var list := LobbyItems.sorted(Profile.data.bag.filter(func(i): return _filter == "" or LobbyItems.slot_of(i) == _filter))
	var key := ",".join(list.map(func(i): return i.uid))
	if key != _shown:
		_shown = key
		var had_focus := _cells.any(func(c): return c.has_focus())
		LobbyKit.clear(_grid)
		_cells.clear()
		for item in list:
			var cell := LobbyItems.Cell.new(item, 66)
			cell.pressed.connect(pick.bind(item.uid))
			_grid.add_child(cell)
			_cells.append(cell)
		if had_focus and not _cells.is_empty():
			first_focus().grab_focus.call_deferred()
	var worn: Array = Profile.build().equip.values()
	for cell in _cells:
		cell.chosen = cell.item.uid == _picked
		cell.worn = cell.item.uid in worn

func _fill_card() -> void:
	LobbyKit.clear(_card)
	LobbyKit.clear(_stats)
	var item := Profile.find(_picked)
	_equip.visible = not item.is_empty()
	_sell.visible = not item.is_empty()
	_why.text = ""
	_show_it.visible = not item.is_empty() and LobbyItems.slot_of(item) != "weapon"
	if item.is_empty():
		_card.add_child(LobbyKit.title("Nothing here yet", 24))
		_card.add_child(LobbyKit.wrapped(UiKit.label("Pick something from your bag. Missions, chests and the shop have more.", 18, UiKit.MUTED)))
		return
	var slot := LobbyItems.slot_of(item)
	var worn := Profile.equipped(slot)
	var is_worn: bool = not worn.is_empty() and worn.uid == item.uid
	var top := LobbyKit.row(10)
	top.add_child(LobbyItems.icon(item, 66))
	var names := LobbyKit.column(0)
	LobbyKit.grow(names)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	var label := LobbyKit.wrapped(LobbyKit.title(GameData.items()[item.id].name, 23))
	label.add_theme_constant_override("line_spacing", -4)
	names.add_child(label)
	names.add_child(UiKit.label(LobbyItems.grade(item), 17, LobbyItems.rarity_ink(item)))
	top.add_child(names)
	_card.add_child(top)
	if slot == "weapon" or is_worn:      # comparing armour needs the room for numbers
		_card.add_child(LobbyKit.wrapped(UiKit.label(GameData.items()[item.id].text, 16, UiKit.MUTED)))
	var lines := LobbyItems.stat_lines(item, null if is_worn else worn)
	for line in lines:
		_stats.add_child(line)
	if Stats.likes(Profile.data["class"], item):
		var love := LobbyKit.row(6)
		love.add_child(LobbyGlyph.new("heart", 18, UiKit.CORAL))
		love.add_child(LobbyKit.wrapped(UiKit.label("Your class loves this: 10% more damage, already counted.", 15, UiKit.CORAL.darkened(0.3))))
		_card.add_child(love)
	if slot != "weapon":
		var hidden: bool = Profile.data.look.hide[slot]
		LobbyKit.clear(_show_it)
		var line := LobbyKit.row(8)
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(LobbyGlyph.new("eye_off" if hidden else "eye", 24))
		line.add_child(LobbyKit.title("Hidden on my toy" if hidden else "Shown on my toy", 17))
		LobbyKit.recolor(_show_it, UiKit.SAND if hidden else UiKit.GOLD)
		LobbyKit.fill(_show_it, line, Vector4(8, 2, 8, 7))
	if lines.is_empty():
		_stats.add_child(UiKit.label("No bonuses.", 18))
	if not is_worn and not worn.is_empty():
		_why.text = "Compared with what you wear."
	_buttons(item, slot, is_worn)

func _buttons(item: Dictionary, slot: String, is_worn: bool) -> void:
	_equip.text = "Take off" if is_worn and slot != "weapon" else "In use" if is_worn else "Equip"
	LobbyKit.enable(_equip, not (is_worn and slot == "weapon"))
	_equip.set_meta("sfx", "ui_back" if is_worn else "ui_equip")
	var users := []
	for b in Profile.data.builds:
		if item.uid in b.equip.values():
			users.append(b.name)
	_sell.disabled = not users.is_empty()
	_sell.text = LobbyKit.t("Sell: %d") % Stats.sell_value(item)
	if users and not is_worn:
		_why.text = LobbyKit.t("Used in %s, so it can't be sold.") % ", ".join(users)
	elif _sure:
		_sell.text = "Really sell"
		_why.text = LobbyKit.t("%s things are rare. Sell for %d gold?") % [LobbyKit.t(GameData.rarity(item.rarity).name), Stats.sell_value(item)]
	LobbyKit.recolor(_sell, UiKit.CORAL if _sure else UiKit.SAND)
	_sell.set_meta("sfx", "ui_click" if item.rarity >= 2 and not _sure else "ui_sell")

func _equip_picked() -> void:
	var item := Profile.find(_picked)
	var slot := LobbyItems.slot_of(item)
	if Profile.build().equip.get(slot, "") == _picked:
		Profile.unequip(slot)
	else:
		lobby.stage.try_on({})
		Profile.equip(_picked)

func _sell_picked() -> void:
	var item := Profile.find(_picked)
	if item.rarity >= 2 and not _sure:
		_sure = true
		refresh()
		LobbyKit.wiggle(_sell)
		return
	# Move on to the neighbour, so selling a row of things needs no aiming.
	var place := _cells.find_custom(func(c): return c.item.uid == _picked)
	var sold := _picked
	_picked = ""
	if _cells.size() > 1 and place >= 0:
		_picked = _cells[place + 1 if place + 1 < _cells.size() else place - 1].item.uid
	_sure = false
	Profile.sell(sold)
	_try_picked()
