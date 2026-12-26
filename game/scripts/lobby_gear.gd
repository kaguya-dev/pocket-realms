class_name LobbyGear
extends LobbyPage
## Your gear, as in a toy shop: what you wear hangs in packs at the top, the bag is a rack of little
## shelves, and a tag at the side says whether something is better. Two more corners of the page are the
## fusing bench (GearBench) and swapping with friends (GearSwap).

const COLUMNS := 5
const CELL := 68.0
const NOTHING := {"weapon": "No weapon yet", "hat": "No hat yet", "armor": "No armour yet", "charm": "No charm yet"}
const CORNERS := [["bag", "Bag", "bag"], ["bench", "Fusing", "hammer"], ["swap", "Swapping", "swap"]]

var corner := "bag"
var bench := GearBench.new()
var swap := GearSwap.new()

var _corners := {}            # id -> SignedButton
var _slots := {}              # slot -> Pack; they also filter the bag
var _filter := ""
var _count: Label
var _tidy: Button
var _grid := GridContainer.new()
var _scroll := ScrollContainer.new()
var _cells: Array = []
var _order: Array = []        # uids as they lie in the grid; things don't jump around while you look
var _shown := ""              # what the grid was built from
var _picked := ""             # uid
var _halves := LobbyKit.row(14)
var _card := LobbyKit.column(6)
var _stats := LobbyKit.column(4)
var _keep: Button
var _equip: Button
var _sell: Button
var _asked := 1                         # up to this rarity you said yes once, until you leave the page
var _raise: LobbyKit.SignedButton        # up to your own level, for gold
var _raise_at: Node               # where it stands while there is more to do
var _actions: HBoxContainer
var _why: Label
var _sure := false
var _show_it: Button

func build_page() -> void:
	var stack := LobbyKit.column(10)
	tray.add_child(stack)
	var top: BoxContainer = LobbyKit.row(10)
	stack.add_child(top)
	for entry in CORNERS:
		var b := LobbyKit.SignedButton.new(entry[2], entry[1], UiKit.SAND, 20)
		if is_short():
			b.words = ""
			b._line.custom_minimum_size.x = LobbyKit.tap(64) - 28.0      # wide enough for a thumb
			b.tooltip_text = entry[1]
		else:
			LobbyKit.grow(b)
		b.pressed.connect(show_corner.bind(entry[0]))
		top.add_child(b)
		_corners[entry[0]] = b
	var packs := top
	if not is_short():             # a tall screen has room for a rail of its own
		packs = LobbyKit.row(12)
		stack.add_child(packs)
	for slot: String in Profile.SLOTS:
		var pack := Pack.new(slot, is_short())
		pack.pressed.connect(_pick_slot.bind(slot))
		packs.add_child(pack)
		_slots[slot] = pack
	_halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_halves)
	_halves.add_child(_bag())
	_halves.add_child(_about())
	for other: Control in [bench, swap]:
		other.size_flags_vertical = Control.SIZE_EXPAND_FILL
		other.visible = false
		stack.add_child(other)
	bench.fused.connect(func(_item): lobby.stage.cheer(int(lobby.mine().get("slot", 0))))
	bench.look_at.connect(func(uid): show_corner("bag"); pick(uid))

func show_corner(id: String) -> void:
	corner = id
	_halves.visible = id == "bag"
	bench.visible = id == "bench"
	swap.visible = id == "swap"
	for slot in _slots:
		_slots[slot].visible = id == "bag"
	for key in _corners:
		LobbyKit.recolor(_corners[key], UiKit.GOLD if key == id else UiKit.SAND)
	if id != "bag":
		lobby.stage.try_on({})
	refresh()
	if lobby.page == "gear":
		lobby._fill_footer()
	if lobby._popup == null and is_visible_in_tree():
		var first := first_focus()
		if first:
			first.grab_focus.call_deferred(true)

