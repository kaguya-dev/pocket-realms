class_name CraftHaunted
extends HauntedDressing
## Haunted Hollow, handmade: the same plan, places, lights and mist, other models. As CraftForest, this only answers "which mesh".
## Pieces, sizes and pivots: tools/craft/sets/scene_haunted.py. Every rng call of HauntedDressing is still made, so friends see one island.

const PIECE := "scene_haunted_"
const FLAT := ["stone_a", "stone_b"]     ## too low for a shadow anybody sees
const LETTER := ["a", "b", "c", "d"]

static var _turned := {}
var _turn := 0                        # for pieces that come in two kinds

static func piece(name: String, size := 1.0, sway := 0.0, leaves := Color(0, 0, 0, 0), bend := 1.0) -> ArrayMesh:
	return CraftForest.made(PIECE + name, size, sway, leaves, bend)

## A piece that looks at the camera although its place never turns.
static func facing(name: String) -> ArrayMesh:
	if not _turned.has(name):
		_turned[name] = CraftThings.put_together([PIECE + name], [Transform3D(Basis(Vector3.UP, GameCamera.YAW), Vector3.ZERO)], Toy.craft())
	return _turned[name]

static func cloud_mesh(kind: String) -> Mesh: return piece("cloud_" + kind, CraftForest.CLOUD, 0.0, Color(0, 0, 0, 0), 0.4)

func _tree_mesh(look: int, leaves: Color) -> Mesh: return piece("tree_" + LETTER[look], CraftForest.TREE, 0.05, leaves)
func _stone_mesh(look: int) -> Mesh: return piece("grave_" + LETTER[look])
func _tuft_mesh(color: Color) -> Mesh: return piece("tuft", 1.0, 1.0, color)
func _lamp_mesh() -> Mesh: return facing("lamp")
func _bulb_mesh() -> Mesh: return null         # part of the lamp

func _bush_mesh(leaves: Color) -> Mesh:
	return piece("bush_pumpkins") if leaves.r > 0.9 and leaves.b < 0.5 else piece("bush", 1.0, 0.12, leaves)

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
			"candles", "corn", "pop", "horse", "vane", "vane_pole", "fence_post", "fence_rail": return piece(key)
	elif key[0] == "shroom": return piece("mushroom_teal" if key[1] else "mushroom_violet")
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
	var planks := int(length / 0.62)
	for i in planks:
		var turn := rng.randf_range(-0.05, 0.05)
		var kind := "a" if rng.randf() < 0.6 else "b"
		var flip := PI if rng.randf() < 0.5 else 0.0
		names.append(PIECE + "bridge_plank_" + ("key" if i % 7 == 3 else kind))
		where.append(Transform3D(Basis(Vector3.UP, turn + flip), Vector3(rng.randf_range(-0.06, 0.06), -0.05, -length / 2.0 + (i + 0.5) * length / planks)))
	var posts := maxi(int(length / 2.4), 3)
	var gap := (length - 1.8) / posts
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		for i in posts + 1:
			var z := -length / 2.0 + 0.9 + i * gap
			names.append(PIECE + ("bridge_post" if i % 2 else "bridge_candle"))
			where.append(Transform3D(Basis(), Vector3(side, 0, z)))
			if i % 2 == 0:
				_halo(root, Vector3(side, 1.55, z), 0.62, PUMPKIN)
			if i < posts:
				for height: float in [0.85, 0.45]:
					names.append(PIECE + "bridge_rope")
					where.append(Transform3D(Basis.from_scale(Vector3(1, 1, gap / 2.4)), Vector3(side, height, z + gap / 2.0)))
	LevelKit.place(root, CraftThings.put_together(names, where, Toy.craft()))

## Bats, pumpkins and flags on a string, with cobwebs in the corners.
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

# --- Landmarks --------------------------------------------------------------------------------

func _key(root: Node3D, size: float, pos: Vector3, turn: Vector3, speed: float) -> void:
	var key := Toy.wind_up_key(GOLD)
	key.scale = Vector3.ONE * size
	key.position = pos
	key.rotation = turn
	root.add_child(key)
	realm.spin(key, Vector3.BACK, speed)

func _mark_dollhouse(pos: Vector3) -> void:
	var root := _front(pos, 0.12)
	LevelKit.place(root, piece("dollhouse"))
	_key(root, 2.8, Vector3(-1.75, 1.6, 0.1), Vector3(0, -PI / 2.0, 0), 0.8)      # it is a toy, after all
	_halo(root, Vector3(-0.4, 1.9, 1.5), 2.8, PUMPKIN, 0.42)
	_halo(root, Vector3(0, 0.06, 2.6), 3.2, PUMPKIN, 0.3, false)

func _mark_jack(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("jack"))
	_halo(root, Vector3(0, 1.8, 2.4), 3.4, PUMPKIN, 0.4)
	_halo(root, Vector3(0, 0.06, 3.0), 4.0, PUMPKIN, 0.42, false)

