class_name LobbyEditor
extends VBoxContainer
## Chooses every part and colour of a toy. Used by the Look page and when making a new toy.
## It only reads `look` and reports what was picked; its owner decides where that is kept.

signal picked(part: String, id: String)
signal shuffled(changes: Dictionary)
signal framed(part: String, back: bool)      ## which part of the toy to look at

const GROUPS := [["face", "Face"], ["clothes", "Clothes"], ["extras", "Extras"], ["body", "Body"]]
# What each row holds: [part or "", its name, colour slots under it]
const ROWS := {
	"face": [["hair", "Hair", ["hair_color"]], ["beard", "Beard", []], ["eyes", "Eyes", []], ["mood", "Mood", []], ["", "Skin", ["skin"]]],
	"clothes": [["hat", "Hat", ["hat_color"]], ["top", "Top", ["top_color"]], ["legs", "Legs", ["legs_color", "boots_color"]], ["cape", "Cape", ["cape_color"]]],
	"extras": [["face", "Face", []], ["neck", "Neck", []], ["back", "On the back", []], ["horns", "Ears", []], ["", "Colour", ["extra_color"]], ["key", "Key", ["key_color"]]],
	"body": [["height", "Height", []], ["shape", "Shape", []], ["head_size", "Head", []]],
}
const FRAMES := {"hair": "head", "beard": "head", "eyes": "head", "mood": "head", "skin": "head", "hair_color": "head", "hat": "hat", "hat_color": "hat",
	"face": "head", "horns": "hat", "neck": "head", "top": "body", "top_color": "body", "legs": "legs", "legs_color": "legs", "boots_color": "legs"}
const BACKS := ["cape", "cape_color", "back", "key", "key_color"]
const GROUP_FRAMES := {"face": "head", "clothes": "whole", "extras": "whole", "body": "whole"}

var group := "face"
var note := ""             ## shown under the clothes, for example when armour covers them
var _look := {}
var _tabs := {}
var _boxes := {}
var _names := {}           # part -> Label
var _tiles := {}           # part -> {id: Button}
var _dots := {}            # colour slot -> {id: Dot}
var _note: Label
var _turned := false

func _init() -> void:
	add_theme_constant_override("separation", 6)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := LobbyKit.row(6)
	add_child(top)
	for entry in GROUPS:
		var b := LobbyKit.button(entry[1], UiKit.SAND, 20)
		LobbyKit.grow(b)
		b.pressed.connect(open_group.bind(entry[0]))
		top.add_child(b)
		_tabs[entry[0]] = b
	for id in ROWS:
		var box := LobbyKit.column(6)
		add_child(box)
		_boxes[id] = box
		for entry in ROWS[id]:
			box.add_child(_tile_row(entry) if id == "body" else _row(entry))
	_note = LobbyKit.wrapped(UiKit.label("", 16, UiKit.CREAM))
	add_child(_note)
	add_child(LobbyKit.space())
	var bottom := LobbyKit.row(10)
	add_child(bottom)
	bottom.add_child(_action("turn", "Turn around", UiKit.SAND, func(): framed.emit("", not _turned)))
	bottom.add_child(_action("dice", "Shuffle these", UiKit.TEAL, _shuffle))

func _ready() -> void: open_group(group)

func first_focus() -> Control: return _tabs[group]

func open_group(id: String) -> void:
	group = id
	for key in _boxes:
		_boxes[key].visible = key == id
		LobbyKit.recolor(_tabs[key], UiKit.GOLD if key == id else UiKit.SAND)
	_note.visible = id == "clothes" and note != ""
	framed.emit(GROUP_FRAMES[id], false)

func show_look(look: Dictionary, covered := "") -> void:
	_look = look
	note = covered
	_note.text = covered
	_note.visible = group == "clothes" and note != ""
	for part in _names:
		_names[part].text = _choice_name(part)
	for part in _tiles:
		for id in _tiles[part]:
			LobbyKit.recolor(_tiles[part][id], UiKit.GOLD if look[part] == id else UiKit.SAND)
	for slot in _dots:
		for id in _dots[slot]:
			_dots[slot][id].chosen = look[slot] == id

## The owner tells us which way the toy ended up facing.
func turned(on: bool) -> void: _turned = on

static func choices(part: String) -> Array:
	var looks := GameData.looks()
	return looks.parts[part] if looks.parts.has(part) else looks.colors[looks.color_slots[part]]

func _choice_name(part: String) -> String:
	for c in choices(part):
		if c[0] == _look[part]:
			return c[1]
	return ""

func _pick(part: String, id: String) -> void:
	var back := part in BACKS
	framed.emit(FRAMES.get(part, "whole"), back)
	picked.emit(part, id)

func _step(part: String, by: int) -> void:
	var list := choices(part)
	var at := list.find_custom(func(c): return c[0] == _look[part])
	_pick(part, list[posmod(at + by, list.size())][0])

func _shuffle() -> void:
	var out := {}
	for entry in ROWS[group]:
		if entry[0] != "":
			out[entry[0]] = choices(entry[0]).pick_random()[0]
		for slot in entry[2]:
			out[slot] = choices(slot).pick_random()[0]
	if group == "extras":      # one or two extras look better than all four at once
		for part in ["face", "neck", "back", "horns"]:
			if randf() < 0.55:
				out[part] = "none"
	framed.emit(GROUP_FRAMES[group], false)
	shuffled.emit(out)

