class_name FutureDressing
extends LevelDressing
## Neon Skyworks: a retro-future toy fair on floating platforms. White and pastel plastic,
## with neon only as an accent. A colour passed through lit() glows (see neon.gdshader).

const NEON := preload("res://shaders/neon.gdshader")
const WHITE := Color("f8f4ff")
const GREY := Color("b9bfe0")
const NAVY := Color("343c86")
const CYAN := Color("4fdcff")
const ROSE := Color("ff6fc0")
const SUN := Color("ffd23f")
const LIME := Color("8df0a0")
const GRAPE := Color("8f74ee")
const CORAL := Color("ff7d66")
const BULBS := [CYAN, SUN, ROSE, LIME]

static var _plastics := {}

static func lit(color: Color) -> Color: return Color(color, 0.0)

## The glossy material. `flow` makes light run along the glowing parts in that direction.
static func plastic(see_through := true, sway := 0.0, flow := Vector2.ZERO) -> ShaderMaterial:
	var key := [see_through, sway, flow]
	if not _plastics.has(key):
		var m := ShaderMaterial.new()
		m.shader = NEON
		m.set_shader_parameter("see_through", see_through)
		m.set_shader_parameter("sway", sway)
		m.set_shader_parameter("flow", flow)
		if flow != Vector2.ZERO:
			return m      # every bridge has its own direction
		_plastics[key] = m
	return _plastics[key]

func _init(the_realm: Realm, the_seed: int) -> void:
	super(the_realm, the_seed)
	# The lobby switches wind and dissolving off for its little globe; switch them back on.
	for key: Array in _plastics:
		_plastics[key].set_shader_parameter("see_through", key[0])
		_plastics[key].set_shader_parameter("sway", key[1])

func dress(island: Dictionary) -> void:
	super(island)
	_neon_rim(island)
	if island.kind == "home":
		_home_town(island)

