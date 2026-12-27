class_name LevelDressing
extends RefCounted
## Puts trees, landmarks, bridges and little details on the islands a LevelPlan describes.
## Anything that appears many times goes through a MultiMesh, so it costs one draw per kind.

const WOOD := Color("f0a04b")
const DARK_WOOD := Color("b8683c")
const RED := Color("d9573f")
const CREAM := Color("fff0d2")
const GOLD := Color("ffc53d")
const TEAL := Color("2bb8ae")
const PINK := Color("ff7eb0")
const BLUE := Color("5a9bf0")
const STONE := Color("b9a4c4")

var realm: Realm
var rng := RandomNumberGenerator.new()
var _batches := {}       # mesh -> [transforms]

## What dresses this world (data/worlds/ID.json): its handmade look, once it has one, else the old one.
static func of(world: Dictionary) -> Script:
	return load(world.scripts.craft if LookParts.crafted and world.scripts.has("craft") else world.scripts.dressing)

func _init(the_realm: Realm, the_seed: int) -> void:
	realm = the_realm
	rng.seed = hash([the_seed, "dressing"])

func dress(island: Dictionary) -> void:
	_batches.clear()
	var colors: Dictionary = island.colors
	for tree in island.trees:
		_batch(_tree_mesh(tree.look, Color(tree.leaves)), _stand(tree.pos, tree.yaw, tree.size))
	for rock in island.rocks:
		_batch(_rock_mesh(rock.look), _stand(rock.pos, rock.yaw, rock.size))
	for bush in island.bushes:
		_batch(_bush_mesh(Color(colors.leaves[rng.randi() % colors.leaves.size()])), _stand(bush.pos, bush.yaw, bush.size))
	for lamp in island.lamps:
		_batch(_lamp_mesh(), _stand(lamp, 0.0, 1.0))
		_batch(_bulb_mesh(), _stand(lamp, 0.0, 1.0))
	for fence in island.fences:
		_fence(fence[0], fence[1])
	_stepping_stones(island)
	_flush(island, true)
	_grass(island, colors)
	_flush(island, false)
	for spot in island.pinwheels:
		_pinwheel(island.center + spot)
	if island.landmark != "":
		call("_mark_" + island.landmark, island.center + island.mark)
	if island.kind == "start":
		_signs(island)
	elif island.kind == "arena":
		_garlands(island)

func _stand(pos: Vector3, yaw: float, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), pos)

func _batch(mesh: Mesh, where: Transform3D) -> void:
	if not _batches.has(mesh):
		_batches[mesh] = []
	_batches[mesh].append(where)

