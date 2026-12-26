class_name CraftTable
extends TableDressing
## Dicey Heights, handmade: the same plan and places, other models. As CraftForest, this only answers "which mesh".
## Pieces, sizes and pivots: tools/craft/sets/scene_table.py. Every rng call of TableDressing is still made, so friends see one island.

const PIECE := "scene_table_"
const LETTER := ["a", "b", "c", "d", "e", "f", "g"]
const FLAT := ["space_0", "space_1", "space_2", "space_3", "space_4", "space_5", "stray_a", "stray_f", "tuft"]     ## too low for a shadow anybody sees

static func piece(name: String, size := 1.0, sway := 0.0, leaves := Color(0, 0, 0, 0), bend := 1.0) -> ArrayMesh:
	return CraftForest.made(PIECE + name, size, sway, leaves, bend)

static func cloud_mesh(kind: String) -> Mesh: return piece("cloud_" + kind, CraftForest.CLOUD, 0.0, Color(0, 0, 0, 0), 0.4)

func _tree_mesh(look: int, leaves: Color) -> Mesh:
	var fir := look == 0
	return piece("tree_" + LETTER[clampi(look, 0, 3)], CraftForest.TREE, 0.04 if fir else 0.0, (leaves if _is_green(leaves) else MOSS) if fir else _paint(leaves))

func _bush_mesh(leaves: Color) -> Mesh: return piece("bush" if _is_green(leaves) else "bush_tokens", 1.0, 0.0, leaves)
func _dice_mesh(look: int) -> Mesh: return piece("dice_" + LETTER[clampi(look, 0, 3)])
func _tuft_mesh(color: Color) -> Mesh: return piece("tuft", 1.0, 1.0, color)
func _bit_mesh(look: int, color: Color) -> Mesh: return piece("flower_" + ["a", "a", "b", "c", "d"][look], 1.0, 0.0, color)
func _space_mesh(number: int) -> Mesh: return piece("space_%d" % number)
func _stray_mesh(look: int) -> Mesh: return piece("stray_" + LETTER[look])
func _lamp_mesh() -> Mesh: return piece("lamp")
func _bulb_mesh() -> Mesh: return null         # part of the lamp
static var _crates := {}

## Two boxed games, a tin and a cup. LevelCrate asks this script itself, not the one it grew from.
static func crate_mesh(look: int) -> Mesh:
	if not _crates.has(look):
		_crates[look] = CraftThings.mesh(["toy_t_crate%d" % look]).duplicate()
		_crates[look].surface_set_material(0, Toy.craft_inked())
	return _crates[look]

static func dye(color: Color) -> String: return {NAVY: "navy", IVORY: "ivory", PLUM: "plum"}.get(color, "brass")

## The small things the dressing makes where it needs them.
func _once(key: Variant, build: Callable) -> Mesh:
	if key is String:
		if key in ["cord", "spin_stand", "spin_arrow"]: return piece(key)
	elif key[0] == "post":
		return piece("fence_" + dye(key[1]))
	return super(key, build)

func _batch(mesh: Mesh, where: Transform3D) -> void:
	if mesh: super(mesh, where)

func _flush(island: Dictionary, shadows: bool) -> void:
	var low := {}
	for mesh: Mesh in _batches.keys():
		if FLAT.any(func(name: String) -> bool: return name != "tuft" and mesh == piece(name)):
			low[mesh] = _batches[mesh]
			_batches.erase(mesh)
	super(island, shadows)
	if not low.is_empty():
		_batches = low
		var before := realm.get_child_count()
		super(island, true)
		for i in range(before, realm.get_child_count()):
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
	var planks := int(length / 1.1)
	var deep := length / planks
	var ends := rng.randi_range(1, 6)
	for i in planks:
		var next := rng.randi_range(1, 6)
		var at := Vector3(rng.randf_range(-0.08, 0.08), -0.06, -length / 2.0 + (i + 0.5) * deep)
		var turn := Basis(Vector3.UP, rng.randf_range(-0.03, 0.03))
		names.append(PIECE + "bridge_plank")
		where.append(Transform3D(turn * Basis.from_scale(Vector3(1, 1, (deep - 0.07) / 0.98)), at))
		for half in [[ends, -0.85], [next, 0.85]]:
			names.append(PIECE + "pips_%d" % half[0])
			where.append(Transform3D(turn, at + turn * Vector3(half[1], 0, 0)))
		ends = next
	var posts := maxi(int(length / 2.4), 3)
	var gap := (length - 1.8) / posts
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		for i in posts + 1:
			var z := -length / 2.0 + 0.9 + i * gap
			names.append(PIECE + "bridge_" + ["navy", "brass", "plum"][(i + int(side > 0.0)) % 3])
			where.append(Transform3D(Basis(), Vector3(side, 0, z)))
			if i < posts:
				for height: float in [0.8, 0.42]:
					names.append(PIECE + "bridge_rope")
					where.append(Transform3D(Basis.from_scale(Vector3(1, 1, gap / 2.4)), Vector3(side, height, z + gap / 2.0)))
	LevelKit.place(root, CraftThings.put_together(names, where, Toy.craft()))

func _garlands(island: Dictionary) -> void:
	var names := []
	var where := []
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

## The wooden edge of the great board, with brass corners.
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