## A glowing band around the platform, and the soft engine light that keeps it up.
func _neon_rim(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var color := lit(Color(island.colors.neon))
	var seg := 64
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p := LevelPlan.rim(island, a0, 1.04)
		var q := LevelPlan.rim(island, a1, 1.04)
		var up := Vector3.DOWN * 0.24
		var down := Vector3.DOWN * 0.5
		kit.quad(p + up, q + up, q * 1.012 + (up + down) / 2.0, p * 1.012 + (up + down) / 2.0, color, p + q + Vector3.UP)
		kit.quad(p * 1.012 + (up + down) / 2.0, q * 1.012 + (up + down) / 2.0, q + down, p + down, color, p + q)
	var r: float = island.radius
	for row in [[0.62, -5.4], [0.38, -7.8]]:
		_ring(kit, r * row[0], 0.28, Vector3(0, row[1], 0), color, 20)
	kit.node(realm, island.center, plastic(false)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _ring(kit: LevelKit, radius: float, thick: float, pos: Vector3, color: Color, sides := 18) -> void:
	kit.lathe([[radius, -thick, color], [radius + thick, 0.0, color], [radius, thick, color], [radius - thick, 0.0, color], [radius, -thick, color]], sides, pos)

## Puts a finished kit in the world, its front (+Z) toward the camera.
func _put(kit: LevelKit, pos: Vector3, turn := 0.0) -> MeshInstance3D:
	var node := kit.node(realm, pos, plastic())
	node.rotation.y = GameCamera.YAW + turn
	return node

# --- Things that grow here --------------------------------------------------------------------

func _tree_mesh(look: int, leaves: Color) -> Mesh:
	return _once(["tree", look, leaves], func():
		var kit := LevelKit.new()
		var light := leaves.lightened(0.35)
		kit.lathe([[0.15, -0.02, GREY], [0.15, 0.04, WHITE], [0.05, 0.09, WHITE], [0.035, 0.3, WHITE]], 9)
		match look:
			0:      # Antenna: rings that get smaller, with a bulb on top.
				kit.post(0.03, 1.0, Vector3.ZERO, WHITE, 7)
				for row in [[0.29, 0.36], [0.23, 0.55], [0.16, 0.73]]:
					kit.lathe([[0.03, row[1] - 0.02, leaves.darkened(0.12)], [row[0], row[1] - 0.045, leaves], [row[0] + 0.03, row[1], leaves], [row[0], row[1] + 0.045, light], [0.03, row[1] + 0.02, light]], 12)
					_ring(kit, row[0] + 0.02, 0.022, Vector3(0, row[1], 0), lit(light), 12)
				kit.ball(0.085, Vector3(0, 1.0, 0), lit(SUN), 9)
			1:      # Light bulb: one big glossy globe with a glowing belt.
				kit.lathe([[0.06, 0.26, GREY], [0.13, 0.32, WHITE], [0.13, 0.38, GREY], [0.11, 0.42, WHITE]], 10)
				kit.ball(0.3, Vector3(0, 0.66, 0), leaves, 14, Vector3(1, 1.05, 1))
				_ring(kit, 0.3, 0.03, Vector3(0, 0.66, 0), lit(light), 14)
				kit.post(0.018, 0.16, Vector3(0, 0.96, 0), WHITE, 5)
				kit.ball(0.045, Vector3(0, 1.13, 0), lit(light), 6)
			2:      # Molecule: balls on sticks.
				kit.post(0.03, 0.62, Vector3.ZERO, WHITE, 7)
				kit.ball(0.2, Vector3(0, 0.66, 0), leaves, 11)
				for i in 5:
					var a := TAU * i / 5.0
					var out := Vector3(sin(a), 0.45 if i % 2 else -0.15, cos(a)).normalized()
					var end := Vector3(0, 0.66, 0) + out * 0.34
					_tube(kit, Vector3(0, 0.66, 0), end, 0.022, WHITE)
					kit.ball(0.1 if i % 2 else 0.085, end, leaves.lightened(0.12) if i % 2 else lit(light), 8)
				kit.ball(0.12, Vector3(0, 0.96, 0), leaves.lightened(0.15), 9)
			_:      # Rocket pine: stacked cones with white collars.
				for row in [[0.31, 0.2, 0.34], [0.25, 0.46, 0.3], [0.18, 0.69, 0.27]]:
					kit.lathe([[0.03, row[1], leaves.darkened(0.2)], [row[0], row[1], lit(light)], [row[0], row[1] + 0.035, WHITE], [row[0] * 0.93, row[1] + 0.06, leaves], [0.05, row[1] + row[2], leaves]], 12)
				kit.ball(0.055, Vector3(0, 1.0, 0), lit(SUN), 7)
		return kit.mesh(plastic(true, 0.03)))

static func _tube(kit: LevelKit, a: Vector3, b: Vector3, thick: float, color: Color, sides := 5) -> void:
	var along := b - a
	var turn := Basis(Quaternion(Vector3.UP, along.normalized()))
	var before := kit._at
	kit.at(before * a, before.basis * turn)
	kit.lathe([[thick, 0.0, color], [thick, along.length(), color]], sides)
	kit.at(before.origin, before.basis)

## Big push buttons in white collars.
func _bush_mesh(leaves: Color) -> Mesh:
	return _once(["bush", leaves], func():
		var kit := LevelKit.new()
		for info in [[0.36, Vector3.ZERO, leaves], [0.24, Vector3(0.52, 0, 0.16), leaves.lightened(0.18)], [0.2, Vector3(-0.42, 0, 0.3), lit(leaves.lightened(0.3))]]:
			var r: float = info[0]
			kit.lathe([[r * 1.3, 0.0, GREY], [r * 1.3, r * 0.4, WHITE], [r * 1.1, r * 0.55, WHITE], [r, r * 0.5, info[2]], [r, r * 0.8, info[2]], [r * 0.82, r * 1.25, info[2].lightened(0.06)], [r * 0.45, r * 1.5, info[2].lightened(0.1)], [0.0, r * 1.58, info[2]]], 11, info[1])
		return kit.mesh(plastic()))

## Spare parts instead of boulders: a gear, a battery, a building brick and a big bolt.
## Sized like the imported rocks, which are about 0.14 wide before scaling.
func _rock_mesh(look: int) -> Mesh:
	return _once(["rock", look], func():
		var kit := LevelKit.new()
		match look:
			0:
				kit.at(Vector3(0, 0.05, 0), Basis(Vector3.RIGHT, 0.35))
				kit.lathe([[0.05, -0.03, GREY], [0.13, -0.03, SUN], [0.13, 0.03, SUN], [0.05, 0.03, SUN.darkened(0.2)], [0.05, -0.03, GREY]], 12)
				for i in 8:
					var a := TAU * i / 8.0
					kit.at(Vector3(0, 0.05, 0), Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.UP, a)).box(Vector3(0.045, 0.055, 0.05), Vector3(0, 0, 0.145), SUN, 0.008)
			1:
				kit.at(Vector3(-0.13, 0.075, 0), Basis(Vector3.BACK, -PI / 2.0))
				kit.lathe([[0.0, 0.0, GREY], [0.075, 0.0, NAVY], [0.075, 0.1, lit(LIME)], [0.075, 0.13, NAVY], [0.075, 0.21, WHITE], [0.05, 0.225, GREY], [0.03, 0.225, GREY], [0.03, 0.25, GREY], [0.0, 0.25, GREY]], 10)
			2:
				kit.box(Vector3(0.24, 0.1, 0.14), Vector3(0, 0.05, 0), CORAL, 0.012)
				for x: float in [-0.06, 0.06]:
					kit.post(0.035, 0.03, Vector3(x, 0.1, 0), CORAL.lightened(0.1), 9)
			_:
				kit.lathe([[0.0, 0.0, GREY], [0.13, 0.0, GREY], [0.13, 0.06, WHITE], [0.06, 0.065, GREY], [0.06, 0.15, lit(CYAN)], [0.065, 0.165, GREY], [0.05, 0.19, GREY], [0.0, 0.19, GREY]], 6)
		kit.at(Vector3.ZERO)
		return kit.mesh(plastic()))

## Fibre-optic tufts and little signal lights, thicker toward the rim. Sparser than forest
## grass, so the panels look clean and fights stay easy to read.
func _grass(island: Dictionary, colors: Dictionary) -> void:
	var r: float = island.radius
	var tuft := _tuft_mesh(Color(colors.tuft))
	for i in int(r * 2.6):
		var heart := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.6, 0.94))
		for j in rng.randi_range(2, 5):
			_plant(island, tuft, heart + Vector3(rng.randfn(0.0, 0.55), 0, rng.randfn(0.0, 0.55)), 0.75, 1.3)
	for kind in 2:
		var flower := _flower_mesh(Color(colors.flowers[kind]))
		for patch in int(r * 0.45):
			var heart := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.5, 0.92))
			for i in rng.randi_range(2, 4):
				_plant(island, flower, heart + Vector3(rng.randfn(0.0, 0.7), 0, rng.randfn(0.0, 0.7)), 0.8, 1.25)

func _plant(island: Dictionary, mesh_: Mesh, p: Vector3, small: float, big: float) -> void:
	if LevelPlan.depth(island, p) > 0.4 and LevelPlan.path_distance(island, p) > 1.8 and LevelPlan.is_clear(island, p, 0.15):
		_batch(mesh_, _stand(p, rng.randf() * TAU, rng.randf_range(small, big)))

