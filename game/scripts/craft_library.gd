class_name CraftLibrary
extends LibraryDressing
## The Whispering Stacks, handmade: the same plan, places and lights, other models. As CraftForest, this only answers "which mesh".
## Pieces, sizes and pivots: tools/craft/sets/scene_library.py. Every rng call of LibraryDressing is still made, so friends see one island.

const PIECE := "scene_library_"
const LETTER := ["a", "b", "c", "d", "e", "f"]
const FIR := Color("3f8a5e")
const LOW := ["card_a", "card_b", "card_c", "bit_page", "bit_star"]          ## too low for a shadow anybody sees

static func piece(name: String, size := 1.0, sway := 0.0, leaves := Color(0, 0, 0, 0)) -> ArrayMesh:
	return CraftForest.made(PIECE + name, size, sway, leaves)

func _tree_mesh(look: int, leaves: Color) -> Mesh:
	match look:
		0: return piece("tree_a", CraftForest.TREE, 0.05, leaves if _is_green(leaves) else FIR)
		2: return piece("tree_c", CraftForest.TREE, 0.05, leaves)
		1: return piece("tree_b", CraftForest.TREE)
	return piece("tree_d", CraftForest.TREE)

func _bush_mesh(leaves: Color) -> Mesh: return piece("bush", 1.0, 0.15, leaves) if _is_green(leaves) else piece("bush_paper")
func _heap_mesh(look: int) -> Mesh: return piece("heap_" + LETTER[clampi(look, 0, 3)])
func _tuft_mesh(color: Color) -> Mesh: return piece("tuft", 1.0, 1.0, color)
func _card_mesh(look: int) -> Mesh: return piece("card_" + LETTER[look])
func _stray_mesh(look: int) -> Mesh: return piece("stray_" + LETTER[look])
func _lamp_mesh() -> Mesh: return piece("lamp")
func _bulb_mesh() -> Mesh: return null         # part of the lamp

func _bit_mesh(look: int, color: Color) -> Mesh:
	match look:
		0, 1: return piece("bit_star", 1.0, 0.0, color)
		2: return piece("bit_page")
		3: return piece("bit_block")
	return piece("bit_ball")

func _batch(mesh: Mesh, where: Transform3D) -> void:
	if mesh: super(mesh, where)

func _flush(island: Dictionary, shadows: bool) -> void:
	var low := {}
	for mesh: Mesh in _batches.keys():
		if mesh.resource_name.trim_prefix(PIECE) in LOW:
			low[mesh] = _batches[mesh]
			_batches.erase(mesh)
	super(island, shadows)
	if not low.is_empty():
		_batches = low
		var before := realm.get_child_count()
		super(island, false)
		for i in range(before, realm.get_child_count()):
			(realm.get_child(i) as GeometryInstance3D).lod_bias = 0.25

# --- Things people made ---------------------------------------------------------------------

func _fence(a: Vector3, b: Vector3) -> void:
	var along := b - a
	_batch(piece("row_" + LETTER[rng.randi() % 2]), Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)) * Basis.from_scale(Vector3(1, 1, along.length() / 2.0)), (a + b) / 2.0))

