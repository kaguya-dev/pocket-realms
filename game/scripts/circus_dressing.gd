class_name CircusDressing
extends LevelDressing
## The Wind-Up Circus: the show has left the ground. Balloons grow like trees, candy floss like bushes, red carpets lead from ring to ring,
## and on every ring stands something that the circus could not fit into its wagons.

const K = preload("res://scripts/circus_kit.gd")
const RED_ := CircusKit.RED
const LIGHT := CircusKit.CREAM
const SUN := CircusKit.GOLD
const NAVY := CircusKit.NAVY
const SEA := CircusKit.TEAL
const ROSE := CircusKit.PINK
const WINE := CircusKit.WINE
const PINE := CircusKit.WOOD
const OAK := CircusKit.DARK
const INK := CircusKit.INK
const CARPET := Color("8f3550")          ## wine, not red: only warnings are bright red on the floor

func dress(island: Dictionary) -> void:
	for thing in island.trees + island.bushes:
		thing.yaw = GameCamera.YAW + rng.randf_range(-0.6, 0.6)
	# Props lie where the forest has rocks.
	var rocks: Array = island.rocks
	island.rocks = []
	super(island)
	island.rocks = rocks
	for rock in rocks:
		_batch(_prop_mesh(rock.look), _stand(rock.pos, rock.yaw, rock.size * 0.23))
	match island.kind:
		"home": _home(island)
		"side": _wagon_room(island)
		"rest": _snacks(island)
		"arena": _curb(island)
		"fight": _strays(island, 6)
	_flush(island, true)
	if island.kind in ["fight", "arena"]:
		CircusStand.build(realm, island)
	if CircusClock.is_here(realm.plan, island):
		CircusClock.hide(realm, island, rng)

# --- Small helpers --------------------------------------------------------------------------------

func _front(pos: Vector3, turn := 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + turn
	realm.add_child(root)
	return root

func _solid(kit: LevelKit, root: Node3D, pos := Vector3.ZERO) -> MeshInstance3D: return K.soft(kit).node(root, pos, LevelKit.tinted(true))

func _glow(kit: LevelKit, root: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	var node := kit.node(root, pos, LevelKit.tinted(false, 0.0, 1.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func _rod(kit: LevelKit, a: Vector3, b: Vector3, thick: float, color: Variant, sides := 8) -> void:
	var way := b - a
	if way.y < 0.0:          # always built upward
		a = b
		way = -way
	kit.at(a, Basis(Quaternion(Vector3.UP, way.normalized())))
	kit.lathe([[thick, 0.0, color], [thick, way.length(), color]], sides)
	kit.at(Vector3.ZERO)

func _find_room(island: Dictionary, sizes: Array) -> Vector3:
	var best := Vector3.ZERO
	for i in 40:
		var p := LevelPlan.rim(island, TAU * i / 40.0, 0.56)
		for size: float in sizes:
			if size > best.z and LevelPlan.is_clear(island, p, size, true):
				best = Vector3(p.x, p.z, size)
				break
	return best

# --- What grows -----------------------------------------------------------------------------------

func _tree_mesh(look: int, leaves: Color) -> Mesh:
	return _once(["tree", look, leaves], func():
		var kit := LevelKit.new()
		match look:
			0: _balloons(kit, leaves)
			1: _floss(kit, leaves)
			2: _topiary(kit, leaves)
			_: _pole(kit, leaves)
		return K.soft(kit).mesh(LevelKit.tinted(true, 0.07 if look == 0 else 0.02)))

## Five balloons that would like to leave, held down by a sandbag.
func _balloons(kit: LevelKit, color: Color) -> void:
	kit.ball(0.1, Vector3(0, 0.07, 0), PINE, 8, Vector3(1.1, 0.8, 1.1)).ball(0.04, Vector3(0, 0.16, 0), RED_, 6)
	var paint := [color, LIGHT, color.lightened(0.18), SUN, color.darkened(0.08)]
	for i in 5:
		var at := Vector3(sin(i * 2.5) * 0.2, 0.68 + 0.1 * (i % 3), cos(i * 2.5) * 0.15) if i else Vector3(0, 0.94, 0)
		_rod(kit, Vector3(0, 0.15, 0), at - Vector3.UP * 0.12, 0.008, LIGHT, 4)
		kit.ball(0.155, at, paint[i], 10, Vector3(1, 1.18, 1))
		kit.lathe([[0.03, -0.215, paint[i]], [0.0, -0.17, paint[i]]], 5, at)
		kit.ball(0.03, at + Vector3(0.05, 0.09, 0.11), Color.WHITE, 5, Vector3(1, 1.4, 0.6))

## Candy floss on a paper cone.
func _floss(kit: LevelKit, color: Color) -> void:
	kit.lathe([[0.02, 0.0, LIGHT], [0.1, 0.42, K.stripes(RED_, LIGHT, 12, 1)]], 12)
	for ball in [[0.24, Vector3(0, 0.56, 0), 0.0], [0.2, Vector3(0.13, 0.7, 0.04), 0.1], [0.19, Vector3(-0.12, 0.74, 0.02), 0.05], [0.16, Vector3(0.02, 0.9, -0.02), 0.18], [0.08, Vector3(0.05, 1.05, 0.0), 0.24]]:
		kit.ball(ball[0], ball[1], color.lightened(ball[2]), 10, Vector3(1, 0.86, 1))

## A little tree cut into two balls, in a striped drum.
func _topiary(kit: LevelKit, color: Color) -> void:
	K.pedestal(kit, 0.17, 0.2, Vector3.ZERO, NAVY if color.r > color.b else RED_, LIGHT, 12)
	kit.lathe([[0.028, 0.2, PINE], [0.028, 0.9, PINE]], 6)
	kit.ball(0.21, Vector3(0, 0.46, 0), color, 10).ball(0.15, Vector3(0, 0.77, 0), color.lightened(0.1), 10)
	K.star(kit, 0.12, Vector3(0, 1.0, 0), Basis.IDENTITY, SUN)

## A barber's pole with two pennants.
func _pole(kit: LevelKit, color: Color) -> void:
	kit.lathe([[0.12, 0.0, OAK], [0.12, 0.05, SUN], [0.05, 0.09, SUN]], 10)
	for i in 7:
		kit.lathe([[0.042, 0.09 + i * 0.125, color if i % 2 else LIGHT], [0.042, 0.215 + i * 0.125, color]], 8)
	for i in 2:
		var y := 0.92 - i * 0.24
		for face: float in [-1.0, 1.0]:
			kit.tri(Vector3(0.03, y, 0), Vector3(0.03, y - 0.19, 0), Vector3(0.36 - i * 0.07, y - 0.09, 0.05), [SUN, ROSE][i], Vector3(0, 0, face))
	kit.ball(0.075, Vector3(0, 1.0, 0), SUN, 8)

func _bush_mesh(leaves: Color) -> Mesh:
	return _once(["bush", leaves], func():
		var kit := LevelKit.new()
		for ball in [[0.42, Vector3(0, 0.3, 0), 0.0], [0.3, Vector3(0.38, 0.22, 0.12), 0.1], [0.28, Vector3(-0.36, 0.2, 0.14), 0.06], [0.24, Vector3(0.06, 0.62, 0), 0.16]]:
			kit.ball(ball[0], ball[1], leaves.lightened(ball[2]), 9, Vector3(1, 0.85, 1))
		for i in 4:
			K.star(kit, 0.1, Vector3(sin(i * 1.6 - 1.2) * 0.42, 0.34 + 0.12 * (i % 2), cos(i * 1.6 - 1.2) * 0.38 + 0.12), Basis(Vector3.UP, i * 1.6 - 1.2), SUN if i % 2 else LIGHT)
		return K.soft(kit).mesh(LevelKit.tinted(true, 0.15)))

## Four things that somebody was juggling a moment ago; one unit is a big ball.
func _prop_mesh(look: int) -> Mesh:
	return _once(["prop", look], func():
		var kit := LevelKit.new()
		match look:
			0: K.play_ball(kit, 0.5, Vector3(0, 0.5, 0), RED_, LIGHT, 18)
			1:
				K.pedestal(kit, 0.55, 0.5, Vector3.ZERO, NAVY)
				K.play_ball(kit, 0.26, Vector3(0, 0.76, 0), SUN, SEA, 12)
			2:
				for i in 3:
					K.club(kit, 1.1, [RED_, SEA, SUN][i], LevelPlan.toward(i * TAU / 3.0) * 0.34, Basis(Vector3.UP, i * TAU / 3.0) * Basis(Vector3.RIGHT, -0.32))
			_:         # somebody trained here yesterday
				_rod(kit, Vector3(-0.4, 0.34, 0), Vector3(0.4, 0.34, 0), 0.07, INK.lightened(0.2))
				for side: float in [-1.0, 1.0]: kit.ball(0.34, Vector3(side * 0.52, 0.34, 0), INK.lightened(0.12), 12)
		return K.soft(kit).mesh(LevelKit.tinted(true)))

## Straw near the edge, confetti from last night. The ring itself stays swept.
func _grass(island: Dictionary, colors: Dictionary) -> void:
	var r: float = island.fill
	var tuft := _tuft_mesh(Color(colors.tuft))
	for i in int(r * 2.2):
		var heart := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.84, 0.97))
		for k in rng.randi_range(2, 6):
			var p := heart + Vector3(rng.randfn(0.0, 0.35), 0, rng.randfn(0.0, 0.35))
			if LevelPlan.depth(island, p) > 0.3 and LevelPlan.path_distance(island, p) > 1.5:
				_batch(tuft, _stand(p, rng.randf() * TAU, rng.randf_range(0.7, 1.4)))
	for i in int(r * 1.5):
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.6, 0.95))
		if LevelPlan.path_distance(island, p) > 1.4 and LevelPlan.is_clear(island, p, 0.2):
			_batch(_bit_mesh(rng.randi() % 5, Color(colors.flowers[rng.randi() % 2])), _stand(p, rng.randf() * TAU, rng.randf_range(0.8, 1.2)))

