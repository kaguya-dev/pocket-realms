class_name LobbyGear
extends LobbyPage
## What you wear, the bag, and a card that says whether something is better.

const COLUMNS := 5
const NOTHING := {"weapon": "No weapon yet", "hat": "No hat yet", "armor": "No armour yet", "charm": "No charm yet"}

var _slots := {}              # slot -> {button, icon, name}; they also filter the bag
var _all: Button
var _filter := ""
var _count: Label
var _tidy: Button
var _grid := GridContainer.new()
var _scroll := ScrollContainer.new()
var _cells: Array = []
var _order: Array = []        # uids as they lie in the grid; things don't jump around while you look
var _shown := ""              # what the grid was built from
var _picked := ""             # uid
var _card := LobbyKit.column(8)
var _stats := LobbyKit.column(4)
var _keep: Button
var _equip: Button
var _sell: Button
var _why: Label
var _sure := false
var _show_it: Button

func build_page() -> void:
	var stack := LobbyKit.column(10)
	tray.add_child(stack)
	stack.add_child(_worn_row())
	var halves := LobbyKit.row(14)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(halves)
	halves.add_child(_bag())
	halves.add_child(_about())

func _worn_row() -> Control:
	var top := LobbyKit.row(10)
	_all = LobbyKit.button("All", UiKit.SAND, UiKit.BUTTON)
	_all.custom_minimum_size = Vector2(76, LobbyKit.tap(64))
	_all.pressed.connect(func(): _show_only(""))
	top.add_child(_all)
	for slot in Profile.SLOTS:
		var b := LobbyKit.button("", UiKit.SAND)
		b.custom_minimum_size.y = LobbyKit.tap(64)
		b.tooltip_text = LobbyItems.SLOT_NAMES[slot]
		LobbyKit.grow(b)
		b.pressed.connect(_pick_slot.bind(slot))
		var line := LobbyKit.row(8)
		var icon := CenterContainer.new()
		line.add_child(icon)
		var label := LobbyKit.wrapped(UiKit.label("", UiKit.SMALL))
		label.add_theme_constant_override("line_spacing", -3)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.max_lines_visible = 2
		line.add_child(label)
		LobbyKit.fill(b, line, Vector4(10, 3, 8, 8))
		top.add_child(b)
		_slots[slot] = {"button": b, "icon": icon, "name": label}
	return top

func _bag() -> Control:
	var left := LobbyKit.column(8)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size.x = COLUMNS * 68 + (COLUMNS - 1) * 8 + 36
	_scroll.follow_focus = true
	left.add_child(_scroll)
	var inset := MarginContainer.new()       # room for rings and for buttons that swell
	for side in ["left", "top", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 8)
	_scroll.add_child(inset)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	inset.add_child(_grid)
	var line := LobbyKit.row(12)
	left.add_child(line)
	_count = LobbyKit.trimmed(heading("", UiKit.BUTTON))
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_count)
	_tidy = LobbyKit.SignedButton.new("bag", "Tidy up", UiKit.SAND, 20)
	_tidy.pressed.connect(tidy_up)
	line.add_child(_tidy)
	return left

func _about() -> Control:
	var sheet := LobbyKit.paper()
	LobbyKit.grow(sheet)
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
	_why = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, UiKit.MUTED))
	right.add_child(_why)
	var actions := LobbyKit.row(8)
	right.add_child(actions)
	_keep = LobbyKit.sign_button("lock", UiKit.SAND, 58, "Keep: it can't be sold")
	_keep.pressed.connect(_toggle_keep)
	_show_it = LobbyKit.button("", UiKit.SAND, 18, "ui_equip")
	_show_it.pressed.connect(func():
		var slot := LobbyItems.slot_of(Profile.find(_picked))
		Profile.set_hidden(slot, not Profile.data.look.hide[slot]))
	_sell = LobbyKit.button("Sell", UiKit.SAND, 20, "ui_sell")
	_sell.pressed.connect(_sell_picked)
	_equip = LobbyKit.go_button("Equip", UiKit.BUTTON, "ui_equip")
	_equip.pressed.connect(_equip_picked)
	for b in [_keep, _show_it, _sell, _equip]:
		b.custom_minimum_size.y = LobbyKit.tap(58)
		if b != _keep:
			LobbyKit.grow(b)
		actions.add_child(b)
	return sheet