func _flush(island: Dictionary, shadows: bool) -> void:
	for mesh: Mesh in _batches:
		var list: Array = _batches[mesh]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = list.size()
		for i in list.size():
			multi.set_instance_transform(i, list[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.position = island.center
		if not shadows:
			Settings.thin_out(multi)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		realm.add_child(node)
		# A handmade tree has many corners; a lighter shape throws its shadow.
		var light: ArrayMesh = CraftThings.shade(mesh) if shadows and DisplayServer.get_name() != "headless" and CraftThings.casts_simply(mesh.resource_name) else null
		if light:
			var below: MultiMeshInstance3D = node.duplicate()
			below.multimesh = multi.duplicate()
			below.multimesh.mesh = light
			below.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(below)
			below.position = Vector3.ZERO
	_batches.clear()

# --- Plants ------------------------------------------------------------------------------

static var _made := {}      # meshes are the same in every level, so keep them

## `key` only has to be unique within one world.
func _once(key: Variant, build: Callable) -> Mesh:
	key = [realm.world_id, key]
	if not _made.has(key):
		_made[key] = build.call()
	return _made[key]

func _tree_mesh(look: int, leaves: Color) -> Mesh:
	if look < 2:
		return LevelKit.model("nature/tree_single_" + "AB"[look], leaves, Color.WHITE, 0.09)
	return _once(["tree", look, leaves], func():
		var kit := LevelKit.new()
		kit.lathe([[0.075, -0.05, Color("9a6248")], [0.05, 0.25, Color("9a6248")], [0.045, 0.5, Color("9a6248")]], 7)
		if look == 2:
			kit.ball(0.27, Vector3(0, 0.62, 0), leaves, 9, Vector3(1, 0.9, 1))
			kit.ball(0.19, Vector3(0.17, 0.48, 0.1), leaves.darkened(0.08), 8)
			kit.ball(0.17, Vector3(-0.17, 0.52, -0.06), leaves.lightened(0.06), 8)
			kit.ball(0.16, Vector3(-0.02, 0.86, 0.04), leaves.lightened(0.14), 8)
		else:
			# A stack of soft discs, like a wooden stacking toy.
			for row in [[0.31, 0.38], [0.25, 0.58], [0.18, 0.76], [0.1, 0.91]]:
				kit.ball(row[0], Vector3(0, row[1], 0), leaves.lightened((row[1] - 0.38) * 0.35), 10, Vector3(1, 0.42, 1))
		return kit.mesh(LevelKit.tinted(true, 0.09)))

func _rock_mesh(look: int) -> Mesh:
	return LevelKit.model("nature/rock_single_" + "ABCD"[look], Color(0, 0, 0, 0), Color("e0c4e8"))

func _bush_mesh(leaves: Color) -> Mesh:
	return _once(["bush", leaves], func():
		var kit := LevelKit.new()
		kit.ball(0.5, Vector3(0, 0.3, 0), leaves, 8, Vector3(1, 0.85, 1))
		kit.ball(0.36, Vector3(0.42, 0.2, 0.12), leaves.darkened(0.07), 8)
		kit.ball(0.33, Vector3(-0.36, 0.2, 0.2), leaves.lightened(0.09), 8)
		for i in 5:
			var a := i * 1.3
			kit.ball(0.07, Vector3(sin(a) * 0.36, 0.5 + 0.1 * cos(i * 3.0), cos(a) * 0.36), CREAM, 5)
		return kit.mesh(LevelKit.tinted(true, 0.25)))

func _grass(island: Dictionary, colors: Dictionary) -> void:
	var r: float = island.fill     # not its whole width: a wider island has hardly more on it
	var tuft := _tuft_mesh(Color(colors.tuft))
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.14
	for i in int(r * r * 3.4):
		var p := LevelPlan.rim(island, rng.randf() * TAU, sqrt(rng.randf()) * 0.97)
		# Grass grows in clumps and thickens toward the rim; the middle stays open to read fights.
		var out: float = p.length() / island.radius
		if noise.get_noise_2d(p.x, p.z) + out * 0.75 > 0.42 and LevelPlan.path_distance(island, p) > 1.5:
			_batch(tuft, _stand(p, rng.randf() * TAU, rng.randf_range(0.7, 1.35)))
	for kind in 2:
		var flower := _flower_mesh(Color(colors.flowers[kind]))
		for patch in int(r * 0.45):
			var heart := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.35, 0.92))
			for i in rng.randi_range(3, 7):
				var p := heart + Vector3(rng.randfn(0.0, 0.8), 0, rng.randfn(0.0, 0.8))
				if LevelPlan.depth(island, p) > 0.4 and LevelPlan.path_distance(island, p) > 1.4 and LevelPlan.is_clear(island, p, 0.1):
					_batch(flower, _stand(p, rng.randf() * TAU, rng.randf_range(0.8, 1.3)))
	for i in int(r * 0.6):
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.5, 0.93))
		if LevelPlan.path_distance(island, p) > 1.4 and LevelPlan.is_clear(island, p, 0.2):
			var red := rng.randf() < 0.6
			_batch(_once(["shroom", red], func(): return LevelKit.new().mushroom(0.5, 0.42, Vector3.ZERO, RED if red else GOLD).mesh()),
				_stand(p, rng.randf() * TAU, rng.randf_range(0.6, 1.2)))

