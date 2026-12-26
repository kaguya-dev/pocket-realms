class_name CraftFuture
extends FutureDressing
## Neon Skyworks, handmade: tins, circuit boards, cardboard and fairy lights. The same plan, places and solids as FutureDressing;
## this only answers "which mesh". Pieces and sizes: tools/craft/sets/scene_future.py and scene_future_marks.py.

const PIECE := "scene_future_"
const HOLD := 2.5                     ## where the garlands hang on the lamps

static var _clouds := {}
var _turn_at := 0                     # for pieces that come in two kinds

static func bit(name: String, size := 1.0, sway := 0.0, leaves := Color(0, 0, 0, 0)) -> ArrayMesh: return CraftForest.made(PIECE + name, size, sway, leaves)

func _tree_mesh(look: int, leaves: Color) -> Mesh: return bit("tree_" + "abcd"[look], CraftForest.TREE, 0.05, leaves)
func _rock_mesh(look: int) -> Mesh: return bit("rock_" + "abcd"[look], CraftForest.ROCK)
func _bush_mesh(leaves: Color) -> Mesh: return bit("bush", 1.0, 0.0, leaves)
func _tuft_mesh(color: Color) -> Mesh: return bit("tuft", 1.0, 1.0, color)
func _lamp_mesh() -> Mesh: return bit("lamp")
func _bulb_mesh() -> Mesh: return null         # part of the lamp

func _flower_mesh(color: Color) -> Mesh:
	_turn_at += 1
	return bit("flower_" + "ab"[_turn_at % 2], 1.0, 1.0, color)

## The small things FutureDressing makes where it needs them.
func _once(key: Variant, build: Callable) -> Mesh:
	if key is String:
		if key in ["fence_post", "fence_rail"]: return bit(key)
	elif key[0] == "arrow": return bit("arrow_aside" if key[1] else "arrow_on")
	elif key[0] == "pin_stand": return bit("pin_dish_stand" if key[1] else "pin_gem_stand")
	elif key[0] == "pin_top": return bit("pin_dish" if key[1] else "pin_gem", 1.0, 0.0, key[2])
	return super(key, build)

func _batch(mesh: Mesh, where: Transform3D) -> void:
	if mesh: super(mesh, where)

## Cotton wool, the same as over the forest. The sky dyes it, so it has a paint of its own.
static func cloud_mesh(kind: String) -> Mesh:
	if not _clouds.has(kind):
		_clouds[kind] = CraftThings.put_together(["scene_forest_cloud_" + kind], [Transform3D(Basis.from_scale(Vector3.ONE * CraftForest.CLOUD), Vector3.ZERO)], Toy.craft_own(0.0, 0.4))
	return _clouds[kind]

static var _crates := {}

## A parcel, a battery and a prize capsule.
static func crate_mesh(look: int) -> Mesh:
	if not _crates.has(look):
		_crates[look] = CraftThings.mesh(["prop_future_crate_" + "abc"[look]]).duplicate()
		_crates[look].surface_set_material(0, Toy.craft_inked())
	return _crates[look]

# --- Things people made ---------------------------------------------------------------------

## Many pieces hung between two places, each made for a length of `made_for` along z.
func _string(names: Array, where: Array, piece: String, a: Vector3, b: Vector3, made_for: float) -> void:
	var way := b - a
	names.append(PIECE + piece)
	where.append(Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3(1, 1, way.length() / made_for)), (a + b) / 2.0))

## A string of fairy lights nailed under the rim, where the band of light was.
func _neon_rim(island: Dictionary) -> void:
	var names := []
	var where := []
	var many := roundi(TAU * island.radius * 1.04 / 4.2)
	for i in many:
		var ends := [i, i + 1].map(func(k): return LevelPlan.rim(island, TAU * k / many, 1.055) + Vector3.DOWN * 0.3)
		_string(names, where, "rim", ends[0], ends[1], 3.6)
	LevelKit.place(realm, CraftThings.put_together(names, where, Toy.craft()), island.center).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Circuit boards and cardboard on a beam, between felt pens with fairy lights.