func _tuft_mesh(color: Color) -> Mesh:
	return _once(["tuft", color], func():
		var kit := LevelKit.new()
		for i in 5:
			var way := Vector3(cos(i * 1.9), 0, sin(i * 1.9))
			var across := way.cross(Vector3.UP) * 0.045
			var tip := way * 0.17 + Vector3.UP * (0.3 + 0.05 * i)
			kit.tri(way * 0.03 - across, way * 0.03 + across, tip, color, Vector3.UP + way)
			var spark := lit(color.lightened(0.45))
			kit.lathe([[0.0, -0.045, spark], [0.045, 0.0, spark], [0.0, 0.05, spark]], 3, tip)
		return kit.mesh(plastic(false, 0.7)))

## A daisy made of a solar panel: flat petals around a light.
func _flower_mesh(color: Color) -> Mesh:
	return _once(["flower", color], func():
		var kit := LevelKit.new()
		kit.post(0.022, 0.26, Vector3.ZERO, WHITE, 4)
		for i in 5:
			var way := Vector3(sin(TAU * i / 5.0), 0, cos(TAU * i / 5.0))
			var across := way.cross(Vector3.UP) * 0.08
			var up := Vector3.UP * 0.27
			kit.quad(up + way * 0.05 - across * 0.4, up + way * 0.05 + across * 0.4, up + way * 0.21 + across, up + way * 0.21 - across, color, Vector3.UP)
		kit.ball(0.065, Vector3(0, 0.29, 0), lit(SUN if color.b > 0.6 else CYAN), 6)
		return kit.mesh(plastic(false, 0.4)))

## Light arrows set into the path. They point the way onward, so nobody gets lost.
func _stepping_stones(island: Dictionary) -> void:
	for number in island.paths.size():
		var path: PackedVector2Array = island.paths[number]
		var exit: Dictionary = island.exits[number]
		var aside: bool = realm.plan.side == exit.to
		var outward: bool = exit.to > island.index
		var arrow := _once(["arrow", aside], func():
			var kit := LevelKit.new()
			var color := lit(SUN if aside else CYAN)
			for side: float in [-1.0, 1.0]:
				for part in [[0.0, 0.05, color], [0.07, 0.03, WHITE]]:
					var grow: float = part[0]
					var y: float = part[1]
					kit.quad(Vector3(0, y, 0.36 + grow), Vector3(side * (0.44 + grow), y, -0.08 + grow * 0.4), Vector3(side * (0.44 + grow), y, -0.3 - grow), Vector3(0, y, 0.12 - grow), part[2], Vector3.UP)
			return kit.mesh(plastic(false)))
		var spots := path.size() - 1
		for i in range(0, spots - 1):
			var p := path[i].lerp(path[i + 1], 0.6)
			var way := (path[i + 1] - path[i]) * (-1.0 if outward else 1.0)
			_batch(arrow, _stand(Vector3(p.x, 0, p.y), atan2(way.x, way.y), 1.0))

# --- Things people made ---------------------------------------------------------------------

## A lamp whose head floats above its stand.
func _lamp_mesh() -> Mesh:
	return _once("lamp", func():
		var kit := LevelKit.new()
		kit.lathe([[0.32, 0.0, NAVY], [0.32, 0.12, WHITE], [0.12, 0.3, WHITE], [0.08, 1.35, WHITE], [0.22, 1.5, GREY], [0.24, 1.56, lit(CYAN)], [0.1, 1.58, lit(CYAN)], [0.0, 1.56, CYAN]], 10)
		_ring(kit, 0.37, 0.055, Vector3(0, 2.12, 0), WHITE, 16)
		kit.lathe([[0.2, 2.42, WHITE], [0.12, 2.5, WHITE], [0.03, 2.54, CORAL], [0.0, 2.72, CORAL]], 10)
		return kit.mesh(plastic()))

func _bulb_mesh() -> Mesh:
	return _once("bulb", func(): return LevelKit.new().ball(0.25, Vector3(0, 2.12, 0), lit(Color("ffe9a8")), 10, Vector3(1, 1.15, 1)).mesh(plastic(false)))

func _fence(a: Vector3, b: Vector3) -> void:
	var post := _once("fence_post", func():
		return LevelKit.new().lathe([[0.2, 0.0, GREY], [0.2, 0.08, WHITE], [0.11, 0.16, WHITE], [0.11, 0.66, NAVY], [0.17, 0.7, NAVY], [0.17, 0.8, WHITE], [0.0, 0.92, WHITE]], 9).mesh(plastic()))
	var rail := _once("fence_rail", func():
		return LevelKit.new().box(Vector3(0.07, 0.07, 1.0), Vector3(0, 0.56, 0), lit(CYAN), 0.02).box(Vector3(0.07, 0.07, 1.0), Vector3(0, 0.32, 0), lit(CYAN), 0.02).mesh(plastic()))
	_batch(post, _stand(a, 0.0, 1.0))
	_batch(post, _stand(b, 0.0, 1.0))
	var along := b - a
	var turned := Basis(Vector3.UP, atan2(along.x, along.z)) * Basis.from_scale(Vector3(1, 1, along.length()))
	_batch(rail, Transform3D(turned, (a + b) / 2.0))

## White deck plates between rails of running light.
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
	var aside: bool = info.b == realm.plan.side
	var neon := lit(SUN if aside else CYAN)
	var plates := maxi(int(length / 1.5), 3)
	for i in plates:
		var z := -length / 2.0 + (i + 0.5) * length / plates
		var deep := length / plates - 0.1
		kit.box(Vector3(3.0, 0.2, deep), Vector3(0, -0.07, z), Color("dcd8f6") if i % 2 else Color("cbd3f4"), 0.05)
		kit.box(Vector3(0.7, 0.05, deep * 0.5), Vector3(0, 0.02, z), Color("a9b4e8"), 0.02)
	kit.box(Vector3(2.2, 0.25, length - 0.4), Vector3(0, -0.3, 0), NAVY, 0.05)
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		kit.box(Vector3(0.14, 0.12, length), Vector3(side * 0.985, 0.0, 0), neon, 0.03)
		for height: float in [0.5, 0.92]:
			kit.box(Vector3(0.07, 0.07, length - 1.8), Vector3(side, height, 0), neon, 0.02)
		var posts := maxi(int(length / 3.0), 2)
		for i in posts + 1:
			var z := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i) / posts)
			kit.lathe([[0.17, -0.45, NAVY], [0.17, 0.1, WHITE], [0.12, 0.2, WHITE], [0.12, 1.0, CORAL], [0.18, 1.05, CORAL], [0.16, 1.18, WHITE], [0.0, 1.28, WHITE]], 9, Vector3(side, 0, z))
	var way := LevelPlan.toward(info.angle)
	kit.node(root, Vector3.ZERO, plastic(false, 0.0, Vector2(way.x, way.z)))