func _bit_mesh(look: int, color: Color) -> Mesh:
	return _once(["bit", look, color], func():
		var kit := LevelKit.new()
		match look:
			0, 1:      # confetti
				for i in 6:
					var a := i * 2.4
					kit.at(LevelPlan.toward(a) * (0.12 + 0.05 * i) + Vector3.UP * 0.02, Basis(Vector3.UP, a)).box(Vector3(0.13, 0.02, 0.08), Vector3.ZERO, K.PARTY[i % 5] if i % 2 else color, 0.004)
			2: K.corn(kit, 0.16, Vector3(0, 0.1, 0))
			3: K.star(kit, 0.17, Vector3(0, 0.03, 0), Basis(Vector3.RIGHT, -PI / 2.0), color)
			_: kit.ball(0.12, Vector3(0, 0.11, 0), color, 8)
		return K.soft(kit).mesh())

# --- What people made -------------------------------------------------------------------------------

## The path is a red carpet, laid in pieces, with stars worn into it.
func _stepping_stones(island: Dictionary) -> void:
	for path: PackedVector2Array in island.paths:
		var left := 0.6
		var number := 0
		for i in range(0, path.size() - 1):
			var way := path[i + 1] - path[i]
			while left < way.length():
				var p := path[i] + way.normalized() * left
				if p.length() > 1.2:
					_batch(_carpet_mesh(number % 3 == 0), _stand(Vector3(p.x, 0.0, p.y), atan2(way.x, way.y), 1.0))
				number += 1
				left += 1.22
			left -= way.length()

func _carpet_mesh(starred: bool) -> Mesh:
	return _once(["carpet", starred], func():
		var kit := LevelKit.new().box(Vector3(1.9, 0.08, 1.26), Vector3.ZERO, SUN.darkened(0.06), 0.02).box(Vector3(1.6, 0.08, 1.27), Vector3(0, 0.014, 0), CARPET, 0.01)
		if starred: K.star(kit, 0.34, Vector3(0, 0.055, 0), Basis(Vector3.RIGHT, -PI / 2.0), SUN, 0.06)
		return kit.mesh())

