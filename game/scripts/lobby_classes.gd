class_name LobbyClasses
extends VBoxContainer
## The five classes with everything they do, readable without pointing at anything.

signal chosen(cls: String)

const SIGNS := {"guard": "shield", "brawler": "spring", "tinker": "bolt", "puppet": "mask", "maker": "note"}
const WEAPONS := {"sword": "Swords and hatchets", "heavy": "Big two-handed weapons", "daggers": "Small, quick blades", "wand": "Wands and staves"}

var cls := "guard"
var _tabs := {}
var _name: Label
var _text: Label
var _likes: Label
var _ult_name: Label
var _ult_text: Label
var _perks: Array = []

func _init() -> void:
	add_theme_constant_override("separation", 9)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := LobbyKit.row(8)
	add_child(top)
	for id in GameData.classes():
		var kind: Dictionary = GameData.classes()[id]
		var b := LobbyKit.button("", UiKit.SAND, 18, "class_pick")
		b.custom_minimum_size.y = 90
		LobbyKit.grow(b)
		b.size_flags_stretch_ratio = 1.0
		var inside := LobbyKit.column(1)
		inside.alignment = BoxContainer.ALIGNMENT_CENTER
		inside.add_child(LobbyGlyph.new(SIGNS[id], 30))
		var label := LobbyKit.wrapped(LobbyKit.title(kind.name, 17))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("line_spacing", -5)
		inside.add_child(label)
		LobbyKit.fill(b, inside, Vector4(6, 5, 6, 11))
		b.pressed.connect(pick.bind(id))
		top.add_child(b)
		_tabs[id] = b
	var about := LobbyKit.paper(LobbyKit.PAPER, 10)
	add_child(about)
	var words := LobbyKit.column(1)
	about.add_child(words)
	_name = LobbyKit.title("", 27)
	_text = LobbyKit.wrapped(UiKit.label("", 18))
	_likes = LobbyKit.wrapped(UiKit.label("", 16, LobbyKit.GOOD.darkened(0.2)))
	for l in [_name, _text, _likes]:
		words.add_child(l)
	add_child(_ultimate())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	add_child(grid)
	for i in 6:
		var sheet := LobbyKit.paper(LobbyKit.PAPER, 6)
		LobbyKit.grow(sheet)
		sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(sheet)
		var lines := LobbyKit.column(-2)
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		sheet.add_child(lines)
		var name := LobbyKit.title("", 17)
		var text := LobbyKit.wrapped(UiKit.label("", 15))
		text.add_theme_constant_override("line_spacing", -3)
		text.custom_minimum_size.y = 34
		lines.add_child(name)
		lines.add_child(text)
		_perks.append([name, text])

func _ultimate() -> Control:
	var sheet := LobbyKit.paper(Color("ffe39a"), 9)
	var line := LobbyKit.row(12)
	sheet.add_child(line)
	line.add_child(LobbyKit.centered(keycap("R")))
	var words := LobbyKit.column(-1)
	LobbyKit.grow(words)
	line.add_child(words)
	_ult_name = LobbyKit.title("", 20)
	_ult_text = LobbyKit.wrapped(UiKit.label("", 16))
	_ult_text.add_theme_constant_override("line_spacing", -2)
	words.add_child(_ult_name)
	words.add_child(_ult_text)
	return sheet

static func keycap(letter: String) -> Control:
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UiKit.block(Color.WHITE, 11, 4, 9))
	cap.custom_minimum_size = Vector2(48, 50)
	var l := LobbyKit.as_is(LobbyKit.title(letter, 25))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(l)
	cap.visible = not InputMode.is_touch()
	return cap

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
	_ult_name.text = LobbyKit.t("Ultimate: %s") % LobbyKit.t(kind.ultimate.name)
	_ult_text.text = kind.ultimate.text
	var perks: Array = kind.perks.values()
	for i in _perks.size():
		_perks[i][0].text = perks[i].name
		_perks[i][1].text = perks[i].text
