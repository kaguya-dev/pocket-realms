class_name LobbyEditor
extends HBoxContainer
## Chooses every part and colour of a toy. Used by the Look page and when making a new toy.
## On the left a rail with everything that can be changed, each place showing what is worn there now. On the
## right one part at a time: its things large, and under them the colours that dye exactly these.
## What still has to be bought shows its price where there is a way to the shop (`sells`).
## It only reads `look` and reports what was picked; its owner decides where that is kept.

signal picked(part: String, id: String)
signal shuffled(changes: Dictionary)
signal wanted(part: String, id: String)       ## not owned yet: just trying it on, or ["", ""]
signal shop(part: String, id: String)         ## and off to buy it
signal framed(part: String, back: bool)      ## which part of the toy to look at

## Everything there is to change, in pairs that belong together: [id, its name, the colours that dye it, what is shuffled with it].
const PARTS := [["hair", "Hair", ["hair_color"], "face"], ["beard", "Beard", ["hair_color"], "face"], ["eyes", "Eyes", [], "face"], ["mood", "Mood", [], "face"],
	["skin", "Skin", [], "face"], ["body", "Body", [], ""], ["hat", "Hat", ["hat_color"], "clothes"], ["horns", "Ears", ["extra_color"], "extras"],
	["face", "Face", ["face_color"], "extras"], ["neck", "Neck", ["neck_color"], "extras"], ["top", "Top", ["top_color"], "clothes"], ["legs", "Legs", ["legs_color", "boots_color"], "clothes"],
	["cape", "Cape", ["cape_color"], "clothes"], ["back", "Behind", ["back_color"], "extras"], ["key", "Key", ["key_color"], "extras"], ["pet", "Pet", [], "extras"]]
const PAINTS := {"hair_color": "Hair colour", "hat_color": "Colour of the hat", "extra_color": "Colour of the ears", "face_color": "Colour of what's on the face", "neck_color": "Colour round the neck",
	"top_color": "Colour of the top", "legs_color": "Trousers", "boots_color": "Boots", "cape_color": "Colour of the cape", "back_color": "Colour on the back", "key_color": "Metal of the key"}
## Where the camera looks, see LobbyCamera.PARTS.
const FRAMES := {"hair": "head", "beard": "head", "eyes": "head", "mood": "head", "hat": "hat", "horns": "hat", "face": "head", "neck": "head", "top": "body", "legs": "legs", "legs_color": "legs", "boots_color": "legs", "pet": "pet"}
const BACKS := ["cape", "cape_color", "back", "back_color", "key", "key_color"]
const SIZES := ["height", "shape", "head_size"]
const ACROSS := 3           ## things side by side

var part := "hair"
var notes := {}            ## "hat" or "armor" -> why the hat or the other clothes can't be seen
var sells := false
var _look := {}
var _rail := GridContainer.new()
var _places := {}          # part -> Place
var _shelf := GridContainer.new()
var _shelf_window := ScrollContainer.new()
var _pictures := {}        # part -> {id: Tile}
var _choice := LobbyKit.trimmed(LobbyKit.title("", 24))
var _note: Label
var _dice: Button
var _trying := []          # [part, id] of something that isn't yours yet
var _deal := LobbyKit.row(10)      # what to do with it
var _to_shop: Button
var _short := false
var _paints := {}          # colour slot -> its Paints
var _paint_box := LobbyKit.column(8)
var _body := ScrollContainer.new()
var _sizes := {}           # height, shape, head_size -> Size
var _sums: Label
var _turned := false

