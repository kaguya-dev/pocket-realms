class_name LobbyClasses
extends HBoxContainer
## The six classes: names on the left, and what the chosen one is like on the right.

signal chosen(cls: String)

const SIGNS := {"guard": "shield", "brawler": "spring", "tinker": "bolt", "puppet": "mask", "engineer": "wrench", "archer": "bow"}
const WEAPONS := {"sword": "Swords and hatchets", "heavy": "Big two-handed weapons", "daggers": "Small, quick blades", "wand": "Wands and staves", "bow": "Bows of all kinds",
	"wrench": "Wrenches and cork guns", "cork": "Cork guns"}

var cls := "guard"
var _tabs := {}
var _name: Label
var _text: Label
var _likes: Label
var _deals: HBoxContainer
var _ults := LobbyKit.row(8)
var _ult_text: Label
var _perks: Array[Button] = []
var _perk_text: Label
var _perk := 0
var _later := LobbyKit.column(6)
var _paths := LobbyKit.row(6)       # a taste of what comes later

func _init() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := LobbyKit.column(8)
	if (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size.y <= 640.0:      # six thumbs high is more than there is
		var window := ScrollContainer.new()
		window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		window.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE      # a bar that comes and goes would wrap the words beside it anew, for ever
		window.follow_focus = true
		window.add_child(LobbyKit.inset(left, 6, 5))
		add_child(window)
	else:
		add_child(left)
	for id in GameData.classes():
		var b := LobbyKit.button("", UiKit.SAND, UiKit.BUTTON, "class_pick")
		b.custom_minimum_size = Vector2(236, LobbyKit.tap(62))
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var inside := LobbyKit.row(10)
		inside.add_child(LobbyKit.centered(LobbyGlyph.new(SIGNS[id], 28)))
		var label := LobbyKit.trimmed(LobbyKit.title(GameData.classes()[id].name, 19))
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		inside.add_child(label)
		LobbyKit.fill(b, inside, Vector4(14, 5, 8, 11))
		b.pressed.connect(pick.bind(id))
		left.add_child(b)
		_tabs[id] = b
	var right := LobbyKit.column(8)
	LobbyKit.grow(right)
	if (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size.y <= 640.0:
		var sheets := ScrollContainer.new()
		sheets.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sheets.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
		sheets.follow_focus = true
		sheets.add_child(LobbyKit.inset(right, 6, 5))
		add_child(LobbyKit.grow(sheets))
	else:
		add_child(right)
	var about := LobbyKit.paper(LobbyKit.PAPER, 9)
	right.add_child(about)
	var words := LobbyKit.column(2)
	about.add_child(words)
	_name = LobbyKit.title("", UiKit.HEAD)
	_name.visible = not LobbyKit.large()      # the list on the left says it already
	_text = LobbyKit.wrapped(UiKit.label("", UiKit.BODY))
	_likes = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, LobbyKit.GOOD))
	var first := LobbyKit.row(10)
	words.add_child(first)
	LobbyKit.grow(_name)
	first.add_child(_name)
	_deals = LobbyKit.row(4)
	first.add_child(_deals)
	words.add_child(_text)
	words.add_child(_likes)
	right.add_child(_ultimate())
	right.add_child(_perk_sheet())

## Three pictures; the one you point at, press or focus is explained below them.
func _ready() -> void:
	var short := get_viewport_rect().size.y <= 640.0
	_later.visible = not short
	if short:
		_perk_text.custom_minimum_size.y = 24

func _ultimate() -> Control:
	var sheet := LobbyKit.paper(Color("ffe39a"), 8)
	var stack := LobbyKit.column(6)
	sheet.add_child(stack)
	stack.add_child(_ults)
	_ult_text = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL))
	_ult_text.add_theme_constant_override("line_spacing", -3)
	_ult_text.custom_minimum_size.y = 38
	stack.add_child(_ult_text)
	return sheet

