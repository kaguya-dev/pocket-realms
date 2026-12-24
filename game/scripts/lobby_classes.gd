class_name LobbyClasses
extends HBoxContainer
## The five classes: names on the left, and what the chosen one is like on the right.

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
var _perks: Array[Button] = []
var _perk_text: Label
var _perk := 0

func _init() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := LobbyKit.column(8)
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
	add_child(right)
	var about := LobbyKit.paper(LobbyKit.PAPER, 9)
	right.add_child(about)
	var words := LobbyKit.column(2)
	about.add_child(words)
	_name = LobbyKit.title("", UiKit.HEAD)
	_name.visible = not LobbyKit.large()      # the list on the left says it already
	_text = LobbyKit.wrapped(UiKit.label("", UiKit.BODY))
	_likes = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, LobbyKit.GOOD))
	for l in [_name, _text, _likes]:
		words.add_child(l)
	right.add_child(_ultimate())
	right.add_child(_perk_sheet())

func _ultimate() -> Control:
	var sheet := LobbyKit.paper(Color("ffe39a"), 8)
	var line := LobbyKit.row(12)
	sheet.add_child(line)
	if not LobbyKit.large():      # the words need the room
		line.add_child(LobbyKit.centered(keycap("R")))
	var words := LobbyKit.column(0)
	LobbyKit.grow(words)
	line.add_child(words)
	_ult_name = LobbyKit.title("", 20)
	_ult_text = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL))
	words.add_child(_ult_name)
	words.add_child(_ult_text)
	return sheet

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
		b.autowrap_mode = TextServer.AUTOWRAP_WORD      # some names are long in Portuguese
		LobbyKit.grow(b)
		for told in [b.pressed, b.mouse_entered, b.focus_entered]:
			told.connect(_tell_perk.bind(i))
		grid.add_child(b)
		_perks.append(b)
	_perk_text = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL if LobbyKit.large() else UiKit.BODY))
	_perk_text.custom_minimum_size.y = 46
	stack.add_child(_perk_text)
	return sheet

func _tell_perk(at: int) -> void:
	_perk = at
	for i in _perks.size():
		LobbyKit.recolor(_perks[i], UiKit.GOLD if i == at else UiKit.SAND)
	_perk_text.text = GameData.classes()[cls].perks.values()[at].text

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
	_ult_name.text = LobbyKit.t("Ultimate: %s") % LobbyKit.t(kind.ultimates.values()[0].name)
	_ult_text.text = kind.ultimates.values()[0].text
	var perks: Array = kind.perks.values()
	for i in _perks.size():
		_perks[i].text = perks[i].name
	_tell_perk(0)