func _init() -> void:
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_short = (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size.y <= 640.0
	var rail := ScrollContainer.new()      # only moves when the letters are large and the screen is low
	rail.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rail.follow_focus = true
	add_child(rail)
	_rail.columns = 3 if LobbyKit.tap(60) > 62.0 else 2
	_rail.add_theme_constant_override("h_separation", 0)
	_rail.add_theme_constant_override("v_separation", 0)
	_rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail.add_child(LobbyKit.inset(_rail, 5, 5))
	# One quiet sheet of paper; only the chosen place stands out.
	_rail.draw.connect(func(): _rail.draw_style_box(UiKit.block(LobbyKit.PAPER.darkened(0.05), 14, 0, 7), Rect2(Vector2.ZERO, _rail.size)))
	for entry in PARTS:
		var place := Place.new(entry[0], entry[1])
		place.pressed.connect(open_part.bind(entry[0]))
		_rail.add_child(place)
		_places[entry[0]] = place
	var side := LobbyKit.column(8 if _short else 12)
	LobbyKit.grow(side)
	add_child(side)
	side.add_child(_heading())
	_shelf_window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_shelf_window.follow_focus = true
	_shelf_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(_shelf_window)
	_shelf.add_theme_constant_override("h_separation", 10)
	_shelf.add_theme_constant_override("v_separation", 10)
	_shelf_window.add_child(LobbyKit.inset(_shelf))
	_shelf_window.resized.connect(_lay_out)
	side.add_child(_body)
	_build_body()
	side.add_child(_paint_box)
	for slot in PAINTS:
		var paints := Paints.new(slot, PAINTS[slot], _short or LobbyKit.tap() > 44.0)
		paints.picked.connect(_pick)
		_paint_box.add_child(paints)
		_paints[slot] = paints
	side.add_child(_deal)
	_build_deal()

func _ready() -> void: open_part(part)

## What is chosen, and beside it the two small helpers.
func _heading() -> Control:
	var line := LobbyKit.row(8)
	var plate := LobbyKit.paper(LobbyKit.PAPER, 8)
	LobbyKit.grow(plate)
	plate.custom_minimum_size.y = 68
	var words := LobbyKit.column(-2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_child(words)
	words.add_child(_choice)
	_note = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, UiKit.MUTED))
	_note.add_theme_constant_override("line_spacing", -4)
	words.add_child(_note)
	line.add_child(plate)
	var turn := LobbyKit.sign_button("turn", UiKit.SAND, 48, "Turn around", "ui_equip")
	turn.pressed.connect(_turn)
	_dice = LobbyKit.sign_button("dice", UiKit.SAND, 48, "Surprise me", "ui_equip")
	_dice.pressed.connect(_shuffle)
	for b in [turn, _dice]:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(b)
	return line

func _build_deal() -> void:
	var off := LobbyKit.button("Take off", UiKit.SAND, 20, "ui_back")
	off.custom_minimum_size = Vector2(130, LobbyKit.tap(58))
	off.pressed.connect(func():
		var was: String = _trying[0]
		_let_go()
		_show_part()
		_focus_worn(was))
	_deal.add_child(off)
	_to_shop = LobbyKit.go_button("")
	LobbyKit.grow(_to_shop)
	_to_shop.pressed.connect(func(): shop.emit(_trying[0], _trying[1]))
	_deal.add_child(_to_shop)

func first_focus() -> Control: return _places[part]

func open_part(id: String) -> void:
	part = id
	for key in _places:
		_places[key].chosen = key == id
	_let_go()
	_shelf_window.scroll_vertical = 0
	_show_part()
	framed.emit(FRAMES.get(id, "whole"), id in BACKS)

func _entry() -> Array: return PARTS[PARTS.find_custom(func(p): return p[0] == part)]

func _show_part() -> void:
	if _look.is_empty():
		return
	var sizes := part == "body"
	_shelf_window.visible = not sizes
	_body.visible = sizes
	_dice.visible = not sizes      # chance shouldn't decide how strong you are
	if not sizes:
		if not _pictures.has(part):
			_hang(part)
		for key in _pictures:
			for id in _pictures[key]:
				var tile: Tile = _pictures[key][id]
				tile.visible = key == part
				tile.show_state(_look[key] == id, [key, id] == _trying, Profile.owns(key, id))
		_lay_out()
		if _trying.is_empty():
			_bring_into_view.call_deferred(part)
	_choice.text = "Body" if sizes else _name_of(part, _trying[1] if _trying else _look[part])
	_note.text = "Every step gives and takes something." if sizes else _only_trying() if _trying else _covered()
	_note.visible = _note.text != ""
	_deal.visible = not _trying.is_empty()
	var slots: Array = _entry()[2]
	# Nothing worn there, nothing to dye. Hair also colours the brows.
	var bare: bool = _trying.is_empty() and not sizes and _look[part] == "none" and part != "hair"
	for slot in _paints:
		_paints[slot].visible = slot in slots and not bare and _trying.is_empty()
		_paints[slot].show_thing(part, _look.get(part, ""))
	_paint_box.visible = _trying.is_empty() and not slots.is_empty() and not bare

func _only_trying() -> String:
	var world := Profile.look_waits(_trying[0], _trying[1])
	return "Just trying it on" if world == "" else LobbyKit.t("Can be bought once %s is open.") % LobbyKit.t(GameData.world(world).name)

func _covered() -> String:
	return notes.get("hat" if part == "hat" else "armor", "") if part in ["hat", "top", "cape"] else ""

func _bring_into_view(of: String) -> void:
	await get_tree().process_frame      # the shelf has to be laid out first
	if of == part and _pictures.has(part) and _trying.is_empty():
		var worn: Tile = _pictures[part].get(_look[part])
		if worn and worn.is_visible_in_tree():
			_shelf_window.ensure_control_visible(worn)

