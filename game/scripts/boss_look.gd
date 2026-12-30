class_name BossLook
## Turns a skeleton warrior into the Grand Winder: tin barrel chest, crown, moustache,
## mallet and a huge key. Everything is built from simple shapes.

const GOLD := Color("ffc53d")
const RED := Color("e8434f")
const CREAM := Color("fff0d2")
const TEAL := Color("2fb8ac")
const LINE := 0.05

var key: Node3D
var crown: Node3D
var mallet: Node3D
var gems: Array[ShaderMaterial] = []      ## glow brighter with every phase
var _visual: CharacterVisual

## The sculpted ones, by the name of their script: [piece, on which bone, what it turns around]. The gem rides on the crown, but for the chef's nose.
const SCULPTED := {
	"boss": {"piece": "boss_winder", "crown": ["_crown", Vector3(0, 2.101, -0.02)], "gem": ["_gems", Vector3(0, 2.101, -0.02)], "key": Vector3(0, 0.973, -1.2)},
	"boss_drummer": {"piece": "boss_drummer", "crown": ["_hat", Vector3(0, 1.901, -0.02)], "gem": ["_star", Vector3(0, 1.901, -0.02)], "left": "_mallet_left", "key": Vector3(0, 0.973, -1.2)},
	"boss_pirate": {"piece": "boss_pirate", "crown": ["_hat", Vector3(0, 1.981, -0.03)], "gem": ["_badge", Vector3(0, 1.981, -0.03)], "left": "_hook", "key": Vector3(0, 0.973, -1.2)},
	"boss_chef": {"piece": "boss_chef", "crown": ["_hat", Vector3(0, 1.981, -0.03)], "gem": ["_nose", Vector3(0, 1.611, 0.49)], "left": "_whisk", "key": Vector3(0, 0.923, -1.62)}}
const HAND := Vector3(0.883, 1.049, 0)
const HAT_BACK := {"boss": 0.10, "boss_drummer": 0.26, "boss_pirate": 0.34, "boss_chef": 0.24}       ## how far the hat sits back, so that a face stays under it

func _init(visual: CharacterVisual) -> void:
	_visual = visual
	var its: Dictionary = SCULPTED.get(get_script().resource_path.get_file().trim_suffix("_look.gd"), {})
	if LookParts.crafted and its and CraftThings.has(its.piece):
		_sculpted(its)
		return
	for mesh: MeshInstance3D in visual.find_children("*Helmet", "MeshInstance3D", true, false):
		mesh.visible = false
	_build_body(FoeLook.on_bone(visual, "chest"))
	_build_head(FoeLook.on_bone(visual, "head"))
	_build_mallet(FoeLook.on_bone(visual, "handslot.r"))
	_build_key()

func _sculpted(its: Dictionary) -> void:
	HauntedKit.bare(_visual)
	var paint := CraftThings.wear([its.piece], _visual.find_child("Skeleton3D", true, false))
	var shine := CraftThings.twin(paint, true, 0.2)
	_visual._materials.append_array([paint, shine])
	gems.append(shine)
	crown = FoeLook.part(_visual, its.piece + its.crown[0], "head", its.crown[1], paint)
	var gem := FoeLook.part(_visual, its.piece + its.gem[0], "head", its.gem[1], shine)
	if its.gem[1] == its.crown[1]:
		gem.reparent(crown, false)
		gem.position = Vector3.ZERO
	var back: float = HAT_BACK[get_script().resource_path.get_file().trim_suffix("_look.gd")]
	crown.rotation.x = -back
	crown.position += Vector3(0, 0.05, -0.12) * back / 0.3
	var bones: Skeleton3D = _visual.find_child("Skeleton3D", true, false)
	bones.add_child(Gaze.new())
	mallet = FoeLook.part(_visual, its.piece + "_mallet", "handslot.r", HAND * Vector3(-1, 1, 1), paint)
	if its.has("left"):
		FoeLook.part(_visual, its.piece + its.left, "handslot.l", HAND, paint)
	FoeLook.new_key(_visual, its.piece, its.key, paint)
	key = _visual.key