func bridge(info: Dictionary) -> void:
	var length: float = info.from.distance_to(info.to)
	var root := Node3D.new()
	root.position = (info.from + info.to) / 2.0
	root.rotation.y = info.angle
	realm.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	_block(body, Vector3(LevelPlan.BRIDGE_HALF * 2.0, 0.4, length), Vector3(0, -0.17, 0))
	rng.randi()          # the old ribbon chose its colour here
	var names := []
	var where := []
	var parts := int(length / 0.5)
	for i in parts:
		names.append(PIECE + "bridge_part")
		where.append(Transform3D(Basis.from_scale(Vector3(1, 1, (length / parts + 0.01) / 0.5)), Vector3(0, 0, -length / 2.0 + (i + 0.5) * length / parts)))
	for i in range(1, int(length / 2.2)):
		names.append(PIECE + "bridge_star")
		where.append(Transform3D(Basis(Vector3.UP, 0.3 * i), Vector3(0, 0, -length / 2.0 + i * 2.2)))
	for end in 2:
		names.append(PIECE + "bridge_fringe")
		where.append(Transform3D(Basis(Vector3.UP, PI * end), Vector3(0, 0, (length / 2.0 - 0.05) * (1.0 - 2.0 * end))))
	var posts := maxi(int(length / 2.4), 3)
	var gap := (length - 1.8) / posts
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		for i in posts + 1:
			var z := -length / 2.0 + 0.9 + i * gap
			names.append(PIECE + "bridge_post")
			where.append(Transform3D(Basis(), Vector3(side, 0, z)))
			if i < posts:
				names.append(PIECE + "bridge_rope")
				where.append(Transform3D(Basis.from_scale(Vector3(1, 1, gap / 2.4)), Vector3(side, 0.84, z + gap / 2.0)))
	LevelKit.place(root, CraftThings.put_together(names, where, Toy.craft()))

func _pinwheel(pos: Vector3) -> void:
	var root := _front(pos, rng.randf_range(-0.4, 0.4))
	LevelKit.place(root, piece("globe_stand"))
	var ball := LevelKit.place(root, piece("globe_small"), Vector3(0, 1.1, 0))
	ball.rotation.z = -0.4
	realm.spin(ball, Vector3.UP, rng.randf_range(0.6, 1.6))

func _garlands(island: Dictionary) -> void:
	var names := []
	var where := []
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 2.35
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 2.35
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		names.append(PIECE + "bunting")
		where.append(Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)) * Basis.from_scale(Vector3(1, 1, a.distance_to(b) / 8.2)), middle))
	if not names.is_empty():
		LevelKit.place(realm, CraftThings.put_together(names, where, Toy.craft()), island.center)

func _wall_of_books(island: Dictionary) -> void:
	var many := 36
	for i in many:
		var a := TAU * (i + 0.5) / many
		if absf(angle_difference(a, island.exits[0].angle)) < 0.17:
			continue
		var from := LevelPlan.rim(island, TAU * i / many, 0.99)
		var to := LevelPlan.rim(island, TAU * (i + 1) / many, 0.99)
		var here := (from + to) / 2.0
		var turn := Basis(Vector3.UP, atan2(to.x - from.x, to.z - from.z))
		var long := from.distance_to(to)
		if absf(angle_difference(a, LevelPlan.UP)) < 1.0:
			_batch(piece("wall_a" if i % 3 else "wall_b"), Transform3D(turn * Basis(Vector3.UP, -PI / 2.0) * Basis.from_scale(Vector3((long + 0.1) / 3.0, 1, 1)), here))
			continue
		_batch(piece("rail"), Transform3D(turn * Basis.from_scale(Vector3(1, 1, long + 0.04)), here))
		if i % 4 == 0:
			_batch(piece("rail_post"), Transform3D(Basis(), from))

# --- Rooms -----------------------------------------------------------------------------------

func _corner(island: Dictionary) -> void:
	if _chair.z == 0.0:
		return
	var root := _front(island.center + Vector3(_chair.x, 0, _chair.y))
	var s: float = _chair.z / 2.1
	LevelKit.place(root, piece("corner")).scale = Vector3.ONE * s
	var lamp := LevelKit.place(root, _lamp_mesh(), Vector3(0.75 * s, 0.05, -1.05 * s))
	lamp.rotation.y = PI
	lamp.scale = Vector3.ONE * 1.15 * s
	_halo(root, Vector3(0.45, 2.35, -1.05) * s, 1.6)

func _blank_shelf(island: Dictionary) -> void:
	_strays(island, 16)
	var spot := _find_room(island, [1.6, 1.3, 1.0])
	if spot.z == 0.0:
		return
	var root := _front(island.center + Vector3(spot.x, 0, spot.y), 0.1)
	LevelKit.place(root, piece("blank"))
	realm.bob(LevelKit.place(root, piece("quill"), Vector3(0.25, 1.32, 0.2)), 0.1)
	_halo(root, Vector3(0.3, 1.7, 0.1), 1.5, 0.35)