func _focus_worn(of: String) -> void:
	var worn: Tile = _pictures[of].get(_look[of])
	if worn:
		worn.grab_focus(not get_viewport().gui_get_focus_owner() is Button)

## As large as the room allows, and never so small that a thing can't be told from another.
func _lay_out() -> void:
	if not _pictures.has(part) or part == "body":
		return
	var many: int = _pictures[part].size()
	var across := 4 if many == 4 or many in [7, 8] and _short else ACROSS
	_shelf.columns = across
	var rows := ceili(many / float(across))
	var tall := clampf((_shelf_window.size.y - 12.0 - (rows - 1) * 10.0) / rows, 138.0, 180.0)
	for tile: Tile in _pictures[part].values():
		tile.custom_minimum_size = Vector2(80, floorf(tall))

## Pictures are taken when a part is opened for the first time.
func _hang(of: String) -> void:
	_pictures[of] = {}
	for c in choices(of):
		if Profile.owns(of, c[0]) or sells and not c[-1] is Dictionary or sells and c[-1].has("gems"):
			var tile := Tile.new(of, c[0], c[1], c[2] if of == "skin" else "")
			tile.pressed.connect(_take.bind(of, c[0]))
			_shelf.add_child(tile)
			_pictures[of][c[0]] = tile

func _take(of: String, id: String) -> void:
	if Profile.owns(of, id):
		_let_go()
		_pick(of, id)
		_show_part()
		return
	_trying = [of, id]
	LobbyKit.clear(_to_shop)
	var line := LobbyKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var waits := Profile.look_waits(of, id) != ""
	for piece in [LobbyGlyph.new("lock", 26, Color.WHITE), UiKit.sign_text("To the shop", UiKit.BUTTON, Color.WHITE)] if waits else [UiKit.sign_text("To the shop", UiKit.BUTTON, Color.WHITE), IconView.new("gem", "", 28), UiKit.sign_text(str(Profile.gem_price(of, id)), UiKit.BUTTON, Color.WHITE)]:
		piece.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(piece)
	LobbyKit.fill(_to_shop, line, Vector4(6, 3, 6, 9))
	framed.emit(FRAMES.get(of, "whole"), of in BACKS)
	wanted.emit(of, id)
	_show_part()

## Takes off what was only tried on.
func _let_go() -> void:
	if _trying:
		_trying = []
		wanted.emit("", "")

func show_look(look: Dictionary, covered := {}) -> void:
	_look = look
	notes = covered
	for key in _places:
		if key != "body":
			_places[key].show_thing(look[key])
	for slot in _paints:
		_paints[slot].show_color(look[slot])
	for size in _sizes:
		_sizes[size].show_step(look)
	_show_sums()
	_show_part()

## The owner tells us which way the toy ended up facing.
func turned(on: bool) -> void: _turned = on

static func choices(of: String) -> Array:
	var looks := GameData.looks()
	return looks.parts[of] if looks.parts.has(of) else looks.colors[looks.color_slots[of]]

## Without the ones that still have to be bought.
static func _open(of: String) -> Array: return choices(of).filter(func(c): return Profile.owns(of, c[0]))

func _name_of(of: String, id: String) -> String:
	for c in choices(of):
		if c[0] == id:
			return c[1]
	return ""

func _turn() -> void: framed.emit("", not _turned)

func _pick(of: String, id: String) -> void:
	framed.emit(FRAMES.get(of, "whole"), of in BACKS)
	picked.emit(of, id)

## Everything that belongs to the same kind: the whole face, all clothes, or all extras.
func _shuffle() -> void:
	var kind: String = _entry()[3]
	if kind == "":
		return
	_let_go()
	var out := {}
	for entry in PARTS:
		if entry[3] == kind:
			for slot in [entry[0]] + entry[2]:
				if not out.has(slot):
					out[slot] = _open(slot).pick_random()[0]
	if kind == "extras":      # one or two extras look better than all four at once
		for one in ["face", "neck", "back", "horns"]:
			if randf() < 0.55:
				out[one] = "none"
	framed.emit("whole", false)
	shuffled.emit(out)

## A whole new look. The body stays regular, since its size also changes how strong a toy is.
static func random_look() -> Dictionary:
	var out := Loadout.default_look()
	for of in out:
		if of != "hide" and of != "ride" and not of in SIZES:
			out[of] = _open(of).pick_random()[0]
	for of in ["face", "neck", "back", "horns", "beard", "hat", "cape"]:
		if randf() < 0.55:
			out[of] = "none"
	for slot in ["top_color", "legs_color", "boots_color", "hat_color", "cape_color", "face_color", "neck_color", "back_color", "extra_color"]:
		if randf() < 0.5:
			out[slot] = "own"
	return out

