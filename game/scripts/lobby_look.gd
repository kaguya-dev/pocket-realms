class_name LobbyLook
extends LobbyPage
## Mix and match toy parts, dye the clothes and pick a key.

const ROWS := [["head", "Head"], ["body", "Body"], ["legs", "Legs"], ["hat", "Hat"], ["cape", "Cape"]]
# What each dye does to the clothes, roughly.
const DYES := [Color("c9b79a"), Color("6fae4a"), Color("2fb5a0"), Color("3f8fe0"), Color("9a63d8"), Color("f0709f"), Color("ff7a55"), Color("f2b53a")]

var _names := {}
var _dyes: Array[Button] = []
var _keys: Array[Button] = []
var _dye_name: Label
var _key_name: Label
var _first: Button

func build_page() -> void:
	var stack := LobbyKit.column(5)
	tray.add_child(stack)
	for entry in ROWS:
		var sheet := LobbyKit.paper(LobbyKit.PAPER, 3)
		stack.add_child(sheet)
		var line := LobbyKit.row(8)
		sheet.add_child(line)
		var part := UiKit.label(entry[1], 18, UiKit.MUTED)
		part.custom_minimum_size.x = 56
		var back := LobbyKit.sign_button("left", UiKit.GOLD, 42, "", "ui_equip")
		var forth := LobbyKit.sign_button("right", UiKit.GOLD, 42, "", "ui_equip")
		back.pressed.connect(_step.bind(entry[0], -1))
		forth.pressed.connect(_step.bind(entry[0], 1))
		var label := LobbyKit.title("", 24)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		LobbyKit.grow(label)
		_names[entry[0]] = label
		var edge := Control.new()
		edge.custom_minimum_size.x = 2
		for node in [edge, part, back, label, forth]:
			line.add_child(node)
		if _first == null:
			_first = forth
	_dye_name = _swatches(stack, "Dye", DYES, _dyes, "dye")
	_key_name = _swatches(stack, "Key", GameData.looks().keys.map(func(k): return Color(k[1])), _keys, "key")
	stack.add_child(LobbyKit.space())
	var dice := LobbyKit.button("   Surprise me", UiKit.TEAL, 25, "ui_equip")
	dice.custom_minimum_size.y = 54
	dice.pressed.connect(_randomise)
	var glyph := LobbyGlyph.new("dice", 28, Color.WHITE)
	dice.add_child(glyph)
	glyph.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	glyph.position += Vector2(-98, -3)
	stack.add_child(dice)

func _swatches(stack: Control, caption: String, colors: Array, into: Array[Button], part: String) -> Label:
	var head := LobbyKit.row(8)
	head.add_child(heading(caption, 20))
	var label := UiKit.label("", 18, UiKit.CREAM)
	head.add_child(label)
	stack.add_child(head)
	var line := LobbyKit.row(6)
	stack.add_child(line)
	for i in colors.size():
		var b := Swatch.new(colors[i])
		b.set_meta("sfx", "ui_equip")
		b.pressed.connect(func():
			lobby.stage.look_back(part == "key")
			Profile.set_look(part, i))
		line.add_child(b)
		into.append(b)
	return label

## Hats and capes can be left off. The Rogue has no hat to lend.
func _choices(part: String) -> Array:
	return [0, 1, 2, 3] if part in ["head", "body", "legs"] else [-1, 0, 1, 2] if part == "hat" else [-1, 0, 1, 2, 3]

func _step(part: String, by: int) -> void:
	lobby.stage.look_back(part == "cape")
	var list := _choices(part)
	var at := maxi(list.find(int(Profile.data.look[part])), 0)
	Profile.set_look(part, list[posmod(at + by, list.size())])

func _randomise() -> void:
	lobby.stage.look_back(false)
	for entry in ROWS:
		Profile.data.look[entry[0]] = _choices(entry[0]).pick_random()
	Profile.data.look.dye = randi() % DYES.size()
	Profile.set_look("key", randi() % GameData.looks().keys.size())

func first_focus() -> Control: return _first

func refresh() -> void:
	var look: Dictionary = Profile.data.look
	for part in _names:
		var i := int(look[part])
		_names[part].text = GameData.heroes()[i].name if i in _choices(part) and i >= 0 else "None"
	for i in _dyes.size():
		_dyes[i].button_pressed = i == int(look.dye)
	for i in _keys.size():
		_keys[i].button_pressed = i == int(look.key)
	_dye_name.text = GameData.looks().dyes[int(look.dye)][0]
	_key_name.text = GameData.looks().keys[int(look.key)][0]

## A round pot of paint.
class Swatch extends Button:
	func _init(color: Color) -> void:
		custom_minimum_size = Vector2(46, 46)
		toggle_mode = true
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var picked := state.contains("pressed")
			var style := UiKit.block(color if state == "normal" or picked else color.lightened(0.2), 23, 0, 8)
			style.set_corner_radius_all(23)
			if picked:
				style.set_border_width_all(6)
				style.border_color = Color.WHITE
				style.shadow_color = UiKit.INK
				style.shadow_size = 4
			add_theme_stylebox_override(state, style)
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(23))
		UiKit.juice(self)

	# Clicking the chosen pot again must not empty it.
	func _pressed() -> void: set_pressed_no_signal(true)