## The camera looks down on everybody, and a boss is all hat from there. So he lifts his chin toward it, as far as he faces it.
class Gaze extends SkeletonModifier3D:
	const MOST := 0.42          # radians
	var _head := -1
	var _up := 0.0
	func _process_modification_with_delta(delta: float) -> void:
		var bones := get_skeleton()
		var cam := get_viewport().get_camera_3d()
		if bones == null or cam == null: return
		if _head < 0: _head = bones.find_bone("head")
		var way := bones.global_basis.inverse() * (cam.global_position - bones.global_position)
		var steep := atan2(way.y, Vector2(way.x, way.z).length())
		var toward := clampf(Vector2(way.x, way.z).normalized().y * 1.4, 0.0, 1.0)          # his face looks along +z
		_up = lerpf(_up, clampf(steep * 0.75, 0.0, MOST) * toward, 1.0 - exp(-5.0 * delta))
		if _up < 0.01: return
		var pose := bones.get_bone_global_pose(_head)
		pose.basis = Basis(Vector3.RIGHT, -_up) * pose.basis
		bones.set_bone_global_pose(_head, pose)

func _paint(color: Color) -> ShaderMaterial:
	var mat: ShaderMaterial = Toy.solid(color, 0.8).duplicate()
	var line := ShaderMaterial.new()
	line.shader = Toy.OUTLINE
	line.set_shader_parameter("width", LINE)
	mat.next_pass = line
	_visual._materials.append(mat)
	return mat

