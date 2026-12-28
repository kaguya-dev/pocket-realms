class_name LobbyShelf
extends Node3D
## A shelf with five toy boxes: pick who to play, make a new toy, or say goodbye to one.
## Opens on top of the menu or the lobby, with its own corner of the workshop far from theirs.

signal done               ## closed; Profile.data is whoever was picked

const GAP := 2.85
const BOX := Vector3(2.62, 3.75, 1.9)
const FLOOR := 0.14       ## toys stand on the bottom of their box

var suggested := ""       ## a name to start from
var _cam := LobbyCamera.new()
var _boxes: Array[Node3D] = []
var _toys := {}            # slot -> {visual, key}
var _cards: Array = []     # the button over each box
var _root := Control.new()
var _main := Control.new()
var _shelf_ui := Control.new()
var _create: LobbyCreate
var _popup: LobbyPopup
var _picked := 0
var _play: Button
var _throw: Button
var _why: Label
var _back: Button
var _turn := 0.0
var _look_back := false
var _old_camera: Camera3D

func _ready() -> void:
	position = Vector3(400, 0, 0)
	_old_camera = get_viewport().get_camera_3d()
	_build_room()
	add_child(_cam)
	_cam.current = true
	_picked = Profile.account.current
	_build_ui()
	for slot in Profile.CHARACTERS:
		_refresh_box(slot)
	if Profile.needs_class():
		_open_create(_picked, Profile.data)
	elif not Profile.has_character():
		_open_create(_picked, null)
	else:
		_show_shelf()
	_cam.jump()

func _exit_tree() -> void:
	if is_instance_valid(_old_camera) and _old_camera.is_inside_tree():
		_old_camera.current = true

# --- The shelf -----------------------------------------------------------------------

func _show_shelf() -> void:
	if _create:
		_create.queue_free()
		_create = null
	_shelf_ui.visible = true
	_turn = 0.0
	_look_back = false
	_cam.view({"focus": Vector3(0, 0.95, 0), "height": maxf(16.2 / _cam.aspect(), 8.2), "lift": 0.5, "free": 1.0})
	_refresh()
	_cards[_picked].button.grab_focus.call_deferred(true)

func pick(slot: int) -> void:
	if _create or _popup:
		return
	if Profile.characters()[slot] == null:
		_picked = slot
		_open_create(slot, null)
		return
	if slot == _picked:      # pressing it again plays it
		_play_picked()
		return
	_picked = slot
	if _toys.has(slot):
		_toys[slot].visual.squash(-1.2)
	_refresh()

func _refresh() -> void:
	var current: int = Profile.account.current
	if Profile.characters()[_picked] == null and Profile.has_character():
		_picked = current
	for slot in Profile.CHARACTERS:
		_refresh_box(slot)
		_refresh_card(slot)
	var hero: Variant = Profile.characters()[_picked]
	_play.visible = hero != null
	_throw.visible = hero != null
	_back.visible = Profile.has_character()
	if hero == null:
		_why.text = ""
		return
	_play.text = LobbyKit.t("Play as %s") % hero.name
	var in_party: bool = Net.active and _picked == current
	_throw.disabled = in_party
	_why.text = "This toy is in the party. Switch to another one to throw it away." if in_party and _count() > 1 else ""

func _count() -> int: return Profile.characters().filter(func(c): return c != null).size()

func _play_picked() -> void:
	if Profile.account.current != _picked:
		if not Profile.use_character(_picked):
			return
		if Net.active:
			Net.set_ready(false)      # friends should see the new toy before they start
	if Profile.needs_class():
		_open_create(_picked, Profile.data)
	else:
		_finish()

func _finish() -> void:
	done.emit()
	queue_free()

func _ask_delete() -> void:
	var hero: Dictionary = Profile.characters()[_picked]
	var box := LobbyPopup.new("Throw this toy away?", 520, UiKit.CORAL.darkened(0.12))
	var text := LobbyKit.wrapped(UiKit.label(LobbyKit.t("%s, level %d, will be gone for good, with all gold and items. Nobody can bring it back.") % [hero.name, hero.level], 20))
	var ask := LobbyKit.wrapped(UiKit.label(LobbyKit.t("Type %s to go ahead.") % hero.name, 20))
	var field := LineEdit.new()
	field.max_length = 16
	field.custom_minimum_size.y = LobbyKit.tap(52)
	field.add_theme_font_size_override("font_size", 23)
	for node in [text, ask, field]:
		box.body.add_child(node)
	var sure: Button = box.buttons([["Keep it", UiKit.TEAL, "ui_back", null], ["Throw away", UiKit.CORAL, "ui_click", _delete.bind(_picked)]])[1]
	LobbyKit.enable(sure, false)
	field.text_changed.connect(func(t: String): LobbyKit.enable(sure, t.strip_edges().to_lower() == hero.name.to_lower()))
	_open_popup(box)

