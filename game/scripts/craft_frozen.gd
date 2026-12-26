class_name CraftFrozen
extends FrozenDressing
## Frozen Music Box, handmade: the same plan, places, lights and ponds, other models. As CraftForest, this only answers "which mesh".
## Pieces, sizes and pivots: tools/craft/sets/scene_frozen.py. Every rng call of FrozenDressing is still made, so friends see one island.

const PIECE := "scene_frozen_"
const FLAT := ["stone_a", "stone_b"]     ## too low for a shadow anybody sees
const LETTER := ["a", "b", "c", "d"]

var _turn := 0                        # for pieces that come in two kinds

static func piece(name: String, size := 1.0, sway := 0.0, leaves := Color(0, 0, 0, 0), bend := 1.0) -> ArrayMesh:
	return CraftForest.made(PIECE + name, size, sway, leaves, bend)

static func cloud_mesh(kind: String) -> Mesh: return piece("cloud_" + kind, CraftForest.CLOUD, 0.0, Color(0, 0, 0, 0), 0.4)
static func crate_mesh(look: int) -> Mesh: return CraftForest.made("toy_i_crate%d" % look)

func _tree_mesh(look: int, leaves: Color) -> Mesh: return piece("tree_" + LETTER[look % 4], CraftForest.TREE, 0.04, leaves)
func _rock_mesh(look: int) -> Mesh: return piece("rock_" + LETTER[look % 4], CraftForest.ROCK)
func _tuft_mesh(color: Color) -> Mesh: return piece("tuft", 1.0, 1.0, color)
func _lamp_mesh() -> Mesh: return piece("lamp")
func _bulb_mesh() -> Mesh: return null         # part of the lamp

func _bush_mesh(leaves: Color) -> Mesh:
	return piece("bush_baubles") if leaves.b > 0.79 else piece("bush", 1.0, 0.1, leaves)

func _flower_mesh(color: Color) -> Mesh:
	_turn += 1
	return piece("flower_" + LETTER[_turn % 2], 1.0, 1.0, color)

## The small things the dressing makes where it needs them.
func _once(key: Variant, build: Callable) -> Mesh:
	if key is String:
		match key:
			"stone":
				_turn += 1
				return piece(FLAT[_turn % 2])
			"icicles", "cane", "flake", "flake_pole", "fence_post", "fence_rail": return piece(key)
	elif key[0] == "shroom": return piece("bell" if key[1] else "snowman")
	elif key[0] == "gift": return piece("gift_%d" % key[1])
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

## Still a keyboard; its railings are knitted lines of music.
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
	var add := func(name: String, pos: Vector3, long := 1.0) -> void:
		names.append(PIECE + name)
		where.append(Transform3D(Basis.from_scale(Vector3(1, 1, long)), pos))
	var keys := maxi(int(length / 0.72), 7)
	var step := length / keys
	for i in keys:
		var z := -length / 2.0 + (i + 0.5) * step
		add.call("bridge_key", Vector3(0, -0.02 * (i % 2), z), (step - 0.05) / 0.67)
		if not i % 7 in [2, 6] and i < keys - 1:
			add.call("bridge_black", Vector3(-0.66, 0, z + step / 2.0))
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		add.call("bridge_beam", Vector3(side, 0, 0), length)
		var posts := maxi(int(length / 3.0), 2)
		for i in posts + 1:
			var z := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i) / posts)
			add.call("bridge_post", Vector3(side, 0, z))
			if i == posts:
				continue
			var next := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i + 1) / posts)
			add.call("bridge_stave", Vector3(side, 0, (z + next) / 2.0), next - z)
			for n in 2:
				add.call("bridge_note", Vector3(side, 0.4 + 0.2 * rng.randi_range(0, 2), lerpf(z, next, 0.3 + 0.4 * n)))
	LevelKit.place(root, CraftThings.put_together(names, where, Toy.craft()))

## Lights, glass balls and mittens on a string around the ballroom.
func _garlands(island: Dictionary) -> void:
	var names := []
	var where := []
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 2.3
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 2.3
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		names.append(PIECE + "bunting")
		where.append(Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)) * Basis.from_scale(Vector3(1, 1, a.distance_to(b) / 8.2)), middle))
	if not names.is_empty():
		LevelKit.place(realm, CraftThings.put_together(names, where, Toy.craft()), island.center)

# --- Landmarks --------------------------------------------------------------------------------

func _key(root: Node3D, size: float, pos: Vector3, turn: float, speed: float) -> void:
	var key := Toy.wind_up_key(BRASS)
	key.scale = Vector3.ONE * size
	key.position = pos
	key.rotation.y = turn
	root.add_child(key)
	realm.spin(key, Vector3.BACK, speed)

func _mark_palace(pos: Vector3) -> void:
	var root := _front(pos, 0.12)
	LevelKit.place(root, piece("palace"))
	_halo(root, Vector3(0, 1.1, 1.6), 1.9, WARM, 0.34)
	_halo(root, Vector3(0, 0.3, 2.9), 2.8, WARM, 0.3, false)

func _mark_organ(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("organ"))
	for i in 9:
		var node := LevelKit.place(root, piece("pipe_%d" % absi(i - 4)), Vector3((i - 4) * 0.45, 1.70, -0.25 - 0.05 * (i % 2)))
		var tw := node.create_tween().set_loops()
		tw.tween_interval(FrozenBeat.BEAT * ((i * 4) % 9))
		tw.tween_property(node, "scale:y", 1.12, 0.12).set_trans(Tween.TRANS_BACK)
		tw.tween_property(node, "scale:y", 1.0, 0.4)
		tw.tween_interval(FrozenBeat.BEAT * (9 - (i * 4) % 9) - 0.52)
	_halo(root, Vector3(0, 2.0, 0.8), 2.0, WARM, 0.25)
	_halo(root, Vector3(0, 0.3, 1.6), 2.6, WARM, 0.25, false)

