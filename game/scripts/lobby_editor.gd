class_name LobbyEditor
extends VBoxContainer
## Chooses every part and colour of a toy. Used by the Look page and when making a new toy.
## What still has to be bought shows its price where there is a way to the shop (`sells`).
## It only reads `look` and reports what was picked; its owner decides where that is kept.

signal picked(part: String, id: String)
signal shuffled(changes: Dictionary)
signal wanted(part: String, id: String)       ## not owned yet: just trying it on, or ["", ""]
signal shop(part: String, id: String)         ## and off to buy it
signal framed(part: String, back: bool)      ## which part of the toy to look at

const GROUPS := [["face", "Face"], ["clothes", "Clothes"], ["extras", "Extras"], ["body", "Body"]]
# The parts of each group: [id, its name, its colour slot or ""]. Some are only a colour.
const PARTS := {
	"face": [["hair", "Hair", "hair_color"], ["beard", "Beard", "hair_color"], ["eyes", "Eyes", ""], ["mood", "Mood", ""], ["skin", "Skin", "skin"]],
	"clothes": [["hat", "Hat", "hat_color"], ["top", "Top", "top_color"], ["legs", "Legs", "legs_color"], ["boots_color", "Boots", "boots_color"], ["cape", "Cape", "cape_color"]],
	"extras": [["face", "Face", "face_color"], ["neck", "Neck", "neck_color"], ["back", "Behind", "back_color"], ["horns", "Ears", "extra_color"], ["key", "Key", "key_color"], ["pet", "Pet", ""]],
	"body": [["height", "Height", ""], ["shape", "Shape", ""], ["head_size", "Head", ""]],
}
const FRAMES := {"hair": "head", "beard": "head", "eyes": "head", "mood": "head", "skin": "head", "hair_color": "head", "hat": "hat", "hat_color": "hat",
	"face": "head", "horns": "hat", "neck": "head", "top": "body", "top_color": "body", "legs": "legs", "legs_color": "legs", "boots_color": "legs", "face_color": "head", "neck_color": "head", "extra_color": "hat", "pet": "pet"}
const BACKS := ["cape", "cape_color", "back", "back_color", "key", "key_color"]
const SHELF := 6           ## pictures side by side
const GROUP_FRAMES := {"face": "head", "clothes": "whole", "extras": "whole", "body": "whole"}

var group := "face"
var notes := {}            ## "hat" or "armor" -> why the hat or the other clothes can't be seen
var sells := false
var _part := {}            # group -> the part being changed
var _look := {}
var _tabs: LobbyKit.Chips
var _chips := {}           # group -> its parts
var _shelf: Container       # the pictures of what there is to choose from
var _shelf_window: ScrollContainer      # only on a short screen, where they stand in one row
var _pictures := {}        # part -> {id: Tile}
var _plate := LobbyKit.paper(LobbyKit.PAPER, 7)
var _choice := LobbyKit.trimmed(LobbyKit.title("", 20))
var _to_shop: Button
var _trying := []          # [part, id] of something that isn't yours yet
var _short := false
var _tight := false        # short, or everything is large
var _paint_window: ScrollContainer      # like the pictures, on a short screen
var _paint_sheet := LobbyKit.paper(LobbyKit.PAPER, 4)
var _paints := {}          # colour slot -> its swatches
var _dots := {}            # colour slot -> {id: Dot}
var _body := LobbyKit.column(8)
var _tiles := {}           # part -> {id: Button}
var _note: Label
var _turned := false

func _init() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs = LobbyKit.Chips.new(GROUPS, group, 20, true)
	_tabs.picked.connect(open_group)
	add_child(_tabs)
	for id in PARTS:
		_part[id] = PARTS[id][0][0]
		if id == "body":
			continue
		var line := LobbyKit.Chips.new(PARTS[id].map(func(p): return [p[0], p[1]]), _part[id], UiKit.SMALL, true)
		line.add_theme_constant_override("separation", 8)
		for b: Button in line.buttons.values():
			b.clip_text = true
		line.picked.connect(open_part)
		add_child(line)
		_chips[id] = line
	add_child(_plate)
	var words := LobbyKit.row(10)
	_plate.add_child(words)
	var lines := LobbyKit.column(-3)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	LobbyKit.grow(lines)
	words.add_child(lines)
	lines.add_child(_choice)
	_note = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, UiKit.MUTED))
	_note.add_theme_constant_override("line_spacing", -4)
	lines.add_child(_note)
	_to_shop = LobbyKit.button("", UiKit.TEAL, 20)
	_to_shop.custom_minimum_size = Vector2(170, LobbyKit.tap(46))
	_to_shop.pressed.connect(func(): shop.emit(_trying[0], _trying[1]))
	words.add_child(_to_shop)
	add_child(_paint_sheet)
	var pots := LobbyKit.column(0)
	_paint_sheet.add_child(pots)
	for slot in GameData.looks().color_slots:
		pots.add_child(_swatches(slot))
	add_child(_body)
	for entry in PARTS.body:
		_body.add_child(_tile_row(entry))