# --- Landmarks --------------------------------------------------------------------------------

func _mark_globe(pos: Vector3) -> void:
	var root := _front(pos, 0.1)
	LevelKit.place(root, piece("globe"))
	var ball := LevelKit.place(root, piece("globe_ball"), Vector3(0, 2.62, 0))
	ball.rotation.z = 0.41
	realm.spin(ball, Vector3.UP, 0.25)
	_halo(root, Vector3(2.35, 2.3, -0.9), 2.4, 0.45)
	_halo(root, Vector3(0, 2.62, 0), 4.2, 0.22)

func _mark_ladder(pos: Vector3) -> void:
	var root := _front(pos, 0.12)
	LevelKit.place(root, piece("ladder"))
	_halo(root, Vector3(-1.75, 5.4, -0.8), 1.6)
	var node := LevelKit.place(root, piece("ladder_steps"), Vector3(-1.3, 0, 0.98))
	var tw := node.create_tween().set_loops()
	tw.tween_interval(2.5)
	tw.tween_property(node, "position:x", 1.2, 3.2).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(2.5)
	tw.tween_property(node, "position:x", -1.3, 3.2).set_trans(Tween.TRANS_SINE)

func _mark_drawers(pos: Vector3) -> void:
	var root := _front(pos, 0.15)
	LevelKit.place(root, piece("drawers"))
	_halo(root, Vector3(-1.4, 5.1, -0.7), 1.5)

func _mark_atlas(pos: Vector3) -> void: LevelKit.place(_front(pos, 0.0), piece("atlas"))
func _mark_ink(pos: Vector3) -> void: LevelKit.place(_front(pos, 0.15), piece("ink"))

func _paper_house(root: Node3D, pos: Vector3, size: float) -> void:
	LevelKit.place(root, piece("castle"), pos).scale = Vector3.ONE * size
	LevelKit.place(root, piece("flag"), pos + Vector3(0, 5.0, -1.06) * size).scale = Vector3.ONE * size
	_halo(root, pos + Vector3(0, 3.1, -0.85) * size, 1.2 * size)

func _mark_castle(pos: Vector3) -> void: _paper_house(_front(pos, 0.1), Vector3.ZERO, 1.0)

func _mark_overdue(pos: Vector3) -> void:
	var root := _front(pos, 0.2)
	LevelKit.place(root, piece("overdue"))
	_letters(root, tr("LATE!"), 0.6, Vector3(1.35, 0.68, 1.51), Color("8e3148"), Basis(Vector3.RIGHT, -0.2) * Basis(Vector3.BACK, 0.1))

# --- The home island, and the islets far away ---------------------------------------------------

func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	_paper_house(root, Vector3(-0.6, 0, -2.2), 1.55)
	LevelKit.place(root, piece("home"))
	LevelKit.place(root, _lamp_mesh(), Vector3(3.6, 0, 4.6)).scale = Vector3.ONE * 2.0
	_halo(root, Vector3(4.1, 3.9, 4.6), 2.6)
	for info in [[0, Vector3(-6.4, 0, -4.2), 6.4], [0, Vector3(5.6, 0, -5.4), 6.8], [3, Vector3(3.6, 0, -7.4), 4.6]]:
		LevelKit.place(root, _tree_mesh(info[0], FIR), info[1]).scale = Vector3.ONE * info[2]

func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.6, 0.6)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.2)
	rng.randi()          # the old pile chose its first colour here
	LevelKit.place(root, piece("islet_" + LETTER[rng.randi() % 4])).scale = Vector3.ONE * size
	var node := LevelKit.place(root, _tree_mesh([0, 1, 3][rng.randi() % 3], Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(-size * 0.5, 0, -size * 0.65))
	node.scale = Vector3.ONE * rng.randf_range(2.0, 2.8)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