func bridge(info: Dictionary) -> void:
	var length: float = info.from.distance_to(info.to)
	var root := Node3D.new()
	root.position = (info.from + info.to) / 2.0
	root.rotation.y = info.angle
	realm.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	_block(body, Vector3(LevelPlan.BRIDGE_HALF * 2.0, 0.4, length), Vector3(0, -0.17, 0))
	var aside: bool = info.b == realm.plan.side
	var names := [PIECE + "bridge_beam"]
	var where := [Transform3D(Basis.from_scale(Vector3(1, 1, length - 0.4)), Vector3(0, -0.3, 0))]
	var plates := maxi(int(length / 1.5), 3)
	for i in plates:
		names.append(PIECE + ("bridge_card" if i % 2 else "bridge_board"))
		where.append(Transform3D(Basis.from_scale(Vector3(1, 1, length / plates - 0.08)), Vector3(0, -0.07, -length / 2.0 + (i + 0.5) * length / plates)))
	var posts := maxi(int(length / 3.0), 2)
	var gap := (length - 1.8) / posts
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		for i in posts + 1:
			var at := Vector3(side, 0, -length / 2.0 + 0.9 + i * gap)
			names.append(PIECE + "bridge_post")
			where.append(Transform3D(Basis(), at))
			if i < posts:
				var next := at + Vector3.BACK * gap
				_string(names, where, "bridge_cable_aside" if aside else "bridge_cable_on", at + Vector3.UP, next + Vector3.UP, 3.0)
				_string(names, where, "bridge_wire", at + Vector3.UP * 0.5, next + Vector3.UP * 0.5, 3.0)
	LevelKit.place(root, CraftThings.put_together(names, where, Toy.craft()))

func _signs(island: Dictionary) -> void:
	for info in [[sign_words()[0], island.signs[0]], [sign_words()[1], island.signs[1]]]:
		var root := Node3D.new()
		root.position = island.center + info[1]
		root.rotation.y = GameCamera.YAW + rng.randf_range(-0.12, 0.12)
		realm.add_child(root)
		var words := tr(info[0])
		var wide := 0.65 + words.length() * 0.235
		var names := ["sign_board", "sign_end", "sign_end", "sign_post", "sign_post"].map(func(n): return PIECE + n)
		var end := wide / 2.0 - 0.25
		LevelKit.place(root, CraftThings.put_together(names, [Transform3D(Basis.from_scale(Vector3(wide - 0.5, 1, 1)), Vector3.ZERO), Transform3D(Basis(), Vector3(end, 0, 0)), Transform3D(Basis(Vector3.UP, PI), Vector3(-end, 0, 0)),
			Transform3D(Basis(), Vector3(wide * 0.3, 0, -0.17)), Transform3D(Basis(), Vector3(-wide * 0.3, 0, -0.17))], Toy.craft()))
		_letters(root, words, 0.5, Vector3(0, 1.37, 0.14), Color("fff6df"))
		(root.get_child(-1).mesh as TextMesh).material = Toy.shared_flat(Color("fff6df"))

func _garlands(island: Dictionary) -> void:
	var names := []
	var where := []
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * HOLD
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * HOLD
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		_string(names, where, "garland", a, b, 8.2)
	if not names.is_empty():
		LevelKit.place(realm, CraftThings.put_together(names, where, Toy.craft()), island.center)

# --- Landmarks --------------------------------------------------------------------------------

## A piece with its front toward the camera.
func _front(name: String, pos: Vector3, turn := 0.0) -> MeshInstance3D:
	var node := LevelKit.place(realm, bit(name), pos)
	node.rotation.y = GameCamera.YAW + turn
	return node

func _mark_rocket(pos: Vector3) -> void:
	_front("rocket_pad", pos)
	realm.bob(_front("rocket", pos + Vector3.UP * 0.85), 0.07)