## A drum, a trunk and a popcorn box to smash. See LevelCrate.
static func crate_mesh(look: int) -> Mesh:
	return HauntedKit.once("c_crate%d" % look, func():
		var kit := LevelKit.new()
		match look:
			0:         # a parade drum
				kit.lathe([[0.44, 0.0, K.GOLD], [0.46, 0.09, K.RED], [0.46, 0.62, K.GOLD], [0.46, 0.72, K.CREAM], [0.4, 0.75, K.CREAM], [0.0, 0.75, K.CREAM]], 16)
				for i in 8:
					var a := TAU * i / 8.0
					var from := LevelPlan.toward(a) * 0.475 + Vector3.UP * 0.1
					var to := LevelPlan.toward(a + PI / 8.0 * (1.0 if i % 2 else -1.0)) * 0.475 + Vector3.UP * 0.62
					kit.at((from + to) / 2.0, Basis(Quaternion(Vector3.UP, (to - from).normalized()))).box(Vector3(0.045, 0.56, 0.045), Vector3.ZERO, K.CREAM, 0.01)
				for i in 2:
					kit.at(Vector3(i * 0.16 - 0.08, 0.8, 0), Basis(Vector3.UP, 0.5 + i * 1.2) * Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.03, -0.3, K.WOOD], [0.03, 0.26, K.WOOD], [0.06, 0.3, K.CREAM], [0.0, 0.38, K.CREAM]], 7)
			1:         # a costume trunk with too much inside
				kit.box(Vector3(0.96, 0.5, 0.66), Vector3(0, 0.25, 0), K.NAVY, 0.05).box(Vector3(1.0, 0.24, 0.7), Vector3(0, 0.6, 0), K.NAVY.lightened(0.12), 0.08)
				for x: float in [-0.32, 0.32]: kit.box(Vector3(0.1, 0.76, 0.73), Vector3(x, 0.37, 0), K.GOLD, 0.02)
				K.star(kit, 0.17, Vector3(0, 0.36, 0.35), Basis.IDENTITY, K.CREAM)
				kit.ball(0.12, Vector3(0.42, 0.52, 0.32), K.PINK, 7, Vector3(1.4, 0.6, 1)).ball(0.1, Vector3(-0.1, 0.5, 0.36), K.RED, 7, Vector3(1.6, 0.5, 1))
			_: K.popcorn(kit, 0.86, 0.68)
		return K.soft(kit).mesh())

## A post with a round marquee sign, bulbs all around.
func _lamp_mesh() -> Mesh:
	return _once("lamp", func():
		var kit := LevelKit.new()
		kit.lathe([[0.32, 0.0, OAK], [0.32, 0.1, SUN], [0.12, 0.2, SUN]], 10)
		for i in 6:
			kit.lathe([[0.075, 0.2 + i * 0.27, RED_ if i % 2 else LIGHT], [0.075, 0.47 + i * 0.27, RED_]], 8)
		kit.lathe([[0.17, 1.82, SUN], [0.2, 1.9, SUN], [0.1, 1.96, SUN]], 10)
		return K.roof(kit, 0.4, 2.36, 0.42, RED_, LIGHT, Vector3.ZERO, 12, 1).ball(0.07, Vector3(0, 2.8, 0), SUN, 7).mesh())

func _bulb_mesh() -> Mesh:
	return _once("bulb", func(): return LevelKit.new().ball(0.23, Vector3(0, 2.14, 0), Color("ffe08a"), 9).mesh(LevelKit.tinted(false, 0.0, 1.4)))

## Brass posts with a red velvet rope.
func _fence(a: Vector3, b: Vector3) -> void:
	var post := _once("post", func(): return LevelKit.new().lathe([[0.22, 0.0, SUN], [0.2, 0.07, SUN], [0.05, 0.12, SUN], [0.05, 0.8, SUN], [0.1, 0.84, SUN], [0.12, 0.93, SUN.lightened(0.2)], [0.0, 1.02, SUN.lightened(0.2)]], 9).mesh())
	for p: Vector3 in [a, b]: _batch(post, _stand(p, 0.0, 1.0))
	var cord := _once("cord", func():
		var kit := LevelKit.new()
		_rope(kit, Vector3(0, 0.78, -0.5), Vector3(0, 0.78, 0.5), 0.22, RED_, 0.06)
		return kit.mesh())
	var along := b - a
	_batch(cord, Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)) * Basis.from_scale(Vector3(1, 1, along.length())), (a + b) / 2.0))

## A red carpet over planks, between two striped rails with bulbs.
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
	var planks := int(length / 0.8)
	for i in planks:
		var z := -length / 2.0 + (i + 0.5) * length / planks
		kit.at(Vector3(0, -0.07, z), Basis(Vector3.UP, rng.randf_range(-0.03, 0.03))).box(Vector3(3.3, 0.16, length / planks - 0.05), Vector3.ZERO, PINE.lightened(rng.randf_range(0.0, 0.14)), 0.03)
	kit.at(Vector3.ZERO).box(Vector3(2.0, 0.05, length + 0.3), Vector3(0, 0.02, 0), SUN.darkened(0.06), 0.01).box(Vector3(1.7, 0.05, length + 0.32), Vector3(0, 0.032, 0), CARPET, 0.01)
	var lights := LevelKit.new()
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		var posts := maxi(int(length / 2.4), 3)
		for i in posts + 1:
			var z := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i) / posts)
			kit.lathe([[0.1, -0.5, RED_], [0.1, 0.1, LIGHT], [0.1, 0.4, RED_], [0.1, 0.7, LIGHT], [0.1, 1.0, SUN], [0.17, 1.04, SUN], [0.17, 1.12, SUN]], 8, Vector3(side, 0, z))
			lights.ball(0.14, Vector3(side, 1.22, z), K.BULB, 8)
			if i < posts:
				var next := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i + 1) / posts)
				_rope(kit, Vector3(side, 0.92, z), Vector3(side, 0.92, next), 0.2, RED_, 0.055)
	kit.node(root)
	_glow(lights, root)

## A star that turns on a stick.
func _pinwheel(pos: Vector3) -> void:
	var stick := _once("pin_stick", func(): return LevelKit.new().post(0.05, 1.5, Vector3.ZERO, LIGHT, 6).mesh())
	var pick: Color = [RED_, SEA, ROSE][rng.randi() % 3]
	var wheel := _once(["pin_wheel", pick], func():
		var kit := K.star(LevelKit.new(), 0.62, Vector3.ZERO, Basis.IDENTITY, pick)
		return K.star(kit, 0.34, Vector3(0, 0, 0.09), Basis(Vector3.BACK, PI), LIGHT).ball(0.1, Vector3(0, 0, 0.16), SUN, 8).mesh())
	LevelKit.place(realm, stick, pos)
	var node := LevelKit.place(realm, wheel, pos + Vector3(0.05, 1.5, 0.07))
	node.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.spin(node, Vector3.BACK, rng.randf_range(1.0, 2.2))

