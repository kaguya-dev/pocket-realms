class_name LobbyPaths
extends HBoxContainer
## The road to level 50: every ten levels a toy chooses one of two class paths, and on the way it finds
## gifts (LatePerks.GIFTS). Shown in two halves, or the words would get too small.

var lobby: Node
var cards := {}               ## "10/paladin" -> Choice
var _stops := {}              # level -> Stop
var _class := ""
var _level := 0
var _short := false
var _far := false             # the second half: level 40, 50 and the gifts
var _gifts := LobbyKit.column(5)
var _back: Button
var _on: Button

func setup(the_lobby: Node, short: bool) -> void:
	lobby = the_lobby
	_short = short
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	LobbyKit.grow(self)
	_back = _turn("left", "Back to level 10", false)
	for at in Stats.SPEC_LEVELS:
		var column := LobbyKit.column(6)
		LobbyKit.grow(column)
		column.custom_minimum_size.x = 100
		add_child(column)
		var stop := Stop.new(at, 46.0 if short else 78.0)
		column.add_child(stop)
		_stops[at] = {"stop": stop, "column": column}
	LobbyKit.grow(_gifts)
	_gifts.custom_minimum_size.x = 100
	_gifts.size_flags_stretch_ratio = 1.15      # five of them, so wider and lower
	add_child(_gifts)
	_on = _turn("right", "On to level 50", true)
	_show_half(false)
	draw.connect(_draw_road)
	resized.connect(queue_redraw)

func _turn(glyph: String, hint: String, far: bool) -> Button:
	var b := LobbyKit.sign_button(glyph, UiKit.GOLD, LobbyKit.tap(46), hint, "ui_hover")
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func():
		_show_half(far)
		(_back if far else _on).grab_focus())
	add_child(b)
	return b

func _show_half(far: bool) -> void:
	_far = far
	_back.visible = far
	_on.visible = not far
	_gifts.visible = far
	for at in _stops:
		_stops[at].column.visible = (at > 30) == far
	queue_redraw()

func _list_gifts() -> void:
	LobbyKit.clear(_gifts)
	_gifts.add_child(LobbyKit.title("Gifts on the way", 20))
	for level: int in LatePerks.GIFTS:
		var there: bool = Profile.data.level >= level
		var sheet := LobbyKit.paper(LobbyKit.PAPER if there else Color("cbbdc6"), 4)
		sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_gifts.add_child(sheet)
		var words := LobbyKit.column(-3)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		sheet.add_child(words)
		var top := LobbyKit.row(6)
		words.add_child(top)
		top.add_child(LobbyGlyph.new("check" if there else "lock", 16, LobbyKit.GOOD if there else UiKit.INK))
		top.add_child(LobbyKit.wrapped(LobbyKit.title("%d  %s" % [level, LobbyKit.t(LatePerks.GIFTS[level].name)], 17)))
		var text := LobbyKit.wrapped(UiKit.label(LatePerks.GIFTS[level].text, UiKit.SMALL))
		text.add_theme_constant_override("line_spacing", -4)
		words.add_child(text)

func _draw_road() -> void:
	var y: float = _stops[10].stop.size.y / 2.0
	var level := float(Profile.data.level)
	var shown := _stops.keys().filter(func(at): return (at > 30) == _far)
	var xs := [_back.size.x if _far else 0.0]
	for at in shown:
		xs.append(_stops[at].column.position.x + _stops[at].column.size.x / 2.0)
	for i in shown.size():
		var start: float = shown[i] - 10.0
		var from := Vector2(xs[i], y)
		var to := Vector2(xs[i + 1], y)
		var part := clampf((level - start) / 10.0, 0.0, 1.0)
		LobbySketch.thread(self, [from, to], Color("9c8fb0"), 5.0, 14.0, 9.0)
		if part > 0.0:
			LobbySketch.thread(self, [from, from.lerp(to, part)], UiKit.GOLD, 5.0, 14.0, 9.0)
		if LatePerks.GIFTS.has(int(start) + 5):      # a parcel halfway
			var parcel := Rect2(from.lerp(to, 0.5) - Vector2(9, 9), Vector2(18, 18))
			draw_rect(parcel.grow(3.0), UiKit.INK)
			draw_rect(parcel, UiKit.TEAL if part >= 0.5 else Color("9c8fb0"))
			draw_rect(Rect2(parcel.position + Vector2(7, 0), Vector2(4, 18)), UiKit.GOLD if part >= 0.5 else UiKit.CREAM)
		if part > 0.0 and part < 1.0:      # where you are now
			var here := from.lerp(to, part)
			draw_circle(here, 11.0, UiKit.INK, true, -1, true)
			draw_circle(here, 8.0, UiKit.CORAL, true, -1, true)