func opened() -> void:
	_picked = Profile.build().equip.weapon if Profile.find(_picked).is_empty() else _picked
	_sure = false
	_order.clear()
	# Something new and better? Then that is what you came for: show it, one press from wearing it.
	var best := Profile.find(_sort()[0]) if Profile.data.bag else {}
	if Profile.is_new(best) and Profile.better(best):
		_picked = best.uid
		_try_picked.call_deferred()
	_show_picked.call_deferred()

## Whatever is still marked new has been on screen now.
func closed() -> void:
	var fresh: Array = Profile.data.bag.filter(Profile.is_new)
	for item in fresh:
		item.erase("new")
	if fresh:
		Profile.save()

func _show_picked() -> void:
	await get_tree().process_frame      # the grid needs a frame to lay itself out
	var cell := first_focus()
	if _scroll.is_ancestor_of(cell):
		_scroll.ensure_control_visible(cell)

func first_focus() -> Control:
	if _cells and _wears(Profile.find(_picked)) and (_cells[0].better or _cells[0].fresh):
		return _cells[0]
	for cell in _cells:
		if cell.item.uid == _picked:
			return cell
	return _slots.weapon.button

func _show_only(slot: String) -> void:
	_filter = slot
	_order.clear()
	_scroll.scroll_vertical = 0
	refresh()

func _pick_slot(slot: String) -> void:
	_picked = Profile.build().equip.get(slot, "")
	_sure = false
	_show_only("" if _filter == slot else slot)
	_try_picked()

func pick(uid: String) -> void:
	_picked = uid
	_sure = false
	Profile.seen(uid)
	refresh()
	_try_picked()

## The first press shows it, the second puts it on.
func _press(uid: String) -> void:
	if uid == _picked and not _wears(Profile.find(uid)):
		_equip_picked()
	else:
		pick(uid)

func _wears(item: Dictionary) -> bool:
	return not item.is_empty() and Profile.build().equip.get(LobbyItems.slot_of(item), "") == item.uid

## The toy in front of you puts it on right away, so you see it before you decide.
func _try_picked() -> void:
	var item := Profile.find(_picked)
	lobby.stage.try_on({} if _wears(item) else item)
	lobby._refresh_plates()

func prompts() -> Array: return [["keep", "Keep"], ["tidy", "Tidy up"]]

func shortcut(what: String) -> bool:
	if what == "keep" and not Profile.find(_focused()).is_empty():
		if _focused() != _picked:
			pick(_focused())
		_toggle_keep()
		return true
	if what == "tidy" and not _tidy.disabled:
		tidy_up()
		return true
	return false

## With a gamepad you steer over things without picking them.
func _focused() -> String:
	var focus := get_viewport().gui_get_focus_owner()
	return focus.item.uid if focus is LobbyItems.Cell and focus.has_focus(true) else _picked

func _toggle_keep() -> void:
	var on := not Profile.is_kept(Profile.find(_picked))
	Sound.play("ui_equip" if on else "ui_back")
	_sure = false
	Profile.set_keep(_picked, on)

func tidy_up() -> void: lobby.popup(TidyUp.new())

func refresh() -> void:
	if not visible:
		return
	for slot in _slots:
		var worn := Profile.equipped(slot)
		LobbyKit.clear(_slots[slot].icon)
		_slots[slot].icon.add_child(LobbyItems.icon(worn, 46))
		_slots[slot].name.text = LobbyItems.full_name(worn) if worn else LobbyKit.t(NOTHING[slot])
		LobbyKit.recolor(_slots[slot].button, UiKit.GOLD if _filter == slot else UiKit.SAND)
	LobbyKit.recolor(_all, UiKit.GOLD if _filter == "" else UiKit.SAND)
	_count.text = LobbyKit.t("%d of %d") % [Profile.data.bag.size(), Profile.bag_size()]
	_count.add_theme_color_override("font_color", UiKit.GOLD if Profile.data.bag.size() >= Profile.bag_size() else UiKit.CREAM)
	LobbyKit.enable(_tidy, not Profile.sellable(2).is_empty())
	_fill_grid()
	_fill_card()

## Stronger things first, then new ones, then the best.
func _sort() -> Array:
	var strong := LobbyItems.stronger()
	var list := LobbyItems.sorted(Profile.data.bag)
	var rank := func(item): return 0 if strong.has(item.uid) else 1 if Profile.is_new(item) else 2
	var out := []
	for wanted in 3:
		var part := list.filter(func(i): return rank.call(i) == wanted)
		if wanted == 0:
			part.sort_custom(func(a, b): return strong[a.uid] > strong[b.uid])
		out.append_array(part)
	return out.map(func(i): return i.uid)