## Bunting and bulbs around the great ring.
func _garlands(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var lights := LevelKit.new()
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 1.95
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 1.95
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		_rope(kit, a, b, 0.7, LIGHT, 0.03)
		for j in range(1, 9):
			var t := j / 9.0
			var p := a.lerp(b, t) + Vector3.DOWN * 0.7 * 4.0 * t * (1.0 - t)
			if j % 2:
				lights.ball(0.1, p + Vector3.DOWN * 0.1, K.BULB, 6)
				continue
			var along := (b - a).normalized() * 0.28
			for face: float in [-1.0, 1.0]:
				kit.tri(p - along, p + along, p + Vector3.DOWN * 0.62, K.PARTY[(i + j / 2) % 5], along.cross(Vector3.UP) * face)
	kit.node(realm, island.center, LevelKit.tinted(true))
	_glow(lights, realm, island.center)

## The low red and white wall that makes a circus ring out of a floor, with a star at every gate post.
func _curb(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var many := 44
	for i in many:
		var a := TAU * (i + 0.5) / many
		if absf(angle_difference(a, island.exits[0].angle)) < 0.17:
			continue
		var from := LevelPlan.rim(island, TAU * i / many, 0.985)
		var to := LevelPlan.rim(island, TAU * (i + 1) / many, 0.985)
		var turn := Basis(Vector3.UP, atan2(to.x - from.x, to.z - from.z))
		kit.at((from + to) / 2.0 + Vector3.UP * 0.2, turn)
		kit.box(Vector3(0.5, 0.6, from.distance_to(to) + 0.03), Vector3.ZERO, RED_ if i % 2 else LIGHT, 0.06).box(Vector3(0.66, 0.14, from.distance_to(to) + 0.05), Vector3(0, 0.34, 0), SUN, 0.04)
	kit.at(Vector3.ZERO)
	kit.node(realm, island.center)

# --- Left lying about ------------------------------------------------------------------------------

func _strays(island: Dictionary, tries: int) -> void:
	for i in tries:
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.6, 0.93))
		if LevelPlan.is_clear(island, p, 0.4, true):
			_batch(_stray_mesh(rng.randi() % 7), _stand(p, GameCamera.YAW + rng.randf_range(-0.9, 0.9), 1.0))

func _stray_mesh(look: int) -> Mesh:
	return _once(["stray", look], func():
		var kit := LevelKit.new()
		match look:
			0: _shoe(kit, 0.62, RED_)
			1:         # tickets, all for yesterday
				for i in 3:
					kit.at(Vector3(i * 0.2 - 0.2, 0.03 + i * 0.03, i * 0.12), Basis(Vector3.UP, i * 0.5)).box(Vector3(0.62, 0.03, 0.32), Vector3.ZERO, [ROSE, LIGHT, SUN][i], 0.01)
					K.star(kit, 0.09, Vector3(i * 0.2 - 0.2, 0.05 + i * 0.03, i * 0.12), Basis(Vector3.UP, i * 0.5) * Basis(Vector3.RIGHT, -PI / 2.0), INK, 0.05)
			2: K.popcorn(kit, 0.5, 0.46, Vector3.ZERO, 10)
			3:         # a trumpet
				kit.at(Vector3(0, 0.22, -0.3), Basis(Vector3.RIGHT, PI / 2.0 - 0.1)).lathe([[0.05, -0.1, SUN], [0.035, 0.0, SUN], [0.04, 0.55, SUN], [0.12, 0.78, SUN], [0.26, 0.92, SUN.lightened(0.15)], [0.1, 0.8, OAK]], 12)
				kit.at(Vector3.ZERO).box(Vector3(0.05, 0.2, 0.34), Vector3(0, 0.13, 0), SUN, 0.02)
			4: K.club(kit, 0.95, SEA, Vector3(-0.42, 0.12, 0), Basis(Vector3.BACK, -PI / 2.0))
			5:         # a hoop with paper that somebody has already jumped through
				for i in 14:
					var a := TAU * i / 14.0
					kit.ball(0.075, Vector3(sin(a) * 0.5, 0.56 + cos(a) * 0.5, -0.04), RED_ if i % 2 else SUN, 6)
					if i % 3: kit.tri(Vector3(sin(a), cos(a), 0) * 0.48 + Vector3(0, 0.56, 0), Vector3(sin(a + 0.44), cos(a + 0.44), 0) * 0.48 + Vector3(0, 0.56, 0), Vector3(sin(a + 0.2) * 0.26, 0.56 + cos(a + 0.2) * 0.26, 0.1), LIGHT, Vector3.BACK)
			_: K.play_ball(kit, 0.24, Vector3(0, 0.24, 0), ROSE, LIGHT, 12)
		return K.soft(kit).mesh(LevelKit.tinted(true)))

## A clown's shoe, `long` from heel to toe.
func _shoe(kit: LevelKit, long: float, color: Color, pos := Vector3.ZERO) -> void:
	kit.at(pos).ball(long * 0.24, Vector3(0, long * 0.2, long * 0.26), color, 10, Vector3(1.1, 0.85, 1.1)).ball(long * 0.2, Vector3(0, long * 0.18, -long * 0.18), color, 9, Vector3(0.9, 0.9, 1.5))
	kit.lathe([[long * 0.15, long * 0.2, LIGHT], [long * 0.17, long * 0.46, LIGHT], [long * 0.1, long * 0.46, INK], [0.0, long * 0.4, INK]], 10, Vector3(0, 0, -long * 0.24))
	kit.box(Vector3(long * 0.5, long * 0.08, long), Vector3(0, long * 0.04, 0), OAK, long * 0.03).at(Vector3.ZERO)

## The secret room: everything that ever went wrong on stage, and the top hat it once came out of.
func _wagon_room(island: Dictionary) -> void:
	_strays(island, 30)
	var spot := _find_room(island, [1.6, 1.3, 1.0])
	if spot.z == 0.0:
		return
	var root := _front(island.center + Vector3(spot.x, 0, spot.y), 0.1)
	var kit := LevelKit.new()
	K.pedestal(kit, 0.95, 0.46, Vector3.ZERO, WINE)
	_solid(kit, root)
	var hat := LevelKit.new()
	_top_hat(hat, 0.62, Vector3(0, -0.4, 0), INK.lightened(0.14), RED_)
	hat.ball(0.18, Vector3(0, 0.32, 0.04), LIGHT, 9)          # somebody is still in there
	for side: float in [-1.0, 1.0]: hat.at(Vector3(side * 0.09, 0.42, 0), Basis(Vector3.BACK, -side * 0.16)).ball(0.07, Vector3(0, 0.16, 0), LIGHT, 7, Vector3(0.7, 2.6, 0.5)).ball(0.04, Vector3(0, 0.16, 0.035), ROSE, 6, Vector3(0.7, 3.2, 0.4))
	var node := _solid(hat.at(Vector3.ZERO), root, Vector3(0, 1.4, 0))
	realm.spin(node, Vector3.UP, 0.8)
	realm.bob(node, 0.1)

## Upside down and open, as magicians hold it. `r` = half its width without the brim.
func _top_hat(kit: LevelKit, r: float, pos: Vector3, color: Color, band: Color, sides := 16) -> void:
	kit.at(Vector3.ZERO).lathe([[r * 0.94, 0.0, color], [r * 0.86, r * 0.6, color], [r * 0.86, r * 0.95, band], [r * 0.88, r * 1.22, color], [r * 1.46, r * 1.32, color.lightened(0.1)], [r * 1.42, r * 1.42, color.lightened(0.1)], [r * 0.8, r * 1.3, WINE], [r * 0.7, r * 0.5, WINE], [0.0, r * 0.5, WINE]], sides, pos)

