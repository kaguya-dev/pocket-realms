class_name LobbyMirror
extends VBoxContainer
## The cosmetics corner of the shop: pick a look, your toy wears it at once in front of the mirror, and
## only then you decide whether it is worth your Ultra Gems.

signal trying(part: String, choice: String)     ## "" for nothing
signal chosen                                   ## something was picked by hand
signal bought
signal too_dear

const COLORS := {"forest": "a9d98a", "haunted": "b7a2dc", "future": "8fd8e8", "frozen": "bfe4f7", "desert": "f3cf8a", "table": "d8a0c0", "library": "8fc4b0", "circus": "f0a08c"}

var _globes := {}                  # world -> its snow globe
var _place := UiKit.sign_text("", UiKit.BUTTON)
var _grid := GridContainer.new()
var _cells: Array = []
var _picked: Array = []            # [part, choice] or empty
var _name := LobbyKit.wrapped(LobbyKit.title("", 23))
var _about := LobbyKit.wrapped(UiKit.label("", UiKit.SMALL, UiKit.MUTED))
var _kind := UiKit.label("", UiKit.SMALL, UiKit.MUTED)
var _go: Button
var _none: Control
var _short := false

## Every look that costs gems: [{part, choice, name, world, gems}], in the order of the worlds.
static func all() -> Array:
	var out := []
	for part in GameData.looks().parts:
		for entry in GameData.looks().parts[part]:
			if entry.size() > 2 and entry[2].has("gems"):
				out.append({"part": part, "choice": entry[0], "name": entry[1], "world": entry[2].world, "gems": int(entry[2].gems)})
	out.sort_custom(func(a, b): return [GameData.WORLDS.find(a.world), a.gems, a.name] < [GameData.WORLDS.find(b.world), b.gems, b.name])
	return out