## A little radar that keeps turning, or a hologram gem over its projector.
func _pinwheel(pos: Vector3) -> void:
	var radar := rng.randf() < 0.5
	var stand := _once(["pin_stand", radar], func():
		var kit := LevelKit.new()
		if radar:
			return kit.lathe([[0.24, 0.0, GREY], [0.24, 0.1, WHITE], [0.07, 0.2, WHITE], [0.06, 1.1, CORAL], [0.12, 1.14, CORAL], [0.0, 1.24, CORAL]], 9).mesh(plastic())
		return kit.lathe([[0.34, 0.0, NAVY], [0.34, 0.14, WHITE], [0.26, 0.24, WHITE], [0.2, 0.22, lit(CYAN)], [0.0, 0.22, lit(CYAN)]], 12).mesh(plastic()))
	var color: Color = [ROSE, SUN, LIME][rng.randi() % 3]
	var top := _once(["pin_top", radar, color], func():
		var kit := LevelKit.new()
		if radar:
			kit.at(Vector3(0, 0.12, 0.1), Basis(Vector3.RIGHT, 1.0))
			kit.lathe([[0.0, 0.0, WHITE], [0.3, 0.1, WHITE], [0.42, 0.24, color], [0.38, 0.24, color.lightened(0.3)], [0.0, 0.08, WHITE]], 12)
			kit.post(0.025, 0.3, Vector3(0, 0.06, 0), GREY, 5).ball(0.06, Vector3(0, 0.38, 0), lit(color), 6)
			return kit.mesh(plastic())
		return kit.lathe([[0.0, -0.3, lit(color)], [0.24, 0.02, lit(color.lightened(0.3))], [0.0, 0.3, lit(color)]], 5).mesh(plastic()))
	LevelKit.place(realm, stand, pos)
	var node := LevelKit.place(realm, top, pos + Vector3.UP * (1.14 if radar else 0.95))
	realm.spin(node, Vector3.UP, rng.randf_range(0.9, 1.6))

## Signs are little lit screens on two legs.
func _signs(island: Dictionary) -> void:
	for info in [[sign_words()[0], island.signs[0]], [sign_words()[1], island.signs[1]]]:
		var root := Node3D.new()
		root.position = island.center + info[1]
		root.rotation.y = GameCamera.YAW + rng.randf_range(-0.12, 0.12)
		realm.add_child(root)
		var words := tr(info[0])
		var wide := 0.65 + words.length() * 0.235
		var kit := LevelKit.new()
		for side: float in [-1.0, 1.0]:
			kit.lathe([[0.2, 0.0, GREY], [0.2, 0.1, WHITE], [0.08, 0.18, WHITE], [0.08, 1.0, WHITE]], 8, Vector3(side * wide * 0.3, 0, -0.08))
			kit.ball(0.09, Vector3(side * wide * 0.44, 1.92, 0), lit(SUN), 7)
		kit.box(Vector3(wide + 0.12, 1.0, 0.2), Vector3(0, 1.37, 0), WHITE, 0.08)
		kit.box(Vector3(wide - 0.06, 0.8, 0.1), Vector3(0, 1.37, 0.08), lit(CYAN), 0.03)
		kit.box(Vector3(wide - 0.16, 0.7, 0.1), Vector3(0, 1.37, 0.1), NAVY, 0.03)
		kit.node(root, Vector3.ZERO, plastic())
		_letters(root, words, 0.5, Vector3(0, 1.37, 0.17), Color("fff6df"))
		var letters: MeshInstance3D = root.get_child(-1)
		(letters.mesh as TextMesh).material = Toy.shared_flat(Color("fff6df"))      # lit from inside