## The interval: a popcorn cart and lemonade.
func _snacks(island: Dictionary) -> void:
	var spot := _find_room(island, [2.0, 1.7, 1.4])
	if spot.z == 0.0:
		return
	var root := _front(island.center + Vector3(spot.x, 0, spot.y))
	var kit := LevelKit.new()
	var s := spot.z * 0.55
	_cart(kit, s)
	kit.lathe([[s * 0.3, 0.0, LIGHT], [s * 0.36, s * 0.7, LIGHT], [s * 0.32, s * 0.66, Color("ffe066")], [0.0, s * 0.66, Color("ffe066")]], 12, Vector3(s * 1.7, 0, s * 0.7))
	_rod(kit, Vector3(s * 1.66, s * 0.4, s * 0.7), Vector3(s * 1.95, s * 1.1, s * 0.62), 0.05, RED_, 6)
	_solid(kit, root)

## A little stall on two wheels with a glass box of popcorn. `s` = half its width.
func _cart(kit: LevelKit, s: float) -> void:
	kit.at(Vector3.ZERO).box(Vector3(s * 2.0, s * 0.8, s * 1.2), Vector3(0, s * 0.85, 0), RED_, s * 0.06).box(Vector3(s * 2.1, s * 0.12, s * 1.3), Vector3(0, s * 1.3, 0), SUN, s * 0.03)
	for i in 5: kit.box(Vector3(s * 0.2, s * 0.7, 0.03), Vector3((i - 2) * s * 0.4, s * 0.85, s * 0.61), LIGHT, 0.01)
	for i in 11: K.corn(kit, s * 0.26, Vector3(sin(i * 2.4) * s * 0.06 * i, s * (1.5 + 0.05 * (i % 4)), cos(i * 2.4) * s * 0.035 * i))
	for x: float in [-0.92, 0.92]:
		for z: float in [-0.5, 0.5]: _rod(kit, Vector3(s * x, s * 1.3, s * z), Vector3(s * x, s * 2.5, s * z), s * 0.05, SUN, 6)
		kit.at(Vector3(s * x * 1.16, s * 0.5, s * 0.1), Basis(Vector3.BACK, PI / 2.0)).lathe([[s * 0.5, -0.05, OAK], [s * 0.5, 0.05, SUN], [s * 0.38, 0.06, LIGHT], [s * 0.1, 0.06, RED_], [0.0, 0.08, RED_]], 14)
		kit.lathe([[0.0, -0.06, LIGHT], [s * 0.5, -0.05, LIGHT]], 14)
	for i in 8:
		var x := (i - 3.5) * s * 0.3
		kit.at(Vector3(x, s * 2.62, 0), Basis(Vector3.RIGHT, 0.0)).box(Vector3(s * 0.3, s * 0.12, s * 1.5), Vector3.ZERO, RED_ if i % 2 else LIGHT, 0.02).box(Vector3(s * 0.28, s * 0.3, 0.05), Vector3(0, -s * 0.1, s * 0.75), RED_ if i % 2 else LIGHT, 0.02)
	kit.at(Vector3.ZERO)

# --- Landmarks ------------------------------------------------------------------------------------------

## The tent itself, seen from outside. From inside it is bigger.
func _tent(kit: LevelKit, lights: LevelKit) -> void:
	var wall := K.stripes(RED_, LIGHT, 16)
	kit.lathe([[2.45, 0.0, wall], [2.3, 1.75, wall]], 16)
	K.roof(kit, 2.65, 1.85, 2.1, RED_, LIGHT)
	K.roof(kit, 0.75, 3.5, 0.9, NAVY, SUN, Vector3.ZERO, 12, 1)
	K.pennant(kit, 1.0, SUN, Vector3(0, 4.3, 0), 1.3)
	# The way in: two curtains and a dark gap that somebody looks out of.
	kit.at(Vector3(0, 0, 2.28), Basis(Vector3.RIGHT, -0.08)).box(Vector3(1.5, 1.75, 0.16), Vector3(0, 0.87, 0), INK, 0.02)
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 0.66, 0.9, 2.42), Basis(Vector3.BACK, side * 0.22)).box(Vector3(0.44, 1.8, 0.16), Vector3.ZERO, WINE, 0.07).box(Vector3(0.5, 0.12, 0.2), Vector3(0, -0.1, 0), SUN, 0.03)
		kit.at(Vector3.ZERO).ball(0.07, Vector3(side * 0.13, 0.8, 2.44), Color.WHITE, 7)
		kit.ball(0.035, Vector3(side * 0.13, 0.79, 2.51), INK, 6)
	kit.at(Vector3.ZERO)
	K.star(kit, 0.42, Vector3(0, 2.18, 2.62), Basis(Vector3.RIGHT, -0.5), SUN)
	for i in 16: lights.ball(0.09, LevelPlan.toward(TAU * i / 16.0) * 2.7 + Vector3.UP * 1.9, K.BULB, 6)
	for i in 6:      # tent ropes
		var a := TAU * (i + 0.5) / 6.0
		_rod(kit, LevelPlan.toward(a) * 2.6 + Vector3.UP * 1.8, LevelPlan.toward(a) * 3.15, 0.025, LIGHT, 4)
		kit.lathe([[0.06, 0.0, PINE], [0.06, 0.26, PINE]], 6, LevelPlan.toward(a) * 3.15)

func _mark_bigtop(pos: Vector3) -> void:
	var root := _front(pos, 0.12)
	var kit := LevelKit.new()
	var lights := LevelKit.new()
	_tent(kit, lights)
	_solid(kit, root).scale = Vector3.ONE * 0.92
	_glow(lights, root).scale = Vector3.ONE * 0.92

## It turns whether or not anybody rides.
func _mark_carousel(pos: Vector3) -> void:
	var root := _front(pos)
	var still := LevelKit.new()
	K.pedestal(still, 2.6, 0.4, Vector3.ZERO, NAVY, LIGHT, 20)
	_solid(still, root)
	var kit := LevelKit.new()
	kit.lathe([[0.45, 0.4, LIGHT], [0.38, 0.7, K.stripes(RED_, SUN, 12, 1)], [0.38, 2.9, SUN], [0.6, 3.05, SUN]], 12)
	K.roof(kit, 2.5, 3.05, 1.25, SEA, LIGHT, Vector3.ZERO, 16, 2)
	kit.ball(0.2, Vector3(0, 4.35, 0), SUN, 9)
	for i in 5:
		var a := TAU * i / 5.0
		var at := LevelPlan.toward(a) * 1.72 + Vector3.UP * (1.05 + 0.28 * (i % 2))
		_rod(kit, LevelPlan.toward(a) * 1.72 + Vector3.UP * 0.4, LevelPlan.toward(a) * 1.72 + Vector3.UP * 3.1, 0.045, SUN, 6)
		_pony(kit, at, Basis(Vector3.UP, a + PI / 2.0), [LIGHT, ROSE, Color("a9d8e8"), SUN.lightened(0.3), Color("c9b2ea")][i], K.PARTY[i])
	var wheel := _solid(kit, root)
	realm.spin(wheel, Vector3.UP, 0.55)
	var lights := LevelKit.new()
	for i in 14: lights.ball(0.1, LevelPlan.toward(TAU * i / 14.0) * 2.5 + Vector3.UP * 3.08, K.BULB, 6)
	_glow(lights, wheel)