func _drawer(island: Dictionary) -> void:
	_strays(island, 30)
	var spot := _find_room(island, [1.6, 1.3, 1.0])
	if spot.z == 0.0:
		return
	var root := _front(island.center + Vector3(spot.x, 0, spot.y), 0.1)
	LevelKit.place(root, piece("stand"))
	var node := LevelKit.place(root, piece("last_piece"), Vector3(0, 1.45, 0))
	realm.spin(node, Vector3.UP, 0.8)
	realm.bob(node, 0.1)

func _snacks(island: Dictionary) -> void:
	if _snack.z == 0.0:
		return
	var root := _front(island.center + Vector3(_snack.x, 0, _snack.y))
	LevelKit.place(root, piece("mug"), Vector3(-0.35, 0, -0.2)).scale = Vector3.ONE * _snack.z * 0.5
	LevelKit.place(root, piece("cookies"), Vector3(_snack.z * 0.62, 0, 0.35))

# --- Landmarks --------------------------------------------------------------------------------

func _mark_dicetower(pos: Vector3) -> void:
	var root := _front(pos, 0.2)
	LevelKit.place(root, piece("dicetower"))
	var key := Toy.wind_up_key(GOLD)
	key.scale = Vector3.ONE * 2.4
	key.position = Vector3(-1.45, 2.6, -0.9)
	key.rotation.y = -PI / 2.0
	root.add_child(key)
	realm.spin(key, Vector3.BACK, 0.8)

func _mark_cards(pos: Vector3) -> void: LevelKit.place(_front(pos, 0.62), piece("cards"))
func _mark_dragon(pos: Vector3) -> void: LevelKit.place(_front(pos, 0.1), piece("dragon"))
func _mark_puzzle(pos: Vector3) -> void: LevelKit.place(_front(pos, 0.15), piece("puzzle"))

func _mark_box(pos: Vector3) -> void:
	var root := _front(pos, 0.25)
	LevelKit.place(root, piece("box"))
	var lid := Basis(Vector3.RIGHT, -PI / 10.0)
	var words := tr("GAME\nNIGHT")
	var longest := 0
	for line in words.split("\n"): longest = maxi(longest, line.length())
	_letters(root, words, 0.72 * minf(1.0, 5.6 / longest), Vector3(0, 1.95, -1.95) + lid * Vector3(-0.75, 0.25, 0.36), IVORY, lid)

func _mark_glass(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.place(root, piece("hourglass"))
	var pane := LevelKit.place(root, piece("hourglass_pane"))
	pane.material_override = Toy.shared_flat(Color("bfe8f4", 0.26))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _mark_scores(pos: Vector3) -> void:
	var root := _front(pos, 0.1)
	LevelKit.place(root, piece("scores"))
	var lean := Basis(Vector3.RIGHT, -0.22)
	var at := Vector3(0, 2.0, 0)
	_letters(root, "Tic", 0.52, at + lean * Vector3(-0.75, 1.3, 0.07), INK, lean)
	_letters(root, tr("You"), 0.52 if tr("You").length() < 4 else 0.44, at + lean * Vector3(0.9, 1.3, 0.07), INK, lean)
	for i in 3:
		_letters(root, ["12", "19", "41"][i], 0.42, at + lean * Vector3(-0.75, 0.7 - i * 0.48, 0.07), PLUM if i == 2 else INK, lean)
		_letters(root, ["15", "24", "40"][i], 0.42, at + lean * Vector3(0.9, 0.7 - i * 0.48, 0.07), INK, lean)
	_letters(root, tr("(Tic counted)"), 0.34, at + lean * Vector3(0, -1.32, 0.07), PLUM, lean)

# --- The home island, and the islets far away ---------------------------------------------------

func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	LevelKit.place(root, piece("dicetower"), Vector3(-0.8, 0, -1.8)).scale = Vector3.ONE * 1.3
	LevelKit.place(root, piece("home_things"))
	for info in [[2, NAVY, Vector3(5.4, 0, -4.2), 7.4], [0, MOSS, Vector3(-6.4, 0, -3.4), 7.0], [0, MOSS, Vector3(-3.8, 0, -7.0), 6.0], [1, NAVY, Vector3(2.4, 0, 6.2), 4.4]]:
		LevelKit.place(root, _tree_mesh(info[0], info[1]), info[2]).scale = Vector3.ONE * info[3]

func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.4)
	var top := Color(colors.grass)
	var rock: Array = realm.plan.world.ground.rock
	LevelKit.place(root, LevelKit.new().lathe([[0.1, -size * 1.7, Color(rock[2])], [size * 0.45, -size * 1.1, Color(rock[1])], [size * 0.8, -size * 0.5, Color(colors.soil[0])],
		[size * 0.97, -0.3, Color(colors.lip)], [size, 0.0, top], [0.0, 0.0, top]], 11).mesh())
	var what := rng.randi() % 4
	if what == 0: rng.randi_range(1, 6)      # the number the old die showed
	LevelKit.place(root, piece(["islet_die", "mug", "islet_dominoes", "islet_pawns"][what])).scale = Vector3.ONE * size * (0.34 if what == 1 else 1.0 / 2.7)
	for i in rng.randi_range(1, 2):
		var a := PI * 0.75 + i * 1.3 + rng.randf() * 0.4      # behind, so the toys stay in view
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(sin(a), 0, cos(a)) * size * 0.65)
		node.scale = Vector3.ONE * rng.randf_range(2.0, 3.0)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