func _tuft_mesh(color: Color) -> Mesh:
	return _once(["tuft", color], func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 5:
			var way := Vector3(cos(i * 1.9), 0, sin(i * 1.9))
			var across := way.cross(Vector3.UP) * 0.08
			for v: Vector3 in [way * 0.07 - across, way * 0.07 + across, way * 0.2 + Vector3.UP * (0.3 + 0.05 * i)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		var mesh := st.commit()
		var mat: ShaderMaterial = Toy.solid(color).duplicate()
		mat.set_shader_parameter("sway", 1.0)
		mesh.surface_set_material(0, mat)
		return mesh)

## Five petals and a button in the middle, big enough to read from the camera.
func _flower_mesh(color: Color) -> Mesh:
	return _once(["flower", color], func():
		var kit := LevelKit.new()
		var heart := GOLD if color.get_luminance() > 0.75 or color.r > 0.9 and color.b > 0.5 else CREAM
		kit.tri(Vector3(-0.025, 0, 0), Vector3(0.025, 0, 0), Vector3(0, 0.3, 0), Color("7fbf4a"), Vector3.BACK)
		for i in 5:
			var way := Vector3(sin(TAU * i / 5.0), 0, cos(TAU * i / 5.0))
			var across := way.cross(Vector3.UP) * 0.085
			var up := Vector3.UP * 0.3
			kit.quad(up, up + way * 0.13 - across + Vector3.UP * 0.02, up + way * 0.22 + Vector3.UP * 0.05, up + way * 0.13 + across + Vector3.UP * 0.02, color, Vector3.UP)
		kit.ball(0.06, Vector3(0, 0.32, 0), heart, 5, Vector3(1, 0.7, 1))
		return kit.mesh(LevelKit.tinted(false, 1.0)))

func _stepping_stones(island: Dictionary) -> void:
	var stone := _once("stone", func():
		return LevelKit.new().lathe([[0.44, -0.05, Color("cfa888")], [0.44, 0.02, Color("e8cba4")], [0.36, 0.05, Color("f2dcb8")], [0.0, 0.05, Color("f2dcb8")]], 7).mesh())
	for path: PackedVector2Array in island.paths:
		var side := 1.0
		for i in range(0, path.size() - 2):
			for t: float in [0.1, 0.6]:
				var p := path[i].lerp(path[i + 1], t)
				var across := (path[i + 1] - path[i]).normalized().orthogonal() * side * rng.randf_range(0.25, 0.7)
				side = -side
				if rng.randf() < 0.85:
					var where := _stand(Vector3(p.x + across.x, 0, p.y + across.y), rng.randf() * TAU, 1.0)
					where.basis = where.basis.scaled(Vector3(rng.randf_range(0.6, 1.05), 1.0, rng.randf_range(0.6, 1.05)))
					_batch(stone, where)

# --- Things people made ---------------------------------------------------------------------

func _lamp_mesh() -> Mesh:
	return _once("lamp", func():
		var kit := LevelKit.new()
		kit.lathe([[0.3, 0.0, DARK_WOOD], [0.3, 0.12, DARK_WOOD], [0.1, 0.24, DARK_WOOD], [0.075, 1.75, DARK_WOOD], [0.24, 1.82, GOLD], [0.24, 1.9, GOLD], [0.0, 1.9, GOLD]], 8)
		kit.lathe([[0.36, 2.36, RED], [0.3, 2.42, RED], [0.06, 2.68, GOLD], [0.0, 2.78, GOLD]], 8)
		return kit.mesh())

func _bulb_mesh() -> Mesh:
	return _once("bulb", func(): return LevelKit.new().ball(0.24, Vector3(0, 2.12, 0), Color("ffe08a"), 8).mesh(LevelKit.tinted(false, 0.0, 1.5)))

func _fence(a: Vector3, b: Vector3) -> void:
	var post := _once("fence_post", func():
		return LevelKit.new().lathe([[0.13, 0.0, CREAM], [0.13, 0.78, CREAM], [0.2, 0.82, RED], [0.2, 0.9, RED], [0.0, 1.04, RED]], 7).mesh())
	var rail := _once("fence_rail", func():
		return LevelKit.new().box(Vector3(0.09, 0.15, 1.0), Vector3(0, 0.62, 0), CREAM, 0.03).box(Vector3(0.09, 0.15, 1.0), Vector3(0, 0.3, 0), CREAM, 0.03).mesh())
	_batch(post, _stand(a, 0.0, 1.0))
	_batch(post, _stand(b, 0.0, 1.0))
	var along := b - a
	var turned := Basis(Vector3.UP, atan2(along.x, along.z)) * Basis.from_scale(Vector3(1, 1, along.length()))
	_batch(rail, Transform3D(turned, (a + b) / 2.0))

func bridge(info: Dictionary) -> void:
	var from: Vector3 = info.from
	var to: Vector3 = info.to
	var length := from.distance_to(to)
	var root := Node3D.new()
	root.position = (from + to) / 2.0
	root.rotation.y = info.angle
	realm.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	_block(body, Vector3(LevelPlan.BRIDGE_HALF * 2.0, 0.4, length), Vector3(0, -0.17, 0))
	var kit := LevelKit.new()
	var planks := int(length / 0.62)
	for i in planks:
		var z := -length / 2.0 + (i + 0.5) * length / planks
		kit.at(Vector3(0, -0.05, z), Basis(Vector3.UP, rng.randf_range(-0.04, 0.04)))
		var color := WOOD.lightened(rng.randf_range(0.0, 0.12)) if rng.randf() < 0.6 else WOOD.darkened(rng.randf_range(0.0, 0.1))
		kit.box(Vector3(3.2 + rng.randf_range(-0.2, 0.2), 0.16, 0.5), Vector3.ZERO, color, 0.03)
	kit.at(Vector3.ZERO)
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		# Two ropes sagging between posts, with a colored bead on every post.
		var posts := maxi(int(length / 2.4), 3)
		for i in posts + 1:
			var z := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i) / posts)
			kit.lathe([[0.13, -0.5, RED], [0.13, 1.0, RED], [0.2, 1.05, GOLD], [0.2, 1.16, GOLD], [0.0, 1.32, GOLD]], 7, Vector3(side, 0, z))
			if i == posts:
				continue
			var next := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i + 1) / posts)
			for height: float in [0.85, 0.45]:
				_rope(kit, Vector3(side, height, z), Vector3(side, height, next), 0.16, CREAM)
	kit.node(root)