func _bag() -> Control:
	var left := LobbyKit.column(8)
	var rack := LobbyKit.board(LobbyKit.DARK_OAK, 6, 18)
	rack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(rack)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_scroll.custom_minimum_size.x = COLUMNS * CELL + (COLUMNS - 1) * 8 + 38
	_scroll.follow_focus = true
	rack.add_child(_scroll)
	var inset := Shelves.new()               # room for rings and for buttons that swell
	for side in ["left", "top", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 8)
	_scroll.add_child(inset)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 16)
	inset.add_child(_grid)
	var line := LobbyKit.row(12)
	left.add_child(line)
	line.add_child(LobbyGlyph.new("bag", 22, UiKit.CREAM))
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
	clear.add_theme_constant_override("margin_left", 6 if is_short() else 0)
	clear.add_theme_constant_override("margin_bottom", 6)
	LobbyKit.grow(clear)
	var lines := LobbyKit.column(8)
	clear.add_child(lines)
	lines.add_child(_stats)
	window.add_child(clear)
	_why = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, UiKit.MUTED))
	right.add_child(_why)
	_raise = LobbyKit.SignedButton.new("up", "Raise", UiKit.SAND, 18, "ui_equip")
	_raise.pressed.connect(func():
		if Profile.raise(_picked):
			refresh())
	(lines if is_short() else right).add_child(_raise)      # a low screen needs the room for the numbers
	_raise_at = _raise.get_parent()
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
	_actions = actions
	for b in [_keep, _show_it, _sell, _equip]:
		b.custom_minimum_size.y = LobbyKit.tap(58)
		if b != _keep:
			LobbyKit.grow(b)
		actions.add_child(b)
	return sheet

func opened() -> void:
	_picked = Profile.build().equip.weapon if Profile.find(_picked).is_empty() else _picked
	_sure = false
	_asked = 1
	_order.clear()
	show_corner("bag" if corner != "swap" or Bots.people().size() < 2 else corner)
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
	if corner != "bag":
		return bench.first_focus() if corner == "bench" else swap.first_focus()
	if _cells and _wears(Profile.find(_picked)) and (_cells[0].better or _cells[0].fresh):
		return _cells[0]
	for cell in _cells:
		if cell.item.uid == _picked:
			return cell
	return _slots.weapon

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

func prompts() -> Array: return [["keep", "Keep"], ["tidy", "Tidy up"]] if corner == "bag" else []

func shortcut(what: String) -> bool:
	if corner != "bag":
		return false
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
	bench.refresh()
	swap.refresh()
	for slot in _slots:
		_slots[slot].show_item(Profile.equipped(slot), _filter == slot)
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
			var cell := LobbyItems.Cell.new(known[uid], CELL)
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
	var price := Profile.raise_price(item)
	_raise.visible = price > 0
	_raise.words = LobbyKit.t("Raise to level %d: %d gold") % [Profile.data.level, price]
	LobbyKit.enable(_raise, Profile.data.gold >= price)
	_why.text = ""
	if item.is_empty():
		_card.add_child(LobbyKit.title("Nothing here yet", 24))
		_card.add_child(LobbyKit.wrapped(UiKit.label("Pick something from your bag. Missions, chests and the shop have more.", 18, UiKit.MUTED)))
		_why.visible = false
		return
	var worn := Profile.equipped(LobbyItems.slot_of(item))
	var top := LobbyKit.row(10)
	top.add_child(LobbyItems.icon(item, 60 if is_short() else 78))
	var names := LobbyKit.column(0)
	LobbyKit.grow(names)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_child(LobbyKit.wrapped(LobbyKit.title(GameData.items()[item.id].name, 24)))
	names.add_child(UiKit.label(LobbyItems.grade(item), 17, LobbyItems.rarity_ink(item)))
	top.add_child(names)
	_card.add_child(top)
	_card.add_child(_verdict(item))
	if LobbyItems.slot_of(item) == "weapon":
		_stats.add_child(GearLines.damage_sign(item))
	var lines := GearLines.rows(item, null if _wears(item) else worn)
	for line in lines:
		_stats.add_child(line)
	if lines.is_empty():
		_stats.add_child(UiKit.label("No bonuses.", 18))
	var over: int = int(item.level) - Profile.data.level
	if over > 0 and not Stats.too_high(item, Profile.data.level):
		_stats.add_child(_signed("down", LobbyKit.BAD, LobbyKit.t("Made for level %d. Until then it gives you %d%% less, already counted.") % [item.level, over * 20], LobbyKit.BAD, UiKit.SMALL))
	if Stats.likes(Profile.data["class"], item):
		_stats.add_child(_signed("heart", UiKit.CORAL, "Your class loves this: 10% more damage, already counted.", UiKit.MUTED, UiKit.SMALL))
	if LobbyItems.slot_of(item) == "weapon":
		var big := Charge.skill(GameData.items()[item.id].moves)
		_stats.add_child(LobbyKit.wrapped(UiKit.label("%s: %s. %s" % [LobbyKit.t("Hold attack"), LobbyKit.t(big.name), LobbyKit.t(big.text)], UiKit.SMALL)))
	if item.get("traded", false):
		_stats.add_child(_signed("swap", Color("6a5ac0"), "From a friend, so it can't be swapped again.", UiKit.MUTED, UiKit.SMALL))
	_stats.add_child(LobbyKit.wrapped(UiKit.label(GameData.items()[item.id].text, UiKit.SMALL, UiKit.MUTED)))
	_buttons(item)