func _ready() -> void:
	_short = get_viewport_rect().size.y < (800.0 if LobbyKit.large() else 640.0)      # large tiles need four rows
	_tight = _short or LobbyKit.large()
	if _tight:
		_body.add_theme_constant_override("separation", 2 if _short else 5)
	if _short:
		add_theme_constant_override("separation", 6)
		_paint_in_a_row()
	_shelf = LobbyKit.row(6) if _short else GridContainer.new()
	if _short:
		_shelf_window = ScrollContainer.new()
		_shelf_window.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_shelf_window.follow_focus = true
		_shelf_window.add_child(_shelf)
		add_child(_shelf_window)
	else:
		_shelf.columns = SHELF
		_shelf.add_theme_constant_override("h_separation", 6)
		_shelf.add_theme_constant_override("v_separation", 6)
		LobbyKit.grow(_shelf)
		add_child(_shelf)
	move_child(_shelf_window if _short else _shelf, _plate.get_index() + 1)
	# Turn and Shuffle stand beside the name when there is little room below.
	if _tight:
		for entry in [["turn", UiKit.SAND, "Turn around", _turn], ["dice", UiKit.SAND, "Shuffle these", _shuffle]]:
			var b := LobbyKit.sign_button(entry[0], entry[1], 52, entry[2], "ui_equip")
			b.pressed.connect(entry[3])
			_plate.get_child(0).add_child(b)
	else:
		add_child(LobbyKit.space())
		var bottom := LobbyKit.row(12)
		add_child(bottom)
		for entry in [["turn", "Turn around", _turn], ["dice", "Shuffle these", _shuffle]]:
			var b := LobbyKit.SignedButton.new(entry[0], entry[1], UiKit.SAND, 20, "ui_equip")
			b.custom_minimum_size.y = LobbyKit.tap(48)
			LobbyKit.grow(b)
			b.pressed.connect(entry[2])
			bottom.add_child(b)
	open_group(group)

func first_focus() -> Control: return _tabs.buttons[group]

func open_group(id: String) -> void:
	group = id
	_tabs.chosen = id
	for key in _chips:
		_chips[key].visible = key == id
	_body.visible = id == "body"
	_let_go()
	_show_part()
	framed.emit(GROUP_FRAMES[id], false)

func open_part(part: String) -> void:
	_part[group] = part
	if _chips.has(group):
		_chips[group].chosen = part
	_let_go()
	_show_part()
	framed.emit(FRAMES.get(part, "whole"), part in BACKS)

func _show_part() -> void:
	var part: String = _part[group]
	var slot: String = PARTS[group].filter(func(p): return p[0] == part)[0][2]
	_paint_sheet.visible = slot != ""
	for key in _paints:
		_paints[key].visible = key == slot
	if _look.is_empty() or _shelf == null:
		return
	var pictured: bool = group != "body" and GameData.looks().parts.has(part)
	(_shelf_window if _short else _shelf).visible = pictured
	if pictured and not _pictures.has(part):
		_hang(part)
	if pictured and not _short:
		_shelf.columns = _abreast(_pictures[part].size())
		_shelf.add_theme_constant_override("v_separation", 2 if _pictures[part].size() > _shelf.columns * 2 else 6)
	for key in _pictures:
		for id in _pictures[key]:
			_pictures[key][id].visible = key == part
			_pictures[key][id].chosen = [key, id] == _trying if _trying else _look[key] == id
			_pictures[key][id].owned = Profile.owns(key, id)
	_plate.visible = group != "body" or _tight
	_choice.text = "Body" if group == "body" else _name_of(part, _trying[1] if _trying else _look[part])
	_note.text = "" if group != "clothes" or _trying else notes.get("hat" if part == "hat" else "armor", "")
	if _trying:
		_note.text = "Just trying it on"
	_note.visible = _note.text != ""
	_to_shop.visible = not _trying.is_empty()
	if _short:
		_bring_into_view.call_deferred(_shelf_window, _pictures.get(part, {}))
		_bring_into_view.call_deferred(_paint_window, _dots.get(slot, {}))

func _paint_in_a_row() -> void:
	var pots := _paint_sheet.get_child(0)
	_paint_window = ScrollContainer.new()
	_paint_window.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_paint_window.follow_focus = true
	_paint_sheet.add_child(_paint_window)
	pots.reparent(_paint_window)
	for grid: GridContainer in _paints.values():
		grid.columns = maxi(1, grid.get_child_count())