func refresh() -> void:
	var cls: String = Profile.data["class"]
	var other := cls != _class
	if other:
		_class = cls
		cards.clear()
		for at in _stops:
			_fill(at, cls)
	if other or Profile.data.level != _level:
		_level = Profile.data.level
		var waiting := Profile.paths_waiting()
		_show_half(waiting[0] > 30 if waiting else Profile.data.level > 30)
	_list_gifts()
	for at in _stops:
		_stops[at].stop.refresh()
	for key in cards:
		cards[key].refresh()
	queue_redraw()

func _fill(at: int, cls: String) -> void:
	var column: Control = _stops[at].column
	for child in column.get_children().slice(1):
		column.remove_child(child)
		child.queue_free()
	var both: Dictionary = GameData.classes().get(cls, {}).get("specs", {}).get(str(at), {})
	for id in both:
		var card := Choice.new(self, at, id, both[id], _short)
		column.add_child(card)
		cards["%d/%s" % [at, id]] = card

func first_focus() -> Control:
	var waiting := Profile.paths_waiting()
	for key in cards:
		if waiting and key.begins_with("%d/" % waiting[0]):
			_show_half(waiting[0] > 30)
			return cards[key]
	var seen := cards.values().filter(func(card): return card.at > 30) if _far else cards.values()
	return seen[0] if seen else null

## What the next level brings, for the line above the page.
static func coming_up() -> String:
	var next: int = Profile.data.level + 1
	if next > Stats.MAX_LEVEL:
		return LobbyKit.t("You reached the top level!")
	if next in Stats.SPEC_LEVELS:
		return LobbyKit.t("Level %d brings %s") % [next, LobbyKit.t("a class path")]
	if LatePerks.GIFTS.has(next):
		return LobbyKit.t("Level %d brings %s") % [next, LobbyKit.t(LatePerks.GIFTS[next].name)]
	for id in GameData.abilities():      # every level brings a point, so the rarer gift is the news
		if GameData.abilities()[id].level == next and Engineer.may_carry(Profile.data["class"], id):
			return LobbyKit.t("Level %d brings %s") % [next, LobbyKit.t(GameData.abilities()[id].name)]
	return LobbyKit.t("Level %d brings %s") % [next, LobbyKit.t("a perk point")]

func press(at: int, id: String) -> void:
	var card: Control = cards["%d/%s" % [at, id]]
	var price := Profile.path_price(at)
	if Profile.data.level < at or Profile.data.specs.get(str(at)) == id:
		LobbyKit.wiggle(card)
		Sound.play("ui_error" if Profile.data.level < at else "ui_click")
	elif Profile.data.gold < price:
		LobbyKit.wiggle(card)
		Sound.play("ui_error")
		lobby.note(LobbyKit.t("You need %d more gold.") % (price - int(Profile.data.gold)))
	else:
		lobby.popup(Ceremony.new(self, at, id, price))

func choose(at: int, id: String) -> void:
	if not Profile.choose_path(at, id):
		return
	Sound.play("level_up")
	HudArt.bounce(cards["%d/%s" % [at, id]], 1.08)
	lobby.stage.cheer(int(lobby.mine().get("slot", 0)))

## The medal at the top of a stop. While a choice waits, rays turn behind it.
class Stop extends Control:
	var at := 10
	var _time := 0.0

	func _init(level: int, tall: float) -> void:
		at = level
		custom_minimum_size = Vector2(80, tall)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func waits() -> bool: return at in Profile.paths_waiting()

	func refresh() -> void:
		set_process(waits())
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		var ci := get_canvas_item()
		var c := Vector2(size.x / 2.0, size.y / 2.0 + (sin(_time * 2.4) * 2.5 if waits() else 0.0))
		var r := size.y * 0.42
		var there: bool = Profile.data.level >= at
		if waits():
			for i in 10:
				var a := TAU * i / 10.0 + _time * 0.4
				var tip := Color(UiKit.GOLD, 0.0)
				draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.17) * r * 2.5, c + Vector2.from_angle(a + 0.17) * r * 2.5]), PackedColorArray([Color("ffe9a0"), tip, tip]))
		HudArt.enamel(ci, HudArt.wavy(c, r, 10, 0.9, false), UiKit.GOLD if there else Color("9c8fb0"), 4.0, 4.0)
		HudArt.text(self, str(at), c - Vector2(0, 1), int(r * 0.95), UiKit.CREAM)
		if not there:
			var badge := c + Vector2(r * 0.85, r * 0.6)
			draw_circle(badge, 12.0, UiKit.INK, true, -1, true)
			LobbyGlyph.paint(self, "lock", Rect2(badge - Vector2.ONE * 7.0, Vector2.ONE * 14.0), UiKit.CREAM)