func _fill_grid() -> void:
	var known := {}
	for item in Profile.data.bag:
		known[item.uid] = item
	if _order.is_empty() or known.keys().any(func(uid): return not uid in _order):
		_order = _sort()
	var list := _order.filter(func(uid): return known.has(uid) and (_filter == "" or LobbyItems.slot_of(known[uid]) == _filter))
	var key := ",".join(list)
	if key != _shown:
		_shown = key
		var had_focus := _cells.any(func(c): return c.has_focus())
		LobbyKit.clear(_grid)
		_cells.clear()
		for uid in list:
			var cell := LobbyItems.Cell.new(known[uid], 68)
			cell.pressed.connect(_press.bind(uid))
			_grid.add_child(cell)
			_cells.append(cell)
			cell.picture.visible = _cells.size() <= 15
		_draw_the_rest(_cells.duplicate())
		if had_focus and not _cells.is_empty():
			first_focus().grab_focus.call_deferred()
	var worn: Array = Profile.build().equip.values()
	var strong := LobbyItems.stronger()
	for cell in _cells:
		cell.chosen = cell.item.uid == _picked
		cell.mark(cell.item.uid in worn, strong.has(cell.item.uid))

## Drawing sixty icons in one frame makes the page stutter; they follow a few at a time.
func _draw_the_rest(cells: Array) -> void:
	for i in range(15, cells.size()):
		if i % 5 == 0:
			await get_tree().process_frame
		if is_instance_valid(cells[i]):
			cells[i].picture.visible = true

func _fill_card() -> void:
	LobbyKit.clear(_card)
	LobbyKit.clear(_stats)
	var item := Profile.find(_picked)
	for b in [_keep, _show_it, _sell, _equip]:
		b.visible = not item.is_empty()
	_why.text = ""
	if item.is_empty():
		_card.add_child(LobbyKit.title("Nothing here yet", 24))
		_card.add_child(LobbyKit.wrapped(UiKit.label("Pick something from your bag. Missions, chests and the shop have more.", 18, UiKit.MUTED)))
		_why.visible = false
		return
	var worn := Profile.equipped(LobbyItems.slot_of(item))
	var top := LobbyKit.row(10)
	top.add_child(LobbyItems.icon(item, 60))
	var names := LobbyKit.column(0)
	LobbyKit.grow(names)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_child(LobbyKit.wrapped(LobbyKit.title(GameData.items()[item.id].name, 23)))
	names.add_child(UiKit.label(LobbyItems.grade(item), 17, LobbyItems.rarity_ink(item)))
	top.add_child(names)
	_card.add_child(top)
	_card.add_child(_verdict(item))
	var lines := LobbyItems.stat_lines(item, null if _wears(item) else worn)
	for line in lines:
		_stats.add_child(line)
	if lines.is_empty():
		_stats.add_child(UiKit.label("No bonuses.", 18))
	if Stats.likes(Profile.data["class"], item):
		_stats.add_child(_signed("heart", UiKit.CORAL, "Your class loves this: 10% more damage, already counted.", UiKit.MUTED, UiKit.SMALL))
	_stats.add_child(LobbyKit.wrapped(UiKit.label(GameData.items()[item.id].text, UiKit.SMALL, UiKit.MUTED)))
	_buttons(item)

## The one line to read when you're in a hurry.
func _verdict(item: Dictionary) -> Control:
	if _wears(item):
		return _signed("check", LobbyKit.GOOD, "You wear this", UiKit.INK, 19)
	if Profile.better(item):
		return _signed("up", LobbyKit.GOOD, "Stronger for you", LobbyKit.GOOD, 19)
	if Profile.gain(item) < 0.95:
		return _signed("down", LobbyKit.BAD, "Weaker than yours", LobbyKit.BAD, 19)
	return _signed("minus", UiKit.MUTED, "About as good as yours", UiKit.MUTED, 19)

func _signed(glyph: String, tint: Color, words: String, ink: Color, size_px: int) -> Control:
	var line := LobbyKit.row(7)
	line.add_child(LobbyGlyph.new(glyph, 18, tint))
	line.add_child(LobbyKit.wrapped(UiKit.label(words, size_px, ink)))
	return line

