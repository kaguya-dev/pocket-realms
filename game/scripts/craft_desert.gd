class_name CraftDesert
extends DesertDressing
## The Sandbox Desert, handmade: the same plan and places, other models. As CraftForest, this only answers "which mesh".
## Pieces, sizes and pivots: tools/craft/sets/scene_desert.py. Every rng call of DesertDressing is still made, so friends see one island.

const PIECE := "scene_desert_"
const LETTER := ["a", "b", "c", "d", "e", "f", "g"]
const FLAT := ["shell_a", "shell_b", "shell_c", "shell_d", "shell_e", "stick_a", "stick_b", "stick_c", "stick_teal", "stick_coral"]     ## too low for a shadow anybody sees

var _turn := 0                        # for pieces that come in two kinds

static func piece(name: String, size := 1.0, sway := 0.0, leaves := Color(0, 0, 0, 0), bend := 1.0) -> ArrayMesh:
	return CraftForest.made(PIECE + name, size, sway, leaves, bend)

static func cloud_mesh(kind: String) -> Mesh: return piece("cloud_" + kind, CraftForest.CLOUD, 0.0, Color(0, 0, 0, 0), 0.4)

## Cactus and palm stay green in every palette; only the parasol takes any colour.
func _tree_mesh(look: int, leaves: Color) -> Mesh:
	var color := leaves if look == 2 else _green(leaves).lightened(0.05) if look > 2 else _green(leaves)
	return piece("tree_" + LETTER[clampi(look, 0, 3)], CraftForest.TREE, 0.0 if look == 2 else 0.05, color)

func _bush_mesh(leaves: Color) -> Mesh: return piece("bush_barrel", 1.0, 0.05) if leaves.r > leaves.g else piece("bush", 1.0, 0.1, leaves)
func _tuft_mesh(color: Color) -> Mesh: return piece("tuft", 1.0, 1.0, color)
func _shell_mesh(look: int) -> Mesh: return piece("shell_" + LETTER[look])
func _castle_mesh(look: int) -> Mesh: return piece("castle_" + LETTER[look])
func _toy_mesh(look: int) -> Mesh: return piece("toy_" + LETTER[look])
func _lamp_mesh() -> Mesh: return piece("lamp")
func _bulb_mesh() -> Mesh: return null         # part of the lamp
func _crayon_mesh(color: Color) -> Mesh: return piece("fence_" + _dye(color))
func _dye(color: Color) -> String: return {CORAL: "coral", TEAL: "teal", SUN: "sun"}.get(color, "pink")

func _flower_mesh(color: Color) -> Mesh:
	_turn += 1
	return piece("flower_" + LETTER[_turn % 2], 1.0, 1.0, color)

## The small things the dressing makes where it needs them.
func _once(key: Variant, build: Callable) -> Mesh:
	if key is String:
		if key == "fence_string": return piece(key)
	elif key[0] == "stick":
		return piece("stick_" + {STICK: "a", STICK.lightened(0.16): "c", STICK.darkened(0.08): "b", Color("9ed8c8"): "teal"}.get(key[1], "coral"))
	return super(key, build)

func _batch(mesh: Mesh, where: Transform3D) -> void:
	if mesh: super(mesh, where)

