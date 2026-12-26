class_name CraftForest
extends LevelDressing
## The forest, handmade: the same plan and the same places, other models. What stands where is still decided by
## LevelPlan and LevelDressing; this only answers "which mesh". Pieces, sizes and pivots: tools/craft/sets/scene_forest.py.

const PIECE := "scene_forest_"
const TREE := 1.0 / 4.2               ## trees, rocks and clouds are sculpted at the size they usually have
const ROCK := 1.0 / 4.75
const CLOUD := 1.0 / 3.75
const FLAT := ["stone_a", "stone_b"]     ## too low for a shadow anybody sees

static var _meshes := {}
var _turn := 0                        # for pieces that come in two kinds

## One piece as a mesh with its material inside, for a MultiMesh or a node. Every world may use it.
static func made(name: String, size := 1.0, sway := 0.0, leaves := Color(0, 0, 0, 0), bend := 1.0) -> ArrayMesh:
	var id := "%s/%s/%s/%s/%s" % [name, size, sway, leaves.to_html(), bend]
	if not _meshes.has(id):
		_meshes[id] = CraftThings.put_together([name], [Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)], Toy.craft(sway, bend, leaves))
		_meshes[id].resource_name = name
	return _meshes[id]

static func piece(name: String, size := 1.0, sway := 0.0, leaves := Color(0, 0, 0, 0), bend := 1.0) -> ArrayMesh: return made(PIECE + name, size, sway, leaves, bend)

func _tree_mesh(look: int, leaves: Color) -> Mesh: return piece("tree_" + "abcd"[look], TREE, 0.09, leaves)
func _rock_mesh(look: int) -> Mesh: return piece("rock_" + "abcd"[look], ROCK)
func _bush_mesh(leaves: Color) -> Mesh: return piece("bush", 1.0, 0.25, leaves)
static func cloud_mesh(kind: String) -> Mesh: return piece("cloud_" + kind, CLOUD, 0.0, Color(0, 0, 0, 0), 0.4)
func _tuft_mesh(color: Color) -> Mesh: return piece("tuft", 1.0, 1.0, color)
func _lamp_mesh() -> Mesh: return piece("lamp")
func _bulb_mesh() -> Mesh: return null         # part of the lamp

func _flower_mesh(color: Color) -> Mesh:
	_turn += 1
	return piece("flower_" + "ab"[_turn % 2], 1.0, 1.0, color)

## The small things LevelDressing makes where it needs them.
func _once(key: Variant, build: Callable) -> Mesh:
	if key is String:
		match key:
			"stone":
				_turn += 1
				return piece(FLAT[_turn % 2])
			"fence_post", "fence_rail": return piece(key)
			"pin_stick": return piece("pinwheel_stick")
	elif key[0] == "shroom": return piece("mushroom_red" if key[1] else "mushroom_gold")
	elif key[0] == "pin_wheel": return piece("pinwheel_" + {RED: "a", TEAL: "b", PINK: "c"}[key[1]])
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
	var before := realm.get_child_count()
	super(island, shadows)
	if not low.is_empty():
		_batches = low
		before = realm.get_child_count()
		super(island, true)
		for i in range(before, realm.get_child_count()):
			(realm.get_child(i) as GeometryInstance3D).lod_bias = 0.05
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
	var planks := int(length / 0.62)
	for i in planks:
		names.append(PIECE + ("bridge_plank_ruler" if i % 7 == 3 else "bridge_plank_" + "ab"[i % 2]))
		where.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.04, 0.04) + PI * (rng.randi() % 2)), Vector3(rng.randf_range(-0.06, 0.06), -0.05, -length / 2.0 + (i + 0.5) * length / planks)))
	var posts := maxi(int(length / 2.4), 3)
	var gap := (length - 1.8) / posts
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		for i in posts + 1:
			var z := -length / 2.0 + 0.9 + i * gap
			names.append(PIECE + "bridge_post")
			where.append(Transform3D(Basis(), Vector3(side, 0, z)))
			if i < posts:
				for height: float in [0.85, 0.45]:
					names.append(PIECE + "bridge_rope")
					where.append(Transform3D(Basis.from_scale(Vector3(1, 1, gap / 2.4)), Vector3(side, height, z + gap / 2.0)))
	LevelKit.place(root, CraftThings.put_together(names, where, Toy.craft()))

