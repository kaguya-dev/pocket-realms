class_name LobbyStage
extends Node3D
## The toymaker's workbench where the party stands between missions.

const GAP := 2.9
const FOV := 30.0
const PARTY_WIDTH := 12.1      ## stands and name plates of four friends

var cam := Camera3D.new()
var _toys := {}           ## slot -> {visual, key: what it was built from, sum: whole loadout}
var _stands: Array[Node3D] = []
var _ghosts: Array[Node3D] = []
var _globe := Node3D.new()
var _me := 0
var _turn := 0.0          ## extra turn of your own toy, from dragging
var _facing := 0.0
var _look_back := false
var _shot := {"focus": Vector3(0, 1.3, 0), "height": 8.6, "free": 0.67, "lift": 2.6}
var _now := {}
var _time := 0.0

func _ready() -> void:
	_build_room()
	_build_bench()
	_build_globe()
	for slot in Net.MAX_PLAYERS:
		_build_stand(slot)
	cam.fov = FOV
	cam.far = 120.0
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = Settings.get_value("blur")
	Settings.changed.connect(_show_blur)
	lens.dof_blur_far_transition = 9.0
	lens.dof_blur_amount = 0.045
	cam.attributes = lens
	add_child(cam)
	_now = _shot.duplicate()
	_now.height = 13.0       # drifts in when the lobby opens
	_place()

func _show_blur() -> void:
	(cam.attributes as CameraAttributesPractical).dof_blur_far_enabled = Settings.get_value("blur")

func spot(slot: int) -> Vector3:
	return Vector3((slot - 1.5) * GAP, 0, 0.55 if slot in [1, 2] else 0.0)

# --- Characters ----------------------------------------------------------------------

func show_party(players: Dictionary, my_id: int) -> void:
	var seen := []
	for id in players:
		var p: Dictionary = players[id]
		seen.append(p.slot)
		if id == my_id:
			_me = p.slot
		_show_toy(p.slot, Loadout.clean(Profile.loadout()) if id == my_id else p.loadout)
	for slot: int in _toys.keys():
		if not slot in seen:
			Fx.dust(self, _toys[slot].visual.global_position)
			_toys[slot].visual.queue_free()
			_toys.erase(slot)
	for slot in Net.MAX_PLAYERS:
		_ghosts[slot].visible = not slot in seen

func _show_toy(slot: int, loadout: Dictionary) -> void:
	var weapon: Dictionary = loadout.equip.weapon
	var key := str(loadout.look, weapon.get("id"), weapon.get("rarity"))
	var whole := str(loadout.look, loadout.equip)
	var old: Dictionary = _toys.get(slot, {})
	if not old.is_empty() and old.whole == whole:
		return
	var visual: CharacterVisual = old.get("visual")
	if old.is_empty() or old.key != key:
		if visual:
			visual.queue_free()
		visual = CharacterVisual.new()
		_stands[slot].add_child(visual)
		visual.position.y = 0.62
		visual.setup_hero(loadout)
		visual.loop("Idle")
		visual.rotation.y = _facing_of(slot)
	_toys[slot] = {"visual": visual, "key": key, "whole": whole}
	hop(slot, old.is_empty())

func hop(slot: int, cheer := false) -> void:
	if not _toys.has(slot):
		return
	var visual: CharacterVisual = _toys[slot].visual
	visual.once("Cheer" if cheer else "Jump_Full_Short", 1.1 if cheer else 0.55)
	visual.squash(-1.1)
	Fx.dust(self, _stands[slot].global_position + Vector3.UP * 0.6, Color("fff0d2"), 7, 0.24)

func cheer(slot: int) -> void: hop(slot, true)

func turn(by: float) -> void: _turn += by

## Shows the back of your toy, where the cape and key are.
func look_back(on: bool) -> void:
	_look_back = on
	_turn = 0.0

func _facing_of(slot: int) -> float:
	# Always toward the camera, whatever side it stands on.
	var to := cam.position - spot(slot)
	return atan2(to.x, to.z) * 0.8

# --- Camera --------------------------------------------------------------------------

## free: the share of the screen, from the left, that panels leave open.
func view(close: bool, free: float) -> void:
	_turn = 0.0
	_look_back = false
	if close:
		_shot = {"focus": spot(_me) + Vector3(0, 1.72, 0), "height": 4.9, "free": free, "lift": 0.75}
	else:
		_shot = {"focus": Vector3(0, 2.15, 0), "height": PARTY_WIDTH / (free * _aspect()), "free": free, "lift": 2.6}