func _show_ultimates() -> void:
	LobbyKit.clear(_ults)
	for id in GameData.classes()[cls].ultimates:
		var b := LobbyKit.button("", UiKit.SAND, UiKit.SMALL)
		b.custom_minimum_size = Vector2(80, LobbyKit.tap(56))
		LobbyKit.grow(b)
		var line := LobbyKit.row(6)
		line.add_child(LobbyKit.centered(IconView.new("ultimate", id, 42 if LobbyKit.tap() <= 44.0 else 34)))
		var name := LobbyKit.wrapped(LobbyKit.title(GameData.ultimate(id).name, UiKit.SMALL))
		name.add_theme_constant_override("line_spacing", -4)
		name.max_lines_visible = 3 if LobbyKit.tap() > 44.0 else 2
		name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(name)
		LobbyKit.fill(b, line, Vector4(7, 2, 4, 8))
		b.set_meta("ult", id)
		for told: Signal in [b.pressed, b.mouse_entered, b.focus_entered]:
			told.connect(_tell_ult.bind(id))
		_ults.add_child(b)
	_tell_ult(cls)

func _tell_ult(id: String) -> void:
	for b: Button in _ults.get_children():
		LobbyKit.recolor(b, UiKit.GOLD if b.get_meta("ult") == id else UiKit.SAND)
	_ult_text.text = GameData.ultimate(id).text

## Six names; the one you point at, press or focus is explained below them.
func _perk_sheet() -> Control:
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 7)
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stack := LobbyKit.column(8)
	sheet.add_child(stack)
	var heading := LobbyKit.title("Perks to learn as you level up", 20)
	heading.visible = not LobbyKit.large()
	stack.add_child(heading)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	stack.add_child(grid)
	for i in 6:
		var b := LobbyKit.button("", UiKit.SAND, UiKit.SMALL)
		b.custom_minimum_size.y = LobbyKit.tap(56)
		LobbyKit.grow(b)
		for told in [b.pressed, b.mouse_entered, b.focus_entered]:
			told.connect(_tell_perk.bind(i))
		grid.add_child(b)
		_perks.append(b)
	_perk_text = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL if LobbyKit.large() else UiKit.BODY))
	_perk_text.custom_minimum_size.y = 46
	stack.add_child(_perk_text)
	_later.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_later.alignment = BoxContainer.ALIGNMENT_END
	_later.add_child(LobbyKit.title("A class path to choose every ten levels", UiKit.BODY))
	_later.add_child(_paths)
	stack.add_child(_later)
	return sheet

func _tell_perk(at: int) -> void:
	_perk = at
	for i in _perks.size():
		LobbyKit.recolor(_perks[i], UiKit.GOLD if i == at else UiKit.SAND)
	_perk_text.text = GameData.classes()[cls].perks.values()[at].text

func first_focus() -> Control: return _tabs[cls]

func pick(id: String) -> void:
	show_class(id)
	chosen.emit(id)

func show_class(id: String) -> void:
	cls = id
	var kind: Dictionary = GameData.classes()[id]
	for key in _tabs:
		LobbyKit.recolor(_tabs[key], Color(GameData.classes()[key].color) if key == id else UiKit.SAND)
	_name.text = kind.name
	_text.text = kind.text
	_likes.text = LobbyKit.t("%s hit 10%% harder in these hands.") % LobbyKit.t(WEAPONS[kind.favorite])
	LobbyKit.clear(_deals)
	_deals.add_child(LobbyKit.centered(IconView.new("stat", kind.damage, 26)))
	_deals.add_child(LobbyKit.centered(LobbyKit.title("Magic damage" if kind.damage == "magic" else "Physical damage", UiKit.BODY)))
	_show_ultimates()
	LobbyKit.clear(_paths)
	for step in kind.specs.values():
		if _paths.get_child_count() > 0:
			_paths.add_child(LobbyKit.space())
		for path in step:
			var icon := IconView.new("path", path, 38)
			icon.tooltip_text = step[path].name
			icon.mouse_filter = Control.MOUSE_FILTER_PASS
			_paths.add_child(icon)
	var perks: Array = kind.perks.values()
	for i in _perks.size():
		LobbyKit.clear(_perks[i])
		var line := LobbyKit.row(6)
		if not LobbyKit.large():
			line.add_child(LobbyKit.centered(IconView.new("perk", kind.perks.keys()[i], 38)))
		var name := LobbyKit.wrapped(LobbyKit.title(perks[i].name, UiKit.SMALL))      # some are long in Portuguese
		name.add_theme_constant_override("line_spacing", -4)
		name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if LobbyKit.large():
			name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_child(name)
		LobbyKit.fill(_perks[i], line, Vector4(8, 2, 5, 8))
	_tell_perk(0)