func _flush(island: Dictionary, shadows: bool) -> void:
	var low := {}
	for name: String in FLAT:
		var mesh := piece(name)
		if _batches.has(mesh):
			low[mesh] = _batches[mesh]
			_batches.erase(mesh)
	super(island, shadows)
	if not low.is_empty():
		_batches = low
		var before := realm.get_child_count()
		super(island, true)
		for i in range(before, realm.get_child_count()):
			(realm.get_child(i) as GeometryInstance3D).lod_bias = 0.25
			(realm.get_child(i) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# --- Things people made ---------------------------------------------------------------------

func bridge(info: Dictionary) -> void:
	var length: float = info.from.distance_to(info.to)
	var root := Node3D.new()
	root.position = (info.from + info.to) / 2.0
	root.rotation.y = info.angle
	realm.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	_block(body, Vector3(LevelPlan.BRIDGE_HALF * 2.0, 0.4, length), Vector3(0, -0.17, 0))
	var names := []
	var where := []
	var planks := int(length / 0.56)
	for i in planks:
		var kind := "a" if rng.randf_range(0.0, 0.18) < 0.1 else "b"
		if rng.randf() < 0.22:
			kind = ["teal", "coral", "sun"][rng.randi() % 3]
		names.append(PIECE + "bridge_plank_" + kind)
		where.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)), Vector3(rng.randf_range(-0.1, 0.1), -0.05, -length / 2.0 + (i + 0.5) * length / planks)))
	var posts := maxi(int(length / 2.4), 3)
	var gap := (length - 1.8) / posts
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		for i in posts + 1:
			var z := -length / 2.0 + 0.9 + i * gap
			names.append(PIECE + "bridge_" + ["coral", "teal", "sun"][(i + int(side > 0.0)) % 3])
			where.append(Transform3D(Basis(), Vector3(side, 0, z)))
			if i < posts:
				for height: float in [0.85, 0.45]:
					names.append(PIECE + "bridge_rope")
					where.append(Transform3D(Basis.from_scale(Vector3(1, 1, gap / 2.4)), Vector3(side, height, z + gap / 2.0)))
	LevelKit.place(root, CraftThings.put_together(names, where, Toy.craft()))

func _garlands(island: Dictionary) -> void:
	var names := []
	var where := []
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 2.2
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 2.2
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		names.append(PIECE + "bunting")
		where.append(Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)) * Basis.from_scale(Vector3(1, 1, a.distance_to(b) / 8.2)), middle))
	if not names.is_empty():
		LevelKit.place(realm, CraftThings.put_together(names, where, Toy.craft()), island.center)

## The wooden boards that make the arena a sandpit.
func _frame(island: Dictionary) -> void:
	var names := []
	var where := []
	var many := 40
	for i in many:
		if absf(angle_difference(TAU * (i + 0.5) / many, island.exits[0].angle)) < 0.17:
			continue
		var from := LevelPlan.rim(island, TAU * i / many, 0.992)
		var to := LevelPlan.rim(island, TAU * (i + 1) / many, 0.992)
		names.append(PIECE + "frame")
		where.append(Transform3D(Basis(Vector3.UP, atan2(to.x - from.x, to.z - from.z)) * Basis.from_scale(Vector3(1, 1, from.distance_to(to) + 0.04)), (from + to) / 2.0 + Vector3.UP * 0.1))
		if i % 5 == 0:
			names.append(PIECE + "frame_post")
			where.append(Transform3D(Basis(), from + Vector3.UP * 0.1))
	LevelKit.place(realm, CraftThings.put_together(names, where, Toy.craft()), island.center)

func _pond(island: Dictionary, best: Vector3, room: float) -> void:
	if room == 0.0:
		return
	LevelKit.place(realm, piece("pond"), island.center + best).scale = Vector3(room, 1, room)
	var boat := LevelKit.place(realm, piece("boat"), island.center + best + Vector3(0.2, 0.06, 0.1))
	boat.scale = Vector3.ONE * 1.35
	boat.rotation.y = GameCamera.YAW + 0.3
	boat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(boat, 0.03)

# --- Landmarks --------------------------------------------------------------------------------

func _key(root: Node3D, size: float, pos: Vector3, turn: Vector3, speed: float) -> void:
	var key := Toy.wind_up_key(GOLD)
	key.scale = Vector3.ONE * size
	key.position = pos
	key.rotation = turn
	root.add_child(key)
	realm.spin(key, Vector3.BACK, speed)

func _mark_castle(pos: Vector3) -> void:
	var root := _front(pos, 0.15)
	LevelKit.place(root, piece("castle"))
	_key(root, 2.6, Vector3(-2.6, 1.0, 0), Vector3(0, -PI / 2.0, 0), 0.8)