func _mark_graveyard(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("graveyard"))
	for info in [["Just\nnapping", -1.85, -0.2, 7.0], ["Out of\nbatteries", -1.2, 1.35, -4.0], ["Be right\nback", 0.9, 1.5, 5.0], ["Boo!", 2.05, 0.3, -7.0]]:
		var turn := Basis(Vector3.BACK, deg_to_rad(info[3])) * Basis(Vector3.RIGHT, deg_to_rad(-7.0))
		_letters(root, tr(info[0]), 0.32, Vector3(info[1], 0, info[2]) + turn * Vector3(0, 0.90, 0.21), NIGHT, turn)
	_key(root, 1.5, Vector3(-1.85, 0.42, 0.46), Vector3(-PI / 2.0, 0, 0), 1.2)     # who naps here is wound up again now and then
	_halo(root, Vector3(0.2, 1.0, -0.4), 1.7, GHOST, 0.4)
	_halo(root, Vector3(0.2, 0.3, 0.4), 2.2, GHOST, 0.28, false)

func _mark_cauldron(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("cauldron"))
	realm.spin(LevelKit.place(root, piece("ladle")), Vector3.UP, 0.9)
	for i in 4:
		realm.bob(LevelKit.place(root, piece("bubble", 0.16 + 0.06 * (i % 3)), LevelPlan.toward(i * 1.7) * 0.6 + Vector3.UP * (2.6 + 0.35 * i)), 0.22)
	_halo(root, Vector3(0, 2.7, 0.4), 2.6, GHOST, 0.2)
	_halo(root, Vector3(0, 0.06, 0.8), 3.4, PUMPKIN, 0.36, false)

func _mark_clock(pos: Vector3) -> void:
	var root := _front(pos)
	root.rotation.z = 0.07
	LevelKit.place(root, piece("clock"))
	realm.spin(LevelKit.place(root, piece("clock_hand_long"), Vector3(0, 4.7, 0.83)), Vector3.BACK, -1.3)
	realm.spin(LevelKit.place(root, piece("clock_hand_short"), Vector3(0, 4.7, 0.88)), Vector3.BACK, -0.12)
	var swing := LevelKit.place(root, piece("pendulum"), Vector3(0, 3.25, 0.7))
	swing.rotation.z = -0.24
	var tw := swing.create_tween().set_loops()
	tw.tween_property(swing, "rotation:z", 0.24, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(swing, "rotation:z", -0.24, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_halo(root, Vector3(0, 4.7, 1.0), 1.8, FLAME, 0.35)
	_halo(root, Vector3(0, 0.06, 1.6), 2.8, PUMPKIN, 0.3, false)

func _mark_carousel(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("carousel"))
	var ride := LevelKit.place(root, piece("carousel_ride"))
	realm.spin(ride, Vector3.UP, 0.32)
	for i in 5:
		var horse := LevelKit.place(ride, piece("horse"), LevelPlan.toward(TAU * i / 5.0) * 1.8 + Vector3.UP * 1.2)
		horse.rotation.y = TAU * i / 5.0 + PI / 2.0
		realm.bob(horse, 0.22)
	_halo(root, Vector3(0, 0.6, 0), 4.0, Color("8fd0ff"), 0.3, false)
	_halo(root, Vector3(0, 2.0, 1.6), 3.0, Color("8fd0ff"), 0.2)

# --- The home island, and the islets far away ---------------------------------------------------

func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	LevelKit.place(root, piece("home"))
	for i in 6:
		var spot := LevelPlan.toward(TAU * i / 6.0 + 0.4) * 7.0
		if LevelPlan.is_clear(island, spot, 0.3):
			island.lamps.append(spot)
			_batch(_lamp_mesh(), _stand(spot, 0.0, 1.25))
	_halo(root, Vector3(0, 0.08, 1.5), 5.0, PUMPKIN, 0.4, false)
	_halo(root, Vector3(-0.4, 2.2, 1.5), 3.0, PUMPKIN, 0.3)

func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.4)
	var grass := Color(colors.grass)
	var rock: Array = realm.plan.world.ground.rock
	LevelKit.place(root, LevelKit.new().lathe([[0.1, -size * 1.7, Color(rock[2])], [size * 0.45, -size * 1.1, Color(rock[1])], [size * 0.8, -size * 0.5, Color(colors.soil[0])],
		[size * 0.97, -0.3, Color(colors.lip)], [size, 0.0, grass], [0.0, 0.0, grass]], 11).mesh())
	var house := rng.randf() < 0.5
	LevelKit.place(root, piece("islet_house" if house else "islet_jack"), Vector3(0, 0, -0.2 if house else size * 0.12)).scale = Vector3.ONE * size / 2.7
	_halo(root, Vector3(0, size * 0.35, size * 0.5), size * 0.7, PUMPKIN, 0.4)
	LevelKit.place(root, piece("islet_rest"), Vector3(size * 0.6, 0, size * 0.25))
	for i in rng.randi_range(2, 3):
		var a := PI * 0.75 + i * 0.8 + rng.randf() * 0.4      # behind, so the lights stay in view
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(sin(a), 0, cos(a)) * size * 0.65)
		node.scale = Vector3.ONE * rng.randf_range(2.0, 3.2)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