func _part(parent: Node3D, mesh: PrimitiveMesh, mat: Material, pos: Vector3, turn := Vector3.ZERO, stretch := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.rotation = turn
	node.scale = stretch
	parent.add_child(node)
	return node

static func tube(bottom: float, top: float, height: float, sides := 20) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m

static func ball(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m

func _build_body(chest: Node3D) -> void:
	var red := _paint(RED)
	var gold := _paint(GOLD)
	_part(chest, tube(0.5, 0.42, 0.62), red, Vector3(0, -0.12, 0.02))
	_part(chest, tube(0.54, 0.54, 0.09), gold, Vector3(0, -0.4, 0.02))
	_part(chest, tube(0.45, 0.45, 0.07), gold, Vector3(0, 0.2, 0.02))
	for y: float in [0.06, -0.12, -0.28]:
		_part(chest, ball(0.055), gold, Vector3(0, y, 0.49 - y * 0.08))
	for side: float in [-1.0, 1.0]:
		_part(chest, ball(0.2), gold, Vector3(side * 0.44, 0.2, 0.0), Vector3.ZERO, Vector3(1.15, 0.75, 1.15))

func _build_head(head: Node3D) -> void:
	crown = Node3D.new()
	crown.position = Vector3(0, 0.86, -0.02)
	crown.rotation = Vector3(-0.06, 0, 0.1)
	head.add_child(crown)
	var gold := _paint(GOLD)
	_part(crown, tube(0.4, 0.46, 0.24), gold, Vector3.ZERO)
	_part(crown, tube(0.43, 0.43, 0.07), _paint(RED), Vector3(0, -0.12, 0))
	for i in 6:
		var out := Vector3(sin(i * TAU / 6), 0, cos(i * TAU / 6))
		_part(crown, tube(0.15, 0.02, 0.28, 8), gold, out * 0.4 + Vector3.UP * 0.22)
		var gem := _paint(TEAL if i % 2 else RED)
		gems.append(gem)
		_part(crown, ball(0.075), gem, out * 0.41 + Vector3.UP * 0.39)
	# A grand moustache: two fat commas.
	var dark := _paint(Color("5b3a63"))
	for side: float in [-1.0, 1.0]:
		_part(head, ball(0.13), dark, Vector3(side * 0.13, 0.2, 0.55), Vector3(0, 0, side * 0.35), Vector3(1.5, 0.75, 0.7))
		_part(head, ball(0.08), dark, Vector3(side * 0.34, 0.29, 0.5), Vector3(0, 0, side * 0.9), Vector3(1.4, 0.7, 0.7))

func _build_mallet(hand: Node3D) -> void:
	mallet = Node3D.new()
	hand.add_child(mallet)
	_part(mallet, tube(0.06, 0.06, 1.5, 10), _paint(Color("b8743f")), Vector3(0, 0.45, 0))
	_part(mallet, tube(0.32, 0.32, 0.72), _paint(TEAL), Vector3(0, 1.2, 0), Vector3(PI / 2, 0, 0))
	for z: float in [-0.36, 0.36]:
		_part(mallet, tube(0.38, 0.38, 0.13), _paint(GOLD), Vector3(0, 1.2, z), Vector3(PI / 2, 0, 0))
	_part(mallet, ball(0.1), _paint(GOLD), Vector3(0, -0.32, 0))

func _build_key() -> void:
	key = _visual.key
	key.scale = Vector3.ONE * 1.9
	key.position = Vector3(0, 0.0, -1.2)
	var gold := _paint(GOLD)
	for mesh: MeshInstance3D in key.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = gold

func glow_gems(strength: float) -> void:
	for gem in gems:
		gem.set_shader_parameter("glow", strength)

## Lets a part go: it flies off, tumbles, and stays where it falls.
## While a boss falls apart in a film nothing flies higher than this, or it would leave the picture.
static var ceiling := INF

static func _reach(part: Node3D) -> float:
	var far := 0.0
	for mesh: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false) + ([part] if part is MeshInstance3D else []):
		if mesh.mesh and mesh.is_visible_in_tree():
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			for i in 8:
				far = maxf(far, box.get_endpoint(i).distance_to(part.global_position))
	return far

static func fling(part: Node3D, world: Node, to: Vector3, height: float, seconds: float, turn := Vector3(9, 4, 7), stay := 3.0) -> void:
	if is_finite(ceiling):
		height = maxf(minf(height, ceiling - _reach(part)), to.y)
	var at := part.global_transform
	part.get_parent().remove_child(part)
	world.add_child(part)
	part.add_to_group("boss_piece")
	part.global_transform = at
	var tw := part.create_tween().set_parallel()
	tw.tween_property(part, "global_position:x", to.x, seconds)
	tw.tween_property(part, "global_position:z", to.z, seconds)
	tw.tween_property(part, "rotation", turn, seconds)
	var up := part.create_tween()
	up.tween_property(part, "global_position:y", height, seconds * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.tween_property(part, "global_position:y", to.y, seconds * 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	up.tween_interval(stay)
	up.tween_property(part, "scale", part.scale * 0.02, 0.3)
	up.tween_callback(part.queue_free)

## A boss that hung or flew may be left lying in the air. How far down its lowest part still has to come.
static func gap(visual: Node3D, ground: float) -> float:
	var low := INF
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if mesh.is_visible_in_tree() and mesh.mesh and mesh.skin == null:
			var box := mesh.get_aabb()
			for i in 8:
				low = minf(low, (mesh.global_transform * box.get_endpoint(i)).y)
	return maxf(low - ground - 0.05, 0.0) if low < INF else 0.0

## A little gear, for when things fall apart.
static func gear(color: Color) -> Node3D:
	var node := Node3D.new()
	var mat := FoeFx.ink_ball(color, 0.04)
	var wheel := MeshInstance3D.new()
	wheel.mesh = tube(0.3, 0.3, 0.16, 12)
	wheel.material_override = mat
	node.add_child(wheel)
	for i in 6:
		var tooth := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.17, 0.16, 0.2)
		tooth.mesh = box
		tooth.material_override = mat
		tooth.rotation.y = i * TAU / 6
		tooth.position = Vector3(sin(i * TAU / 6), 0, cos(i * TAU / 6)) * 0.36
		node.add_child(tooth)
	return node