func _bring_into_view(window: ScrollContainer, choices_shown: Dictionary) -> void:
	await get_tree().process_frame      # the row has to be laid out first
	for button in choices_shown.values():
		if is_instance_valid(button) and button.chosen and button.is_visible_in_tree():
			window.ensure_control_visible(button)

## A long list stands closer together, so that it stays in two rows, unless fingers need the room.
static func _abreast(many: int) -> int:
	return SHELF if LobbyKit.tap(60) > 62.0 else maxi(SHELF, ceili(many / 2.0))

## Pictures are taken when a part is opened for the first time.
func _hang(part: String) -> void:
	_pictures[part] = {}
	var shown := choices(part).filter(func(c): return sells or Profile.owns(part, c[0]))
	for c in shown:
		var tile := Tile.new(part, c[0], c[1], _short)
		if not _short:
			tile.custom_minimum_size.x = minf(tile.custom_minimum_size.x, 380.0 / _abreast(shown.size()))
			var three := shown.size() > _abreast(shown.size()) * 2
			tile.custom_minimum_size.y = LobbyKit.tap(62) if three else maxf(LobbyKit.tap(), 88.0)      # two rows have room for larger pictures
		tile.pressed.connect(func(): _take(part, c[0]))
		_shelf.add_child(tile)
		_pictures[part][c[0]] = tile

func _take(part: String, id: String) -> void:
	if Profile.owns(part, id):
		_let_go()
		_pick(part, id)
		return
	_trying = [part, id]
	LobbyKit.clear(_to_shop)
	var line := LobbyKit.row(6)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var word := UiKit.sign_text("To the shop", 18)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(word)
	line.add_child(LobbyGlyph.new("right", 15, UiKit.CREAM))
	LobbyKit.fill(_to_shop, line, Vector4(6, 3, 6, 9))
	framed.emit(FRAMES.get(part, "whole"), part in BACKS)
	wanted.emit(part, id)
	_show_part()

## Takes off what was only tried on.
func _let_go() -> void:
	if _trying:
		_trying = []
		wanted.emit("", "")

func show_look(look: Dictionary, covered := {}) -> void:
	_look = look
	notes = covered
	_show_part()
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

## Without the ones that still have to be bought.
static func _open(part: String) -> Array: return choices(part).filter(func(c): return Profile.owns(part, c[0]))

func _name_of(part: String, id: String) -> String:
	for c in choices(part):
		if c[0] == id:
			return c[1]
	return ""

func _turn() -> void: framed.emit("", not _turned)

func _pick(part: String, id: String) -> void:
	var back := part in BACKS
	framed.emit(FRAMES.get(part, "whole"), back)
	picked.emit(part, id)

func _shuffle() -> void:
	_let_go()
	var out := {}
	for entry in PARTS[group]:
		for slot in [entry[0], entry[2]]:
			if slot != "" and not out.has(slot):
				out[slot] = _open(slot).pick_random()[0]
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
			out[part] = _open(part).pick_random()[0]
	for part in ["face", "neck", "back", "horns", "beard", "hat", "cape"]:
		if randf() < 0.55:
			out[part] = "none"
	for slot in ["top_color", "legs_color", "boots_color", "hat_color", "cape_color", "face_color", "neck_color", "back_color", "extra_color"]:
		if randf() < 0.5:
			out[slot] = "own"
	return out

# --- Pieces --------------------------------------------------------------------------

func _tile_row(entry: Array) -> Control:
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 6)
	var line := LobbyKit.row(8)
	sheet.add_child(line)
	var name := LobbyKit.title(entry[1], UiKit.BODY)
	name.custom_minimum_size.x = 78
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(name)
	_tiles[entry[0]] = {}
	for c in choices(entry[0]):
		var b := LobbyKit.button(c[1], UiKit.SAND, UiKit.BODY, "ui_equip")
		b.custom_minimum_size.y = LobbyKit.tap(52)
		b.clip_text = true
		LobbyKit.grow(b)
		b.pressed.connect(_pick.bind(entry[0], c[0]))
		line.add_child(b)
		_tiles[entry[0]][c[0]] = b
	return sheet

## Two rows of seven at most.
func _swatches(slot: String) -> Control:
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	_paints[slot] = grid
	_dots[slot] = {}
	for c in choices(slot):
		var dot := Dot.new(c[2], c[1])
		dot.pressed.connect(_pick.bind(slot, c[0]))
		grid.add_child(dot)
		_dots[slot][c[0]] = dot
	return grid