# --- The body ------------------------------------------------------------------------

func _build_body() -> void:
	_body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.follow_focus = true
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stack := LobbyKit.column(6)
	var room := LobbyKit.inset(stack)
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(room)
	for size in SIZES:
		var row := Size.new(size, _short)
		row.picked.connect(_pick)
		stack.add_child(row)
		_sizes[size] = row
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 8)
	stack.add_child(sheet)
	var words := LobbyKit.column(2)
	sheet.add_child(words)
	_sums = LobbyKit.wrapped(UiKit.label("", UiKit.SMALL))
	words.add_child(_sums)

func _show_sums() -> void:
	var lines: Array = LookBody.stat_lines(_look).map(func(line): return line.text)
	_sums.text = LobbyKit.t("All together") + ": " + "   ".join(lines) if lines else "A regular toy: nothing gained, nothing lost."

# --- Pieces --------------------------------------------------------------------------

## A thing for the drawing buttons here: no frame of their own, a ring for the focus.
static func _plain(b: Button) -> void:
	b.set_meta("sfx", "ui_equip")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", LobbyKit.focus_ring(13))
	UiKit.juice(b)

static func _draw_photo(on: CanvasItem, of: String, id: String, box: Rect2, tint := Color.WHITE) -> void:
	var picture := LookPhotos.photo(of, id)
	if picture and of in ["eyes", "mood"]:
		_draw_face(on, picture, box)
	elif picture:
		on.draw_texture_rect(picture, box, false, tint)

## A face comes in a round window, since it goes on beyond the picture.
static func _draw_face(on: CanvasItem, picture: AtlasTexture, box: Rect2) -> void:
	var c := box.get_center()
	var r := box.size.x * 0.47
	var all := picture.atlas.get_size()
	var points := PackedVector2Array()
	var spots := PackedVector2Array()
	for i in 48:
		var way := Vector2.from_angle(TAU * i / 48.0)
		points.append(c + way * r)
		spots.append((picture.region.get_center() + way * picture.region.size / 2.0) / all)
	on.draw_circle(c, r + 2.5, UiKit.INK, true, -1, true)
	on.draw_colored_polygon(points, Color.WHITE, spots, picture.atlas)

static func _wants_photo(node: Control, of: String, id: String) -> void:
	var studio := LookPhotos.open()
	if id != "none" and studio and LookPhotos.photo(of, id) == null:
		studio.order(of, id)

## One place of the rail: what is worn there now, and its name. A pale shape says that it is free.
class Place extends Button:
	const SHAPES := {"hair": "short", "beard": "moustache", "hat": "top_hat", "horns": "bunny", "face": "round_glasses", "neck": "bow_tie", "cape": "knight", "back": "backpack", "pet": "beetle"}
	var chosen := false:
		set(value): chosen = value; queue_redraw()
	var _part := ""
	var _name := ""
	var _id := ""

	func _init(of: String, called: String) -> void:
		_part = of
		_name = called
		var fingers := LobbyKit.tap(60) > 62.0
		custom_minimum_size = Vector2(88, LobbyKit.tap() if fingers else 66)
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		LobbyEditor._plain(self)

	func _enter_tree() -> void:
		var studio := LookPhotos.open()
		if studio and not studio.photo_taken.is_connected(_on_photo):
			studio.photo_taken.connect(_on_photo)

	func _on_photo(key: String) -> void:
		if key.begins_with(_part + ":"):
			queue_redraw()

	## For MenuAudit: this is drawn by hand.
	func audit() -> Array:
		var over := UiKit.title_font().get_string_size(tr(_name), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL).x - (size.x - 8.0)
		return ["words cut by %d on the rail: %s" % [over, tr(_name)]] if over > 0.0 else []

	func show_thing(id: String) -> void:
		_id = id
		if _part != "skin":
			LobbyEditor._wants_photo(self, _part, id if id != "none" else SHAPES.get(_part, "none"))
		queue_redraw()

	func _draw() -> void:
		if chosen:
			draw_style_box(UiKit.block(UiKit.GOLD, 14, 0, 7), Rect2(Vector2.ZERO, size))
		elif is_hovered():
			var light := StyleBoxFlat.new()
			light.bg_color = Color(1, 1, 1, 0.55)
			light.set_corner_radius_all(10)
			draw_style_box(light, Rect2(Vector2.ZERO, size).grow(-6))
		var side := minf(size.y - 28.0, 52.0)
		var box := Rect2(Vector2((size.x - side) / 2.0, 4.0 + maxf(0.0, (size.y - 28.0 - side) / 2.0)), Vector2.ONE * side)
		if _part == "skin":
			_drop(box, GameData.look_color("skin", _id) if _id != "" else UiKit.SAND)
		elif _part == "body":
			_figure(box)
		elif _id == "none":
			LobbyEditor._draw_photo(self, _part, SHAPES[_part], box, Color(0.0, 0.0, 0.0, 0.20))
		else:
			LobbyEditor._draw_photo(self, _part, _id, box)
		var font := UiKit.title_font()
		var word := tr(_name)
		var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL).x
		draw_string(font, Vector2((size.x - minf(wide, size.x - 8.0)) / 2.0, size.y - 11.0), word, HORIZONTAL_ALIGNMENT_LEFT, size.x - 8.0, UiKit.SMALL, UiKit.INK)

	func _drop(box: Rect2, color: Color) -> void:
		draw_circle(box.get_center(), box.size.x * 0.40, UiKit.INK, true, -1, true)
		draw_circle(box.get_center(), box.size.x * 0.40 - 3.0, color, true, -1, true)

	## A small and a large one, side by side.
	func _figure(box: Rect2) -> void:
		for one in [[0.30, 0.62], [0.68, 1.0]]:
			var unit: float = box.size.x * one[1]
			var foot := Vector2(box.position.x + box.size.x * one[0], box.end.y - 3.0)
			draw_circle(foot - Vector2(0, unit * 0.68), unit * 0.19, UiKit.INK, true, -1, true)
			draw_line(foot - Vector2(0, unit * 0.14), foot - Vector2(0, unit * 0.36), UiKit.INK, unit * 0.27, true)
			draw_circle(foot - Vector2(0, unit * 0.36), unit * 0.135, UiKit.INK, true, -1, true)
			draw_circle(foot - Vector2(0, unit * 0.14), unit * 0.135, UiKit.INK, true, -1, true)

