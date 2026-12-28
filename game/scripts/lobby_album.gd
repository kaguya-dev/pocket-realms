class_name LobbyAlbum
extends LobbyPopup
## The sticker album: a page for every world and one for the rest. Missing ones are only a shape; once
## two of three are there, the page whispers where to look. A full page pays a few Ultra Gems.

const PAPERS := {"forest": "e4f0c8", "haunted": "e6d9f2", "future": "d3ecf6", "frozen": "e3f1fb", "desert": "fbe3b8", "table": "f6d9c8", "library": "d6ebe0", "circus": "f8d6cc", "rest": "fdf0cf"}

var _tabs: LobbyKit.Chips
var _sheet := LobbyKit.column(10)
var _said := UiKit.label("", 18)
var _name := LobbyKit.title("", 23)
var _page := ""

func _init() -> void:
	super("Sticker album", 860.0)

func _ready() -> void:
	tabbed = true
	(card.get_child(0).get_child(1) as Control).custom_minimum_size.x = minf(860.0, get_viewport_rect().size.x - 90.0)
	_tabs = LobbyKit.Chips.new(Stickers.pages().map(func(p): return [p, GameData.eggs().pages[p].short]), "", 18, true)
	for button: Button in _tabs.buttons.values():
		button.clip_text = get_viewport_rect().size.x < 900.0
	body.add_child(_tabs)
	body.add_child(_sheet)
	_tabs.picked.connect(show_page)
	buttons([["Close", UiKit.TEAL, "ui_back", null]])
	_refresh_badges()
	var first: Array = Stickers.pages().filter(Stickers.can_claim)
	show_page(first[0] if first else Stickers.pages()[0])

func _refresh_badges() -> void:
	for page in _tabs.buttons:
		var b: Button = _tabs.buttons[page]
		var badge: LobbyKit.Badge = b.get_meta("badge") if b.has_meta("badge") else LobbyKit.badge(b)
		b.set_meta("badge", badge)
		badge.count = 1 if Stickers.can_claim(page) else 0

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
	_page = page
	_tabs.chosen = page
	LobbyKit.clear(_sheet)
	var ids := Stickers.on_page(page)
	var paper := LobbyKit.paper(Color(PAPERS[page]), 14)
	_sheet.add_child(paper)
	var inside := LobbyKit.column(8)
	paper.add_child(inside)
	var info: Dictionary = GameData.eggs().pages[page]
	var top := LobbyKit.row(12)
	inside.add_child(top)
	top.add_child(LobbyKit.trimmed(LobbyKit.title(info.name if info.has("name") else GameData.world(page).name, 24)))
	var short := get_viewport_rect().size.y <= 640.0      # a phone: everything has to fit without scrolling
	if short:
		top.add_child(_reward(page, true))
	top.add_child(LobbyKit.title(LobbyKit.t("%d of %d") % [Stickers.found_on(page), ids.size()], 24))
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	inside.add_child(grid)
	var side: float = [124.0, 106.0, 76.0][clampi(ids.size() - 3, 0, 2)] if short else [196.0, 172.0, 112.0][clampi(ids.size() - 3, 0, 2)]
	for id: String in ids:
		grid.add_child(_place(id, side))
	var strip := LobbyKit.column(0)
	strip.custom_minimum_size.y = 66
	inside.add_child(strip)
	_name = LobbyKit.title("", 21)
	_said = LobbyKit.wrapped(UiKit.label("", 18))
	for label: Label in [_name, _said]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		strip.add_child(label)
	if not short:
		_sheet.add_child(_reward(page))
	var shown := ids.filter(Stickers.has)
	_tell(shown[-1] if shown else ids[0])

func _place(id: String, side: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2.ONE * side
	b.tooltip_text = Stickers.all()[id].name if Stickers.has(id) else "Still missing"
	for state in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var lit := UiKit.block(Color(1, 1, 1, 0.45), 18, 0, 0)
	lit.set_border_width_all(0)
	for state in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, lit)
	b.add_theme_stylebox_override("focus", LobbyKit.focus_ring(18))
	b.set_meta("sfx", "")
	LobbyKit.fill(b, StickerArt.new(id, 40, Stickers.has(id)), Vector4(8, 8, 8, 8))
	for sign_ in [b.pressed, b.focus_entered, b.mouse_entered]:
		sign_.connect(_tell.bind(id))
	return b

func _tell(id: String) -> void:
	var info: Dictionary = Stickers.all()[id]
	if Stickers.has(id):
		_name.text = info.name
		_said.text = info.text
	else:
		_name.text = "Still missing"
		_said.text = info.hint if Stickers.gives_hints(_page) else "Look around. Not everything on the way is only decoration."

## The gems of a page: how many, and whether they are yours already. `small`: only a number.
func _reward(page: String, small := false) -> Control:
	var line := LobbyKit.row(10)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.custom_minimum_size.y = 0.0 if small else LobbyKit.tap(48)
	line.add_child(LobbyKit.centered(IconView.new("gem", "", 28 if small else 38)))
	if Stickers.can_claim(page):
		var b := LobbyKit.button(LobbyKit.t("Full page! Take %d Ultra Gems") % Stickers.reward(page), UiKit.GOLD, 20, "ui_buy")
		LobbyKit.as_is_button(b)
		b.custom_minimum_size.y = LobbyKit.tap(48)
		b.pressed.connect(func():
			if Stickers.claim(page):
				show_page(page)
				_refresh_badges())
		line.add_child(b)
	elif small:
		line.add_child(LobbyKit.centered(LobbyKit.title("OK" if Stickers.is_full(page) else str(Stickers.reward(page)), 22)))
	else:
		var words := "The gems of this page are yours." if Stickers.is_full(page) else LobbyKit.t("A full page brings %d Ultra Gems.") % Stickers.reward(page)
		line.add_child(LobbyKit.centered(UiKit.label(words, 18)))
	return line
