class_name GearSwap
extends VBoxContainer
## Who is here to swap with, how many swaps are left, and the rules in a few words.

var _tickets := Tickets.new()
var _left := LobbyKit.wrapped(LobbyKit.title("", 24))
var _friends := LobbyKit.column(8)
var _half := LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, LobbyKit.BAD))
var _shown := ""

func _init() -> void:
	add_theme_constant_override("separation", 12)
	var top := LobbyKit.paper(Color("ffe39a"), 14)
	add_child(top)
	var line := LobbyKit.row(16)
	top.add_child(line)
	line.add_child(LobbyKit.centered(_tickets))
	var words := LobbyKit.column(2)
	LobbyKit.grow(words)
	line.add_child(words)
	words.add_child(_left)
	words.add_child(LobbyKit.wrapped(UiKit.label("Two swaps after every mission you win, for all your toys together.", UiKit.SMALL, UiKit.MUTED)))
	words.add_child(_half)
	var middle := LobbyKit.row(14)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(middle)
	var window := ScrollContainer.new()
	window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.follow_focus = true
	LobbyKit.grow(window)
	window.size_flags_stretch_ratio = 1.5
	middle.add_child(window)
	var inset := MarginContainer.new()
	LobbyKit.grow(inset)
	for side in ["left", "top", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 6)
	window.add_child(inset)
	inset.add_child(_friends)
	var rules := LobbyKit.paper()
	LobbyKit.grow(rules)
	rules.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	middle.add_child(rules)
	var list := LobbyKit.column(9)
	rules.add_child(list)
	list.add_child(LobbyKit.title("How it works", 22))
	for rule in [["swap", "One thing for one thing."], ["star", "Both have the same colour, and levels at most 3 apart."], ["check", "Both of you say yes to exactly what you see."], ["lock", "What came from a friend stays with you."]]:
		var row := LobbyKit.row(9)
		row.add_child(LobbyGlyph.new(rule[0], 20, Color("6a5ac0")))
		row.add_child(LobbyKit.wrapped(UiKit.label(rule[1], UiKit.SMALL)))
		list.add_child(row)

func refresh() -> void:
	if not is_visible_in_tree():
		return
	var many := Profile.trades_left()
	_tickets.left = many
	_left.text = ["No swaps left. Win a mission first.", "1 swap left", "2 swaps left"][clampi(many, 0, 2)]
	var waiting: Dictionary = Profile.account.trading
	_half.visible = not waiting.is_empty() and Trade.deal.is_empty()
	_half.text = "A swap stopped halfway. It ends by itself when you meet that host again; until then your thing is locked."
	var others := Net.players.keys().filter(func(id): return id != Net.my_id())
	var now := str([many, others.map(func(id): return [Net.players[id].name, Net.players[id].loadout["class"], Net.players[id].loadout.level])])
	if now == _shown:
		return
	_shown = now
	LobbyKit.clear(_friends)
	if others.is_empty():
		var sheet := LobbyKit.paper()
		var words := LobbyKit.wrapped(UiKit.label("Nobody to swap with yet. Friends on your Wi-Fi can join this party.", UiKit.BODY))
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sheet.add_child(words)
		_friends.add_child(sheet)
	for id in others:
		_friends.add_child(_friend(id, many > 0))

func _friend(id: int, can: bool) -> Control:
	var who: Dictionary = Net.players[id]
	var sheet := LobbyKit.paper(LobbyKit.PAPER.lerp(GameData.SLOT_COLORS[int(who.slot)], 0.3), 9)
	var line := LobbyKit.row(10)
	sheet.add_child(line)
	line.add_child(LobbyKit.centered(IconView.new("class", who.loadout["class"], 52)))
	var words := LobbyKit.column(-2)
	LobbyKit.grow(words)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(LobbyKit.trimmed(LobbyKit.as_is(LobbyKit.title(who.name, 21))))
	words.add_child(UiKit.label(LobbyKit.t("Level %d") % int(who.loadout.level), UiKit.SMALL))
	line.add_child(words)
	var ask := LobbyKit.SignedButton.new("swap", "Swap", UiKit.TEAL, 20)
	ask.custom_minimum_size.y = LobbyKit.tap(54)
	ask.disabled = not can
	ask.pressed.connect(func(): Trade.ask(id))
	line.add_child(ask)
	return sheet

func first_focus() -> Control:
	for b: Button in _friends.find_children("*", "Button", true, false):
		if not b.disabled:
			return b
	return null

## Two paper tickets; a used one is torn.
class Tickets extends Control:
	var left := 2:
		set(value): left = value; queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(150, 58)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 2:
			var there := i < left
			draw_set_transform(Vector2(40 + i * 70, 29), -0.12 + i * 0.2, Vector2.ONE)
			var shape := PackedVector2Array([Vector2(-31, -18), Vector2(31, -18), Vector2(31, -6), Vector2(26, 0), Vector2(31, 6), Vector2(31, 18), Vector2(-31, 18), Vector2(-31, 6), Vector2(-26, 0), Vector2(-31, -6)]) if there \
				else PackedVector2Array([Vector2(-31, -18), Vector2(4, -18), Vector2(-2, -9), Vector2(6, -2), Vector2(-3, 7), Vector2(3, 18), Vector2(-31, 18), Vector2(-31, 6), Vector2(-26, 0), Vector2(-31, -6)])
			var ci := get_canvas_item()
			HudArt.fill(ci, HudArt.grown(shape, 3.5), UiKit.INK if there else Color(UiKit.INK, 0.35))
			HudArt.fill(ci, shape, Color("8f7fe0") if there else Color("d8c99a"))
			if there:
				LobbyGlyph.paint(self, "swap", Rect2(-13, -13, 26, 26), Color.WHITE)
		draw_set_transform_matrix(Transform2D.IDENTITY)