## One choice: the thing itself, large, and its name. Gold with a tick is worn, white with an eye is being tried
## on, lilac with a price still has to be bought.
class Tile extends Button:
	const LOCKED := Color("cdbfe0")
	var _part := ""
	var _id := ""
	var _name := ""
	var _paint := ""
	var _gems := 0
	var _worn := false
	var _tried := false
	var _owned := true

	func _init(of: String, id: String, called: String, paint := "") -> void:
		_part = of
		_id = id
		_name = called
		_paint = paint
		_gems = Profile.gem_price(of, id)
		tooltip_text = called
		custom_minimum_size = Vector2(80, 130)
		LobbyKit.grow(self)
		LobbyEditor._plain(self)

	func _ready() -> void:
		var studio := LookPhotos.open()
		if _paint == "" and _id != "none" and studio and LookPhotos.photo(_part, _id) == null:
			studio.order(_part, _id)
			studio.photo_taken.connect(func(key): if key == "%s:%s" % [_part, _id]: queue_redraw())

	func show_state(worn: bool, tried: bool, owned: bool) -> void:
		if [worn, tried, owned] != [_worn, _tried, _owned]:
			_worn = worn
			_tried = tried
			_owned = owned
			queue_redraw()

	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, size)
		if _tried:
			draw_style_box(UiKit.block(UiKit.TEAL, 18, 0, 4), all.grow(4))
		draw_style_box(UiKit.block(Color.WHITE if _tried else UiKit.GOLD if _worn else LobbyKit.PAPER if _owned else LOCKED, 14, 0, 7), all)
		var lines := _lines(tr(_name), UiKit.title_font(), size.x - 14.0)
		var side := minf(size.x - 12.0, size.y - 38.0 - (lines.size() - 1) * 14.0)
		var box := Rect2(Vector2((size.x - side) / 2.0, 6.0), Vector2.ONE * side)
		if not _owned:      # clear of the price
			box = Rect2(box.position + Vector2(2.0, 16.0), box.size - Vector2.ONE * 16.0)
		if _paint != "":
			draw_circle(box.get_center(), side * 0.42, UiKit.INK, true, -1, true)
			draw_circle(box.get_center(), side * 0.42 - 4.0, Color(_paint), true, -1, true)
		elif _id == "none":
			draw_arc(box.get_center(), side * 0.26, 0, TAU, 40, Color(UiKit.INK, 0.45), 6.0, true)
			draw_line(box.get_center() + Vector2(-1, 1) * side * 0.18, box.get_center() + Vector2(1, -1) * side * 0.18, Color(UiKit.INK, 0.45), 6.0, true)
		else:
			LobbyEditor._draw_photo(self, _part, _id, box, Color(0.22, 0.16, 0.24, 0.62) if not _owned and not _tried and Profile.look_waits(_part, _id) != "" else Color.WHITE)
		_write_name(lines)
		if _tried or _worn:
			_badge("eye" if _tried else "check")
		elif not _owned and Profile.look_waits(_part, _id) != "":
			_badge("lock")
		elif not _owned:
			_price()

	func _write_name(lines: Array) -> void:
		var font := UiKit.title_font()
		var y := size.y - 17.0 - (lines.size() - 1) * 17.0
		for line in lines:
			draw_string(font, Vector2(7.0, y), line, HORIZONTAL_ALIGNMENT_CENTER, size.x - 14.0, UiKit.SMALL, UiKit.INK)
			y += 17.0

	## Two at most, broken between words.
	static func _lines(text: String, font: Font, wide: float) -> Array:
		var width := func(t: String) -> float: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL).x
		if width.call(text) <= wide:
			return [text]
		var words := text.replace("-", "- ").split(" ")
		var first := words[0]
		var at := 1
		while at < words.size() and width.call(first + " " + words[at]) <= wide:
			first += " " + words[at]
			at += 1
		var lines := [first, " ".join(words.slice(at))] if at < words.size() else [first]
		return lines.map(func(l): return l.replace("- ", "-"))

	## For MenuAudit: this is drawn by hand.
	func audit() -> Array:
		var out := []
		var font := UiKit.title_font()
		for line: String in _lines(tr(_name), font, size.x - 14.0):
			var over := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL).x - (size.x - 8.0)
			if over > 0.0:
				out.append("words cut by %d on a card: %s" % [over, tr(_name)])
		return out

	func _badge(sign: String) -> void:
		var c := Vector2(size.x - 18.0, 18.0)
		draw_circle(c, 14.0, UiKit.INK, true, -1, true)
		draw_circle(c, 11.0, UiKit.TEAL, true, -1, true)
		LobbyGlyph.paint(self, sign, Rect2(c - Vector2(8, 8), Vector2(16, 16)), Color.WHITE)

	func _price() -> void:
		var wide := 34.0 + UiKit.title_font().get_string_size(str(_gems), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY).x
		var tag := Rect2(size.x - wide - 7.0, 7.0, wide, 27.0)
		draw_style_box(UiKit.block(Color.WHITE, 10, 0, 4), tag)
		for part in HudIconArt.parts("gem"):
			HudArt.fill(get_canvas_item(), HudArt.moved(part[0], tag.position + Vector2(15.0, 13.5), 9.0), part[1])
		draw_string(UiKit.title_font(), tag.position + Vector2(27.0, 19.5), str(_gems), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY, UiKit.INK)

