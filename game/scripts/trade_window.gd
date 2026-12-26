class_name TradeWindow
extends LobbyPopup
## The table between two friends: your bag at the side, what you give, what you get, and a big yes.

const CELL := 68.0

var _grid := GridContainer.new()
var _cells: Array = []
var _tell := LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, UiKit.MUTED))
var _mine := Side.new()
var _theirs := Side.new()
var _state := LobbyKit.wrapped(LobbyKit.title("", 19))
var _yes: Button
var _stop: Button
var _said := ""                  # why the last thing pressed can't go on the table

func _init() -> void:
	super(LobbyKit.t("Swap with %s") % Trade.deal.name, 0.0)

func _ready() -> void:
	var narrow := get_viewport_rect().size.x < 1200.0
	var halves := LobbyKit.row(16)
	body.add_child(halves)
	var left := LobbyKit.column(6)
	halves.add_child(left)
	left.add_child(LobbyKit.title("Your bag", 21))
	var rack := LobbyKit.board(LobbyKit.DARK_OAK, 6, 16)
	left.add_child(rack)
	var window := ScrollContainer.new()
	var columns := 3 if get_viewport_rect().size.x < 1400.0 else 4      # words on the other side need the room more
	window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	window.follow_focus = true
	window.custom_minimum_size = Vector2(columns * (CELL + 8) + 34, clampf(get_viewport_rect().size.y - 400.0, 172.0, 300.0))
	rack.add_child(window)
	var inset := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 8)
	window.add_child(inset)
	_grid.columns = columns
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	inset.add_child(_grid)
	_tell.custom_minimum_size = Vector2(columns * (CELL + 8) + 34, 44)
	left.add_child(_tell)
	for item in _sorted():
		var cell := LobbyItems.Cell.new(item, CELL)
		cell.pressed.connect(_press.bind(item.uid))
		_grid.add_child(cell)
		_cells.append(cell)
	var wide := 314.0 if narrow else 340.0
	for pair in [[_mine, "You give"], [_theirs, "You get"]]:
		pair[0].custom_minimum_size.x = wide
		pair[0].setup(pair[1])
		halves.add_child(pair[0])
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_state)
	bar.visible = true
	_stop = LobbyKit.button("Stop", UiKit.SAND, 24, "ui_back")
	_stop.pressed.connect(close)
	_yes = LobbyKit.go_button("Agree", 24, "ui_ready")
	_yes.pressed.connect(func(): Trade.agree(not Trade.deal.get("yes", false)))
	for b in [_stop, _yes]:
		LobbyKit.grow(b)
		b.custom_minimum_size.y = LobbyKit.tap(58)
		bar.add_child(b)
	refresh()
	if _cells:
		_cells[0].grab_focus.call_deferred(true)

## What can be swapped comes first.
func _sorted() -> Array:
	var list := LobbyItems.sorted(Profile.data.bag)
	return list.filter(func(i): return why_not(i) == "") + list.filter(func(i): return why_not(i) != "")

## Why this can't be swapped at all, in plain words, or "".
static func why_not(item: Dictionary) -> String:
	if Profile.is_promised(item.uid):
		return LobbyKit.t("It is still locked in another swap.")
	if item.get("traded", false):
		return LobbyKit.t("It came from a friend, so it stays with you.")
	if Profile.is_kept(item):
		return LobbyKit.t("You marked it to keep.")
	var users := []
	for i in Profile.BUILDS:
		if item.uid in Profile.data.builds[i].equip.values():
			users.append(LobbyBuild.shown_name(i))
	return LobbyKit.t("You wear it in %s.") % ", ".join(users) if users else ""

## Why these two can't be swapped for each other, or "".
static func unfair(mine: Dictionary, theirs: Dictionary) -> String:
	if mine.is_empty() or theirs.is_empty() or Profile.fair_trade(mine, theirs):
		return ""
	if mine.rarity != theirs.rarity:
		return LobbyKit.t("One is %s and the other %s. Both have to be the same.") % [LobbyKit.t(GameData.rarity(mine.rarity).name), LobbyKit.t(GameData.rarity(theirs.rarity).name)]
	return LobbyKit.t("Levels %d and %d are more than 3 apart.") % [mine.level, theirs.level]

func _press(uid: String) -> void:
	var item := Profile.find(uid)
	if item.is_empty() or Trade.deal.is_empty() or Trade.deal.closing:
		return
	var why := why_not(item)
	if why != "":
		_said = LobbyKit.t(GameData.items()[item.id].name) + ": " + why
		Sound.play("ui_error")
	else:
		_said = ""
		Trade.put("" if Trade.deal.mine.get("uid", "") == uid else uid)
	refresh()