## A wooden pony that looks toward +Z.
func _pony(kit: LevelKit, pos: Vector3, turn: Basis, coat: Color, saddle: Color) -> void:
	kit.at(pos, turn).ball(0.3, Vector3.ZERO, coat, 9, Vector3(0.8, 0.85, 1.35)).ball(0.2, Vector3(0, 0.34, 0.4), coat, 8, Vector3(0.75, 1.5, 0.85)).ball(0.19, Vector3(0, 0.58, 0.58), coat.lightened(0.08), 8, Vector3(0.8, 0.8, 1.35))
	kit.box(Vector3(0.44, 0.09, 0.38), Vector3(0, 0.22, -0.05), saddle, 0.03).ball(0.1, Vector3(0, 0.0, -0.46), saddle, 7, Vector3(0.8, 2.0, 0.8))
	for i in 4: kit.ball(0.1, Vector3(0, 0.72 - i * 0.14, 0.34 - i * 0.07), saddle, 6)
	for x: float in [-0.14, 0.14]:
		for z: float in [-1.0, 1.0]: kit.box(Vector3(0.1, 0.36, 0.1), Vector3(x, -0.32, z * 0.26 + z * 0.05), coat.darkened(0.06), 0.03)
		kit.ball(0.035, Vector3(x * 1.05, 0.62, 0.66), INK, 5)
	kit.at(Vector3.ZERO)

## Loaded, and not entirely safe to look into.
func _mark_cannon(pos: Vector3) -> void:
	var root := _front(pos, 0.5)
	var kit := LevelKit.new()
	_cannon(kit)
	_solid(kit, root)

func _cannon(kit: LevelKit) -> void:
	var lean := Basis(Vector3.RIGHT, 0.95)
	kit.at(Vector3(0, 1.5, -0.5), lean).lathe([[0.0, -1.0, NAVY], [0.8, -0.75, NAVY], [0.95, -0.2, SUN], [0.98, 0.0, NAVY], [0.84, 1.1, SUN], [0.84, 1.28, K.stripes(RED_, LIGHT, 16)], [0.8, 2.2, SUN], [1.0, 2.36, SUN], [1.0, 2.62, SUN], [0.7, 2.62, INK], [0.66, 2.1, INK], [0.0, 2.1, INK]], 16)
	K.star(kit, 0.36, Vector3(0, 1.5, -0.5) + lean * Vector3(0, 0.55, -0.92), lean * Basis(Vector3.UP, PI), SUN)
	# Boots stick out: the last artist is not quite out yet.
	for side: float in [-1.0, 1.0]:
		var at := Vector3(0, 1.5, -0.5) + lean * Vector3(side * 0.28, 2.75, 0)
		kit.at(at, lean).lathe([[0.13, -0.7, LIGHT], [0.13, 0.05, LIGHT]], 8).ball(0.2, Vector3(0, 0.18, 0.1), RED_, 8, Vector3(0.9, 0.7, 1.6))
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 1.12, 1.0, -0.3), Basis(Vector3.BACK, PI / 2.0)).lathe([[0.0, -0.14, SUN], [1.0, -0.12, RED_], [1.0, 0.12, SUN], [0.8, 0.13, LIGHT], [0.22, 0.13, SUN], [0.2, 0.22, SUN], [0.0, 0.22, SUN]], 16)
		for i in 4: kit.at(Vector3(side * 1.25, 1.0, -0.3), Basis(Vector3.RIGHT, PI * i / 4.0)).box(Vector3(0.05, 1.6, 0.14), Vector3.ZERO, RED_, 0.02)
	kit.at(Vector3.ZERO).box(Vector3(1.5, 0.3, 2.6), Vector3(0, 0.55, -0.6), PINE, 0.08)
	for i in 3: kit.ball(0.36, Vector3(1.9 + (0.36 if i == 2 else 0.0) - 0.72 * (i % 2), 0.36 + (0.58 if i == 2 else 0.0), 1.2), INK.lightened(0.16), 11)

## A trapeze between two masts. The artists are on their break; the swing isn't.
func _mark_trapeze(pos: Vector3) -> void:
	var root := _front(pos, 0.1)
	var kit := LevelKit.new()
	for side: float in [-1.0, 1.0]:
		kit.lathe([[0.4, 0.0, OAK], [0.4, 0.14, SUN], [0.13, 0.24, SUN]], 12, Vector3(side * 2.2, 0, 0))
		for i in 8: kit.lathe([[0.12, 0.24 + i * 0.55, RED_ if i % 2 else LIGHT], [0.12, 0.79 + i * 0.55, RED_]], 9, Vector3(side * 2.2, 0, 0))
		kit.box(Vector3(0.9, 0.12, 0.7), Vector3(side * 2.2, 3.2, 0), PINE, 0.03)
		K.pennant(kit, 0.8, [SUN, SEA][int(side > 0.0)], Vector3(side * 2.2, 4.6, 0))
		for i in 8: kit.box(Vector3(0.4, 0.05, 0.05), Vector3(side * 2.2, 0.6 + i * 0.32, 0.22), SUN, 0.01)
	_rope(kit, Vector3(-2.2, 4.6, 0), Vector3(2.2, 4.6, 0), 0.12, LIGHT, 0.05)
	# The net has already caught a hat.
	for i in 9:
		_rope(kit, Vector3(-1.9, 0.9, -1.1 + i * 0.275), Vector3(1.9, 0.9, -1.1 + i * 0.275), 0.28, LIGHT, 0.022)
		if i < 8: _rope(kit, Vector3(-1.75 + i * 0.5, 0.85 - 0.24 * sin(PI * (i + 0.5) / 8.0), -1.1), Vector3(-1.75 + i * 0.5, 0.85 - 0.24 * sin(PI * (i + 0.5) / 8.0), 1.1), 0.02, LIGHT, 0.022)
	for x: float in [-1.9, 1.9]:
		for z: float in [-1.1, 1.1]: _rod(kit, Vector3(x, 0, z), Vector3(x, 0.95, z), 0.05, SUN, 6)
	_top_hat(kit, 0.24, Vector3(0.5, 0.68, 0.2), INK.lightened(0.14), RED_, 12)
	_solid(kit, root)
	var swing := LevelKit.new()
	for side: float in [-0.5, 0.5]: _rod(swing, Vector3(side, 0, 0), Vector3(side, -2.2, 0), 0.03, LIGHT, 5)
	_rod(swing, Vector3(-0.66, -2.2, 0), Vector3(0.66, -2.2, 0), 0.06, SUN, 7)
	var bar := _solid(swing, root, Vector3(0, 4.45, 0))
	var tw := bar.create_tween().set_loops()
	for way: float in [0.55, -0.55]: tw.tween_property(bar, "rotation:x", way, 1.5).from(-way).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## One ticket, please. The window has been shut since the clock stopped.