## The colours for one thing, with that thing and its name above them.
class Paints extends PanelContainer:
	signal picked(slot: String, id: String)
	var _slot := ""
	var _dots := {}
	var _color := LobbyKit.trimmed(UiKit.label("", UiKit.SMALL, UiKit.MUTED))
	var _names := {}
	var _window: ScrollContainer
	var _thing := Control.new()
	var _shown := ["", ""]

	func _init(slot: String, called: String, one_row: bool) -> void:
		_slot = slot
		var style := UiKit.block(LobbyKit.PAPER, 12, 6, 7)
		style.content_margin_left = 12
		style.content_margin_right = 12
		add_theme_stylebox_override("panel", style)
		material = LobbyKit.surface("paper")
		var stack := LobbyKit.column(0)
		add_child(stack)
		var head := LobbyKit.row(8)
		stack.add_child(head)
		_thing.custom_minimum_size = Vector2(28, 26)
		_thing.draw.connect(func(): LobbyEditor._draw_photo(_thing, _shown[0], _shown[1], Rect2(0, -1, 28, 28)))
		head.add_child(_thing)
		var word := LobbyKit.title(called, UiKit.BODY)
		word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(word)
		_color.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_color.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		head.add_child(_color)
		var list := LobbyEditor.choices(slot)
		var grid := GridContainer.new()
		grid.columns = list.size() if one_row else 7
		LobbyKit.grow(grid)
		for gap in ["h_separation", "v_separation"]:
			grid.add_theme_constant_override(gap, 0)
		for c in list.filter(func(c): return Profile.owns(slot, c[0])):
			var dot := Dot.new(c[2], c[1])
			dot.pressed.connect(func(): picked.emit(_slot, c[0]))
			grid.add_child(dot)
			_dots[c[0]] = dot
			_names[c[0]] = c[1]
		if one_row:      # moved with a finger
			head.visible = false
			var line := LobbyKit.row(8)
			_thing.reparent(line, false)
			if slot in ["legs_color", "boots_color"]:      # the same picture twice says nothing
				var said := LobbyKit.title(called, UiKit.SMALL)
				said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				said.custom_minimum_size.x = 48
				line.add_child(said)
				_thing.visible = false
			_thing.custom_minimum_size = Vector2(40, 40)
			_thing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_thing.tooltip_text = called
			_window = ScrollContainer.new()
			_window.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			_window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
			_window.follow_focus = true
			LobbyKit.grow(_window)
			_window.add_child(grid)
			line.add_child(_window)
			stack.add_child(line)
		else:
			stack.add_child(grid)

	func _enter_tree() -> void:
		var studio := LookPhotos.open()
		if studio and not studio.photo_taken.is_connected(_on_photo):
			studio.photo_taken.connect(_on_photo)

	func _on_photo(key: String) -> void:
		if key == "%s:%s" % _shown:
			_thing.queue_redraw()

	func show_thing(of: String, id: String) -> void:
		_shown = [of, id]
		_thing.queue_redraw()

	func show_color(id: String) -> void:
		for key in _dots:
			_dots[key].chosen = key == id
		_color.text = _names.get(id, "")
		if _window and is_visible_in_tree():
			_window.ensure_control_visible.call_deferred(_dots[id])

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
		custom_minimum_size = Vector2(LobbyKit.tap(), LobbyKit.tap())
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		set_meta("sfx", "ui_equip")
		set_meta("ring", 0.0)      # drawn inside its own box
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for change in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
			change.connect(queue_redraw)

	func _draw() -> void:
		var c := size / 2
		var most := minf(size.x, size.y) / 2.0
		var r := most - (3.0 if chosen else 4.0 if is_hovered() else 6.0)
		if has_focus(true):
			draw_circle(c, most, UiKit.INK, true, -1, true)
			draw_circle(c, most - 2.0, Color.WHITE, true, -1, true)
		draw_circle(c, r, UiKit.INK, true, -1, true)
		if chosen:
			draw_circle(c, r - 2.5, Color.WHITE, true, -1, true)
		var inner := r - (6.0 if chosen else 2.5)
		draw_circle(c, inner, _color, true, -1, true)
		if _own:
			for i in 3:
				draw_arc(c, inner * 0.62, TAU * i / 3.0, TAU * (i + 1) / 3.0, 8, [UiKit.CORAL, UiKit.TEAL, UiKit.GOLD][i], inner * 0.62, true)