## Strings of coloured bulbs between the lamps of the stage.
func _garlands(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 1.5
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 1.5
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		_rope(kit, a, b, 0.5, WHITE, 0.03)
		for j in range(1, 8):
			var t := j / 8.0
			var p := a.lerp(b, t) + Vector3.DOWN * (0.5 * 4.0 * t * (1.0 - t) + 0.12)
			kit.ball(0.13, p, lit(BULBS[(i + j) % BULBS.size()]), 7)
	kit.node(realm, island.center, plastic())

## Crates, barrels and pots of this world: a parts box, a battery and a gumball capsule.
static func crate_mesh(look: int) -> Mesh:
	var kit := LevelKit.new()
	match look:
		0:
			kit.box(Vector3(0.96, 0.92, 0.96), Vector3(0, 0.48, 0), Color("ffb347"), 0.09)
			kit.box(Vector3(1.02, 0.16, 1.02), Vector3(0, 0.48, 0), WHITE, 0.03)
			for i in 4:
				kit.at(Vector3.ZERO, Basis(Vector3.UP, i * PI / 2.0)).box(Vector3(0.26, 0.26, 0.06), Vector3(0, 0.48, 0.52), lit(CYAN), 0.03)
			kit.at(Vector3.ZERO).box(Vector3(0.5, 0.06, 0.5), Vector3(0, 0.95, 0), Color("ffc76e"), 0.02)
		1:
			kit.lathe([[0.0, 0.0, NAVY], [0.42, 0.0, NAVY], [0.42, 0.16, CORAL], [0.42, 0.4, lit(LIME)], [0.42, 0.5, CORAL], [0.42, 0.6, lit(LIME)], [0.42, 0.7, CORAL], [0.42, 0.9, WHITE], [0.34, 1.0, WHITE], [0.16, 1.0, GREY], [0.16, 1.12, GREY], [0.0, 1.12, GREY]], 12)
		_:
			kit.lathe([[0.0, 0.0, ROSE], [0.26, 0.0, ROSE], [0.42, 0.2, ROSE], [0.45, 0.42, WHITE], [0.48, 0.46, WHITE], [0.45, 0.52, Color("bfeeff")], [0.4, 0.74, Color("d6f5ff")], [0.22, 0.9, Color("ecfbff")], [0.0, 0.94, WHITE]], 12)
	return kit.mesh(plastic(false))

# --- Landmarks --------------------------------------------------------------------------------

func _mark_rocket(pos: Vector3) -> void:
	var pad := LevelKit.new()
	pad.lathe([[2.4, 0.0, NAVY], [2.4, 0.22, WHITE], [2.2, 0.34, WHITE], [1.9, 0.34, lit(SUN)], [1.75, 0.34, GREY], [0.0, 0.36, GREY]], 24)
	# The tower that holds the rocket until take-off.
	for y in 4:
		pad.box(Vector3(0.7, 0.14, 0.5), Vector3(-1.55, 0.9 + y * 1.15, -0.5), CORAL, 0.04)
	for x: float in [-1.85, -1.25]:
		pad.box(Vector3(0.14, 4.7, 0.14), Vector3(x, 2.6, -0.5), CORAL, 0.04)
	pad.box(Vector3(1.0, 0.16, 0.2), Vector3(-0.85, 3.2, -0.35), CORAL, 0.04)
	pad.ball(0.18, Vector3(-1.55, 5.1, -0.5), lit(ROSE), 8)
	_put(pad, pos)
	var kit := LevelKit.new()
	kit.lathe([[0.32, 0.0, NAVY], [0.5, -0.25, lit(SUN)], [0.0, -0.1, lit(SUN)]], 12)
	kit.lathe([[0.45, 0.0, GREY], [0.78, 0.3, WHITE], [0.95, 1.0, CYAN], [0.98, 1.25, WHITE], [0.95, 2.3, WHITE], [0.82, 2.9, CORAL], [0.5, 3.65, CORAL], [0.16, 4.15, SUN], [0.1, 4.3, SUN], [0.0, 4.65, SUN]], 16)
	kit.at(Vector3(0, 2.0, 0.92), Basis(Vector3.RIGHT, PI / 2.0))
	kit.lathe([[0.42, -0.1, NAVY], [0.42, 0.08, SUN], [0.3, 0.12, lit(CYAN)], [0.0, 0.14, lit(CYAN)]], 14)
	for i in 3:
		kit.at(Vector3.ZERO, Basis(Vector3.UP, TAU * i / 3.0 + 1.05))
		for side: float in [-0.09, 0.09]:
			kit.quad(Vector3(side, 1.3, 0.85), Vector3(side, 0.55, 1.55), Vector3(side, -0.35, 1.6), Vector3(side, 0.35, 0.75), CORAL, Vector3.RIGHT * side)
		kit.quad(Vector3(-0.09, 1.3, 0.85), Vector3(0.09, 1.3, 0.85), Vector3(0.09, 0.55, 1.55), Vector3(-0.09, 0.55, 1.55), CORAL.lightened(0.2), Vector3(0, 1, 1))
		kit.quad(Vector3(-0.09, 0.55, 1.55), Vector3(0.09, 0.55, 1.55), Vector3(0.09, -0.35, 1.6), Vector3(-0.09, -0.35, 1.6), CORAL.lightened(0.1), Vector3.BACK)
	kit.at(Vector3.ZERO)
	realm.bob(_put(kit, pos + Vector3.UP * 0.85), 0.07)

func _mark_globe(pos: Vector3) -> void:
	var stand := LevelKit.new()
	stand.lathe([[2.0, 0.0, NAVY], [2.0, 0.3, WHITE], [1.8, 0.45, WHITE], [1.45, 0.5, GREY], [1.2, 0.75, WHITE], [1.05, 0.85, lit(CYAN)], [0.0, 0.8, lit(CYAN)]], 22)
	for i in 6:
		var a := TAU * i / 6.0
		stand.ball(0.16, Vector3(sin(a) * 1.7, 0.5, cos(a) * 1.7), lit(BULBS[i % 4]), 8)
	_put(stand, pos)
	var middle := pos + Vector3.UP * 3.0
	# A planet drawn in light, with solid little countries on it.
	var kit := LevelKit.new()
	for i in 3:
		kit.at(Vector3.ZERO, Basis(Vector3.UP, PI * i / 3.0) * Basis(Vector3.RIGHT, PI / 2.0))
		_ring(kit, 1.5, 0.035, Vector3.ZERO, lit(CYAN), 24)
	kit.at(Vector3.ZERO)
	for y: float in [-0.8, 0.0, 0.8]:
		_ring(kit, sqrt(2.25 - y * y), 0.035, Vector3(0, y, 0), lit(CYAN), 24)
	kit.ball(1.12, Vector3.ZERO, Color("5a8cf0"), 16)
	for spot in [[0.3, 0.4, 0.55], [2.2, -0.2, 0.6], [3.9, 0.5, 0.5], [5.1, -0.4, 0.45], [1.3, -0.7, 0.35]]:
		var out := Vector3(sin(spot[0]) * cos(spot[1]), sin(spot[1]), cos(spot[0]) * cos(spot[1]))
		kit.at(out * 0.98, Basis(Quaternion(Vector3.UP, out)))
		kit.ball(spot[2], Vector3.ZERO, LIME, 7, Vector3(1, 0.42, 1))
	kit.at(Vector3.ZERO)
	var tilt := Node3D.new()
	tilt.position = middle
	tilt.rotation = Vector3(0.25, 0, 0.3)
	realm.add_child(tilt)
	var globe := kit.node(tilt, Vector3.ZERO, plastic())
	realm.spin(globe, Vector3.UP, 0.5)
	var belt := LevelKit.new()
	_ring(belt, 2.0, 0.07, Vector3.ZERO, lit(ROSE), 28)
	belt.ball(0.24, Vector3(2.0, 0, 0), SUN, 9)
	belt.ball(0.16, Vector3(-2.0, 0, 0), WHITE, 8)
	realm.spin(belt.node(tilt, Vector3.ZERO, plastic()), Vector3.UP, -0.9)

func _mark_claw(pos: Vector3) -> void:
	var kit := LevelKit.new()
	kit.box(Vector3(3.3, 1.5, 3.0), Vector3(0, 0.75, 0), CORAL, 0.12)
	kit.box(Vector3(3.5, 0.24, 3.2), Vector3(0, 1.5, 0), WHITE, 0.08)
	kit.box(Vector3(3.5, 0.3, 3.2), Vector3(0, 0.15, 0), NAVY, 0.08)
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.35, 1.35]:
			kit.box(Vector3(0.2, 2.7, 0.2), Vector3(x, 2.9, z), WHITE, 0.05)
	kit.box(Vector3(3.5, 0.85, 3.2), Vector3(0, 4.6, 0), CORAL, 0.12)
	kit.box(Vector3(2.9, 0.55, 0.1), Vector3(0, 4.6, 1.62), lit(SUN), 0.04)
	for i in 7:
		kit.ball(0.11, Vector3(-1.5 + i * 0.5, 5.1, 1.4), lit(BULBS[i % 4]), 7)
	# Prize door, coin slot, joystick and button.
	kit.box(Vector3(0.95, 0.75, 0.1), Vector3(-0.85, 0.72, 1.5), NAVY, 0.05)
	kit.box(Vector3(0.3, 0.42, 0.1), Vector3(0.35, 0.85, 1.52), SUN, 0.03)
	kit.box(Vector3(1.3, 0.2, 0.6), Vector3(0.75, 1.5, 1.75), WHITE, 0.05)
	_tube(kit, Vector3(0.5, 1.6, 1.8), Vector3(0.42, 2.0, 1.8), 0.05, GREY)
	kit.ball(0.16, Vector3(0.42, 2.08, 1.8), GRAPE, 9)
	kit.ball(0.14, Vector3(1.05, 1.62, 1.85), lit(ROSE), 8, Vector3(1, 0.6, 1))
	# The prizes.
	for i in 13:
		var p := Vector3(-1.15 + (i % 5) * 0.58, 1.85 + 0.25 * (i % 2), -0.95 + (i / 5) * 0.8)
		var color: Color = [CYAN, SUN, LIME, ROSE, GRAPE][(i * 3) % 5]
		kit.ball(0.34, p, color, 9)
		if i % 3 == 0:      # some have round ears
			for side: float in [-1.0, 1.0]:
				kit.ball(0.12, p + Vector3(side * 0.22, 0.28, 0.02), color, 6)
	_put(kit, pos)
	kit = LevelKit.new()
	for x: float in [-0.9, 0.0, 0.9]:      # stars need no translation
		_star(kit, 0.24, Vector3(x, 4.6, 1.7), NAVY)
	_put(kit, pos)
	var claw := LevelKit.new()
	claw.box(Vector3(0.1, 1.0, 0.1), Vector3(0, 0.5, 0), GREY, 0.02)
	claw.lathe([[0.3, -0.1, SUN], [0.3, 0.1, SUN], [0.1, 0.2, SUN], [0.0, 0.2, SUN]], 10)
	for i in 3:
		claw.at(Vector3.ZERO, Basis(Vector3.UP, TAU * i / 3.0))
		_tube(claw, Vector3(0, -0.05, 0.2), Vector3(0, -0.3, 0.46), 0.06, WHITE)
		_tube(claw, Vector3(0, -0.3, 0.46), Vector3(0, -0.62, 0.28), 0.06, WHITE)
	claw.at(Vector3.ZERO)
	realm.bob(_put(claw, pos + Vector3.UP * 3.35), 0.22)