func _mark_booth(pos: Vector3) -> void:
	var root := _front(pos, 0.25)
	var kit := LevelKit.new()
	kit.box(Vector3(2.7, 0.24, 2.2), Vector3(0, 0.12, 0), OAK, 0.05)
	for i in 7: kit.box(Vector3(0.36, 1.2, 0.12), Vector3((i - 3) * 0.36, 0.84, 0.92), RED_ if i % 2 else LIGHT, 0.03)
	kit.box(Vector3(2.5, 2.9, 1.7), Vector3(0, 1.69, -0.0), WINE, 0.06).box(Vector3(2.0, 1.1, 0.12), Vector3(0, 2.15, 0.84), INK, 0.02).box(Vector3(2.7, 0.14, 0.5), Vector3(0, 1.52, 1.0), SUN, 0.04)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.2, 2.9, 0.2), Vector3(side * 1.25, 1.7, 0.86), SUN, 0.04)
		kit.at(Vector3(side * 0.74, 2.2, 0.94), Basis(Vector3.BACK, side * 0.12)).box(Vector3(0.36, 1.06, 0.1), Vector3.ZERO, RED_, 0.04).at(Vector3.ZERO)
	K.roof(kit, 1.95, 3.2, 1.2, RED_, LIGHT, Vector3.ZERO, 12, 1)
	kit.box(Vector3(2.4, 0.74, 0.16), Vector3(0, 3.36, 1.5), NAVY, 0.05)
	# A roll of tickets that has got away.
	for i in 9: kit.at(Vector3(0.7 + sin(i * 0.7) * 0.3, 0.05, 1.35 + i * 0.2), Basis(Vector3.UP, cos(i * 0.7) * 0.6)).box(Vector3(0.3, 0.03, 0.2), Vector3.ZERO, ROSE if i % 2 else LIGHT, 0.005)
	kit.at(Vector3.ZERO)
	_solid(kit, root)
	_letters(root, tr("TICKETS"), 0.42, Vector3(0, 3.36, 1.6), LIGHT)
	_letters(root, tr("back soon"), 0.27, Vector3(0, 2.12, 0.93), LIGHT, Basis(Vector3.BACK, 0.08))
	var lights := LevelKit.new()
	for y: float in [2.98, 3.74]: K.bulbs(lights, Vector3(-1.15, y, 1.58), Vector3(1.15, y, 1.58), 8, 0.07)
	_glow(lights, root)

## An elephant on a ball. She has been up there so long that birds have stopped being surprised.
func _elephant(kit: LevelKit) -> void:
	var skin := Color("a9a2d2")
	K.pedestal(kit, 1.5, 0.5, Vector3.ZERO, RED_, LIGHT, 18)
	K.play_ball(kit, 0.95, Vector3(0, 1.42, 0), SUN, NAVY, 18)
	kit.ball(1.05, Vector3(0, 3.2, -0.1), skin, 14, Vector3(1.0, 0.95, 1.1))
	kit.ball(0.86, Vector3(0, 3.5, 0.95), skin.lightened(0.06), 14, Vector3(1.0, 0.95, 0.9))
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 0.95, 3.62, 0.7), Basis(Vector3.UP, side * 0.5)).ball(0.62, Vector3.ZERO, skin.darkened(0.05), 12, Vector3(1.0, 1.15, 0.24)).ball(0.44, Vector3(0, 0, 0.09), ROSE.lightened(0.1), 11, Vector3(1.0, 1.15, 0.2)).at(Vector3.ZERO)
		kit.ball(0.09, Vector3(side * 0.34, 3.68, 1.66), INK, 7).ball(0.03, Vector3(side * 0.34 + 0.03, 3.72, 1.74), Color.WHITE, 5)
		for z: float in [-0.42, 0.42]: kit.lathe([[0.3, 0.0, LIGHT], [0.31, 0.12, skin.darkened(0.04)], [0.29, 0.75, skin]], 10, Vector3(side * 0.42, 2.18, z))
	for i in 8:        # the trunk goes up: that brings luck
		var a := i * 0.3
		kit.ball(0.27 - i * 0.017, Vector3(0, 3.28 - sin(a * 1.2) * 0.3 + maxf(i - 3.0, 0.0) * 0.24, 1.66 + sin(a) * 0.72), skin.lightened(0.06), 8)
	K.star(kit, 0.4, Vector3(0, 4.62, 2.35), Basis.IDENTITY, SUN)
	kit.lathe([[1.08, 3.05, SUN], [0.98, 3.55, RED_], [0.55, 4.02, RED_], [0.0, 4.14, SUN]], 16, Vector3(0, 0, -0.18))
	K.pennant(kit, 0.9, SEA, Vector3(0, 4.1, -0.18))

func _mark_elephant(pos: Vector3) -> void:
	var root := _front(pos, 0.35)
	var kit := LevelKit.new()
	_elephant(kit)
	var node := _solid(kit, root)
	node.scale = Vector3.ONE * 0.9