## One size of the body: a bead on a rod with five notches, and what this step gives and takes.
class Size extends PanelContainer:
	signal picked(size: String, id: String)
	var _size := ""
	var _step := UiKit.label("", UiKit.SMALL, UiKit.MUTED)
	var _rod := Rod.new()
	var _good := UiKit.label("", UiKit.SMALL, LobbyKit.GOOD)
	var _bad := UiKit.label("", UiKit.SMALL, LobbyKit.BAD)
	var _ends: Array[End] = []

	func _init(size: String, short: bool) -> void:
		_size = size
		var style := UiKit.block(LobbyKit.PAPER, 12, 4 if short else 8, 7)
		style.content_margin_left = 12
		style.content_margin_right = 12
		add_theme_stylebox_override("panel", style)
		material = LobbyKit.surface("paper")
		var stack := LobbyKit.column(0 if short else 1)
		add_child(stack)
		var line := LobbyKit.row(10)
		LobbyKit.grow(_rod)
		if short:
			var words := LobbyKit.column(-2)
			words.custom_minimum_size.x = 118
			words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			words.add_child(LobbyKit.title(GameData.body()[size].name, 20))
			words.add_child(_step)
			line.add_child(words)
			line.add_child(_rod)
		else:      # the smallest and the largest stand at the ends of the rod
			size_flags_vertical = Control.SIZE_EXPAND_FILL
			stack.alignment = BoxContainer.ALIGNMENT_CENTER
			var words := LobbyKit.row(8)
			var called := LobbyKit.title(GameData.body()[size].name, 21)
			LobbyKit.grow(called)
			words.add_child(called)
			_step.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			words.add_child(_step)
			stack.add_child(words)
			line.size_flags_vertical = Control.SIZE_EXPAND_FILL
			for way: int in [-1, 1]:
				var end := End.new(size, way * LookBody.MOST)
				end.pressed.connect(func(): _rod.value = way * LookBody.MOST)
				_ends.append(end)
			line.add_child(_ends[0])
			line.add_child(_rod)
			line.add_child(_ends[1])
		stack.add_child(line)
		_rod.tooltip_text = GameData.body()[size].name
		var trade := HFlowContainer.new()
		trade.add_theme_constant_override("h_separation", 18)
		trade.add_theme_constant_override("v_separation", -4)
		trade.add_child(_good)
		trade.add_child(_bad)
		stack.add_child(trade)
		_rod.value_changed.connect(func(value: float):
			var to := {}
			LookBody.set_step(to, _size, int(value))
			picked.emit(_size, to[_size]))

	func show_step(look: Dictionary) -> void:
		var step := LookBody.step(look, _size)
		_rod.set_value_no_signal(step)
		_rod.queue_redraw()
		for end in _ends:
			end.lit = end.step == step
		_step.text = GameData.body()[_size].steps[step + LookBody.MOST].name
		var lines := LookBody.stat_lines({_size: look[_size]})
		_good.text = "   ".join(lines.filter(func(l): return l.good).map(func(l): return l.text)) if lines else "No effect"
		_good.add_theme_color_override("font_color", LobbyKit.GOOD if lines else UiKit.MUTED)
		_bad.text = "   ".join(lines.filter(func(l): return not l.good).map(func(l): return l.text))
		_bad.visible = _bad.text != ""

