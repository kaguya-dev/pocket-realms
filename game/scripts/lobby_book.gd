class_name LobbyBook
extends LobbyPopup
## The collector's book: every enemy, boss and thing you have met, by world. The one you choose turns on
## its stand, with how often you met it and what we know about it, which isn't always useful.

const SHADOW := Color(0.2, 0.13, 0.1)       ## what is left of a picture of somebody unknown
const OTHERS := ["piggy", "mimic", "snatchet"]

var _tabs: LobbyKit.Chips
var _list := GridContainer.new()
var _scroll := ScrollContainer.new()
var _view: TurningView
var _icon := CenterContainer.new()
var _name := LobbyKit.title("", 24)
var _count := UiKit.label("", 17, UiKit.MUTED)
var _text := LobbyKit.wrapped(UiKit.label("", 18))
var _narrow := false
var _chosen := ""

func _init() -> void:
	super("Collector's book", 900.0)

## Which kinds belong on a page, small ones first.
static func on_page(page: String) -> Array:
	if page == "things":
		return GameData.items().keys()
	if page == "others":
		return OTHERS
	var world := GameData.world(page)
	var out := []
	for kind: String in world.kinds.values() + world.foes.keys():
		if not kind in out and not kind in GameData.bosses(page):
			out.append(kind)
	return out + GameData.bosses(page)

## Called for everybody who shows up (0) or falls (1). Nothing is saved here: that happens after the mission anyway.
static func note(kind: String, times: int) -> void:
	Profile.met("snatchet" if kind == "snatchet_duel" else kind, times)

static func knows(id: String) -> bool: return Profile.account.met.has(id)

## Things you had before the book was there count as met once.
static func catch_up() -> void:
	for item: Dictionary in Profile.data.bag:
		if item.has("id") and not knows(item.id):
			Profile.met(item.id)
	for boss: String in Profile.account.bosses:
		if not knows(boss):
			Profile.met(boss)
	for world_id: String in Profile.account.beaten:
		if world_id in GameData.WORLDS and not knows(GameData.world(world_id).boss):
			Profile.met(GameData.world(world_id).boss)