## A little photograph of one choice. What isn't yours yet has its price on it.
class Tile extends Button:
	## Where in the photograph to look: left, top and side, as shares of it.
	const CUTS := {"horns": [0.055, 0.08, 0.89], "hair": [0.085, 0.1, 0.83], "beard": [0.18, 0.28, 0.64], "eyes": [0.18, 0.25, 0.64], "mood": [0.18, 0.28, 0.64],
		"face": [0.18, 0.25, 0.64], "neck": [0.2, 0.4, 0.6], "legs": [0.16, 0.3, 0.68], "key": [0.16, 0.24, 0.55]}
	var chosen := false:
		set(value): chosen = value; queue_redraw()
	var owned := true:
		set(value): owned = value; queue_redraw()
	var _part := ""
	var _id := ""
	var _gems := 0

	func _init(part: String, id: String, hint: String, short: bool) -> void:
		_part = part
		_id = id
		_gems = Profile.gem_price(part, id)
		tooltip_text = hint
		custom_minimum_size = Vector2(LobbyKit.tap(80) if short else LobbyKit.tap(60), LobbyKit.tap(72))
		LobbyKit.grow(self)
		set_meta("sfx", "ui_equip")
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(12))
		UiKit.juice(self)

	func _ready() -> void:
		var studio := LookPhotos.open()
		if _id != "none" and studio and LookPhotos.photo(_part, _id) == null:
			studio.order(_part, _id)
			studio.photo_taken.connect(func(key): if key == "%s:%s" % [_part, _id]: queue_redraw())

	func _draw() -> void:
		draw_style_box(UiKit.block(UiKit.GOLD if chosen else LobbyKit.PAPER if owned else Color("bcaed0"), 13, 0, 6), Rect2(Vector2.ZERO, size))
		var side := minf(size.x, size.y) - 10.0
		var box := Rect2(Vector2((size.x - side) / 2.0, 3.0), Vector2.ONE * side)
		if _id == "none":
			LobbyGlyph.paint(self, "cross", box.grow(-side * 0.32), Color(UiKit.INK, 0.6))
		elif LookPhotos.photo(_part, _id):
			var photo := LookPhotos.photo(_part, _id)
			var cut: Array = CUTS.get(_part, [0.0, 0.0, 1.0])
			draw_texture_rect_region(photo, box, Rect2(Vector2(cut[0], cut[1]) * photo.get_size(), photo.get_size() * cut[2]))
		if chosen and owned:
			draw_circle(Vector2(size.x - 13.0, 13.0), 11.0, UiKit.INK, true, -1, true)
			draw_circle(Vector2(size.x - 13.0, 13.0), 8.5, UiKit.TEAL, true, -1, true)
			LobbyGlyph.paint(self, "check", Rect2(size.x - 19.0, 7.0, 12.0, 12.0), Color.WHITE)
		if not owned:
			var wide := 22.0 + UiKit.title_font().get_string_size(str(_gems), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL).x
			var tag := Rect2(size.x - wide - 12.0, size.y - 30.0, wide + 8.0, 23.0)
			draw_style_box(UiKit.block(Color("fff6e0"), 9, 0, 4), tag)
			for part in HudIconArt.parts("gem"):
				HudArt.fill(get_canvas_item(), HudArt.moved(part[0], tag.position + Vector2(12.5, 11.0), 8.0), part[1])
			draw_string(UiKit.title_font(), tag.position + Vector2(22.5, 17.0), str(_gems), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL, UiKit.INK)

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
		custom_minimum_size = Vector2(minf(LobbyKit.tap(52), 68), LobbyKit.tap(52))
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		set_meta("sfx", "ui_equip")
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for change in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
			change.connect(queue_redraw)

	func _draw() -> void:
		var c := size / 2
		var r := 24.0 if chosen else 23.0 if is_hovered() else 21.0
		if has_focus(true):
			draw_circle(c, 29.0, UiKit.INK, true, -1, true)
			draw_circle(c, 26.5, Color.WHITE, true, -1, true)
		draw_circle(c + Vector2(0, 1.5), r, UiKit.INK, true, -1, true)
		draw_circle(c, r, UiKit.INK, true, -1, true)
		if chosen:
			draw_circle(c, r - 3.0, Color.WHITE, true, -1, true)
		var inner := r - (6.5 if chosen else 3.0)
		draw_circle(c, inner, _color, true, -1, true)
		if _own:
			for i in 3:
				draw_arc(c, inner * 0.62, TAU * i / 3.0, TAU * (i + 1) / 3.0, 8, [UiKit.CORAL, UiKit.TEAL, UiKit.GOLD][i], inner * 0.62, true)