## A flat five-pointed star facing the camera.
static func _star(kit: LevelKit, size: float, pos: Vector3, color: Color) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		kit.tri(pos, pos + Vector3(sin(a), cos(a), 0) * size * (1.0 if i % 2 == 0 else 0.48), pos + Vector3(sin(b), cos(b), 0) * size * (0.48 if i % 2 == 0 else 1.0), color, Vector3.BACK)

func _mark_dish(pos: Vector3) -> void:
	var kit := LevelKit.new()
	kit.lathe([[2.2, 0.0, NAVY], [2.2, 0.25, WHITE], [2.0, 0.36, WHITE], [1.5, 0.36, GREY], [1.4, 0.4, lit(ROSE)], [1.25, 0.4, WHITE], [0.85, 1.3, WHITE], [0.75, 1.8, NAVY], [0.95, 1.85, NAVY], [0.95, 2.1, WHITE], [0.0, 2.2, WHITE]], 20)
	kit.box(Vector3(0.7, 0.75, 0.2), Vector3(0, 0.75, 1.1), NAVY, 0.05)
	kit.box(Vector3(0.9, 0.6, 0.5), Vector3(1.3, 0.62, 0.9), CORAL, 0.06)
	kit.box(Vector3(0.62, 0.32, 0.06), Vector3(1.3, 0.68, 1.16), lit(LIME), 0.02)
	_put(kit, pos)
	var head := LevelKit.new()
	for side: float in [-0.5, 0.5]:
		head.box(Vector3(0.2, 1.3, 0.4), Vector3(side, 0.55, 0), CORAL, 0.05)
	head.at(Vector3(0, 0.9, 0.15), Basis(Vector3.RIGHT, 0.75))
	head.lathe([[0.0, -0.12, GREY], [0.7, 0.0, WHITE], [1.5, 0.45, WHITE], [2.1, 1.05, lit(CYAN)], [2.16, 1.15, WHITE], [2.02, 1.12, Color("cfe4ff")], [1.42, 0.55, Color("e6f0ff")], [0.7, 0.14, Color("cfe4ff")], [0.0, 0.06, Color("cfe4ff")]], 20)
	for i in 3:
		var a := TAU * i / 3.0
		_tube(head, Vector3(sin(a) * 1.4, 0.55, cos(a) * 1.4), Vector3(0, 1.75, 0), 0.05, NAVY)
	head.ball(0.26, Vector3(0, 1.8, 0), lit(SUN), 10)
	head.at(Vector3.ZERO)
	var node := _put(head, pos + Vector3.UP * 2.15)
	# It looks from star to star instead of spinning round.
	var tw := node.create_tween().set_loops()
	for turn: float in [0.7, -0.2, -0.75, 0.1]:
		tw.tween_property(node, "rotation:y", GameCamera.YAW + turn, 2.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
		tw.tween_interval(1.6)

func _mark_charger(pos: Vector3) -> void:
	var kit := LevelKit.new()
	kit.lathe([[1.9, 0.0, NAVY], [1.9, 0.28, WHITE], [1.65, 0.42, WHITE], [1.2, 0.46, SUN], [1.2, 0.8, SUN], [1.05, 0.9, WHITE], [1.0, 1.0, WHITE]], 20)
	# A battery as tall as a house, charged most of the way up.
	for i in 5:
		var y := 1.0 + i * 0.68
		var charge := lit(LIME) if i < 4 else Color("b8c4e8")
		kit.lathe([[1.0, y, WHITE], [1.0, y + 0.12, charge], [0.94, y + 0.17, charge], [0.94, y + 0.5, charge], [1.0, y + 0.56, WHITE], [1.0, y + 0.68, WHITE]], 16)
	kit.lathe([[1.0, 4.4, WHITE], [0.85, 4.6, GREY], [0.42, 4.62, SUN], [0.42, 4.95, SUN], [0.0, 5.0, SUN]], 16)
	# A flash of lightning on the front, and a plug lying ready.
	var bolt := [Vector3(0.22, 0.75, 0), Vector3(-0.42, -0.1, 0), Vector3(-0.04, -0.1, 0), Vector3(-0.22, -0.75, 0), Vector3(0.42, 0.14, 0), Vector3(0.06, 0.14, 0)]
	kit.at(Vector3(0, 2.6, 1.08))
	for part in [[0, 1, 2], [0, 2, 5], [2, 3, 4], [2, 4, 5]]:
		kit.tri(bolt[part[0]], bolt[part[1]], bolt[part[2]], lit(SUN), Vector3.BACK)
	kit.at(Vector3.ZERO)
	_rope(kit, Vector3(1.0, 1.0, 0.6), Vector3(1.75, 0.35, 1.5), 0.25, NAVY, 0.08)
	kit.box(Vector3(0.5, 0.36, 0.4), Vector3(1.75, 0.4, 1.6), CORAL, 0.08)
	for x: float in [1.62, 1.88]:
		kit.box(Vector3(0.07, 0.07, 0.3), Vector3(x, 0.4, 1.9), GREY, 0.01)
	_put(kit, pos)
	var halo := LevelKit.new()
	_ring(halo, 1.45, 0.09, Vector3.ZERO, lit(CYAN), 24)
	for i in 3:
		var a := TAU * i / 3.0
		halo.ball(0.2, Vector3(sin(a) * 1.45, 0, cos(a) * 1.45), WHITE, 8)
	var low := halo.node(realm, pos + Vector3.UP * 3.9, plastic())
	realm.spin(low, Vector3.UP, 1.1)
	realm.bob(low, 0.45)

func _mark_arcade(pos: Vector3) -> void:
	_cabinet(pos + Vector3(-0.35, 0, -0.35), 1.0, GRAPE, 0.0, 0)
	_cabinet(pos + Basis(Vector3.UP, GameCamera.YAW) * Vector3(1.75, 0, 0.75), 0.58, CORAL, -0.35, 1)
	var coin := LevelKit.new()
	coin.at(Vector3.ZERO, Basis(Vector3.RIGHT, PI / 2.0))
	coin.lathe([[0.0, -0.1, SUN], [0.62, -0.1, SUN], [0.7, 0.0, SUN], [0.62, 0.1, SUN], [0.5, 0.1, SUN.darkened(0.15)], [0.5, 0.05, SUN], [0.0, 0.05, SUN]], 16)
	coin.at(Vector3.ZERO).box(Vector3(0.18, 0.6, 0.3), Vector3.ZERO, SUN.lightened(0.3), 0.03)
	var node := coin.node(realm, pos + Basis(Vector3.UP, GameCamera.YAW) * Vector3(-1.75, 1.1, 1.0), plastic())
	realm.spin(node, Vector3.UP, 1.6)
	realm.bob(node, 0.12)

const INVADERS := [
	["..x...x..", "...x.x...", "..xxxxx..", ".xx.x.xx.", "xxxxxxxxx", "x.xxxxx.x", "x.x...x.x", "...x.x..."],
	[".xxxx.", "xxxxxx", "x.xx.x", "xxxxxx", "xxxxxx", "x.xx.x"]]

func _cabinet(pos: Vector3, size: float, color: Color, turn: float, art: int) -> void:
	var kit := LevelKit.new()
	kit.box(Vector3(2.5, 1.7, 2.1), Vector3(0, 0.85, 0), color, 0.1)
	kit.box(Vector3(2.5, 2.9, 1.3), Vector3(0, 3.0, -0.4), color, 0.1)
	for side: float in [-1.22, 1.22]:      # white side panels with a glowing edge
		kit.box(Vector3(0.2, 4.7, 1.5), Vector3(side, 2.4, -0.35), WHITE, 0.06)
		kit.box(Vector3(0.1, 4.4, 0.08), Vector3(side, 2.4, 0.42), lit(CYAN), 0.02)
	kit.box(Vector3(2.6, 0.75, 1.75), Vector3(0, 4.45, -0.1), WHITE, 0.1)
	kit.box(Vector3(2.3, 0.5, 0.1), Vector3(0, 4.45, 0.8), lit(ROSE), 0.03)
	kit.box(Vector3(2.0, 1.75, 0.1), Vector3(0, 2.95, 0.27), NAVY.darkened(0.3), 0.03)
	kit.box(Vector3(2.4, 0.16, 1.1), Vector3(0, 1.75, 0.75), WHITE, 0.05)
	_tube(kit, Vector3(-0.6, 1.8, 0.85), Vector3(-0.66, 2.2, 0.85), 0.06, GREY)
	kit.ball(0.19, Vector3(-0.66, 2.28, 0.85), CORAL if art == 0 else CYAN, 9)
	for i in 3:
		kit.lathe([[0.13, 0.0, lit(BULBS[i])], [0.13, 0.08, lit(BULBS[i])], [0.0, 0.12, lit(BULBS[i])]], 8, Vector3(0.1 + i * 0.36, 1.83, 0.85))
	kit.box(Vector3(0.7, 0.6, 0.08), Vector3(0, 0.75, 1.06), WHITE, 0.03)
	for x: float in [-0.15, 0.15]:
		kit.box(Vector3(0.08, 0.26, 0.08), Vector3(x, 0.8, 1.1), lit(SUN), 0.01)
	var rows: Array = INVADERS[art]
	var dot := 0.16
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "x":
				kit.box(Vector3(dot, dot, 0.05), Vector3((x - (rows[y].length() - 1) / 2.0) * dot, 2.98 + ((rows.size() - 1) / 2.0 - y) * dot, 0.33), lit(LIME if art == 0 else SUN), 0.01)
	_put(kit, pos, turn).scale = Vector3.ONE * size

# --- Seen from afar -----------------------------------------------------------------------------

## What makes the little globe in the lobby worth a look: a rocket, domes and a tower at the back.
func _home_town(island: Dictionary) -> void:
	var up := LevelPlan.toward(LevelPlan.UP)
	var across := LevelPlan.toward(LevelPlan.UP + PI / 2.0)
	var before := realm.get_child_count()
	_mark_rocket(island.center + up * 3.0)
	for part: Node3D in realm.get_children().slice(before):
		part.scale = Vector3.ONE * 1.7
	for info in [[across * 5.6 + up * 0.8, 2.2, ROSE], [across * -5.8 + up * 0.4, 2.6, CYAN]]:
		_put(_dome(LevelKit.new(), info[1], info[2]), island.center + info[0])

func _dome(kit: LevelKit, size: float, color: Color) -> LevelKit:
	kit.lathe([[size * 1.12, 0.0, NAVY], [size * 1.12, size * 0.14, WHITE], [size, size * 0.22, WHITE], [size, size * 0.6, lit(SUN)], [size, size * 0.78, WHITE], [size * 1.04, size * 0.84, WHITE],
		[size * 0.98, size * 0.94, color], [size * 0.74, size * 1.4, color], [size * 0.38, size * 1.68, color.lightened(0.1)], [size * 0.1, size * 1.76, WHITE], [size * 0.05, size * 2.2, WHITE]], 14)
	kit.ball(size * 0.13, Vector3(0, size * 2.25, 0), lit(CORAL), 8)
	return kit

## Small platforms that hover below the path: a dome home, a ring station or a parked rocket.
func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rng.randf() * TAU
	realm.add_child(root)
	var size := rng.randf_range(2.2, 3.4)
	var top := Color(colors.grass)
	var neon := lit(Color(colors.neon))
	var kit := LevelKit.new()
	kit.lathe([[0.0, -size * 1.15, neon], [size * 0.28, -size * 0.95, NAVY], [size * 0.55, -size * 0.6, Color(colors.soil[0])], [size * 0.96, -0.55, Color(colors.lip)], [size * 1.02, -0.35, neon],
		[size * 1.02, -0.15, Color(colors.lip)], [size, 0.0, top], [size * 0.7, 0.0, Color(colors.patch)], [0.0, 0.0, top]], 16)
	match rng.randi() % 3:
		0:
			_dome(kit, size * 0.42, [ROSE, CYAN, SUN][rng.randi() % 3])
		1:
			kit.lathe([[0.3, 0.0, WHITE], [0.22, size * 1.1, WHITE], [0.5, size * 1.2, CORAL], [0.0, size * 1.45, CORAL]], 10)
			_ring(kit, size * 0.75, 0.2, Vector3(0, size * 0.85, 0), WHITE, 18)
			_ring(kit, size * 0.75 + 0.14, 0.12, Vector3(0, size * 0.85, 0), neon, 18)
		_:
			kit.lathe([[0.3, 0.15, GREY], [0.5, 0.5, WHITE], [0.62, 1.1, WHITE], [0.55, 1.8, ROSE], [0.25, 2.5, SUN], [0.0, 2.95, SUN]], 12)
			for i in 3:
				kit.at(Vector3.ZERO, Basis(Vector3.UP, TAU * i / 3.0)).box(Vector3(0.12, 0.8, 0.6), Vector3(0, 0.45, 0.65), ROSE, 0.03)
			kit.at(Vector3.ZERO)
	kit.node(root, Vector3.ZERO, plastic(false))
	for i in 2:
		var a := i * 2.6 + 0.8 + rng.randf()
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(sin(a), 0, cos(a)) * size * 0.72)
		node.scale = Vector3.ONE * rng.randf_range(1.7, 2.6)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