func jump_to_view() -> void:
	_now = _shot.duplicate()
	_place()

func _aspect() -> float:
	var size := get_viewport().get_visible_rect().size
	return size.x / size.y

func _process(delta: float) -> void:
	_time += delta
	var follow := 1.0 - exp(-5.0 * delta)
	for key in _shot:
		_now[key] = lerp(_now[key], _shot[key], follow)
	_place()
	_globe.rotation.y += delta * 0.12
	for slot: int in _toys:
		var visual: CharacterVisual = _toys[slot].visual
		var goal := _facing_of(slot)
		if slot == _me:
			goal += _turn + (PI * 0.86 if _look_back else 0.0)
		visual.rotation.y = lerp_angle(visual.rotation.y, goal, 1.0 - exp(-9.0 * delta))
	for i in _ghosts.size():
		_ghosts[i].rotation.y = _time * 0.9 + i
		_ghosts[i].position.y = 1.55 + sin(_time * 1.6 + i) * 0.1

func _place() -> void:
	var distance: float = _now.height / 2.0 / tan(deg_to_rad(FOV / 2.0))
	var half_width: float = _now.height / 2.0 * _aspect()
	var focus: Vector3 = _now.focus
	cam.position = focus + Vector3((1.0 - _now.free) * half_width, _now.lift, distance)
	cam.rotation = Vector3(-atan2(_now.lift, distance), 0, 0)
	(cam.attributes as CameraAttributesPractical).dof_blur_far_distance = distance + 1.8

## Where a name plate belongs on screen, just under a stand.
func plate_point(slot: int) -> Vector2:
	return cam.unproject_position(_stands[slot].global_position + Vector3(0, 0.0, 1.2))

# --- The room ------------------------------------------------------------------------

func _build_room() -> void:
	var light := Realm.new()
	add_child(light)
	light.add_atmosphere(false)
	# A desk lamp near the camera, so faces under big hats stay friendly.
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-8, 14, 0)
	lamp.light_color = Color("fff0d8")
	lamp.light_energy = 0.3
	add_child(lamp)
	# Green-blue boards with a window to the evening sky.
	var wall := Color("3f8583")
	for i in 26:
		var x := -24.0 + i * 1.9
		var tint := wall.lightened(0.05) if i % 2 else wall.darkened(0.05)
		if x > -10.5 and x < -4.0:
			_box(Vector3(1.86, 6.0, 0.3), Vector3(x, -1.6, -8), tint)
			_box(Vector3(1.86, 6.0, 0.3), Vector3(x, 11.2, -8), tint)
		else:
			_box(Vector3(1.86, 20.0, 0.3), Vector3(x, 4.0, -8), tint)
	var frame := Color("f3e2bd")
	for bar in [[Vector3(7.9, 0.5, 0.6), Vector3(-7.25, 1.5, -7.8)], [Vector3(7.9, 0.5, 0.6), Vector3(-7.25, 8.1, -7.8)], [Vector3(0.5, 6.8, 0.6), Vector3(-11.1, 4.8, -7.8)],
			[Vector3(0.5, 6.8, 0.6), Vector3(-3.4, 4.8, -7.8)], [Vector3(0.25, 6.8, 0.3), Vector3(-7.25, 4.8, -7.8)], [Vector3(7.6, 0.25, 0.3), Vector3(-7.25, 5.0, -7.8)]]:
		_box(bar[0], bar[1], frame)
	_box(Vector3(8.6, 0.3, 1.3), Vector3(-7.25, 1.2, -7.4), frame)
	# Shelf with toys that wait for their turn.
	_box(Vector3(15, 0.4, 2.0), Vector3(6.0, 4.6, -7.0), Color("b9713f"))
	for x: float in [0.2, 6.0, 11.8]:
		_box(Vector3(0.35, 1.1, 1.5), Vector3(x, 4.0, -7.1), Color("8f5230"))
	_blocks(Vector3(1.0, 4.8, -6.8), "TOY")
	for i in 4:
		_paint_pot(Vector3(5.6 + i * 1.25, 4.8, -6.9), [Color("ff6b52"), Color("ffc53d"), Color("22b5ad"), Color("ce93d8")][i])
	# Tools on their pegs.
	var x := 1.4
	for tool in [["shield_round", 1.5, 0.0], ["sword_2handed", 1.25, PI], ["axe_2handed", 1.25, 0.0], ["staff", 1.2, 0.0], ["shield_spikes", 1.5, 0.0]]:
		var node: Node3D = load("res://assets/items/%s.gltf" % tool[0]).instantiate()
		node.position = Vector3(x, 2.0, -7.45)
		node.scale = Vector3.ONE * tool[1]
		node.rotation.z = tool[2]
		if tool[0].begins_with("shield"):
			node.rotation.y = 0.0
		add_child(node)
		Toy.paint(node, 0.02)
		x += 2.4