## The one line to read when you're in a hurry.
func _verdict(item: Dictionary) -> Control:
	if _wears(item):
		return Verdict.new("check", Color("5b8fc9"), "You wear this")
	if Stats.too_high(item, Profile.data.level):
		return Verdict.new("lock", Color("9c8fb0"), LobbyKit.t("You can wear this from level %d") % (int(item.level) - Stats.REACH))
	if Profile.later(item):
		return Verdict.new("up", Color("8f7fe0"), LobbyKit.t("Stronger for you from level %d") % item.level)
	if Profile.better(item):
		return Verdict.new("up", Color("4cae57"), "Stronger for you")
	if Profile.gain(item) < 0.95:
		return Verdict.new("down", Color("e0604f"), "Weaker than yours")
	return Verdict.new("minus", Color("b39a80"), "About as good as yours")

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
	# The weapon in your hand can't be taken off: raising it is all there is to do.
	_equip.visible = not (on and slot == "weapon")
	var beside: Node = _raise_at if _equip.visible else _actions
	if _raise.get_parent() != beside:
		_raise.reparent(beside, false)
	if beside == _actions:
		_raise.words = LobbyKit.t("To level %d: %d gold") % [Profile.data.level, Profile.raise_price(item)]
	LobbyKit.grow(_raise)
	_raise.custom_minimum_size.y = LobbyKit.tap(58 if beside == _actions else 44)
	_equip.text = "Take off" if on else "Equip"
	LobbyKit.enable(_equip, (on or not Stats.too_high(item, Profile.data.level)))
	LobbyKit.recolor(_equip, UiKit.SAND if on else UiKit.TEAL)
	_equip.set_meta("sfx", "ui_back" if on else "ui_equip")
	var users := []
	for i in Profile.BUILDS:
		if item.uid in Profile.data.builds[i].equip.values():
			users.append(LobbyBuild.shown_name(i))
	var promised := Profile.is_promised(item.uid)
	_sell.disabled = kept or promised or not users.is_empty()
	if promised:
		LobbyKit.enable(_equip, false)
	_sell.text = LobbyKit.t("Sell: %d") % Stats.sell_value(item)
	if on:
		_sure = false
	elif promised:
		_why.text = "Locked: a swap with it stopped halfway. It ends by itself when you meet that host again."
	elif kept:
		_why.text = "Kept, so it can't be sold."
	elif users:
		_why.text = LobbyKit.t("Used in %s, so it can't be sold.") % ", ".join(users)
	elif _sure:
		_sell.text = "Really sell"
		_why.text = LobbyKit.t("%s things are rare. Sell for %d gold?") % [LobbyKit.t(GameData.rarity(item.rarity).name), Stats.sell_value(item)]
	_why.visible = _why.text != ""
	LobbyKit.recolor(_sell, UiKit.CORAL if _sure else UiKit.SAND)
	_sell.set_meta("sfx", "ui_click" if item.rarity >= 2 and item.rarity > _asked and not _sure else "ui_sell")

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
	if item.rarity >= 2 and item.rarity > _asked and not _sure:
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
	if item.rarity < 3:
		_asked = maxi(_asked, item.rarity)
	Profile.sell(sold)
	_try_picked()