func _signs(island: Dictionary) -> void:
	for info in [[sign_words()[0], island.signs[0]], [sign_words()[1], island.signs[1]]]:
		var root := Node3D.new()
		root.position = island.center + info[1]
		root.rotation.y = GameCamera.YAW + rng.randf_range(-0.12, 0.12)
		realm.add_child(root)
		var words := tr(info[0])
		var wide := 0.55 + words.length() * 0.235
		var names := ["sign_board", "sign_end", "sign_end", "sign_post", "sign_post"].map(func(n): return PIECE + n)
		var end := wide / 2.0 - 0.2
		LevelKit.place(root, CraftThings.put_together(names, [Transform3D(Basis.from_scale(Vector3(wide - 0.4, 1, 1)), Vector3.ZERO), Transform3D(Basis(), Vector3(end, 0, 0)), Transform3D(Basis(Vector3.UP, PI), Vector3(-end, 0, 0)),
			Transform3D(Basis(), Vector3(wide * 0.3, 0, -0.10)), Transform3D(Basis(), Vector3(-wide * 0.3, 0, -0.10))], Toy.craft()))
		_letters(root, words, 0.5, Vector3(0, 1.35, 0.13), Color("3b2140"))

func _garlands(island: Dictionary) -> void:
	var names := []
	var where := []
	# The first lamp belongs to the bridge; the rest go round the rim.
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 1.95
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 1.95
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		names.append(PIECE + "bunting")
		where.append(Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)) * Basis.from_scale(Vector3(1, 1, a.distance_to(b) / 8.2)), middle))
	if not names.is_empty():
		LevelKit.place(realm, CraftThings.put_together(names, where, Toy.craft()), island.center)

# --- Landmarks --------------------------------------------------------------------------------

func _mark(name: String, pos: Vector3, yaw := 0.0) -> MeshInstance3D:
	var node := LevelKit.place(realm, piece(name), pos)
	node.rotation.y = yaw
	CraftThings.cast_simply(node)
	return node

func _mark_windmill(pos: Vector3) -> void:
	var mill := _mark("windmill", pos, GameCamera.YAW - 0.2)
	realm.spin(LevelKit.place(mill, piece("windmill_sails"), Vector3(0, 4.45, 2.72)), Vector3.BACK, 0.9)
	LevelKit.place(mill, piece("sack"), Vector3(2.6, 0, 1.9))
	LevelKit.place(mill, piece("sack", 0.85), Vector3(1.9, 0, 2.7)).rotation.y = 2.0

func _mark_blocks(pos: Vector3) -> void: _mark("blocks", pos)
func _mark_mushrooms(pos: Vector3) -> void: _mark("mushrooms", pos)
func _mark_tower(pos: Vector3) -> void: _mark("tower", pos, GameCamera.YAW - 0.1)

func _mark_camp(pos: Vector3) -> void:
	_mark("camp_tent", pos + Vector3(-0.8, 0, -0.8), GameCamera.YAW)
	_mark("camp_rack", pos + Vector3(2.0, 0, -0.9), GameCamera.YAW - 0.4)
	_mark("camp_target", pos + Vector3(-1.4, 0, 2.0), GameCamera.YAW + 0.3)
	var fire := pos + Vector3(1.3, 0, 1.3)
	_mark("camp_fire", fire)
	var flame := LevelKit.place(realm, piece("camp_flame"), fire + Vector3.UP * 0.12)
	var tw := flame.create_tween().set_loops()
	for size in [Vector3(1.1, 0.85, 1.1), Vector3(0.85, 1.25, 0.85), Vector3(1.0, 1.0, 1.0), Vector3(0.9, 1.4, 0.9)]:
		tw.tween_property(flame, "scale", size, 0.13)

func _mark_top(pos: Vector3) -> void:
	var tilt := Node3D.new()
	tilt.position = pos
	tilt.rotation = Vector3(0.12, 0, 0.1)
	realm.add_child(tilt)
	realm.spin(LevelKit.place(tilt, piece("top")), Vector3.UP, 2.4)
	realm.spin(tilt, Vector3.UP, 0.5)

func _islet_home(root: Node3D) -> void:
	LevelKit.place(root, piece("home_" + "ab"[rng.randi() % 2]))