func _delete(slot: int) -> void:
	Fx.dust(self, _boxes[slot].global_position + Vector3(0, 1, 0.4), Color("fff0d2"), 14, 0.4)
	Profile.delete_character(slot)
	_refresh()

func _open_popup(box: LobbyPopup) -> void:
	_popup = box
	box.closed.connect(func(): _popup = null)
	box.open(_root, _main)

# --- A new toy -----------------------------------------------------------------------

func _open_create(slot: int, old: Variant) -> void:
	_picked = slot
	_shelf_ui.visible = false
	_create = LobbyCreate.new(old if old else {}, old.name if old else suggested)
	_create.changed.connect(func(loadout: Dictionary):
		if old:
			loadout = Loadout.clean(Profile.loadout())
		_put_toy(slot, loadout)
		_paint_box(slot, Color(GameData.classes()[_create._classes.cls].color)))
	_create.framed.connect(_frame)
	_create.cancelled.connect(func():
		_drop_toy(slot)
		_show_shelf())
	_create.finished.connect(_created.bind(slot))
	_main.add_child(_create)

func _frame(part: String, back: bool) -> void:
	_look_back = back
	_turn = 0.0
	if part != "":
		_cam.view(LobbyCamera.on_toy(_boxes[_picked].position + Vector3.UP * FLOOR, part, _create.free_share()) if _create._classes.visible or not _toys.has(_picked) \
			else LobbyCamera.on_part(_boxes[_picked].position + Vector3.UP * FLOOR, _toys[_picked].visual.top(), part, _create.free_share(), Vector2(0.13, 0.09)))

func _created(cls: String, called: String, look: Dictionary, slot: int) -> void:
	if _create.only_class:
		var box := LobbyPopup.new(LobbyKit.t("Be an %s for good?" if GameData.classes()[cls].name.left(1) in "AEIOU" else "Be a %s for good?") % LobbyKit.t(GameData.classes()[cls].name), 480)
		var text := LobbyKit.wrapped(UiKit.label("A class can't be changed later.", 20))
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.body.add_child(text)
		box.buttons([["Yes, that's me", UiKit.TEAL, "class_pick", func(): Profile.choose_class(cls); _celebrate()], ["Look again", UiKit.SAND, "ui_back", null]])
		_open_popup(box)
	elif Profile.create_character(slot, cls, called, look):
		if Net.active:
			Net.set_ready(false)
		_celebrate()

func _celebrate() -> void:
	Sound.play("class_pick")
	_create.visible = false
	_frame("whole", false)
	_toys[_picked].visual.once("Cheer", 1.2)
	_toys[_picked].visual.squash(-1.6)
	Fx.dust(self, _boxes[_picked].global_position + Vector3(0, 0.3, 0.8), UiKit.GOLD, 16, 0.4)
	await get_tree().create_timer(1.0).timeout
	_finish()

# --- Input ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _popup:
			_popup.close()
		elif _create:
			_create.back()
		elif Profile.has_character():
			_finish()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and _create:
		_turn += event.relative.x * 0.012

func _process(delta: float) -> void:
	for slot in _boxes.size():
		var front := not _create and slot == _picked and _toys.has(slot)
		var box := _boxes[slot]
		box.position.z = lerpf(box.position.z, 0.55 if front else 0.0, 1.0 - exp(-10.0 * delta))
		if _toys.has(slot):
			var goal := _cam.facing(box.position)
			if _create and slot == _picked:
				goal += _turn + (PI * 0.86 if _look_back else 0.0)
			var visual: CharacterVisual = _toys[slot].visual
			visual.rotation.y = lerp_angle(visual.rotation.y, goal, 1.0 - exp(-9.0 * delta))
	if _shelf_ui.visible:
		_place_cards()

# --- Toys in their boxes -------------------------------------------------------------

func _refresh_box(slot: int) -> void:
	var hero: Variant = Profile.characters()[slot]
	if hero == null:
		_drop_toy(slot)
		return
	_put_toy(slot, _loadout_of(hero))
	_paint_box(slot, _class_color(hero))

func _class_color(hero: Dictionary) -> Color:
	return Color(GameData.classes().get(hero["class"], {}).get("color", "c9b79a"))

func _loadout_of(hero: Dictionary) -> Dictionary:
	var build: Dictionary = hero.builds[hero.build]
	var equip := {}
	for item in hero.bag:
		for slot in Profile.SLOTS:
			if build.equip.get(slot, "") == item.uid:
				equip[slot] = item
	return Loadout.clean({"class": hero["class"], "look": hero.look, "equip": equip, "level": hero.level})