func _mark_globe(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("globe"))
	realm.spin(LevelKit.place(root, piece("globe_town"), Vector3(0, 1.24, 0)), Vector3.UP, 0.35)
	var glass := MeshInstance3D.new()
	glass.mesh = _once("globe_glass", func(): return HauntedKit.new().ball(1.95, Color.WHITE).mesh())
	glass.material_override = Toy.shared_flat(Color("d8f4ff", 0.17))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position = Vector3(0, 2.6, 0)
	root.add_child(glass)
	var shine := LevelKit.new()
	for i in 6:
		var ring := []
		for k: int in [i, i + 1]:
			var a := lerpf(0.5, 1.25, k / 6.0)
			for r: float in [1.72, 1.72 - 0.22 * sin(PI * k / 6.0) - 0.02]:
				ring.append(Vector3(-cos(a) * r, sin(a) * r, 0.7))
		shine.quad(ring[0], ring[2], ring[3], ring[1], Color.WHITE, Vector3.BACK)
	shine.node(root, Vector3(0, 2.6, 0.35), Toy.shared_flat(Color("ffffff", 0.6))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_key(root, 2.2, Vector3(1.85, 0.6, 0), PI / 2.0, 0.8)
	_halo(root, Vector3(0, 2.3, 0.8), 2.0, WARM, 0.22)

func _mark_sleigh(pos: Vector3) -> void:
	var root := _front(pos, 0.5)
	root.rotation.z = 0.05
	LevelKit.place(root, piece("sleigh"))
	_halo(root, Vector3(2.15, 2.4, 0.9), 1.2, WARM, 0.4)
	_halo(root, Vector3(1.6, 0.3, 1.4), 2.2, WARM, 0.26, false)

func _mark_fir(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("fir"))
	realm.spin(LevelKit.place(root, piece("fir_star"), Vector3(0, 6.2, 0)), Vector3.UP, 0.8)
	_halo(root, Vector3(0, 6.2, 0.4), 1.5, LAMP, 0.45)
	_halo(root, Vector3(0, 2.8, 1.8), 3.0, WARM, 0.2)

func _mark_works(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("works"))
	realm.spin(LevelKit.place(root, piece("drum"), Vector3(0, 1.85, -0.35)), Vector3.RIGHT, 0.7)
	realm.spin(LevelKit.place(root, piece("cog_big"), Vector3(2.25, 1.85, -0.35)), Vector3.RIGHT, 0.7)
	realm.spin(LevelKit.place(root, piece("cog_small"), Vector3(2.25, 0.95, 0.75)), Vector3.RIGHT, -1.1)
	_key(root, 2.6, Vector3(-2.2, 1.85, -0.35), -PI / 2.0, 0.7)
	_halo(root, Vector3(0, 0.35, 2.0), 2.8, WARM, 0.2, false)

# --- The home island, and the islets far away ---------------------------------------------------

func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	LevelKit.place(root, piece("palace"), Vector3(0, 0, -1.4)).scale = Vector3.ONE * 1.35
	LevelKit.place(root, pond_mesh(2.3), Vector3(2.9, 0.0, 4.7))
	for info in [[Vector3(-5.2, 0, 1.4), 4.4], [Vector3(5.8, 0, 0.6), 3.7], [Vector3(-3.6, 0, 4.4), 2.6]]:
		LevelKit.place(root, _tree_mesh(1, PINE), info[0]).scale = Vector3.ONE * info[1]
	_key(root, 4.2, Vector3(-4.1, 2.0, -2.2), -PI / 2.0, 0.8)
	for i in 6:
		var spot := LevelPlan.toward(TAU * i / 6.0 + 0.4) * 8.0
		if LevelPlan.is_clear(island, spot, 0.3):
			island.lamps.append(spot)
			_batch(_lamp_mesh(), _stand(spot, 0.0, 1.25))
	_flush(island, true)
	_halo(root, Vector3(0, 1.6, 1.2), 3.0, WARM, 0.32)
	_halo(root, Vector3(0, 0.3, 2.4), 3.6, WARM, 0.32, false)

func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.4)
	var grass := Color(colors.grass)
	var rock: Array = realm.plan.world.ground.rock
	LevelKit.place(root, LevelKit.new().lathe([[0.1, -size * 1.7, Color(rock[2])], [size * 0.45, -size * 1.1, Color(rock[1])], [size * 0.8, -size * 0.5, Color(colors.soil[0])],
		[size * 0.97, -0.3, Color(colors.lip)], [size, 0.0, grass], [0.0, 0.05, grass]], 11).mesh())
	if rng.randf() < 0.5:
		rng.randi()                  # the old roof came in two colours
		LevelKit.place(root, piece("islet_tower"), Vector3(0, 0.04, -0.1 * size)).scale = Vector3.ONE * size / 2.7
		_halo(root, Vector3(0, size * 0.5, size * 0.35), size * 0.5, WARM, 0.35)
	else:
		LevelKit.place(root, piece("islet_ice"), Vector3.UP * 0.04).scale = Vector3.ONE * size / 2.7
	for i in rng.randi_range(2, 3):
		var a := PI * 0.75 + i * 0.8 + rng.randf() * 0.4      # behind, so the lights stay in view
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), LevelPlan.toward(a) * size * 0.65)
		node.scale = Vector3.ONE * rng.randf_range(2.0, 3.2)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