func _buttons(item: Dictionary) -> void:
	var slot := LobbyItems.slot_of(item)
	var on := _wears(item)
	var kept := Profile.is_kept(item)
	LobbyKit.recolor(_keep, UiKit.GOLD if kept else UiKit.SAND)
	# What you wear can't be sold, so its place is free for hiding it.
	_sell.visible = not on
	_show_it.visible = on and slot != "weapon"
	if _show_it.visible:
		_show_button(Profile.data.look.hide[slot])
	_equip.text = "Take off" if on and slot != "weapon" else "In use" if on else "Equip"
	LobbyKit.enable(_equip, not (on and slot == "weapon"))
	LobbyKit.recolor(_equip, UiKit.SAND if on else UiKit.TEAL)
	_equip.set_meta("sfx", "ui_back" if on else "ui_equip")
	var users := []
	for i in Profile.BUILDS:
		if item.uid in Profile.data.builds[i].equip.values():
			users.append(LobbyBuild.shown_name(i))
	_sell.disabled = kept or not users.is_empty()
	_sell.text = LobbyKit.t("Sell: %d") % Stats.sell_value(item)
	if on:
		_sure = false
	elif kept:
		_why.text = "Kept, so it can't be sold."
	elif users:
		_why.text = LobbyKit.t("Used in %s, so it can't be sold.") % ", ".join(users)
	elif _sure:
		_sell.text = "Really sell"
		_why.text = LobbyKit.t("%s things are rare. Sell for %d gold?") % [LobbyKit.t(GameData.rarity(item.rarity).name), Stats.sell_value(item)]
	_why.visible = _why.text != ""
	LobbyKit.recolor(_sell, UiKit.CORAL if _sure else UiKit.SAND)
	_sell.set_meta("sfx", "ui_click" if item.rarity >= 2 and not _sure else "ui_sell")

func _show_button(hidden: bool) -> void:
	LobbyKit.clear(_show_it)
	var line := LobbyKit.row(6)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(LobbyGlyph.new("eye_off" if hidden else "eye", 24))
	line.add_child(LobbyKit.title("Hidden" if hidden else "Shown", 19))
	_show_it.tooltip_text = "Hidden on my toy" if hidden else "Shown on my toy"
	LobbyKit.fill(_show_it, line, Vector4(6, 2, 6, 7))

func _equip_picked() -> void:
	var item := Profile.find(_picked)
	if item.is_empty():
		return
	var slot := LobbyItems.slot_of(item)
	if _wears(item):
		Profile.unequip(slot)
	else:
		lobby.stage.try_on({})
		Profile.seen(_picked)
		Profile.equip(_picked)
		Sound.play("ui_equip")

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

## Sells everything you don't need in one go, after showing it.
class TidyUp extends LobbyPopup:
	const UP_TO := [["0", "Plain"], ["1", "+ Polished"], ["2", "+ Gilded"]]
	const SHOWN := 16
	static var _last := "1"      # the next time starts where you left it
	var _chips := LobbyKit.Chips.new(UP_TO, _last, 20, true)
	var _sum := LobbyKit.title("", 24)
	var _things := HFlowContainer.new()
	var _more := UiKit.label("", UiKit.BODY, UiKit.MUTED)
	var _go: Button

	func _init() -> void:
		super("Tidy up", 620)
		body.add_child(_chips)
		body.add_child(_sum)
		_things.alignment = FlowContainer.ALIGNMENT_CENTER
		_things.add_theme_constant_override("h_separation", 8)
		_things.add_theme_constant_override("v_separation", 8)
		body.add_child(_things)
		var safe := LobbyKit.wrapped(UiKit.label("Things you keep, wear or would be stronger with always stay.", UiKit.BODY, UiKit.MUTED))
		body.add_child(_more)
		body.add_child(safe)
		for l: Label in [_sum, _more, safe]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_go = buttons([["Not now", UiKit.SAND, "ui_back", null], ["Sell", UiKit.CORAL, "ui_sell", func(): Profile.sell_many(_list().map(func(i): return i.uid))]])[1]
		_chips.picked.connect(func(id): _last = id; _show())
		_show()

	func _list() -> Array: return LobbyItems.sorted(Profile.sellable(int(_chips.chosen)))

	func _show() -> void:
		var list := _list()
		var gold := 0
		for item in list:
			gold += Stats.sell_value(item)
		_sum.text = LobbyKit.t("%d things for %d gold") % [list.size(), gold] if list else LobbyKit.t("Nothing to sell here")
		LobbyKit.clear(_things)
		for item in list.slice(0, SHOWN):
			_things.add_child(LobbyItems.icon(item, 58))
		_more.visible = list.size() > SHOWN
		_more.text = LobbyKit.t("and %d more") % (list.size() - SHOWN)
		LobbyKit.enable(_go, not list.is_empty())