func _put_toy(slot: int, loadout: Dictionary) -> void:
	var key := LobbyStage.toy_key(loadout)
	var old: Dictionary = _toys.get(slot, {})
	if not old.is_empty() and old.key == key:
		return
	var visual := CharacterVisual.new()
	_boxes[slot].add_child(visual)
	visual.position.y = FLOOR
	visual.setup_hero(loadout)
	visual.life.watch_pointer = true
	visual.loop("Idle")
	visual.squash(-0.9)
	if old:
		visual.rotation.y = old.visual.rotation.y
		old.visual.queue_free()
	_toys[slot] = {"visual": visual, "key": key}
	_boxes[slot].get_node("Spare").visible = false

func _drop_toy(slot: int) -> void:
	if _toys.has(slot):
		_toys[slot].visual.queue_free()
		_toys.erase(slot)
	_boxes[slot].get_node("Spare").visible = true
	_paint_box(slot, Color("d9b078"))

func _paint_box(slot: int, color: Color) -> void:
	_boxes[slot].get_node("Back").material_override = Toy.solid(color)
	for side in ["Left", "Right", "Top"]:
		_boxes[slot].get_node(side).material_override = Toy.solid(color.darkened(0.22))

# --- Interface -----------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	for node in [_root, _main, _shelf_ui]:
		node.set_anchors_preset(Control.PRESET_FULL_RECT)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = LobbyKit.theme()
	layer.add_child(_root)
	_root.add_child(_main)
	Handheld.keep_safe(_main)
	_main.add_child(_shelf_ui)
	_shelf_ui.visible = false
	var heading := UiKit.sign_text("Your toys", UiKit.TITLE)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shelf_ui.add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	heading.offset_top = 10
	for slot in Profile.CHARACTERS:
		_cards.append(_card(slot))
	var line := LobbyKit.row(12)
	_shelf_ui.add_child(line)
	line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	line.grow_vertical = Control.GROW_DIRECTION_BEGIN
	line.offset_left = 24
	line.offset_right = -24
	line.offset_top = -16
	line.offset_bottom = -16
	_back = LobbyKit.button("Back", UiKit.SAND, UiKit.BUTTON, "ui_back")
	_back.custom_minimum_size = Vector2(110, LobbyKit.tap(62))
	_back.pressed.connect(_finish)
	line.add_child(_back)
	_throw = LobbyKit.danger_button("Throw away")
	_throw.custom_minimum_size.y = LobbyKit.tap(62)
	_throw.pressed.connect(_ask_delete)
	line.add_child(_throw)
	_why = LobbyKit.wrapped(UiKit.sign_text("", UiKit.BODY))
	_why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_why)
	_play = LobbyKit.as_is_button(LobbyKit.go_button("", 26, "ui_equip"))
	_play.custom_minimum_size = Vector2(340, LobbyKit.tap(62))
	_play.pressed.connect(_play_picked)
	line.add_child(_play)

## One button covers a box and the plate under it.
func _card(slot: int) -> Dictionary:
	var b := Button.new()
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", LobbyKit.focus_ring(14))
	b.pressed.connect(pick.bind(slot))
	_shelf_ui.add_child(b)
	var plate := LobbyKit.paper(LobbyKit.PAPER, 8)
	b.add_child(plate)
	plate.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var stack := LobbyKit.column(-1)
	plate.add_child(stack)
	var name := LobbyKit.trimmed(LobbyKit.as_is(LobbyKit.title("", 22)))
	var what := LobbyKit.trimmed(UiKit.label("", UiKit.SMALL))
	for l in [name, what]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(l)
	var gold := LobbyKit.row(6)
	gold.alignment = BoxContainer.ALIGNMENT_CENTER
	gold.custom_minimum_size.y = 28
	stack.add_child(gold)
	LobbyKit.ignore_mouse(plate)
	return {"button": b, "plate": plate, "name": name, "what": what, "gold": gold}

func _refresh_card(slot: int) -> void:
	var card: Dictionary = _cards[slot]
	var hero: Variant = Profile.characters()[slot]
	LobbyKit.clear(card.gold)
	var tint := UiKit.GOLD if slot == _picked and hero else LobbyKit.PAPER if hero else Color("d9c19a")
	card.plate.add_theme_stylebox_override("panel", UiKit.block(tint, 12, 8, 7))
	if hero == null:
		card.name.text = LobbyKit.t("New toy")
		card.what.text = "This box is empty"
		card.gold.add_child(LobbyGlyph.new("plus", 24, LobbyKit.GOOD))
		return
	card.name.text = hero.name
	var kind: String = GameData.classes().get(hero["class"], {}).get("name", "Class not picked")
	card.what.text = LobbyKit.t("Level %d %s") % [hero.level, LobbyKit.t(kind)]
	card.gold.add_child(LobbyKit.price(hero.gold, 18))
	LobbyKit.ignore_mouse(card.gold)