func refresh() -> void:
	var d: Dictionary = Trade.deal
	if d.is_empty() or _yes == null:
		return
	for cell in _cells:
		var item := Profile.find(cell.item.uid)
		cell.visible = not item.is_empty()
		if item.is_empty():
			continue
		cell.chosen = d.mine.get("uid", "") == item.uid
		cell.mark(Profile.is_equipped_anywhere(item.uid), false)
		var no := why_not(item) != "" or unfair(item, d.theirs) != ""
		cell.modulate = Color(1, 1, 1, 0.42) if no and not d.closing else Color.WHITE
	_mine.show_item(d.mine, d.yes, null)
	_theirs.show_item(d.theirs, d.they_yes, Profile.equipped(LobbyItems.slot_of(d.theirs)) if d.theirs else null)
	_tell.text = _said if _said != "" else "Pick one thing to give. Pale ones can't be swapped now; press one to see why."
	var problem := unfair(d.mine, d.theirs)
	if _said == "" and problem == "" and d.theirs and d.mine.is_empty():
		_tell.text = LobbyKit.t("%s offers something %s of level %d. Yours has to be close to that.") % [d.name, LobbyKit.t(GameData.rarity(d.theirs.rarity).name), d.theirs.level]
	var both: bool = not d.mine.is_empty() and not d.theirs.is_empty()
	_state.add_theme_color_override("font_color", LobbyKit.BAD if problem != "" else UiKit.INK)
	_state.text = problem if problem != "" else LobbyKit.t("Swapping...") if d.closing else LobbyKit.t("Put your thing on the table.") if d.mine.is_empty() \
		else LobbyKit.t("%s is still choosing.") % d.name if d.theirs.is_empty() else LobbyKit.t("Waiting for %s to agree.") % d.name if d.yes else LobbyKit.t("%s agrees. You too?") % d.name if d.they_yes else LobbyKit.t("Both agree, and it is done. It can't be undone.")
	LobbyKit.enable(_yes, both and problem == "" and not d.closing)
	_yes.text = "Wait" if d.yes and not d.closing else "Agree"
	_stop.disabled = d.closing

## One side of the table: a thing, what it does, and a stamp when its owner agrees.
class Side extends PanelContainer:
	var _thing := LobbyKit.column(4)
	var _stamp := Stamp.new()

	func _init() -> void:
		var style := UiKit.block(Color("f7e3b4"), 14, 11, 6)
		add_theme_stylebox_override("panel", style)
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		LobbyKit.grow(self)

	func setup(title: String) -> void:
		var stack := LobbyKit.column(6)
		add_child(stack)
		var line := LobbyKit.row(6)
		stack.add_child(line)
		line.add_child(LobbyKit.wrapped(LobbyKit.title(title, 21)))
		line.add_child(_stamp)
		var window := ScrollContainer.new()
		window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		window.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var clear := MarginContainer.new()       # keeps numbers clear of the scroll bar
		clear.add_theme_constant_override("margin_right", 9)
		LobbyKit.grow(clear)
		clear.add_child(_thing)
		window.add_child(clear)
		stack.add_child(window)

	func show_item(item: Dictionary, yes: bool, against: Variant) -> void:
		_stamp.on = yes
		LobbyKit.clear(_thing)
		if item.is_empty():
			_thing.add_child(LobbyItems.icon({}, 84))
			var words := LobbyKit.wrapped(UiKit.label("Nothing yet", UiKit.BODY, UiKit.MUTED))
			words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_thing.add_child(words)
			return
		var short := get_viewport_rect().size.y <= 640.0
		var top: BoxContainer = LobbyKit.row(6) if short else LobbyKit.column(4)      # a phone has no room for a big picture
		top.add_child(LobbyItems.icon(item, 50 if short else 84))
		var names := LobbyKit.column(0)
		LobbyKit.grow(names)
		names.alignment = BoxContainer.ALIGNMENT_CENTER
		top.add_child(names)
		_thing.add_child(top)
		for l: Label in [LobbyKit.wrapped(LobbyKit.title(GameData.items()[item.id].name, 20)), UiKit.label(LobbyItems.grade(item), UiKit.SMALL, LobbyItems.rarity_ink(item))]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if short else HORIZONTAL_ALIGNMENT_CENTER
			names.add_child(l)
		for row in GearLines.rows(item, against, UiKit.SMALL):
			_thing.add_child(row)

class Stamp extends Control:
	var on := false:
		set(value):
			if value and not on and is_inside_tree():
				UiKit.pop_in(self)
			on = value
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(34, 34)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(size / 2, 16, UiKit.INK if on else Color(UiKit.INK, 0.25), true, -1, true)
		draw_circle(size / 2, 12.5, Color("4cae57") if on else Color("e8d3a4"), true, -1, true)
		if on:
			LobbyGlyph.paint(self, "check", Rect2(size / 2 - Vector2.ONE * 9, Vector2.ONE * 18), Color.WHITE)