## One of the two ways to go on.
class Choice extends Button:
	var paths: LobbyPaths
	var at := 0
	var id := ""
	var _state := LobbyKit.row(6)
	var _icon: IconView

	func _init(the_paths: LobbyPaths, level: int, the_id: String, info: Dictionary, short: bool) -> void:
		paths = the_paths
		at = level
		id = the_id
		material = LobbyKit.surface("wood")
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(18))
		set_meta("sfx", "ui_hover")
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		clip_contents = false
		custom_minimum_size.y = LobbyKit.tap(96)
		var stack := LobbyKit.column(2)
		var top := LobbyKit.row(8)
		stack.add_child(top)
		_icon = IconView.new("path", id, 30 if short else 60)
		top.add_child(LobbyKit.centered(_icon))
		var words := LobbyKit.column(0)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		LobbyKit.grow(words)
		top.add_child(words)
		var name := LobbyKit.wrapped(LobbyKit.title(info.name, 18 if short else 21))
		name.add_theme_constant_override("line_spacing", -4)
		words.add_child(name)
		if not short:
			words.add_child(_state)
		var text := LobbyKit.wrapped(UiKit.label(info.text, UiKit.SMALL if short else UiKit.BODY))
		text.add_theme_constant_override("line_spacing", -4)
		text.size_flags_vertical = Control.SIZE_EXPAND_FILL
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stack.add_child(text)
		LobbyKit.fill(self, stack, Vector4(10, 4, 8, 9) if short else Vector4(12, 7, 10, 12))
		tooltip_text = info.text
		pressed.connect(func(): paths.press(at, id))
		UiKit.juice(self)

	func refresh() -> void:
		var chosen: bool = Profile.data.specs.get(str(at)) == id
		var there: bool = Profile.data.level >= at
		var waits := at in Profile.paths_waiting()
		LobbyKit.recolor(self, UiKit.GOLD if chosen else Color("fff0c4") if waits else UiKit.SAND if there else Color("b9a9b8"))
		_icon.modulate = Color.WHITE if there else Color("a99fb8")
		LobbyKit.clear(_state)
		if chosen:
			_state.add_child(LobbyGlyph.new("check", 18, LobbyKit.GOOD))
			_state.add_child(UiKit.label("Your path", UiKit.SMALL, LobbyKit.GOOD))
		elif waits:
			_state.add_child(LobbyGlyph.new("star", 18, Color("b87a00")))
			_state.add_child(UiKit.label("Choose one!", UiKit.SMALL))
		elif there:
			_state.add_child(UiKit.label("Change for", UiKit.SMALL, UiKit.MUTED))
			var cost := LobbyKit.price(Profile.path_price(at), UiKit.SMALL)
			cost.add_theme_constant_override("separation", 2)
			_state.add_theme_constant_override("separation", 3)      # four figures on a narrow screen
			_state.add_child(cost)
		else:
			_state.add_child(LobbyGlyph.new("lock", 16))
			_state.add_child(UiKit.label(LobbyKit.t("Level %d") % at, UiKit.SMALL))
		LobbyKit.ignore_mouse(_state)

## The big moment: a new name for your toy.
class Ceremony extends LobbyPopup:
	func _init(paths: LobbyPaths, at: int, id: String, price: int) -> void:
		var info: Dictionary = GameData.classes()[Profile.data["class"]].specs[str(at)][id]
		super(LobbyKit.t("Class path, level %d") % at, 440)
		var rays := LobbyShop.Rays.new(Color(GameData.classes()[Profile.data["class"]].color))
		rays.custom_minimum_size.y = 150
		body.add_child(rays)
		var icon := IconView.new("path", id, 124)
		rays.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		UiKit.pop_in(icon, 0.1)
		var after: String = LobbyKit.t("The first choice is free. Changing it later costs %d gold.") % Prices.path(at, Profile.data.level) if price == 0 else ""
		for line in [LobbyKit.title(info.name, 34), LobbyKit.wrapped(UiKit.label(info.text, 20)), LobbyKit.wrapped(UiKit.label(after, UiKit.SMALL, UiKit.MUTED))]:
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			line.visible = line.text != ""
			body.add_child(line)
		if price > 0:
			body.add_child(LobbyKit.price(price, 28))
		buttons([["Not now", UiKit.SAND, "ui_back", null], ["Take this path", UiKit.TEAL, "ui_hover", func(): paths.choose(at, id)]])