func _mark_globe(pos: Vector3) -> void:
	_front("globe_stand", pos)
	var tilt := Node3D.new()
	tilt.position = pos + Vector3.UP * 3.0
	tilt.rotation = Vector3(0.25, 0, 0.3)
	realm.add_child(tilt)
	realm.spin(LevelKit.place(tilt, bit("globe")), Vector3.UP, 0.5)
	realm.spin(LevelKit.place(tilt, bit("globe_belt")), Vector3.UP, -0.9)

func _mark_claw(pos: Vector3) -> void:
	_front("claw", pos)
	realm.bob(_front("claw_hook", pos + Vector3.UP * 3.35), 0.22)

func _mark_dish(pos: Vector3) -> void:
	_front("dish_base", pos)
	var node := _front("dish", pos + Vector3.UP * 2.0)
	# It looks from star to star instead of spinning round.
	var tw := node.create_tween().set_loops()
	for turn: float in [0.7, -0.2, -0.75, 0.1]:
		tw.tween_property(node, "rotation:y", GameCamera.YAW + turn, 2.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
		tw.tween_interval(1.6)

func _mark_charger(pos: Vector3) -> void:
	_front("charger", pos)
	var halo := _front("charger_halo", pos + Vector3.UP * 3.9)
	realm.spin(halo, Vector3.UP, 1.1)
	realm.bob(halo, 0.3)

func _cabinet(pos: Vector3, size: float, _color: Color, turn: float, art: int) -> void:
	_front("arcade_" + "ab"[art], pos, turn).scale = Vector3.ONE * size

func _mark_arcade(pos: Vector3) -> void:
	var before := Basis(Vector3.UP, GameCamera.YAW)
	_cabinet(pos + Vector3(-0.35, 0, -0.35), 1.0, GRAPE, 0.0, 0)
	_cabinet(pos + before * Vector3(1.75, 0, 0.75), 0.58, CORAL, -0.35, 1)
	var coin := _front("arcade_coin", pos + before * Vector3(-1.75, 1.1, 1.0))
	realm.spin(coin, Vector3.UP, 1.6)
	realm.bob(coin, 0.12)

# --- Seen from afar -----------------------------------------------------------------------------

func _home_town(island: Dictionary) -> void:
	var up := LevelPlan.toward(LevelPlan.UP)
	var across := LevelPlan.toward(LevelPlan.UP + PI / 2.0)
	var before := realm.get_child_count()
	_mark_rocket(island.center + up * 3.0)
	for part: Node3D in realm.get_children().slice(before):
		part.scale = Vector3.ONE * 1.7
	for info in [[across * 5.6 + up * 0.8, 2.2], [across * -5.8 + up * 0.4, 2.6]]:
		_front("home_a", island.center + info[0]).scale = Vector3.ONE * float(info[1]) / 1.2

## A piece of thick cardboard, painted on top, with a home of tins on it.
func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rng.randf() * TAU
	realm.add_child(root)
	var size := rng.randf_range(2.2, 3.4)
	var top := Color(colors.grass)
	var lip := Color(colors.lip)
	LevelKit.new().lathe([[0.0, -size * 1.0, Color(colors.soil[1])], [size * 0.5, -size * 0.6, Color(colors.soil[0])], [size * 0.96, -0.55, Color(colors.soil[0])], [size * 1.02, -0.45, lip.darkened(0.16)],
		[size * 1.02, -0.08, lip], [size, 0.0, lip], [size * 0.95, 0.0, top], [0.0, 0.0, top]], 14).node(root)
	match rng.randi() % 3:
		0:
			rng.randi()      # was the colour of its dome
			LevelKit.place(root, bit("home_a", 0.35)).scale = Vector3.ONE * size
		1: LevelKit.place(root, bit("home_b", 1.0 / 2.8)).scale = Vector3.ONE * size
		_: LevelKit.place(root, bit("home_c"))
	for i in 2:
		var a := i * 2.6 + 0.8 + rng.randf()
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(sin(a), 0, cos(a)) * size * 0.72)
		node.scale = Vector3.ONE * rng.randf_range(1.7, 2.6)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.lod_bias = 0.25
	realm.bob(root, rng.randf_range(0.25, 0.6))
