class_name LobbyBook
extends LobbyPopup
## The collector's book: every enemy, boss and thing you have met, by world. The one you choose turns on
## its stand, with how often you met it and what we know about it, which isn't always useful.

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
		if not kind in out and kind != world.boss:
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
	var tall := clampf(room.y - 330.0 - 2.0 * (LobbyKit.tap() - 44.0), 230.0, 400.0)
	var line := LobbyKit.row(14)
	body.add_child(line)
	_scroll.custom_minimum_size = Vector2(0, tall)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	LobbyKit.grow(_scroll)
	line.add_child(_scroll)
	_list.add_theme_constant_override("h_separation", 8)
	_list.add_theme_constant_override("v_separation", 8)
	LobbyKit.grow(_list)
	_scroll.add_child(_list)
	var side := LobbyKit.paper(Color("f6e2b4"), 12)
	side.custom_minimum_size = Vector2(minf(340.0, room.x * 0.36), tall)
	line.add_child(side)
	var facts := LobbyKit.column(2)
	side.add_child(facts)
	_view = TurningView.new(Vector2(200, tall - 150.0))
	facts.add_child(_view)
	_icon.custom_minimum_size = _view.custom_minimum_size
	facts.add_child(_icon)
	LobbyKit.trimmed(_name)
	for label: Label in [_name, _count, _text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		facts.add_child(label)
	buttons([["Close", UiKit.TEAL, "ui_back", null]])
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
	_list.columns = (4 if _narrow else 6) if things else 1 if _narrow else 2
	var ids := on_page(page)
	for id: String in ids:
		_list.add_child(_thing(id) if things else _foe(id))
	var known := ids.filter(knows)
	_show(known[0] if known else ids[0], things)

func _foe(id: String) -> Button:
	var boss: bool = GameData.enemies()[id].hp > 400 or id in GameData.variants()
	var b := LobbyKit.button(GameData.enemies()[id].name if knows(id) else "Not met yet", (UiKit.GOLD if boss else UiKit.SAND) if knows(id) else Color("cdb48e"), 18, "")
	b.custom_minimum_size = Vector2(0, LobbyKit.tap(48))
	b.clip_text = true
	LobbyKit.grow(b)
	b.pressed.connect(_show.bind(id, false))
	b.focus_entered.connect(func(): if InputMode.is_pad(): _show(id, false))
	return b

func _thing(id: String) -> Button:
	var b := LobbyKit.button("", LobbyKit.PAPER if knows(id) else Color("cdb48e"), 18)
	b.custom_minimum_size = Vector2.ONE * maxf(LobbyKit.tap(), 66.0)
	b.tooltip_text = GameData.items()[id].name if knows(id) else "Not met yet"
	LobbyKit.fill(b, IconView.new("item", id, 40) if knows(id) else LobbyGlyph.new("lock", 20, Color("8a6f4a")), Vector4(6, 4, 6, 10))
	b.pressed.connect(_show.bind(id, true))
	b.focus_entered.connect(func(): if InputMode.is_pad(): _show(id, true))
	return b

func _show(id: String, thing: bool) -> void:
	var met := knows(id)
	var many := int(Profile.account.met.get(id, 0))
	LobbyKit.clear(_icon)
	_view.visible = met and not thing
	_icon.visible = not _view.visible
	if not met:
		_view.empty()
		_icon.add_child(LobbyGlyph.new("eye_off", 74, Color("b89a68")))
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
	_view.show_toy(func(on): return FoeModel.make(id, on), 2.7 * float(foe.look.size))
	_name.text = foe.name
	_count.text = "Seen, but never beaten" if many == 0 else LobbyKit.t("Beaten %d times") % many if many != 1 else "Beaten once"
	_text.text = GameData.book().foes.get(id, "")