func _ready() -> void:
	catch_up()
	var room := get_viewport_rect().size
	_narrow = room.x < 1000.0
	(card.get_child(0).get_child(1) as Control).custom_minimum_size.x = minf(900.0, room.x - 90.0)
	var pages: Array = GameData.WORLDS.map(func(w): return [w, GameData.eggs().pages[w].short])
	_tabs = LobbyKit.Chips.new(pages + [["others", "Visitors"], ["things", "Things"]], "", 18, true)
	for button: Button in _tabs.buttons.values():
		button.clip_text = _narrow
	body.add_child(_tabs)
	_tabs.picked.connect(show_page)
	var line := LobbyKit.row(14)
	body.add_child(line)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	LobbyKit.grow(_scroll)
	line.add_child(_scroll)
	buttons([["Close", UiKit.TEAL, "ui_back", null]])
	tabbed = true
	set_deferred("size", room)
	_fit_list(_scroll, 400.0)      # the only thing that scrolls
	var tall := _scroll.custom_minimum_size.y
	_list.add_theme_constant_override("h_separation", 8)
	_list.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(LobbyKit.inset(_list, 9, 9))
	var side := LobbyKit.paper(Color("f6e2b4"), 12)
	side.custom_minimum_size = Vector2(minf(340.0, room.x * 0.36), tall)
	line.add_child(side)
	var facts := LobbyKit.column(2)
	side.add_child(facts)
	_view = TurningView.new(Vector2(200, maxf(tall - 134.0, 64.0)))
	facts.add_child(_view)
	_icon.custom_minimum_size = _view.custom_minimum_size
	facts.add_child(_icon)
	LobbyKit.trimmed(_name)
	for label: Label in [_name, _count, _text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		facts.add_child(label)
	var studio := LookPhotos.open()
	if studio:
		studio.photo_taken.connect(func(key: String): if key == "foe:" + _chosen and not knows(_chosen): _show(_chosen, false))
	show_page(GameData.WORLDS[0])

func _unhandled_input(event: InputEvent) -> void:
	var by := 0
	if event is InputEventJoypadButton and event.pressed:
		by = {JOY_BUTTON_LEFT_SHOULDER: -1, JOY_BUTTON_RIGHT_SHOULDER: 1}.get(event.button_index, 0)
	elif event is InputEventKey and event.pressed and not event.echo:
		by = {KEY_Q: -1, KEY_E: 1}.get(event.physical_keycode, 0)
	if by != 0:
		get_viewport().set_input_as_handled()
		Sound.play("ui_click")
		_tabs.step(by)

func show_page(page: String) -> void:
	_tabs.chosen = page
	LobbyKit.clear(_list)
	_scroll.scroll_vertical = 0
	var things := page == "things"
	_list.columns = (4 if _narrow else 6) if things else 3 if _narrow else 4
	var ids := on_page(page)
	for id: String in ids:
		_list.add_child(_thing(id) if things else _foe(id))
	if page == "others" and MakerFarewell.remembers(Profile.data):
		_list.add_child(_memory())
	if not things:      # few of them stand larger, so the page is full
		var rows := ceili(ids.size() / float(_list.columns))
		var tall := clampf((_scroll.custom_minimum_size.y - 18.0 - 8.0 * (rows - 1)) / rows, 132.0, 186.0)
		for tile in _list.get_children():
			if not tile.is_queued_for_deletion():
				tile.custom_minimum_size.y = tall
	var known := ids.filter(knows)
	_show(known[0] if known else ids[0], things)

func _foe(id: String) -> Button:
	var boss: bool = GameData.enemies()[id].hp > 400 or id in GameData.variants()
	var b := MetCard.new(id, knows(id), boss)
	b.pressed.connect(_show.bind(id, false))
	b.focus_entered.connect(func(): if InputMode.is_pad(): _show(id, false))
	return b

## What a toy did in the days when it made music.
func _memory() -> Button:
	var b := LobbyKit.button("", Color("ffd9e6"), 18)
	b.custom_minimum_size = Vector2(96, 132)
	LobbyKit.grow(b)
	b.tooltip_text = "An old tune"
	var stack := LobbyKit.column(8)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(LobbyKit.centered(LobbyGlyph.new("note", 44)))
	var name := LobbyKit.wrapped(LobbyKit.title("An old tune", 17))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(name)
	LobbyKit.fill(b, stack, Vector4(6, 6, 6, 12))
	b.pressed.connect(_remember)
	b.focus_entered.connect(func(): if InputMode.is_pad(): _remember())
	return b

func _remember() -> void:
	_chosen = ""
	for tile in _list.get_children():
		if tile is MetCard and not tile.is_queued_for_deletion():
			tile.chosen = false
	LobbyKit.clear(_icon)
	_view.empty()
	_view.visible = false
	_icon.visible = true
	_icon.add_child(LobbyGlyph.new("note", 96, Color("d0608c")))
	_name.text = "An old tune"
	_count.text = "This toy used to make music."
	_text.text = "\n".join(MakerFarewell.memories(Profile.data).map(func(m): return "%s: %d" % [LobbyKit.t(m[0]), m[1]]))

func _thing(id: String) -> Button:
	var b := LobbyKit.button("", LobbyKit.PAPER if knows(id) else Color("cdb48e"), 18)
	b.custom_minimum_size = Vector2.ONE * maxf(LobbyKit.tap(), 66.0)
	b.tooltip_text = GameData.items()[id].name if knows(id) else "Not met yet"
	LobbyKit.fill(b, IconView.new("item", id, 40) if knows(id) else LobbyGlyph.new("lock", 20, Color("8a6f4a")), Vector4(6, 4, 6, 10))
	b.pressed.connect(_show.bind(id, true))
	b.focus_entered.connect(func(): if InputMode.is_pad(): _show(id, true))
	return b

func _show(id: String, thing: bool) -> void:
	_chosen = id
	for tile in _list.get_children():
		if tile is MetCard and not tile.is_queued_for_deletion():
			tile.chosen = tile.id == id
	var met := knows(id)
	var many := int(Profile.account.met.get(id, 0))
	LobbyKit.clear(_icon)
	_view.visible = met and not thing
	_icon.visible = not _view.visible
	if not met:
		_view.empty()
		if thing:
			_icon.add_child(LobbyGlyph.new("lock", 74, Color("b89a68")))
		else:
			var shape := TextureRect.new()
			shape.texture = LookPhotos.photo("foe", id)
			shape.modulate = SHADOW
			shape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			shape.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			shape.custom_minimum_size = Vector2.ONE * minf(_icon.custom_minimum_size.y, 230.0)
			_icon.add_child(shape)
		_name.text = "Not met yet"
		_count.text = ""
		_text.text = "An empty page. How exciting."
		return
	if thing:
		var item: Dictionary = GameData.items()[id]
		_view.empty()
		_icon.add_child(IconView.new("item", id, 132))
		_name.text = item.name
		_count.text = LobbyKit.t("Found %d times") % many if many != 1 else "Found once"
		_text.text = item.text
		return
	var foe: Dictionary = GameData.enemies()[id]
	_view.show_toy(func(on): return LookPhotos.foe(id, on))
	_name.text = foe.name
	_count.text = "Seen, but never beaten" if many == 0 else LobbyKit.t("Beaten %d times") % many if many != 1 else "Beaten once"
	_text.text = GameData.book().foes.get(id, "")

## Somebody on a card: a picture and a name, or only a shadow.
class MetCard extends Button:
	var id := ""
	var chosen := false:
		set(value): chosen = value; queue_redraw()
	var _met := false
	var _boss := false

	func _init(who: String, met: bool, boss: bool) -> void:
		id = who
		_met = met
		_boss = boss
		custom_minimum_size = Vector2(96, 132)
		LobbyKit.grow(self)
		tooltip_text = GameData.enemies()[id].name if met else "Not met yet"
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(12))
		UiKit.juice(self)

	func _ready() -> void:
		var studio := LookPhotos.open()
		if studio and LookPhotos.photo("foe", id) == null:
			studio.order("foe", id)
			studio.photo_taken.connect(func(key: String): if key == "foe:" + id: queue_redraw())

	func _draw() -> void:
		var paint := UiKit.GOLD if chosen else LobbyKit.PAPER if _met else Color("dcc7a0")
		draw_style_box(UiKit.block(paint, 14, 0, 6), Rect2(Vector2.ZERO, size))
		var font := UiKit.title_font()
		var word := tr(GameData.enemies()[id].name) if _met else "?"
		var big := 17
		while big > 14 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > size.x - 12.0:
			big -= 1
		var two := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > size.x - 12.0
		var side := minf(size.x - 8.0, size.y - (54.0 if two else 40.0))
		var picture := LookPhotos.photo("foe", id)
		if picture:
			draw_texture_rect(picture, Rect2(Vector2((size.x - side) / 2.0, 7), Vector2.ONE * side), false, Color.WHITE if _met else SHADOW)
		if _boss:
			LobbyGlyph.paint(self, "crown", Rect2(8, 8, 22, 22), UiKit.INK)
		if two:
			draw_multiline_string(font, Vector2(4, size.y - 31.0), word, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8.0, 14, 2, UiKit.INK)
		else:
			draw_string(font, Vector2(6, size.y - 16.0), word, HORIZONTAL_ALIGNMENT_CENTER, size.x - 12.0, big, UiKit.INK)