func _rope(kit: LevelKit, a: Vector3, b: Vector3, sag: float, color: Color, thick := 0.05) -> void:
	var steps := 4
	for i in steps:
		var ends := []
		for t: float in [float(i) / steps, float(i + 1) / steps]:
			ends.append(a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
		var up := Vector3.UP * thick
		var across: Vector3 = (b - a).cross(Vector3.UP).normalized() * thick
		for way: Vector3 in [up, across, -up, -across]:
			var next := across if way == up else -up if way == across else -across if way == -up else up
			kit.quad(ends[0] + way, ends[1] + way, ends[1] + next, ends[0] + next, color, way + next)

static func _block(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	body.add_child(shape)

func _pinwheel(pos: Vector3) -> void:
	var stick := _once("pin_stick", func(): return LevelKit.new().post(0.05, 1.5, Vector3.ZERO, CREAM, 6).mesh())
	var pick: Array = [[RED, CREAM], [TEAL, GOLD], [PINK, CREAM]][rng.randi() % 3]
	var wheel := _once(["pin_wheel", pick[0]], func():
		var kit := LevelKit.new()
		for i in 4:
			kit.at(Vector3.ZERO, Basis(Vector3.BACK, TAU * i / 4.0))
			kit.quad(Vector3.ZERO, Vector3(0.36, 0.0, 0.02), Vector3(0.62, 0.34, 0.1), Vector3(0.3, 0.32, 0.02), pick[i % 2], Vector3.BACK)
		kit.at(Vector3.ZERO).ball(0.09, Vector3(0, 0, 0.08), GOLD, 7)
		return kit.mesh())
	LevelKit.place(realm, stick, pos)
	var node := LevelKit.place(realm, wheel, pos + Vector3(0.05, 1.45, 0.07))
	node.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.spin(node, Vector3.BACK, rng.randf_range(1.6, 3.2))

func _letters(parent: Node3D, text: String, size: float, pos: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
	var words := TextMesh.new()
	words.text = text
	words.font = UiKit.title_font()
	words.font_size = 48
	words.pixel_size = size / 48.0
	words.depth = 0.05
	words.curve_step = 4.0
	words.material = Toy.solid(color, 0.0)
	LevelKit.place(parent, words, pos).basis = turn

## What the two signs of the first island say. Without a keyboard there is no Space to press.
static func sign_words() -> Array:
	return ["This way!", "Mind the edge!" if InputMode.is_touch() else TranslationServer.translate("%s = dodge") % HudKeycap.label("dodge")]

func _signs(island: Dictionary) -> void:
	for info in [[sign_words()[0], island.signs[0]], [sign_words()[1], island.signs[1]]]:
		var root := Node3D.new()
		root.position = island.center + info[1]
		root.rotation.y = GameCamera.YAW + rng.randf_range(-0.12, 0.12)
		realm.add_child(root)
		var words := tr(info[0])
		var wide := 0.55 + words.length() * 0.235
		var kit := LevelKit.new()
		kit.post(0.09, 1.3, Vector3(-wide * 0.3, 0, -0.08), DARK_WOOD)
		kit.post(0.09, 1.3, Vector3(wide * 0.3, 0, -0.08), DARK_WOOD)
		kit.box(Vector3(wide, 0.86, 0.16), Vector3(0, 1.35, 0), DARK_WOOD, 0.05)
		kit.box(Vector3(wide - 0.16, 0.7, 0.1), Vector3(0, 1.35, 0.06), CREAM, 0.04)
		kit.node(root)
		_letters(root, words, 0.5, Vector3(0, 1.35, 0.13), Color("3b2140"))

func _garlands(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var flags := [RED, GOLD, TEAL, PINK, CREAM]
	# The first lamp belongs to the bridge; the rest go round the rim.
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 1.95
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 1.95
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		_rope(kit, a, b, 0.7, CREAM, 0.03)
		for j in range(1, 9):
			var t := j / 9.0
			var p := a.lerp(b, t) + Vector3.DOWN * 0.7 * 4.0 * t * (1.0 - t)
			var along := (b - a).normalized() * 0.24
			kit.tri(p - along, p + along, p + Vector3.DOWN * 0.55, flags[(i + j) % flags.size()], along.cross(Vector3.UP))
	kit.node(realm, island.center, LevelKit.tinted(true))

# --- Landmarks --------------------------------------------------------------------------------

func _imported(file: String, pos: Vector3, size: float, yaw: float, tint := Color.WHITE) -> Node3D:
	var node: Node3D = load("res://assets/props/%s.gltf" % file).instantiate()
	node.position = pos
	node.scale = Vector3.ONE * size
	node.rotation.y = yaw
	realm.add_child(node)
	Toy.paint(node, 0.0, 1.0, 0.0, tint)
	return node

func _mark_windmill(pos: Vector3) -> void:
	var mill := _imported("building_windmill_red", pos, 5.2, GameCamera.YAW - 0.2)
	realm.spin(mill.find_child("*fan*", true, false), Vector3.BACK, 0.9)
	_imported("sack", pos + Vector3(2.4, 0, 1.5), 7.0, 0.4)
	_imported("sack", pos + Vector3(2.0, 0, 2.2), 6.0, 2.0)

func _mark_blocks(pos: Vector3) -> void:
	var picks := [[RED, "A"], [TEAL, "B"], [GOLD, "C"], [BLUE, "7"], [PINK, "R"]]
	for info in [[Vector3(-1.15, 1.0, 0.5), 0.35, 2.0, 0], [Vector3(1.15, 1.0, -0.2), 0.95, 2.0, 1], [Vector3(-0.1, 2.9, 0.1), 0.6, 1.8, 2],
			[Vector3(0.9, 0.6, 1.9), 1.2, 1.2, 3], [Vector3(-1.5, 0.6, -1.6), 0.2, 1.2, 4]]:
		var root := Node3D.new()
		root.position = pos + info[0]
		root.rotation.y = info[1]
		realm.add_child(root)
		var s: float = info[2]
		var color: Color = picks[info[3]][0]
		LevelKit.new().box(Vector3.ONE * s, Vector3.ZERO, CREAM, s * 0.08) \
			.box(Vector3(s * 0.8, s * 0.8, s * 1.04), Vector3.ZERO, color, s * 0.02) \
			.box(Vector3(s * 1.04, s * 0.8, s * 0.8), Vector3.ZERO, color, s * 0.02) \
			.box(Vector3(s * 0.8, s * 1.04, s * 0.8), Vector3.ZERO, color, s * 0.02).node(root, Vector3.ZERO, LevelKit.tinted(true))
		_letters(root, picks[info[3]][1], s * 0.75, Vector3(0, 0, s * 0.53), CREAM)
		_letters(root, picks[info[3]][1], s * 0.75, Vector3(s * 0.53, 0, 0), CREAM, Basis(Vector3.UP, PI / 2.0))

func _mark_mushrooms(pos: Vector3) -> void:
	var kit := LevelKit.new()
	kit.mushroom(3.9, 3.4, Vector3.ZERO, RED)
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		var size := rng.randf_range(0.9, 1.7)
		kit.mushroom(size, size * 0.9, Vector3(sin(a), 0, cos(a)) * 2.35, [PINK, GOLD, RED][i % 3])
	kit.node(realm, pos, LevelKit.tinted(true))

func _mark_tower(pos: Vector3) -> void:
	_imported("building_destroyed", pos, 4.2, GameCamera.YAW + 0.4, Color(1.7, 1.45, 1.75))
	_imported("resource_stone", pos + Vector3(2.4, 0, 0.8), 3.4, 1.0)
	_imported("flag_red", pos + Vector3(0.2, 0.0, 2.6), 7.5, GameCamera.YAW)

func _mark_camp(pos: Vector3) -> void:
	_imported("tent", pos + Vector3(-0.8, 0, -0.8), 6.4, GameCamera.YAW, Color(1.1, 0.62, 0.55))
	_imported("weaponrack", pos + Vector3(2.0, 0, -0.9), 6.5, GameCamera.YAW - 0.4)
	_imported("target", pos + Vector3(-1.4, 0, 2.0), 5.5, GameCamera.YAW + 0.3)
	var fire := pos + Vector3(1.3, 0, 1.3)
	var kit := LevelKit.new()
	for i in 7:
		var a := TAU * i / 7.0
		kit.ball(0.2, Vector3(sin(a) * 0.62, 0.08, cos(a) * 0.62), STONE, 6)
	for i in 3:
		kit.at(Vector3(0, 0.16, 0), Basis(Vector3.UP, i * 1.05)).box(Vector3(0.17, 0.17, 1.0), Vector3.ZERO, DARK_WOOD, 0.04)
	kit.node(realm, fire)
	var flame := LevelKit.new().lathe([[0.0, 0.0, Color("ff7a2e")], [0.3, 0.2, Color("ff9a3d")], [0.2, 0.5, Color("ffc53d")], [0.0, 1.0, GOLD]], 6).node(realm, fire + Vector3.UP * 0.12, LevelKit.tinted(false, 0.0, 1.6))
	var tw := flame.create_tween().set_loops()
	for size in [Vector3(1.1, 0.85, 1.1), Vector3(0.85, 1.25, 0.85), Vector3(1.0, 1.0, 1.0), Vector3(0.9, 1.4, 0.9)]:
		tw.tween_property(flame, "scale", size, 0.13)

func _mark_top(pos: Vector3) -> void:
	var tilt := Node3D.new()
	tilt.position = pos
	tilt.rotation = Vector3(0.12, 0, 0.1)
	realm.add_child(tilt)
	var stripes := [RED, CREAM, TEAL, CREAM]
	var top := LevelKit.new().lathe([[0.0, 0.0, GOLD], [0.16, 0.3, GOLD], [0.45, 0.6, stripes], [1.75, 1.6, GOLD], [1.85, 1.85, GOLD], [1.75, 2.1, stripes],
		[0.8, 2.6, stripes], [0.3, 2.75, GOLD], [0.22, 2.9, RED], [0.2, 3.7, RED], [0.34, 3.78, GOLD], [0.34, 3.95, GOLD], [0.0, 4.1, GOLD]], 16).node(tilt, Vector3.ZERO, LevelKit.tinted(true))
	realm.spin(top, Vector3.UP, 2.4)
	realm.spin(tilt, Vector3.UP, 0.5)

func _islet_home(root: Node3D) -> void:
	var home: Node3D = load("res://assets/props/building_home_%s_red.gltf" % ["A", "B"][rng.randi() % 2]).instantiate()
	home.scale = Vector3.ONE * 2.6
	root.add_child(home)
	Toy.paint(home)

# --- Far away ---------------------------------------------------------------------------------

## Little islets that bob below the path, some with a home on them. Only for looks.
func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rng.randf() * TAU
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.4)
	var grass := Color(colors.grass)
	LevelKit.new().lathe([[0.1, -size * 1.7, Color(realm.plan.world.ground.rock[2])], [size * 0.45, -size * 1.1, Color(realm.plan.world.ground.rock[1])], [size * 0.8, -size * 0.5, Color(colors.soil[0])],
		[size * 0.97, -0.3, Color(colors.lip)], [size, 0.0, grass], [0.0, 0.0, grass]], 11).node(root)
	if rng.randf() < 0.45:
		_islet_home(root)
	for i in rng.randi_range(2, 3):
		var a := i * 2.1 + rng.randf()
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(sin(a), 0, cos(a)) * size * 0.65)
		node.scale = Vector3.ONE * rng.randf_range(2.0, 3.2)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