func _place_cards() -> void:
	for slot in _cards.size():
		var base := _boxes[slot].global_position + Vector3(0, 0, BOX.z / 2)
		var left := _cam.unproject_position(base + Vector3(-BOX.x / 2, BOX.y, 0))
		var right := _cam.unproject_position(base + Vector3(BOX.x / 2, -0.16, 0))
		var b: Button = _cards[slot].button
		b.position = left - _main.position
		b.size = Vector2(right.x - left.x, right.y - left.y + _cards[slot].plate.size.y + 4)

# --- The room ------------------------------------------------------------------------

func _build_room() -> void:
	for light in [[Vector3(-40, -32, 0), "ffd9a0", 1.05, true], [Vector3(-25, 190, 0), "ff9ecb", 0.3, false], [Vector3(-8, 14, 0), "fff0d8", 0.35, false]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = light[0]
		lamp.light_color = Color(light[1])
		lamp.light_energy = light[2]
		lamp.shadow_enabled = light[3]
		lamp.shadow_blur = 1.4
		lamp.directional_shadow_max_distance = 40.0
		add_child(lamp)
	for i in 16:
		_box(Vector3(1.86, 16, 0.3), Vector3(-14.2 + i * 1.9, 1, -2.4), Color("3f8583").lightened(0.05) if i % 2 else Color("3f8583").darkened(0.05))
	for y: float in [-0.2, 4.9]:
		_box(Vector3(15.4, 0.4, 3.4), Vector3(0, y, -0.4), Color("bb7438"))
		_box(Vector3(15.4, 0.1, 0.1), Vector3(0, y + 0.16, 1.32), Color("e2a463"))
	for x: float in [-7.55, 7.55]:
		_box(Vector3(0.4, 12, 3.4), Vector3(x, 0.4, -0.4), Color("a8612f"))
	_box(Vector3(15.4, 0.4, 3.4), Vector3(0, -4.6, -0.4), Color("bb7438"))
	for slot in Profile.CHARACTERS:
		_boxes.append(_build_box(slot))

func _build_box(slot: int) -> Node3D:
	var root := Node3D.new()
	root.position.x = (slot - 2) * GAP
	add_child(root)
	var kraft := Color("d9b078")
	for part in [["Back", Vector3(BOX.x, BOX.y, 0.1), Vector3(0, BOX.y / 2, -BOX.z / 2)],
			["Left", Vector3(0.1, BOX.y, BOX.z), Vector3(-BOX.x / 2 + 0.05, BOX.y / 2, 0)], ["Right", Vector3(0.1, BOX.y, BOX.z), Vector3(BOX.x / 2 - 0.05, BOX.y / 2, 0)],
			["Top", Vector3(BOX.x, 0.1, BOX.z), Vector3(0, BOX.y - 0.05, 0)], ["Floor", Vector3(BOX.x, 0.14, BOX.z), Vector3(0, 0.07, 0)]]:
		var node := _box(part[1], part[2], kraft, root)
		node.name = part[0]
	# A cardboard window frame with a paper star, like shop toys have.
	for bar in [[Vector3(BOX.x, 0.3, 0.06), Vector3(0, BOX.y - 0.15, BOX.z / 2)], [Vector3(BOX.x, 0.16, 0.06), Vector3(0, 0.08, BOX.z / 2)]]:
		_box(bar[0], bar[1], Color("f6e3b8"), root)
	for i in 12:
		var ray := PrismMesh.new()
		ray.size = Vector3(0.42, 1.5, 0.02)
		var a := TAU * i / 12.0
		var node := LobbyStage.put(ray, Vector3(sin(a) * 0.75, 1.75 + cos(a) * 0.75, -BOX.z / 2 + 0.07), Color("fff3d9"), root)
		node.rotation.z = PI - a
		node.material_override = Toy.flat(Color(1, 0.97, 0.88, 0.3))
	var spare := LobbyStage.spare_key()
	spare.name = "Spare"
	spare.position = Vector3(0, 1.35, 0)
	spare.scale = Vector3.ONE * 1.25
	root.add_child(spare)
	return root

func _box(size: Vector3, pos: Vector3, color: Color, parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return LobbyStage.put(mesh, pos, color, parent)