## A whole new look.
static func random_look() -> Dictionary:
	var out := Loadout.default_look()
	for part in out:
		if part != "hide":
			out[part] = choices(part).pick_random()[0]
	for part in ["face", "neck", "back", "horns", "beard", "hat", "cape"]:
		if randf() < 0.55:
			out[part] = "none"
	for slot in ["top_color", "legs_color", "boots_color", "hat_color", "cape_color", "extra_color"]:
		if randf() < 0.5:
			out[slot] = "own"
	return out

# --- Pieces --------------------------------------------------------------------------

func _row(entry: Array) -> Control:
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 4)
	var stack := LobbyKit.column(2)
	sheet.add_child(stack)
	var line := LobbyKit.row(6)
	stack.add_child(line)
	line.add_child(_caption(entry[1]))
	if entry[0] == "":
		line.add_child(_paints(entry[2][0]))
		return sheet
	var name := LobbyKit.title("", 21)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	LobbyKit.trimmed(name)
	_names[entry[0]] = name
	for piece in [_arrow("left", entry[0], -1), name, _arrow("right", entry[0], 1)]:
		line.add_child(piece)
	for slot in entry[2]:
		var paints := LobbyKit.row(6)
		paints.add_child(_caption("Boots" if slot == "boots_color" else "Colour"))
		paints.add_child(_paints(slot))
		stack.add_child(paints)
	return sheet

func _tile_row(entry: Array) -> Control:
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 10)
	var stack := LobbyKit.column(6)
	sheet.add_child(stack)
	stack.add_child(LobbyKit.title(entry[1], 20))
	var line := LobbyKit.row(8)
	stack.add_child(line)
	_tiles[entry[0]] = {}
	for c in choices(entry[0]):
		var b := LobbyKit.button(c[1], UiKit.SAND, 20, "ui_equip")
		b.custom_minimum_size.y = 56
		LobbyKit.grow(b)
		b.pressed.connect(_pick.bind(entry[0], c[0]))
		line.add_child(b)
		_tiles[entry[0]][c[0]] = b
	return sheet

func _caption(text: String) -> Label:
	var l := UiKit.label(text, 16, UiKit.MUTED.darkened(0.2))
	l.custom_minimum_size.x = 64
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

func _arrow(glyph: String, part: String, by: int) -> Button:
	var b := LobbyKit.sign_button(glyph, UiKit.GOLD, 36, "", "ui_equip")
	b.pressed.connect(_step.bind(part, by))
	return b

func _paints(slot: String) -> Control:
	var line := LobbyKit.row(0)
	LobbyKit.grow(line)
	_dots[slot] = {}
	for c in choices(slot):
		var dot := Dot.new(c[2], c[1])
		dot.pressed.connect(_pick.bind(slot, c[0]))
		line.add_child(dot)
		_dots[slot][c[0]] = dot
	return line

func _action(glyph: String, text: String, color: Color, action: Callable) -> Button:
	var b := LobbyKit.button("", color, 20, "ui_equip")
	b.custom_minimum_size.y = 50
	LobbyKit.grow(b)
	var line := LobbyKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var ink := Color.WHITE if color == UiKit.TEAL else UiKit.INK
	line.add_child(LobbyGlyph.new(glyph, 24, ink))
	var label := UiKit.sign_text(text, 20) if color == UiKit.TEAL else LobbyKit.title(text, 20)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(label)
	LobbyKit.fill(b, line, Vector4(8, 3, 8, 8))
	b.pressed.connect(action)
	return b

## A drop of paint. "Original" is a cream drop with a coloured slice, since it has no colour of its own.
class Dot extends Button:
	var chosen := false:
		set(value): chosen = value; queue_redraw()
	var _color := Color.WHITE
	var _own := false

	func _init(hex: String, hint: String) -> void:
		_own = hex == ""
		_color = Color(hex) if hex != "" else UiKit.CREAM
		tooltip_text = hint
		custom_minimum_size = Vector2(24, 29)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		set_meta("sfx", "ui_equip")
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for change in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
			change.connect(queue_redraw)

	func _draw() -> void:
		var c := size / 2
		var r := 15.5 if chosen else 13.0 if is_hovered() else 11.5
		if has_focus(true):
			draw_circle(c, 17.0, UiKit.CORAL, true, -1, true)
		draw_circle(c + Vector2(0, 1.5), r, UiKit.INK, true, -1, true)
		draw_circle(c, r, UiKit.INK, true, -1, true)
		if chosen:
			draw_circle(c, r - 2.0, Color.WHITE, true, -1, true)
		var inner := r - (5.0 if chosen else 2.6)
		draw_circle(c, inner, _color, true, -1, true)
		if _own:
			for i in 3:
				draw_arc(c, inner * 0.62, TAU * i / 3.0, TAU * (i + 1) / 3.0, 8, [UiKit.CORAL, UiKit.TEAL, UiKit.GOLD][i], inner * 0.62, true)