func _mark_pyramid(pos: Vector3) -> void:
	var root := _front(pos, 0.5)
	LevelKit.place(root, piece("pyramid"))
	# The old one was piled up by chance; its dice are still thrown.
	for row in 5:
		var many := 5 - row
		for x in many:
			for z in many:
				if x > 0 and z > 0 and x < many - 1 and z < many - 1:
					continue
				if rng.randf() < 0.06 and row > 0:
					continue
				rng.randf_range(-0.05, 0.05)
	var wheel := LevelKit.place(root, piece("pinwheel"), Vector3(0, 5.35, 0.12))
	wheel.rotation.y = -0.5
	realm.spin(wheel, Vector3.BACK, 1.3)

func _mark_spade(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("bucket"))
	LevelKit.place(root, piece("mould"), Vector3(-1.7, 0, 1.6))

func _mark_truck(pos: Vector3) -> void:
	var root := _front(pos, 0.45)
	LevelKit.place(root, piece("truck"))
	_key(root, 2.0, Vector3(0.3, 0.55, 0) + Basis(Vector3.BACK, 0.24) * Vector3(1.35, 2.35, 0), Vector3(PI / 2.0, 0, 0), 0.7)

func _mark_duck(pos: Vector3) -> void:
	var root := _front(pos, 0.25)
	LevelKit.place(root, piece("duck"))
	LevelKit.place(root, piece("towel"))

func _mark_dino(pos: Vector3) -> void:
	var root := _front(pos, 0.2)
	LevelKit.place(root, piece("dino"))
	_letters(root, tr("Do not\nwind up!"), 0.27, Vector3(-1.5, 1.0, 2.02), INK)
	_key(root, 1.9, Vector3(-0.45, 2.35, -0.15), Vector3(PI / 2.0, 0, 0), 0.35)

func _mark_mill(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("mill"))
	realm.spin(LevelKit.place(root, piece("mill_wheel_a"), Vector3(0.12, 2.95, 0.12)), Vector3.BACK, 1.5)
	realm.spin(LevelKit.place(root, piece("mill_wheel_b"), Vector3(-0.1, 1.6, 0.12)), Vector3.BACK, -1.3)

# --- The home island, and the islets far away ---------------------------------------------------

func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	LevelKit.place(root, piece("castle"), Vector3(-0.6, 0, -1.6)).scale = Vector3.ONE * 1.35
	LevelKit.place(root, piece("bucket"), Vector3(5.3, 0, 2.2)).scale = Vector3.ONE * 0.85
	var duck := LevelKit.place(root, piece("duck"), Vector3(-5.6, 0, 3.0))
	duck.scale = Vector3.ONE * 0.73
	duck.rotation.y = 0.4
	for info in [[2, TEAL, Vector3(-7.4, 0, -1.8), 6.4], [1, LEAF, Vector3(5.6, 0, -4.4), 7.0], [0, LEAF, Vector3(-4.6, 0, -6.2), 6.6], [2, SUN, Vector3(1.6, 0, 6.4), 4.6]]:
		LevelKit.place(root, _tree_mesh(info[0], info[1]), info[2]).scale = Vector3.ONE * info[3]

func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.4)
	var sand := Color(colors.grass)
	var rock: Array = realm.plan.world.ground.rock
	LevelKit.place(root, LevelKit.new().lathe([[0.1, -size * 1.7, Color(rock[2])], [size * 0.45, -size * 1.1, Color(rock[1])], [size * 0.8, -size * 0.5, Color(colors.soil[0])],
		[size * 0.97, -0.3, Color(colors.lip)], [size, 0.0, sand], [0.0, 0.0, sand]], 11).mesh())
	LevelKit.place(root, piece("islet_" + ["castle", "duck", "bucket"][rng.randi() % 3])).scale = Vector3.ONE * size / 2.7
	for i in rng.randi_range(1, 2):
		var a := PI * 0.75 + i * 1.3 + rng.randf() * 0.4      # behind, so the toys stay in view
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(sin(a), 0, cos(a)) * size * 0.65)
		node.scale = Vector3.ONE * rng.randf_range(2.0, 3.2)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