func _build_bench() -> void:
	var tones := [Color("c98243"), Color("bb7438"), Color("d08b4c"), Color("c07a3d")]
	for i in 9:
		var plank := _box(Vector3(44, 0.6, 1.36), Vector3(0, -0.3, -6.6 + i * 1.4), tones[i % 4])
		plank.position.y -= 0.02 * (i % 3)
	# The front edge doubles as a ruler.
	_box(Vector3(44, 1.1, 0.5), Vector3(0, -0.5, 5.4), Color("f0c465"))
	_box(Vector3(44, 5.0, 0.4), Vector3(0, -3.5, 5.3), Color("8a4b2f"))
	for i in 81:
		var tall := 0.55 if i % 5 == 0 else 0.3
		_box(Vector3(0.06, tall, 0.04), Vector3(-16 + i * 0.4, -tall / 2, 5.66), UiKit.INK)
	# A green cutting mat under the party.
	_box(Vector3(13.6, 0.06, 4.6), Vector3(0, 0.03, 0.2), Color("3f9c7c"))
	_box(Vector3(13.1, 0.06, 4.1), Vector3(0, 0.045, 0.2), Color("4fae8b"))
	for i in 13:
		_box(Vector3(0.03, 0.02, 4.1), Vector3(-6 + i, 0.08, 0.2), Color("73c6a5"))
	for i in 4:
		_box(Vector3(13.1, 0.02, 0.03), Vector3(0, 0.08, -1.3 + i), Color("73c6a5"))
	_spool(Vector3(-8.0, 0, -3.2), Color("ff7eb0"), 1.0)
	_spool(Vector3(-9.6, 0, -1.6), Color("ffc53d"), 0.75)
	_spool(Vector3(8.7, 0, -1.9), Color("6fc3ff"), 0.95)
	_blocks(Vector3(-5.2, 0, -4.2), "PR")
	_pencil_tin(Vector3(6.4, 0, -4.0))
	_paint_pot(Vector3(9.6, 0, 0.2), Color("ff6b52"))
	_paint_pot(Vector3(-8.4, 0, 0.6), Color("22b5ad"))
	for b in [[Vector3(-7.2, 0.1, 2.6), "ffc53d"], [Vector3(7.4, 0.1, 2.3), "ff7eb0"], [Vector3(-2.7, 0.1, 3.4), "6fc3ff"], [Vector3(3.6, 0.1, 3.6), "ff6b52"]]:
		_button(b[0], Color(b[1]))

## The little world you are about to visit, on the bench behind the party.
func _build_globe() -> void:
	var root := Node3D.new()
	root.position = Vector3(-0.5, 2.6, -4.3)
	add_child(root)
	root.add_child(_globe)
	var realm := Realm.new()
	_globe.add_child(realm)
	realm.build(7, true)
	_globe.scale = Vector3.ONE * 0.115
	for part in realm.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = [part.multimesh.mesh.surface_get_material(0)] if part is MultiMeshInstance3D else []
		if part is MeshInstance3D:
			for i in part.get_surface_override_material_count():
				mats.append(part.get_surface_override_material(i))
		for m in mats:
			if m is ShaderMaterial and not m in Toy._shared.values():
				m.set_shader_parameter("sway", 0.0)    # wind is made for full-size trees
				m.set_shader_parameter("see_through", false)
	for body in realm.find_children("*", "StaticBody3D", true, false):
		body.queue_free()
	var glass := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 2.0
	ball.height = 4.0
	glass.mesh = ball
	glass.material_override = ShaderMaterial.new()
	glass.material_override.shader = preload("res://shaders/glass.gdshader")
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)
	_cylinder(1.35, 1.65, 0.8, Vector3(-0.5, 0.5, -4.3), Color("e2574c"))
	_cylinder(1.75, 1.85, 0.25, Vector3(-0.5, 0.12, -4.3), Color("ffc53d"))

func _build_stand(slot: int) -> void:
	var stand := Node3D.new()
	stand.position = spot(slot)
	add_child(stand)
	_stands.append(stand)
	var color: Color = GameData.SLOT_COLORS[slot]
	_cylinder(1.12, 1.2, 0.2, Vector3(0, 0.16, 0), Color("b9713f"), stand)
	_cylinder(0.98, 0.98, 0.3, Vector3(0, 0.36, 0), color, stand)
	_cylinder(1.12, 1.12, 0.14, Vector3(0, 0.55, 0), Color("e8b06c"), stand)
	stand.add_child(_ghost())