func _init() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var worlds := GameData.WORLDS.filter(func(w): return all().any(func(one): return one.world == w))
	_none = _empty_box()
	add_child(_none)
	_none.visible = worlds.is_empty()
	if worlds.is_empty():
		return
	var low := (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size.y <= 640.0
	var line := LobbyKit.row(2)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var fingers := LobbyKit.tap() > 44.0 or low and worlds.size() > 6      # then every globe is as wide as a thumb, and the row moves
	if fingers:
		var row := ScrollContainer.new()
		row.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		row.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		row.follow_focus = true
		row.add_child(line)
		add_child(row)
	else:
		add_child(line)
	for id: String in worlds:
		var globe := LobbyGlobeButton.new(id)
		globe.wide = 54.0 if low else 60.0
		globe.narrow = minf(((326.0 if low else 386.0) - 2.0 * (worlds.size() - 1) - globe.wide) / maxf(worlds.size() - 1, 1), globe.wide)
		if fingers:
			globe.wide = 72.0
			globe.narrow = 68.0
		globe.custom_minimum_size = Vector2(globe.narrow, 72 if low else 88)
		globe.pressed.connect(_show_world.bind(id))
		line.add_child(globe)
		_globes[id] = globe
	_short = low
	if low:
		_place.add_theme_font_size_override("font_size", UiKit.SMALL)
		add_theme_constant_override("separation", 5)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place.visible = not low      # the raised globe says it; two rows of looks are worth more
	add_child(_place)
	var window := ScrollContainer.new()
	window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	window.follow_focus = true
	add_child(window)
	var inset := MarginContainer.new()
	LobbyKit.grow(inset)
	for side in ["left", "top", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 7)
	window.add_child(inset)
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	inset.add_child(_grid)
	var sheet := LobbyKit.paper(LobbyKit.PAPER, 10)
	add_child(sheet)
	var stack := LobbyKit.column(4)
	sheet.add_child(stack)
	var title := LobbyKit.row(8)      # what it is called, and where it is worn
	title.add_child(_name)
	_kind.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_child(_kind)
	stack.add_child(title)
	stack.add_child(_about)
	_kind.visible = not low
	_go = LobbyKit.button("", UiKit.TEAL, UiKit.BUTTON, "ui_equip")
	_go.custom_minimum_size.y = LobbyKit.tap(58)
	_go.pressed.connect(_press)
	if low:      # its name beside the button
		title.add_child(_go)
		_go.custom_minimum_size.x = 168
	else:
		stack.add_child(_go)
	_show_world(worlds[0])

func _empty_box() -> Control:
	var sheet := LobbyKit.paper()
	var words := LobbyKit.wrapped(UiKit.label("The mirror is still being polished. New looks will hang here soon.", UiKit.BODY))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sheet.add_child(words)
	return sheet

func _show_world(id: String) -> void:
	for key in _globes:
		_globes[key].chosen = key == id
	if is_visible_in_tree():
		Profile.saw_looks(id)
	_place.text = GameData.world(id).name
	LobbyKit.clear(_grid)
	_cells.clear()
	for one in all().filter(func(one): return one.world == id):
		var cell := LookCell.new(one)
		cell.pressed.connect(pick.bind(one.part, one.choice))
		_grid.add_child(cell)
		_cells.append(cell)
	let_go()

## The first press puts it on for a look. The second wears it, or goes to the button that buys it: gems
## are never spent by pressing twice too fast.
func pick(part: String, choice: String) -> void:
	if _picked == [part, choice]:
		if Profile.owns(part, choice):
			_press()
		else:
			_go.grab_focus()
		return
	_picked = [part, choice]
	trying.emit(part, choice)
	chosen.emit()
	refresh()

func _now() -> Dictionary:
	for cell in _cells:
		if _picked == [cell.look.part, cell.look.choice]:
			return cell.look
	return {}

func _wears(one: Dictionary) -> bool: return Profile.data.look.get(one.part) == one.choice

func refresh() -> void:
	if _none.visible:
		return
	var fresh := Profile.new_looks()
	for id: String in _globes:
		_globes[id].locked = not Profile.progress.may_enter(id)
		_globes[id].fresh = id in fresh
	for cell in _cells:
		cell.chosen = _picked == [cell.look.part, cell.look.choice]
		cell.show_state(Profile.owns(cell.look.part, cell.look.choice), _wears(cell.look))
	var one := _now()
	_go.visible = not one.is_empty()
	_about.visible = true
	_kind.visible = not one.is_empty() and not _short
	if one.is_empty():
		_name.text = "Try something on"
		_about.text = "What you buy here is for all your toys, also the ones you make later."
		return
	_name.text = one.name
	_kind.text = LobbyEditor.PARTS[LobbyEditor.PARTS.find_custom(func(p): return p[0] == one.part)][1]
	LobbyKit.clear(_go)
	if Profile.owns(one.part, one.choice):
		var worn := _wears(one)
		var fixed := worn and _bare(one.part) == ""
		var over := Profile.equipped("hat") if one.part == "hat" and not Profile.data.look.hide.hat else {}
		_about.text = "Yours, for all your toys." if over.is_empty() else LobbyKit.t("Covered by your %s. Hide it in Gear.") % LobbyKit.t(GameData.items()[over.id].name)
		LobbyKit.recolor(_go, UiKit.SAND if worn else UiKit.TEAL)
		_label("In use" if fixed else "Take off" if worn else "Wear it", 0, not worn)
		return
	if Profile.look_waits(one.part, one.choice) != "":
		_about.text = LobbyKit.t("Can be bought once %s is open.") % LobbyKit.t(GameData.world(one.world).name)
		_about.visible = true
		LobbyKit.recolor(_go, UiKit.SAND)
		_label("Still locked", 0, false)
		return
	var missing: int = one.gems - int(Profile.account.gems)
	_about.text = LobbyKit.t("You need %d more Ultra Gems. The first win in each world and difficulty brings some.") % missing if missing > 0 else "For all your toys, for good."
	LobbyKit.recolor(_go, UiKit.TEAL if missing <= 0 else UiKit.SAND)
	_about.visible = missing > 0 or not _short
	_label("Buy", one.gems, missing <= 0)

func _label(text: String, gems: int, bright: bool) -> void:
	var line := LobbyKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(_word(text, bright))
	if gems > 0:
		line.add_child(LobbyKit.centered(IconView.new("gem", "", 30)))
		line.add_child(_word(str(gems), bright))
	LobbyKit.fill(_go, line, Vector4(6, 3, 6, 9))

func _word(text: String, bright: bool) -> Label:
	var out := UiKit.sign_text(text, 22, Color.WHITE) if bright else LobbyKit.title(text, 22)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return out

## What a toy wears there with nothing on, or "" when that place can't be empty.
static func _bare(part: String) -> String:
	return "none" if GameData.looks().parts[part].any(func(entry): return entry[0] == "none") else ""

func _press() -> void:
	var one := _now()
	if one.is_empty():
		return
	if not Profile.owns(one.part, one.choice):
		if Profile.buy_cosmetic(one.part, one.choice):
			Profile.set_look(one.part, one.choice)
			bought.emit()
		else:
			LobbyKit.wiggle(_go)
			if Profile.look_waits(one.part, one.choice) == "":
				too_dear.emit()
	elif not _wears(one):
		Profile.set_look(one.part, one.choice)
	elif _bare(one.part) != "":
		Profile.set_look(one.part, _bare(one.part))
		trying.emit("", "")
	refresh()

## Leaves everything as you really wear it.
func let_go() -> void:
	_picked = []
	trying.emit("", "")
	refresh()

func first_focus() -> Control: return _cells[0] if _cells else null

## A look on a little card: its picture, and its price or a tick.
class LookCell extends Button:
	var look: Dictionary
	var chosen := false:
		set(value): chosen = value; queue_redraw()
	var _owned := false
	var _worn := false
	var _waits := false              ## its world is still shut: only a shadow of it

	func _init(one: Dictionary) -> void:
		look = one
		custom_minimum_size = Vector2(100, 122 if (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size.y <= 640.0 else 148)
		LobbyKit.grow(self)
		tooltip_text = one.name
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", LobbyKit.focus_ring(12))
		UiKit.juice(self)

	func _ready() -> void:
		var studio := LookPhotos.open()
		if studio and LookPhotos.photo(look.part, look.choice) == null:
			studio.order(look.part, look.choice)
			studio.photo_taken.connect(_on_photo)

	func _on_photo(key: String) -> void:
		if key == "%s:%s" % [look.part, look.choice]:
			queue_redraw()

	func show_state(owned: bool, worn: bool) -> void:
		_owned = owned
		_worn = worn
		_waits = Profile.look_waits(look.part, look.choice) != ""
		queue_redraw()

	func _draw() -> void:
		if chosen:
			draw_style_box(UiKit.block(Color.WHITE, 18, 0, 4), Rect2(Vector2(-4, -4), size + Vector2(8, 8)))
		draw_style_box(UiKit.block(UiKit.GOLD if _worn else LobbyKit.PAPER, 14, 0, 7), Rect2(Vector2.ZERO, size))
		var side := minf(size.x - 8.0, size.y - 36.0)
		var box := Rect2(Vector2((size.x - side) / 2.0, 7), Vector2.ONE * side)
		draw_circle(box.get_center(), side * 0.46, Color(COLORS.get(look.world, "9fc4c0"), 0.75), true, -1, true)
		var picture := LookPhotos.photo(look.part, look.choice)
		if picture:
			draw_texture_rect(picture, box, false, Color(0.22, 0.16, 0.24, 0.62) if _waits else Color.WHITE)
		var font := UiKit.title_font()
		var foot := size.y - 17.0
		if _owned:
			var word := tr("Worn" if _worn else "Yours")
			var long := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY).x
			var left := (size.x - long - 22.0) / 2.0
			LobbyGlyph.paint(self, "check", Rect2(left, foot - 14, 17, 17), UiKit.INK if _worn else LobbyKit.GOOD)
			draw_string(font, Vector2(left + 22, foot), word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY, UiKit.INK if _worn else LobbyKit.GOOD)
			return
		if _waits:
			LobbyGlyph.paint(self, "lock", Rect2(size.x / 2.0 - 10.0, foot - 16.0, 20, 20), UiKit.INK)
			return
		var text := str(look.gems)
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var from := (size.x - wide - 26.0) / 2.0
		for part in HudIconArt.parts("gem"):
			HudArt.fill(get_canvas_item(), HudArt.moved(part[0], Vector2(from + 10, foot - 6), 11.0), part[1])
		draw_string(font, Vector2(from + 26, foot + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.INK)