## Hit the plate, ring the bell. The bell has gone to the workshop.
func _mark_striker(pos: Vector3) -> void:
	var root := _front(pos, 0.1)
	var kit := LevelKit.new()
	kit.box(Vector3(2.4, 0.3, 2.0), Vector3(0, 0.15, 0.2), OAK, 0.06).box(Vector3(1.3, 4.9, 0.4), Vector3(0, 2.6, -0.4), NAVY, 0.08).box(Vector3(0.36, 4.3, 0.1), Vector3(0, 2.5, -0.17), LIGHT, 0.02)
	for i in 7:
		kit.box(Vector3(0.95, 0.09, 0.12), Vector3(0, 0.85 + i * 0.55, -0.16), [SEA, SEA, SUN, SUN, SUN, RED_, RED_][i], 0.02)
	K.star(kit, 0.95, Vector3(0, 5.1, -0.32), Basis.IDENTITY, SUN)
	kit.ball(0.34, Vector3(0, 5.1, -0.1), RED_, 12)
	K.pedestal(kit, 0.52, 0.34, Vector3(0, 0.3, 0.72), RED_)
	kit.at(Vector3(1.35, 0.3, 0.6), Basis(Vector3.BACK, -0.36)).lathe([[0.07, 0.0, PINE], [0.07, 1.8, PINE]], 7).at(Vector3(1.98, 1.95, 0.6), Basis(Vector3.BACK, -0.36) * Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, -0.5, SUN], [0.3, -0.5, SUN], [0.3, -0.36, RED_], [0.3, 0.36, SUN], [0.3, 0.5, SUN], [0.0, 0.5, SUN]], 12)
	kit.at(Vector3.ZERO)
	_solid(kit, root)
	var puck := LevelKit.new().box(Vector3(0.5, 0.26, 0.16), Vector3.ZERO, RED_, 0.05)
	var node := _solid(puck, root, Vector3(0, 0.8, -0.05))
	var tw := node.create_tween().set_loops()
	tw.tween_interval(2.6)
	tw.tween_property(node, "position:y", 4.1, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position:y", 0.8, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var lights := LevelKit.new()
	for side: float in [-0.56, 0.56]: K.bulbs(lights, Vector3(side, 0.7, -0.16), Vector3(side, 4.6, -0.16), 9, 0.075)
	_glow(lights, root)

## The organ wagon: seven pipes, one tune, and nobody has found the switch.
func _mark_organ(pos: Vector3) -> void:
	var root := _front(pos, 0.2)
	var kit := LevelKit.new()
	kit.box(Vector3(4.1, 1.5, 1.9), Vector3(0, 1.45, 0), SEA.darkened(0.05), 0.1).box(Vector3(4.3, 0.2, 2.1), Vector3(0, 0.75, 0), SUN, 0.05).box(Vector3(4.3, 0.2, 2.1), Vector3(0, 2.25, 0), SUN, 0.05)
	for i in 7:
		var tall: float = [1.0, 1.35, 1.7, 2.0, 1.7, 1.35, 1.0][i]
		kit.lathe([[0.15, 2.3, SUN], [0.21, 2.55, SUN], [0.21, 2.3 + tall, SUN.lightened(0.18)], [0.15, 2.3 + tall, INK], [0.0, 2.2 + tall, INK]], 10, Vector3((i - 3) * 0.52, 0, -0.1))
		kit.box(Vector3(0.2, 0.09, 0.06), Vector3((i - 3) * 0.52, 2.72, 0.11), INK, 0.01)
	for i in 5: kit.box(Vector3(0.62, 1.1, 0.06), Vector3((i - 2) * 0.78, 1.5, 0.96), LIGHT if i % 2 else RED_, 0.05)
	for i in 5: K.star(kit, 0.22, Vector3((i - 2) * 0.78, 1.5, 1.02), Basis.IDENTITY, SUN if i % 2 == 0 else NAVY)
	for x: float in [-1.35, 1.35]:
		for z: float in [-1.0, 1.0]:
			kit.at(Vector3(x, 0.6, z), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, -0.1, SUN], [0.6, -0.09, RED_], [0.6, 0.09, RED_], [0.48, 0.1, LIGHT], [0.15, 0.1, SUN], [0.0, 0.16, SUN]], 14)
	kit.at(Vector3.ZERO)
	_solid(kit, root)
	var crank := Toy.wind_up_key(SUN)
	crank.scale = Vector3.ONE * 2.0
	crank.position = Vector3(2.35, 1.5, 0)
	crank.rotation.y = PI / 2.0
	root.add_child(crank)
	realm.spin(crank, Vector3.BACK, 1.4)

# --- The island in the globe ---------------------------------------------------------------------------------

## Tent, elephant, balloons: recognised even at the size of a snow globe.
func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	var tent := LevelKit.new()
	var lights := LevelKit.new()
	_tent(tent, lights)
	for node: Node3D in [_solid(tent, root, Vector3(-0.6, 0, -2.4)), _glow(lights, root, Vector3(-0.6, 0, -2.4))]: node.scale = Vector3.ONE * 1.9
	var friend := LevelKit.new()
	_elephant(friend)
	_solid(friend, root, Vector3(5.6, 0, 3.0)).scale = Vector3.ONE * 0.85
	for info in [[0, RED_, Vector3(-6.4, 0, 2.6), 5.6], [0, SEA, Vector3(6.6, 0, -4.4), 6.4], [1, ROSE, Vector3(-4.4, 0, 5.6), 4.0], [3, NAVY, Vector3(0.8, 0, 6.6), 4.0]]:
		LevelKit.place(root, _tree_mesh(info[0], info[1]), info[2]).scale = Vector3.ONE * info[3]

# --- Far away ---------------------------------------------------------------------------------------------------

func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.4)
	var rock: Array = realm.plan.world.ground.rock
	var kit := LevelKit.new()
	kit.lathe([[0.1, -size * 1.7, Color(rock[2])], [size * 0.45, -size * 1.1, Color(rock[1])], [size * 0.8, -size * 0.5, Color(colors.soil[0])],
		[size * 0.97, -0.3, Color(colors.lip)], [size, 0.0, K.stripes(Color(colors.grass), Color(colors.patch), 12, 1)], [0.0, 0.0, Color(colors.grass)]], 12)
	match rng.randi() % 4:
		0:
			kit.lathe([[size * 0.5, 0.0, K.stripes(RED_, LIGHT, 12, 1)], [size * 0.47, size * 0.4, LIGHT]], 12)
			K.roof(kit, size * 0.56, size * 0.4, size * 0.6, RED_, LIGHT, Vector3.ZERO, 12, 1)
			K.pennant(kit, size * 0.3, SUN, Vector3(0, size * 0.98, 0), size * 0.3)
		1: K.play_ball(kit, size * 0.42, Vector3(0, size * 0.42, 0), SEA, LIGHT, 18)
		2:
			for i in 3: K.pedestal(kit, size * (0.42 - i * 0.09), size * 0.26, Vector3(0, i * size * 0.26, 0), K.PARTY[i], LIGHT, 12)
		_: K.popcorn(kit, size * 0.8, size * 0.6)
	kit.node(root)
	for i in rng.randi_range(1, 2):
		var a := PI * 0.75 + i * 1.3 + rng.randf() * 0.4
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(sin(a), 0, cos(a)) * size * 0.65)
		node.scale = Vector3.ONE * rng.randf_range(2.0, 3.0)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