## A spare wind-up key turns over every free stand.
func _ghost() -> Node3D:
	var key := Node3D.new()
	var brass := Color("ffc53d")
	_cylinder(0.11, 0.11, 1.0, Vector3(0, -0.1, 0), brass, key)
	_cylinder(0.2, 0.2, 0.14, Vector3(0, 0.3, 0), brass, key)
	for side: float in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.17
		ring.outer_radius = 0.4
		_put(ring, Vector3(side * 0.33, 0.62, 0), brass, key).rotation.x = PI / 2
	_ghosts.append(key)
	return key

func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _put(mesh, pos, color, self)

func _cylinder(top: float, bottom: float, height: float, pos: Vector3, color: Color, parent: Node3D = self) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 40
	return _put(mesh, pos, color, parent)

func _put(mesh: Mesh, pos: Vector3, color: Color, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = Toy.solid(color)
	parent.add_child(node)
	return node

func _spool(pos: Vector3, color: Color, size: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * size
	add_child(root)
	for y: float in [0.15, 2.25]:
		_cylinder(1.0, 1.0, 0.3, Vector3(0, y, 0), Color("e8b06c"), root)
	for i in 6:
		_cylinder(0.8, 0.8, 0.27, Vector3(0, 0.46 + i * 0.3, 0), color, root)
		_cylinder(0.74, 0.74, 0.06, Vector3(0, 0.6 + i * 0.3, 0), color.darkened(0.25), root)

func _paint_pot(pos: Vector3, color: Color) -> void:
	_cylinder(0.5, 0.45, 0.85, pos + Vector3(0, 0.42, 0), Color("e9e2d6"))
	_cylinder(0.52, 0.52, 0.4, pos + Vector3(0, 0.4, 0), color)
	_cylinder(0.56, 0.56, 0.12, pos + Vector3(0, 0.88, 0), Color("c9c1b4"))
	_cylinder(0.46, 0.46, 0.04, pos + Vector3(0, 0.95, 0), color)

func _blocks(pos: Vector3, letters: String) -> void:
	var colors := [Color("ff8a65"), Color("ffd45e"), Color("6fc3ff"), Color("aed581")]
	for i in letters.length():
		var cube := _box(Vector3.ONE * 1.1, pos + Vector3(i * 1.28, 0.55, 0), colors[i % 4])
		cube.rotation.y = [0.2, -0.15, 0.1][i % 3]
		var face := Label3D.new()
		face.text = letters[i]
		face.font = UiKit.title_font()
		face.font_size = 170
		face.outline_size = 36
		face.outline_modulate = UiKit.INK
		face.pixel_size = 0.005
		face.position.z = 0.56
		cube.add_child(face)

func _pencil_tin(pos: Vector3) -> void:
	_cylinder(0.85, 0.85, 1.9, pos + Vector3(0, 0.95, 0), Color("6fc3ff"))
	_cylinder(0.9, 0.9, 0.15, pos + Vector3(0, 1.85, 0), Color("e9e2d6"))
	_cylinder(0.9, 0.9, 0.15, pos + Vector3(0, 0.15, 0), Color("e9e2d6"))
	for i in 5:
		var pencil := Node3D.new()
		var a := TAU * i / 5.0
		pencil.position = pos + Vector3(sin(a) * 0.4, 1.4, cos(a) * 0.4)
		pencil.rotation = Vector3(cos(a) * 0.2, 0, -sin(a) * 0.2)
		add_child(pencil)
		var color: Color = [Color("ffc53d"), Color("ff6b52"), Color("7fd65a"), Color("ff7eb0"), Color("ce93d8")][i]
		_cylinder(0.17, 0.17, 2.0, Vector3(0, 0.6, 0), color, pencil)
		_cylinder(0.06, 0.17, 0.35, Vector3(0, 1.77, 0), Color("ffe2b0"), pencil)
		_cylinder(0.0, 0.06, 0.14, Vector3(0, 2.0, 0), color, pencil)

func _button(pos: Vector3, color: Color) -> void:
	_cylinder(0.42, 0.42, 0.14, pos, color)
	for a in 4:
		_cylinder(0.07, 0.07, 0.03, pos + Vector3(sin(a * PI / 2 + 0.6), 0, cos(a * PI / 2 + 0.6)) * 0.15 + Vector3.UP * 0.075, color.darkened(0.55))