## A toy pack on a rail: what you wear in one place, or an empty window.
class Pack extends Button:
	const COLORS := {"weapon": "ff8a65", "hat": "f0709f", "armor": "4f9fe0", "charm": "8fcf5a"}
	var _slot := ""
	var _small := false
	var _chosen := false
	var _icon := CenterContainer.new()
	var _name := LobbyKit.wrapped(UiKit.label("", UiKit.SMALL))

	func _init(slot: String, small: bool) -> void:
		_slot = slot
		_small = small
		custom_minimum_size = Vector2(74, LobbyKit.tap(64)) if small else Vector2(0, 96)
		LobbyKit.grow(self)
		tooltip_text = LobbyItems.SLOT_NAMES[slot]
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(14))
		material = LobbyKit.surface("paper")
		UiKit.juice(self)
		if small:
			LobbyKit.fill(self, _icon, Vector4(4, 4, 4, 9))
			return
		var line := LobbyKit.row(6)
		line.add_child(_icon)
		_name.add_theme_constant_override("line_spacing", -4)
		_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_name.max_lines_visible = 3
		line.add_child(_name)
		LobbyKit.fill(self, line, Vector4(8, 27, 6, 8))

	func show_item(item: Dictionary, chosen: bool) -> void:
		_chosen = chosen
		LobbyKit.clear(_icon)
		_icon.add_child(LobbyItems.icon(item, 48 if _small else 54))
		_name.text = GameData.items()[item.id].name if item else NOTHING[_slot]
		_name.add_theme_color_override("font_color", UiKit.INK if item else UiKit.MUTED)
		queue_redraw()

	func _draw() -> void:
		var color := Color(COLORS[_slot])
		if _chosen:
			draw_style_box(UiKit.block(UiKit.GOLD, 18, 0, 4), Rect2(Vector2(-4, -4), size + Vector2(8, 8)))
		draw_style_box(UiKit.block(LobbyKit.PAPER, 13, 0, 7), Rect2(Vector2.ZERO, size))
		if _small:
			return
		# The coloured strip with the hole it hangs from.
		var strip := HudArt.rounded(Rect2(4, 4, size.x - 8, 20), 8)
		HudArt.fill(get_canvas_item(), strip, color)
		var word := tr(LobbyItems.SLOT_NAMES[_slot])
		draw_string_outline(UiKit.title_font(), Vector2(12, 20), word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL, 6, UiKit.INK)
		draw_string(UiKit.title_font(), Vector2(12, 20), word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL, Color.WHITE)
		HudArt.fill(get_canvas_item(), HudArt.rounded(Rect2(size.x - 34, 9, 22, 9), 4.5), UiKit.INK)

## Draws a board under every row of the bag.
class Shelves extends MarginContainer:
	func _draw() -> void:
		var y := 8.0 + CELL
		while y < maxf(size.y, get_parent_control().size.y):
			draw_rect(Rect2(0, y - CELL - 6.0, size.x, CELL + 6.0), Color("7a4527"))
			draw_rect(Rect2(0, y, size.x, 8), Color("d9964f"))
			draw_rect(Rect2(0, y + 6.0, size.x, 3), UiKit.INK)
			y += CELL + 16.0

## A ribbon across the tag: the one thing to read when you're in a hurry.
class Verdict extends Control:
	var _glyph := ""
	var _color: Color
	var _words := ""

	func _init(glyph: String, color: Color, words: String) -> void:
		_glyph = glyph
		_color = color
		_words = words
		custom_minimum_size = Vector2(0, 36)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ci := get_canvas_item()
		var box := Rect2(-10, 2, size.x + 20, 30)
		var fold := PackedVector2Array([Vector2(box.position.x, 2), Vector2(box.end.x, 2), Vector2(box.end.x - 9, 17), Vector2(box.end.x, 32), Vector2(box.position.x, 32), Vector2(box.position.x + 9, 17)])
		HudArt.fill(ci, HudArt.grown(fold, 3.5), UiKit.INK)
		HudArt.fill(ci, fold, _color)
		var font := UiKit.title_font()
		var text := tr(_words)
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var x := (size.x - wide - 26.0) / 2.0
		LobbyGlyph.paint(self, _glyph, Rect2(x, 8, 19, 19), Color.WHITE)
		draw_string_outline(font, Vector2(x + 26, 24), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 7, UiKit.INK)
		draw_string(font, Vector2(x + 26, 24), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)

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