## A toy of the smallest or largest size. Pressing it goes all the way there.
class End extends Button:
	var step := 0
	var lit := false:
		set(value): lit = value; queue_redraw()
	var _of := ""
	var _word := ""

	func _init(of: String, to: int) -> void:
		_of = of
		step = to
		var look := {}
		LookBody.set_step(look, of, to)
		_word = look[of]
		custom_minimum_size = Vector2(68, 46)
		tooltip_text = GameData.body()[of].steps[to + LookBody.MOST].name
		focus_mode = Control.FOCUS_NONE      # the rod does it with keys
		LobbyEditor._plain(self)
		set_meta("sfx", "")

	func _ready() -> void:
		var studio := LookPhotos.open()
		if studio and LookPhotos.photo(_of, _word) == null:
			studio.order(_of, _word)
			studio.photo_taken.connect(func(key: String): if key == "%s:%s" % [_of, _word]: queue_redraw())

	func _draw() -> void:
		draw_style_box(UiKit.block(UiKit.GOLD if lit else LobbyKit.PAPER.darkened(0.06), 12, 0, 0), Rect2(Vector2.ZERO, size))
		var picture := LookPhotos.photo(_of, _word)
		if picture:
			var side := minf(size.x, size.y) - 6.0
			draw_texture_rect(picture, Rect2((size - Vector2.ONE * side) / 2.0, Vector2.ONE * side), false)

class Rod extends HSlider:
	func _init() -> void:
		min_value = -LookBody.MOST
		max_value = LookBody.MOST
		step = 1.0
		custom_minimum_size = Vector2(180, LobbyKit.tap(48))
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for style in ["slider", "grabber_area", "grabber_area_highlight", "focus"]:
			add_theme_stylebox_override(style, StyleBoxEmpty.new())
		var none := ImageTexture.create_from_image(Image.create(44, 44, false, Image.FORMAT_RGBA8))   # drawn by hand below
		for texture in ["grabber", "grabber_highlight", "grabber_disabled"]:
			add_theme_icon_override(texture, none)
		for change in [focus_entered, focus_exited]:
			change.connect(queue_redraw)
		value_changed.connect(func(_v): Sound.play("ui_equip"); queue_redraw())

	func _draw() -> void:
		var y := size.y / 2.0
		var at := func(v: float) -> float: return lerpf(22.0, size.x - 22.0, (v - min_value) / (max_value - min_value))
		draw_line(Vector2(at.call(min_value), y), Vector2(at.call(max_value), y), UiKit.INK, 13, true)
		for v in range(int(min_value), int(max_value) + 1):
			draw_circle(Vector2(at.call(v), y), 11, UiKit.INK, true, -1, true)
			draw_circle(Vector2(at.call(v), y), 7, UiKit.TEAL if v == 0 else UiKit.SAND, true, -1, true)
		draw_line(Vector2(at.call(min_value) + 6, y), Vector2(at.call(max_value) - 6, y), UiKit.SAND, 5, true)
		draw_circle(Vector2(at.call(0), y), 7, UiKit.TEAL, true, -1, true)
		var x: float = at.call(value)
		if has_focus(true):
			draw_circle(Vector2(x, y), 25, UiKit.INK, true, -1, true)
			draw_circle(Vector2(x, y), 23, Color.WHITE, true, -1, true)
		draw_circle(Vector2(x, y + 2), 19, UiKit.INK, true, -1, true)
		draw_circle(Vector2(x, y - 1), 15, UiKit.CORAL, true, -1, true)
		draw_circle(Vector2(x - 5, y - 6), 4, Color(1, 1, 1, 0.7), true, -1, true)
