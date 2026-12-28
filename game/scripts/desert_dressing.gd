class_name DesertDressing
extends LevelDressing
## Sandbox Desert: somebody's giant sandpit, left behind late in the afternoon. Castles straight out
## of the bucket, parasols, cacti, lolly-stick paths, crayon fences and toys that nobody dug up again.

const SAND := Color("f2c478")
const DAMP := Color("dba156")
const SHADE := Color("b87c46")
const CLAY := Color("cf6a45")
const CORAL := Color("f2694a")
const SUN := Color("ffc53d")
const LEAF := Color("5fae5a")
const DEEP := Color("3f9468")
const STICK := Color("ecc48a")
const INK := Color("4a2c48")
const WATER := Color("4fd0c8")
const BONE := Color("fff3da")

var _pool := Vector3.ZERO        ## the pond of this island: x, z and radius

func dress(island: Dictionary) -> void:
	_pool = _find_pool(island) if island.kind == "rest" else Vector3.ZERO
	# Things with a front look toward the camera.
	for thing in island.trees + island.bushes:
		thing.yaw = GameCamera.YAW + rng.randf_range(-0.7, 0.7)
	# Little sandcastles stand where the forest has rocks.
	var rocks: Array = island.rocks
	island.rocks = []
	super(island)
	island.rocks = rocks
	for rock in rocks:
		_batch(_castle_mesh(rock.look), _stand(rock.pos, GameCamera.YAW + rng.randf_range(-0.6, 0.6), rock.size * 0.23))
	match island.kind:
		"home": _home(island)
		"side": _toys(island, 34)
		"rest": _pond(island, Vector3(_pool.x, 0, _pool.y), _pool.z)
		"arena": _frame(island)
		"fight": _toys(island, 5)
	_flush(island, true)
	if DesertClock.is_here(realm.plan, island):
		DesertClock.hide(realm, island, rng)

# --- Shapes -------------------------------------------------------------------------------------

func _green(leaves: Color) -> Color: return LEAF if leaves.r > leaves.g else leaves.lerp(LEAF, 0.35)
func _bright(leaves: Color) -> Color: return leaves if leaves.r > leaves.g else CORAL

## What comes out of a bucket: a tower with teeth. `pos` is its foot.
func _tower(kit: LevelKit, pos: Vector3, wide: float, narrow: float, tall: float, color := DAMP, teeth := 7) -> void:
	kit.at(Vector3.ZERO).lathe([[wide, 0.0, color.darkened(0.08)], [lerpf(wide, narrow, 0.45), tall * 0.45, color], [narrow, tall * 0.9, color.lightened(0.12)], [narrow * 1.14, tall * 0.92, color.lightened(0.16)], [narrow * 1.14, tall, color.lightened(0.16)],
		[narrow * 0.9, tall, color.darkened(0.1)], [0.0, tall * 0.99, color.darkened(0.1)]], 14, pos)
	var each := TAU * narrow * 1.05 / teeth
	for i in teeth:
		var a := TAU * i / teeth
		kit.at(pos + LevelPlan.toward(a) * narrow * 1.0 + Vector3.UP * (tall + narrow * 0.13), Basis(Vector3.UP, a)).box(Vector3(each * 0.55, narrow * 0.32, narrow * 0.26), Vector3.ZERO, color.lightened(0.16), narrow * 0.05)
	kit.at(Vector3.ZERO)

## A plastic bucket that stands upright and is full of sand.
func _bucket(kit: LevelKit, r: float, tall: float, color: Color, badge: Color, pos := Vector3.ZERO, turn := Basis.IDENTITY) -> void:
	kit.at(pos, turn).lathe([[0.0, 0.0, color.darkened(0.1)], [r * 0.7, 0.0, color.darkened(0.1)], [r * 0.79, tall * 0.3, color], [r * 0.81, tall * 0.34, badge], [r * 0.88, tall * 0.58, badge], [r * 0.9, tall * 0.62, color], [r, tall * 0.94, color],
		[r * 1.1, tall * 0.95, color.lightened(0.16)], [r * 1.1, tall * 1.03, color.lightened(0.16)], [r * 0.96, tall * 1.03, color.darkened(0.12)], [r * 0.93, tall * 0.92, SAND], [r * 0.5, tall * 1.02, SAND.lightened(0.08)], [0.0, tall * 1.08, SAND.lightened(0.08)]], 18)
	for side: float in [-1.0, 1.0]:
		kit.ball(r * 0.13, Vector3(side * r * 1.08, tall * 0.92, 0), badge, 7)

## Half a hoop, from one side to the other, leaning back by `lean`.
func _handle(kit: LevelKit, r: float, thick: float, pos: Vector3, lean: float, color: Color, turn := Basis.IDENTITY) -> void:
	var before := Vector3.ZERO
	for i in 13:
		var a := PI * i / 12.0
		var here := pos + turn * (Basis(Vector3.RIGHT, lean) * Vector3(cos(a) * r, sin(a) * r, 0))
		if i > 0:
			_rod(kit, before, here, thick, color)
		before = here

func _rod(kit: LevelKit, a: Vector3, b: Vector3, thick: float, color: Color, sides := 6) -> void:
	var way := b - a
	if way.length() < 0.001:
		return
	var turn := Basis(Quaternion(Vector3.UP, way.normalized())) if way.normalized().dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
	kit.at(a, turn).lathe([[thick, -thick * 0.3, color], [thick, way.length() + thick * 0.3, color]], sides)
	kit.at(Vector3.ZERO)

## A spade with its blade down; `pos` is the tip.
func _spade(kit: LevelKit, pos: Vector3, tall: float, color: Color, turn: Basis) -> void:
	var w := tall * 0.17
	kit.at(pos, turn)
	kit.box(Vector3(w * 1.7, tall * 0.3, w * 0.22), Vector3(0, tall * 0.2, 0), color, w * 0.08)
	kit.ball(w * 0.85, Vector3(0, tall * 0.07, 0), color, 10, Vector3(1, 0.9, 0.13))
	kit.box(Vector3(w * 0.26, tall * 0.34, w * 0.42), Vector3(0, tall * 0.2, 0), color.lightened(0.18), w * 0.06)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(w * 0.18, tall * 0.3, w * 0.46), Vector3(side * w * 0.8, tall * 0.2, 0), color.lightened(0.12), w * 0.05)
	kit.lathe([[w * 0.2, tall * 0.34, color], [w * 0.17, tall * 0.42, CREAM], [w * 0.15, tall * 0.82, CREAM]], 8)
	for side: float in [-1.0, 1.0]:
		var at := Basis(Vector3.BACK, -side * 0.62)
		kit.at(pos + turn * Vector3(0, tall * 0.8, 0), turn * at).lathe([[w * 0.13, 0.0, color], [w * 0.13, tall * 0.17, color]], 7)
	kit.at(pos + turn * Vector3(-tall * 0.13, tall * 0.94, 0), turn * Basis(Vector3.BACK, -PI / 2.0)).lathe([[w * 0.15, 0.0, color], [w * 0.17, tall * 0.13, color.lightened(0.1)], [w * 0.15, tall * 0.26, color]], 8)
	kit.at(Vector3.ZERO)

## Loose sand around the foot of something.
func _drift(kit: LevelKit, pos: Vector3, r: float, tall := 0.3, stretch := Vector3.ONE) -> void:
	kit.at(Vector3.ZERO).lathe([[r, -0.03, SAND], [r * 0.82, tall * 0.35, SAND.lightened(0.06)], [r * 0.5, tall * 0.85, SAND.lightened(0.12)], [0.0, tall, SAND.lightened(0.12)]], 14, pos, stretch)

func _paper_flag(kit: LevelKit, pos: Vector3, tall: float, color: Color) -> void:
	_rod(kit, pos, pos + Vector3.UP * tall, 0.03 + tall * 0.012, CREAM)
	var top := pos + Vector3.UP * tall
	for z: float in [-0.01, 0.01]:
		kit.tri(top, top + Vector3(tall * 0.5, -tall * 0.16, z), top + Vector3.DOWN * tall * 0.34, color, Vector3(0, 0, z))
	kit.ball(0.05 + tall * 0.02, top, SUN, 6)

func _star(kit: LevelKit, pos: Vector3, r: float, color: Color, turn := Basis.IDENTITY, thick := 0.16) -> void:
	kit.at(pos, turn)
	for i in 10:
		var ring := []
		for k in [i, i + 1]:
			ring.append(Vector3(sin(TAU * k / 10.0), cos(TAU * k / 10.0), 0) * r * (1.0 if k % 2 == 0 else 0.52))
		for z: float in [-1.0, 1.0]:
			kit.tri(Vector3(0, 0, z * r * thick), ring[0] + Vector3(0, 0, z * r * thick * 0.4), ring[1] + Vector3(0, 0, z * r * thick * 0.4), color.lightened(0.08 * (i % 2)), Vector3(0, 0, z))
		kit.quad(ring[0] + Vector3(0, 0, r * thick * 0.4), ring[1] + Vector3(0, 0, r * thick * 0.4), ring[1] - Vector3(0, 0, r * thick * 0.4), ring[0] - Vector3(0, 0, r * thick * 0.4), color.darkened(0.08), ring[0] + ring[1])
	kit.at(Vector3.ZERO)

# --- Plants ---------------------------------------------------------------------------------------

func _tree_mesh(look: int, leaves: Color) -> Mesh:
	return _once(["tree", look, leaves], func():
		var kit := LevelKit.new()
		match look:
			0: _saguaro(kit, _green(leaves), _bright(leaves))
			1: _palm(kit, _green(leaves), _bright(leaves))
			2: _parasol(kit, leaves)
			_: _prickly_pear(kit, _green(leaves).lightened(0.05), _bright(leaves))
		return kit.mesh(LevelKit.tinted(true, 0.0 if look == 2 else 0.05)))

func _ribs(color: Color) -> Array: return [color, color.lightened(0.13)]

func _saguaro(kit: LevelKit, skin: Color, bloom: Color) -> void:
	_drift(kit, Vector3.ZERO, 0.17, 0.05)
	var ribs := _ribs(skin)
	kit.lathe([[0.085, -0.02, ribs], [0.105, 0.2, ribs], [0.105, 0.62, ribs], [0.085, 0.76, ribs], [0.045, 0.83, ribs], [0.0, 0.85, ribs]], 14)
	for arm in [[1.0, 0.34, 0.24, 0.24], [-1.0, 0.24, 0.22, 0.32]]:
		var side: float = arm[0]
		var out := Vector3(side * arm[2], arm[1], 0)
		kit.at(Vector3(side * 0.07, arm[1], 0), Basis(Vector3.BACK, -side * PI / 2.0)).lathe([[0.06, 0.0, ribs], [0.062, arm[2] - 0.07, ribs]], 10)
		kit.at(Vector3.ZERO).ball(0.068, out, skin, 8)
		kit.lathe([[0.066, 0.0, ribs], [0.068, arm[3] * 0.7, ribs], [0.045, arm[3] * 0.93, ribs], [0.0, arm[3], ribs]], 10, out)
		_bloom(kit, out + Vector3.UP * arm[3], 0.05, bloom)
	_bloom(kit, Vector3(0, 0.85, 0), 0.075, bloom)

func _bloom(kit: LevelKit, pos: Vector3, r: float, color: Color) -> void:
	for i in 6:
		var way := LevelPlan.toward(TAU * i / 6.0)
		kit.ball(r * 0.55, pos + way * r * 0.62 + Vector3.UP * r * 0.2, color.lightened(0.12 * (i % 2)), 5, Vector3(1, 0.6, 1))
	kit.ball(r * 0.42, pos + Vector3.UP * r * 0.42, SUN, 5)

## The trunk is a stack of wooden cups, one leaning on the other.
func _palm(kit: LevelKit, skin: Color, bloom: Color) -> void:
	_drift(kit, Vector3.ZERO, 0.17, 0.06)
	var at := Vector3.ZERO
	for i in 7:
		var lean := Basis(Vector3.BACK, -0.05 - i * 0.045)
		kit.at(at, lean).lathe([[0.05 - i * 0.002, 0.0, SHADE], [0.066 - i * 0.003, 0.1, SHADE.lightened(0.16)], [0.03, 0.115, SHADE]], 9)
		at += lean * Vector3(0, 0.1, 0)
	kit.at(Vector3.ZERO)
	for i in 3:
		kit.ball(0.05, at + LevelPlan.toward(i * 2.1 + 0.4) * 0.065 + Vector3.DOWN * 0.02, bloom.darkened(0.15), 7)
	for i in 8:
		# Each leaf is a folded strip that arches out and hangs down.
		var way := LevelPlan.toward(TAU * i / 8.0 + 0.2)
		var across := way.cross(Vector3.UP)
		var green := skin.lightened(0.1 * (i % 2))
		var row := []
		for k in 5:
			var t := k / 4.0
			var mid := at + way * 0.4 * sin(t * PI * 0.56) + Vector3.UP * (0.03 + 0.2 * sin(t * PI) * 0.85 - t * t * 0.17)
			row.append([mid, across * [0.02, 0.085, 0.09, 0.06, 0.0][k]])
		for k in 4:
			for side: float in [-1.0, 1.0]:
				var fold := Vector3.DOWN * 0.035
				kit.quad(row[k][0], row[k + 1][0], row[k + 1][0] + row[k + 1][1] * side + fold, row[k][0] + row[k][1] * side + fold, green if side > 0.0 else green.darkened(0.1), Vector3.UP)

func _parasol(kit: LevelKit, color: Color) -> void:
	_drift(kit, Vector3.ZERO, 0.16, 0.06)
	var lean := Basis(Vector3.BACK, 0.13)
	var stripes := [color, color, CREAM, CREAM]
	kit.at(Vector3.ZERO, lean).lathe([[0.022, 0.0, CREAM], [0.02, 0.86, CREAM]], 7)
	kit.lathe([[0.34, 0.6, stripes], [0.27, 0.71, stripes], [0.15, 0.79, stripes], [0.0, 0.825, stripes]], 24)
	for i in 12:       # scallops along the edge
		var a := TAU * (i + 0.5) / 12.0
		var one := LevelPlan.toward(a - TAU / 26.0) * 0.34
		var two := LevelPlan.toward(a + TAU / 26.0) * 0.34
		kit.quad(one + Vector3.UP * 0.6, two + Vector3.UP * 0.6, two * 0.99 + Vector3.UP * 0.555, one * 0.99 + Vector3.UP * 0.555, color if i % 2 == 0 else CREAM, LevelPlan.toward(a))
	kit.ball(0.032, Vector3(0, 0.84, 0), SUN, 7)
	kit.at(Vector3.ZERO)

func _prickly_pear(kit: LevelKit, skin: Color, bloom: Color) -> void:
	_drift(kit, Vector3.ZERO, 0.2, 0.05)
	for pad in [[0.0, 0.17, 0.17, 0.0, 0.0], [-0.13, 0.42, 0.13, 0.5, 0.03], [0.14, 0.4, 0.14, -0.45, -0.03], [-0.24, 0.62, 0.1, 0.7, 0.05], [0.02, 0.56, 0.1, 0.05, 0.02], [0.25, 0.61, 0.105, -0.55, -0.05]]:
		var turn := Basis(Vector3.BACK, pad[3])
		var middle := Vector3(pad[0], pad[1], pad[4])
		kit.at(middle, turn).ball(pad[2], Vector3.ZERO, skin.lightened(0.04 + pad[1] * 0.12), 12, Vector3(0.86, 1.16, 0.36))
		for i in 5:
			kit.ball(0.011, Vector3((i % 3 - 1) * pad[2] * 0.4, (i - 2) * pad[2] * 0.36, pad[2] * 0.36), BONE, 4)
		if pad[1] > 0.5:
			_bloom(kit, Vector3(0, pad[2] * 1.12, 0), 0.05, bloom)
	kit.at(Vector3.ZERO)

func _bush_mesh(leaves: Color) -> Mesh:
	return _once(["bush", leaves], func():
		var kit := LevelKit.new()
		if leaves.r > leaves.g:
			# Two barrel cacti with flowers for hats.
			for one in [[Vector3.ZERO, 0.42], [Vector3(0.52, 0, 0.14), 0.26], [Vector3(-0.4, 0, 0.3), 0.2]]:
				var r: float = one[1]
				var ribs := _ribs(DEEP.lerp(LEAF, 0.4))
				kit.lathe([[r * 0.7, 0.0, ribs], [r, r * 0.45, ribs], [r * 0.98, r * 0.95, ribs], [r * 0.68, r * 1.45, ribs], [0.0, r * 1.6, ribs]], 16, one[0])
				_bloom(kit, one[0] + Vector3.UP * r * 1.5, r * 0.42, leaves)
		else:
			# A rosette of fat leaves.
			for ring in [[9, 0.62, 0.35], [7, 0.5, 0.75], [5, 0.36, 1.15]]:
				for i in ring[0]:
					var a: float = TAU * i / float(ring[0]) + ring[2]
					var turn := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2.0 - ring[2])
					kit.at(Vector3.UP * 0.06, turn).lathe([[0.05, 0.0, leaves.darkened(0.12)], [0.1, ring[1] * 0.4, leaves], [0.075, ring[1] * 0.75, leaves.lightened(0.12)], [0.0, ring[1], CORAL]], 6, Vector3.ZERO, Vector3(1, 1, 0.55))
			kit.at(Vector3.ZERO)
		return kit.mesh(LevelKit.tinted(true)))

## Sand has little grass, but shells, starfish and round pebbles.
func _grass(island: Dictionary, colors: Dictionary) -> void:
	var r: float = island.fill     # not its whole width: a wider island has hardly more on it
	var tuft := _tuft_mesh(Color(colors.tuft))
	for i in int(r * 1.5):
		var heart := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.5, 0.96))
		for k in rng.randi_range(2, 6):
			var p := heart + Vector3(rng.randfn(0.0, 0.35), 0, rng.randfn(0.0, 0.35))
			if LevelPlan.depth(island, p) > 0.3 and LevelPlan.path_distance(island, p) > 1.5 and _is_dry(p):
				_batch(tuft, _stand(p, rng.randf() * TAU, rng.randf_range(0.7, 1.4)))
	for kind in 2:
		var flower := _flower_mesh(Color(colors.flowers[kind]))
		for patch in int(r * 0.3):
			var heart := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.45, 0.92))
			for i in rng.randi_range(2, 5):
				var p := heart + Vector3(rng.randfn(0.0, 0.6), 0, rng.randfn(0.0, 0.6))
				if LevelPlan.depth(island, p) > 0.4 and LevelPlan.path_distance(island, p) > 1.4 and LevelPlan.is_clear(island, p, 0.1) and _is_dry(p):
					_batch(flower, _stand(p, rng.randf() * TAU, rng.randf_range(0.8, 1.2)))
	for i in int(r * 2.6):
		var p := LevelPlan.rim(island, rng.randf() * TAU, sqrt(rng.randf_range(0.08, 0.9)))
		if LevelPlan.path_distance(island, p) > 1.3 and LevelPlan.is_clear(island, p, 0.2) and _is_dry(p):
			_batch(_shell_mesh(rng.randi() % 5), _stand(p, rng.randf() * TAU, rng.randf_range(0.7, 1.25)))

func _shell_mesh(look: int) -> Mesh:
	return _once(["shell", look], func():
		var kit := LevelKit.new()
		match look:
			0, 1:      # a scallop, its ribs like a fan
				var color := Color("ffb8a0") if look == 0 else Color("fff0dc")
				for i in 7:
					var a := (i - 3) * 0.32
					kit.at(Vector3(0, 0.04, -0.12), Basis(Vector3.UP, a)).ball(0.055, Vector3(0, 0, 0.15), color.lightened(0.1 * (i % 2)), 5, Vector3(0.9, 0.8, 2.6))
				kit.at(Vector3.ZERO).ball(0.06, Vector3(0, 0.04, -0.12), color.darkened(0.08), 5)
			2: _star(kit, Vector3(0, 0.05, 0), 0.24, CORAL, Basis(Vector3.RIGHT, -PI / 2.0), 0.2)
			3:         # pebbles
				for i in 3:
					kit.ball(0.12 - i * 0.025, LevelPlan.toward(i * 2.2) * 0.13 + Vector3.UP * 0.03, [Color("c98a6a"), Color("e8cfae"), Color("a87868")][i], 7, Vector3(1.2, 0.6, 1))
			_:         # a snail shell
				for i in 5:
					kit.ball(0.12 - i * 0.02, Vector3(0.0, 0.07, i * 0.075), TEAL.lightened(0.35) if i % 2 else BONE, 7, Vector3(1, 0.9, 0.8))
		return kit.mesh())

## Lolly sticks laid across the path, some of them still a little coloured.
func _stepping_stones(island: Dictionary) -> void:
	var sticks := []
	for color: Color in [STICK, STICK.lightened(0.16), STICK.darkened(0.08), Color("9ed8c8"), Color("f4a288")]:
		sticks.append(_once(["stick", color], func(): return _stick(LevelKit.new(), 1.5, 0.3, color).mesh()))
	for path: PackedVector2Array in island.paths:
		for i in range(0, path.size() - 2):
			var way := path[i + 1] - path[i]
			var many := maxi(int(way.length() / 0.62), 1)
			for k in many:
				if rng.randf() < 0.16:
					continue
				var p := path[i].lerp(path[i + 1], (k + 0.5) / many)
				var pick := 3 + rng.randi() % 2 if rng.randf() < 0.14 else rng.randi() % 3
				_batch(sticks[pick], _stand(Vector3(p.x + rng.randf_range(-0.12, 0.12), 0.035, p.y + rng.randf_range(-0.12, 0.12)), atan2(way.x, way.y) + rng.randf_range(-0.16, 0.16), 1.0))

## A flat stick with round ends, lying along X.
func _stick(kit: LevelKit, long: float, wide: float, color: Color, thick := 0.05) -> LevelKit:
	kit.box(Vector3(long - wide, thick, wide), Vector3(0, thick * 0.3, 0), color, 0.015)
	for side: float in [-1.0, 1.0]:
		kit.lathe([[wide * 0.5, -thick * 0.2, color], [wide * 0.5, thick * 0.7, color.lightened(0.1)], [wide * 0.44, thick * 0.8, color], [0.0, thick * 0.8, color]], 10, Vector3(side * (long - wide) * 0.5, 0, 0))
	return kit

# --- Things people made -----------------------------------------------------------------------------

## Four little castles: one bucket, two buckets, a wall with a flag, and one with the bucket still on.
func _castle_mesh(look: int) -> Mesh:
	return _once(["castle", look], func():
		var kit := LevelKit.new()
		_drift(kit, Vector3.ZERO, 0.95, 0.14)
		match look:
			0:
				_tower(kit, Vector3.ZERO, 0.52, 0.38, 0.85)
				_paper_flag(kit, Vector3(0, 0.85, 0), 0.7, CORAL)
			1:
				_tower(kit, Vector3(-0.36, 0, 0), 0.42, 0.32, 0.72)
				_tower(kit, Vector3(0.38, 0, 0.12), 0.36, 0.27, 0.5, DAMP.lightened(0.08), 6)
				kit.ball(0.1, Vector3(-0.36, 0.3, 0.38), Color("ffb8a0"), 6, Vector3(1.2, 1, 0.5))
			2:
				for x: float in [-0.5, 0.5]:
					_tower(kit, Vector3(x, 0, 0), 0.3, 0.22, 0.78, DAMP, 5)
				kit.box(Vector3(0.8, 0.44, 0.24), Vector3(0, 0.22, 0), DAMP.lightened(0.05), 0.05).box(Vector3(0.24, 0.3, 0.05), Vector3(0, 0.15, 0.11), SHADE, 0.02)
				_paper_flag(kit, Vector3(0.5, 0.78, 0), 0.55, TEAL)
			_:
				_tower(kit, Vector3(-0.3, 0, 0), 0.45, 0.34, 0.6)
				_bucket(kit, 0.33, 0.55, TEAL, SUN, Vector3(0.42, 0.12, 0.3), Basis(Vector3.BACK, -0.5) * Basis(Vector3.RIGHT, 0.3))
				kit.at(Vector3.ZERO)
		return kit.mesh(LevelKit.tinted(true)))

## Buckets, blocks and flowerpots to smash. See LevelCrate.
static func crate_mesh(look: int) -> Mesh:
	return HauntedKit.once("d_crate%d" % look, func():
		var kit := LevelKit.new()
		match look:
			0:         # a wooden block with a diamond on every side
				kit.box(Vector3(0.84, 0.84, 0.84), Vector3(0, 0.42, 0), Color("ecc48a"), 0.07)
				kit.box(Vector3(0.62, 0.62, 0.87), Vector3(0, 0.42, 0), TEAL, 0.02).box(Vector3(0.87, 0.62, 0.62), Vector3(0, 0.42, 0), CORAL, 0.02).box(Vector3(0.62, 0.87, 0.62), Vector3(0, 0.42, 0), SUN, 0.02)
				for i in 4:
					kit.at(Vector3(0, 0.42, 0), Basis(Vector3.UP, i * PI / 2.0) * Basis(Vector3.BACK, PI / 4.0)).box(Vector3(0.28, 0.28, 0.05), Vector3(0, 0, 0.43), CREAM, 0.02)
			1:         # a small bucket of sand
				kit.lathe([[0.3, 0.0, CORAL], [0.35, 0.24, CORAL], [0.36, 0.26, CREAM], [0.39, 0.42, CREAM], [0.4, 0.44, CORAL], [0.44, 0.72, CORAL], [0.49, 0.72, CORAL.lightened(0.16)], [0.49, 0.8, CORAL.lightened(0.16)], [0.41, 0.8, SAND], [0.2, 0.93, SAND.lightened(0.1)], [0.0, 0.95, SAND.lightened(0.1)]], 14)
			_:         # a painted pot
				kit.lathe([[0.26, 0.0, CLAY], [0.44, 0.22, CLAY], [0.465, 0.3, [TEAL, CREAM]], [0.46, 0.44, CLAY], [0.4, 0.58, CLAY], [0.24, 0.74, CLAY.lightened(0.1)], [0.33, 0.88, CLAY.lightened(0.16)], [0.2, 0.88, INK], [0.0, 0.7, INK]], 14)
		return kit.mesh())

## A bamboo pole that carries a toy bucket for a lampshade.
func _lamp_mesh() -> Mesh:
	return _once("lamp", func():
		var kit := LevelKit.new()
		_drift(kit, Vector3.ZERO, 0.42, 0.16)
		var bamboo := Color("d9b45a")
		for i in 4:
			kit.lathe([[0.075, i * 0.45, bamboo.darkened(0.12)], [0.062, i * 0.45 + 0.05, bamboo], [0.062, i * 0.45 + 0.42, bamboo], [0.075, i * 0.45 + 0.45, bamboo.darkened(0.12)]], 8)
		kit.lathe([[0.42, 2.2, TEAL.lightened(0.16)], [0.42, 2.26, TEAL.lightened(0.16)], [0.37, 2.27, TEAL], [0.33, 2.45, SUN], [0.31, 2.53, TEAL], [0.26, 2.7, TEAL], [0.0, 2.72, TEAL.darkened(0.1)]], 14)
		kit.lathe([[0.0, 2.24, CREAM], [0.36, 2.22, CREAM]], 14)
		return kit.mesh())

func _bulb_mesh() -> Mesh:
	return _once("bulb", func(): return LevelKit.new().ball(0.21, Vector3(0, 2.06, 0), Color("ffe6a0"), 9).mesh(LevelKit.tinted(false, 0.0, 1.0)))

## Crayons stuck in the sand with a string between them.
func _fence(a: Vector3, b: Vector3) -> void:
	for p: Vector3 in [a, b]:
		_batch(_crayon_mesh([CORAL, TEAL, SUN, PINK][rng.randi() % 4]), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.1, 0.1)), p))
	var string := _once("fence_string", func():
		var kit := LevelKit.new()
		_rope(kit, Vector3(0, 0.72, -0.5), Vector3(0, 0.72, 0.5), 0.1, CREAM, 0.03)
		_rope(kit, Vector3(0, 0.4, -0.5), Vector3(0, 0.4, 0.5), 0.07, CREAM, 0.03)
		return kit.mesh())
	var along := b - a
	_batch(string, Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)) * Basis.from_scale(Vector3(1, 1, along.length())), (a + b) / 2.0))

func _crayon_mesh(color: Color) -> Mesh:
	return _once(["crayon", color], func(): return _crayon(LevelKit.new(), color, 1.0).mesh())

func _crayon(kit: LevelKit, color: Color, tall: float, pos := Vector3.ZERO) -> LevelKit:
	var paper := color.lightened(0.28)
	return kit.lathe([[0.13, -0.4, color], [0.13, tall * 0.18, paper], [0.135, tall * 0.24, INK], [0.135, tall * 0.29, paper], [0.135, tall * 0.68, INK], [0.135, tall * 0.73, paper], [0.13, tall * 0.8, color], [0.12, tall * 0.84, color], [0.045, tall * 1.08, color.lightened(0.1)], [0.0, tall * 1.1, color]], 10, pos)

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
	var planks := int(length / 0.56)
	for i in planks:
		var z := -length / 2.0 + (i + 0.5) * length / planks
		var color := STICK.lightened(rng.randf_range(0.0, 0.18))
		if rng.randf() < 0.22:
			color = [Color("7fcfc0"), Color("f59a80"), Color("ffd77a")][rng.randi() % 3]
		kit.at(Vector3(rng.randf_range(-0.1, 0.1), -0.06, z), Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)))
		_stick(kit, 3.5, 0.49, color, 0.15)
	kit.at(Vector3.ZERO)
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		var posts := maxi(int(length / 2.4), 3)
		for i in posts + 1:
			var z := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i) / posts)
			_crayon(kit, [CORAL, TEAL, SUN][(i + int(side > 0.0)) % 3], 1.15, Vector3(side, 0, z))
			if i == posts:
				continue
			var next := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i + 1) / posts)
			for height: float in [0.85, 0.45]:
				_rope(kit, Vector3(side, height, z), Vector3(side, height, next), 0.16, CREAM)
	kit.node(root)

## Bunting as everywhere, plus the wooden boards that make the arena a sandpit.
func _frame(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var many := 40
	for i in many:
		var a := TAU * (i + 0.5) / many
		if absf(angle_difference(a, island.exits[0].angle)) < 0.17:
			continue
		var from := LevelPlan.rim(island, TAU * i / many, 0.992)
		var to := LevelPlan.rim(island, TAU * (i + 1) / many, 0.992)
		var color: Color = [Color("d9824f"), Color("e39a62")][i % 2]
		kit.at((from + to) / 2.0 + Vector3.UP * 0.1, Basis(Vector3.UP, atan2(to.x - from.x, to.z - from.z)))
		kit.box(Vector3(0.24, 0.62, from.distance_to(to) + 0.03), Vector3.ZERO, color, 0.04)
		kit.box(Vector3(0.5, 0.1, from.distance_to(to) + 0.05), Vector3(0, 0.34, 0), color.lightened(0.2), 0.03)
		if i % 5 == 0:
			kit.at(from + Vector3.UP * 0.1).lathe([[0.2, -0.3, TEAL], [0.2, 0.44, TEAL], [0.24, 0.46, SUN], [0.24, 0.54, SUN], [0.0, 0.62, SUN]], 10)
	kit.node(realm, island.center)

# --- Toys in the sand ---------------------------------------------------------------------------------

## Whatever was never dug up again, half under the sand.
func _toys(island: Dictionary, tries: int) -> void:
	for i in tries:
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.42, 0.93))
		if not LevelPlan.is_clear(island, p, 0.4, true):
			continue
		var tilt := Basis(Vector3.UP, GameCamera.YAW + rng.randf_range(-0.9, 0.9)) * Basis(Vector3.BACK, rng.randf_range(-0.45, 0.45))
		_batch(_toy_mesh(rng.randi() % 7), Transform3D(tilt, p))

func _toy_mesh(look: int) -> Mesh:
	return _once(["toy", look], func():
		var kit := LevelKit.new()
		_drift(kit, Vector3.ZERO, 0.4, 0.1)
		match look:
			0: kit.ball(0.27, Vector3(0, 0.14, 0), Color("6fd8d0"), 12).ball(0.12, Vector3(0.05, 0.27, 0.16), CREAM, 7)
			1: _star(kit, Vector3(0, 0.3, 0), 0.38, SUN)
			2:         # a ring from the stacking tower
				kit.at(Vector3(0, 0.12, 0), Basis(Vector3.RIGHT, 0.9))
				var rows := []
				for i in 9:
					var a := TAU * i / 8.0
					rows.append([0.27 + cos(a) * 0.11, sin(a) * 0.11, PINK])
				kit.lathe(rows, 16)
			3: kit.box(Vector3(0.46, 0.46, 0.46), Vector3(0, 0.16, 0), CREAM, 0.05).box(Vector3(0.36, 0.36, 0.48), Vector3(0, 0.16, 0), TEAL, 0.02).box(Vector3(0.36, 0.48, 0.36), Vector3(0, 0.16, 0), CORAL, 0.02)
			4:         # a skittle
				kit.lathe([[0.15, -0.1, CREAM], [0.2, 0.18, CREAM], [0.15, 0.42, CORAL], [0.09, 0.52, CORAL], [0.085, 0.56, CREAM], [0.12, 0.68, CREAM], [0.09, 0.79, CREAM], [0.0, 0.83, CREAM]], 12)
			5: _spade(kit, Vector3(0, -0.12, 0), 0.95, CORAL, Basis.IDENTITY)
			_:         # a domino
				kit.at(Vector3(0, 0.22, 0)).box(Vector3(0.42, 0.78, 0.13), Vector3.ZERO, CREAM, 0.03).box(Vector3(0.36, 0.03, 0.15), Vector3.ZERO, INK, 0.01)
				for spot in [[-0.1, 0.27], [0.1, 0.12], [0.0, -0.17]]:
					kit.ball(0.04, Vector3(spot[0], spot[1], 0.065), INK, 7, Vector3(1, 1, 0.3))
		kit.at(Vector3.ZERO)
		return kit.mesh(LevelKit.tinted(true)))

## Somebody has carried water here. You can walk through it.
func _find_pool(island: Dictionary) -> Vector3:
	var best := Vector3.ZERO
	for i in 40:
		var p := LevelPlan.rim(island, TAU * i / 40.0, 0.56)
		for size: float in [2.3, 2.0, 1.7, 1.4]:
			if size > best.z and LevelPlan.is_clear(island, p, size, true):
				best = Vector3(p.x, p.z, size)
				break
	return best

func _is_dry(p: Vector3) -> bool: return Vector2(p.x - _pool.x, p.z - _pool.y).length() > _pool.z * 1.15

func _pond(island: Dictionary, best: Vector3, room: float) -> void:
	if room == 0.0:
		return
	var kit := LevelKit.new()
	kit.lathe([[room * 1.12, 0.0, SHADE.lightened(0.15)], [room, 0.045, DAMP], [room * 0.95, 0.05, WATER.lightened(0.35)], [room * 0.86, 0.05, WATER], [room * 0.5, 0.05, Color("36b8b8")], [0.0, 0.05, Color("36b8b8")]], 24, Vector3.ZERO, Vector3(1.0, 1.0, 0.86))
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		kit.ball(0.16 + 0.05 * (i % 3), LevelPlan.toward(a) * Vector3(1.06, 1, 0.93) * room + Vector3.UP * 0.04, [Color("e8cfae"), CLAY.lightened(0.2), Color("c98a6a")][i % 3], 7, Vector3(1.2, 0.6, 1))
	for i in 3:
		kit.lathe([[0.0, 0.08, DEEP], [0.24, 0.07, LEAF], [0.26, 0.09, LEAF], [0.0, 0.1, LEAF.lightened(0.1)]], 9, LevelPlan.toward(i * 2.2 + 0.6) * room * 0.52)
	kit.node(realm, island.center + best)
	# A paper boat that has nowhere to go.
	var boat := LevelKit.new()
	for side: float in [-1.0, 1.0]:
		boat.quad(Vector3(-0.42, 0.22, 0), Vector3(-0.2, 0, side * 0.04), Vector3(0.2, 0, side * 0.04), Vector3(0.42, 0.22, 0), CREAM.darkened(0.05), Vector3(0, 0, -side))
		boat.quad(Vector3(-0.42, 0.22, 0), Vector3(-0.2, 0, side * 0.04), Vector3(0.2, 0, side * 0.04), Vector3(0.36, 0.2, side * 0.18), CREAM, Vector3(0, 0, side))
		boat.tri(Vector3(-0.2, 0.12, side * 0.03), Vector3(0.2, 0.12, side * 0.03), Vector3(0, 0.55, 0), CORAL, Vector3(0, 0, side))
	var node := boat.node(realm, island.center + best + Vector3(0.2, 0.06, 0.1), LevelKit.tinted(false, 0.0, 0.25))
	node.scale = Vector3.ONE * 1.35
	node.rotation.y = GameCamera.YAW + 0.3
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(node, 0.03)

# --- Landmarks ------------------------------------------------------------------------------------------

## A root that looks at the camera; +Z is its front.
func _front(pos: Vector3, turn := 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + turn
	realm.add_child(root)
	return root

## Four bucket towers, walls and a keep, about 5 m wide.
func _castle(kit: LevelKit) -> void:
	_drift(kit, Vector3.ZERO, 3.1, 0.35)
	for x: float in [-1.75, 1.75]:
		_tower(kit, Vector3(x, 0, 1.25), 0.86, 0.62, 2.1)
		_tower(kit, Vector3(x * 0.95, 0, -1.3), 0.86, 0.62, 2.5, DAMP.darkened(0.04))
		kit.box(Vector3(0.55, 1.25, 2.3), Vector3(x, 0.62, 0), DAMP, 0.08)
	kit.box(Vector3(3.2, 1.3, 0.55), Vector3(0, 0.65, 1.25), DAMP, 0.08).box(Vector3(3.2, 1.5, 0.55), Vector3(0, 0.75, -1.3), DAMP, 0.08)
	for i in 4:
		kit.box(Vector3(0.42, 0.3, 0.5), Vector3(-0.9 + i * 0.6, 1.42, 1.25), DAMP.lightened(0.16), 0.05)
	# The keep: one bucket on top of another.
	_tower(kit, Vector3(0, 0, -0.35), 1.3, 1.02, 2.6, DAMP.lightened(0.04), 9)
	_tower(kit, Vector3(0, 2.6, -0.35), 0.8, 0.6, 1.45, SAND, 7)
	# A lolly-stick door, shells above it, windows pressed in with a thumb.
	for i in 4:
		kit.box(Vector3(0.24, 1.0, 0.1), Vector3(-0.39 + i * 0.26, 0.5, 1.56), STICK.lightened(0.1 * (i % 2)), 0.04)
	kit.box(Vector3(1.15, 0.14, 0.14), Vector3(0, 0.72, 1.62), CORAL, 0.03)
	for i in 5:
		kit.ball(0.13, Vector3(-0.56 + i * 0.28, 1.12 - absf(i - 2) * 0.05, 1.56), [Color("ffb8a0"), BONE][i % 2], 7, Vector3(1, 1, 0.5))
	for spot in [Vector3(-1.75, 1.3, 1.94), Vector3(1.75, 1.3, 1.94), Vector3(0, 1.95, 0.75), Vector3(0, 3.45, 0.32)]:
		kit.ball(0.2, spot, INK, 9, Vector3(0.75, 1.15, 0.4))
	for flag in [[Vector3(0, 4.05, -0.35), 1.7, CORAL], [Vector3(-1.75, 2.1, 1.25), 1.1, TEAL], [Vector3(1.75, 2.1, 1.25), 1.1, SUN]]:
		_paper_flag(kit, flag[0], flag[1], flag[2])

func _mark_castle(pos: Vector3) -> void:
	var root := _front(pos, 0.15)
	var kit := LevelKit.new()
	_castle(kit)
	kit.node(root, Vector3.ZERO, LevelKit.tinted(true))
	var key := Toy.wind_up_key(GOLD)
	key.scale = Vector3.ONE * 2.6
	key.position = Vector3(-2.6, 1.0, 0)
	key.rotation.y = -PI / 2.0
	root.add_child(key)
	realm.spin(key, Vector3.BACK, 0.8)

## Building blocks piled up to a point, some of them missing or pushed out.
func _mark_pyramid(pos: Vector3) -> void:
	var root := _front(pos, 0.5)
	var kit := LevelKit.new()
	var paint := [Color("f0b06a"), CLAY.lightened(0.12), SAND, TEAL.lightened(0.12), Color("f5d08c"), CORAL.lightened(0.1)]
	_drift(kit, Vector3.ZERO, 3.1, 0.3)
	var size := 0.98
	for row in 5:
		var many := 5 - row
		for x in many:
			for z in many:
				if x > 0 and z > 0 and x < many - 1 and z < many - 1:
					continue      # nobody sees the inside
				var spot := Vector3((x - (many - 1) / 2.0) * size, size * (row + 0.5) * 0.86, (z - (many - 1) / 2.0) * size)
				var dice := rng.randf()
				if row > 0 and dice < 0.06:
					continue
				if dice > 0.88:
					spot += Vector3(spot.x, 0, spot.z).normalized() * 0.16
				kit.at(spot, Basis(Vector3.UP, rng.randf_range(-0.05, 0.05))).box(Vector3(size * 0.97, size * 0.85, size * 0.97), Vector3.ZERO, paint[(row * 2 + (x + z) % 2 + int(dice * 9.0) % 2 * 2) % paint.size()] if row < 4 else TEAL, 0.06)
	kit.at(Vector3.ZERO)
	# Holes for a ball, a cube and a star, like on a shape sorter, and the shapes that fit them.
	for side in [[0.0, 0], [PI / 2.0, 1]]:
		var turn := Basis(Vector3.UP, side[0])
		kit.at(turn * Vector3(0, 1.28, 2.02), turn).box(Vector3(1.5, 1.3, 0.3), Vector3.ZERO, STICK, 0.08)
		if side[1] == 0:
			_star(kit, turn * Vector3(0, 1.28, 2.17), 0.42, INK, turn, 0.05)
		else:
			kit.at(turn * Vector3(0, 1.28, 2.17), turn).ball(0.38, Vector3.ZERO, INK, 14, Vector3(1, 1, 0.08))
	_star(kit, Vector3(-1.4, 0.42, 3.0), 0.44, SUN, Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, -0.5), 0.4)
	kit.at(Vector3.ZERO).ball(0.4, Vector3(3.0, 0.3, 0.9), CORAL, 12)
	kit.node(root, Vector3.ZERO, LevelKit.tinted(true))
	# On the tip a pinwheel turns.
	var wheel := LevelKit.new()
	for i in 6:
		wheel.at(Vector3.ZERO, Basis(Vector3.BACK, TAU * i / 6.0)).quad(Vector3.ZERO, Vector3(0.42, 0.0, 0.02), Vector3(0.78, 0.4, 0.12), Vector3(0.38, 0.4, 0.02), [CORAL, CREAM][i % 2], Vector3.BACK)
	wheel.at(Vector3.ZERO).ball(0.13, Vector3(0, 0, 0.08), SUN, 8)
	LevelKit.new().post(0.07, 1.2, Vector3(0, 4.15, 0), CREAM, 7).node(root)
	var node := wheel.node(root, Vector3(0, 5.35, 0.12))
	node.rotation.y = -0.5
	realm.spin(node, Vector3.BACK, 1.3)

## The biggest bucket there is, with its spade beside it.
func _big_bucket(kit: LevelKit) -> void:
	_drift(kit, Vector3.ZERO, 2.5, 0.45)
	var lean := Basis(Vector3.BACK, 0.09)
	_bucket(kit, 1.75, 2.9, CORAL, CREAM, Vector3(-0.3, 0.0, -0.3), lean)
	kit.at(Vector3.ZERO)
	_handle(kit, 1.86, 0.09, Vector3(-0.3, 0.0, -0.3) + lean * Vector3(0, 2.7, 0), 1.15, CREAM, lean)
	for i in 3:
		_star(kit, Vector3(-0.3, 0, -0.3) + lean * (LevelPlan.toward((i - 1) * 0.75) * 1.47 + Vector3.UP * 1.34), 0.4, [SUN, TEAL, SUN][i], lean * Basis(Vector3.UP, (i - 1) * 0.75) * Basis(Vector3.RIGHT, 0.1), 0.14)
	_spade(kit, Vector3(1.95, -0.7, 0.6), 4.6, TEAL, Basis(Vector3.UP, -0.25) * Basis(Vector3.BACK, -0.2))
	_drift(kit, Vector3(1.9, 0, 0.65), 1.0, 0.5)

func _mark_spade(pos: Vector3) -> void:
	var root := _front(pos)
	var kit := LevelKit.new()
	_big_bucket(kit)
	_tower(kit, Vector3(-1.7, 0, 1.6), 0.5, 0.38, 0.8)
	kit.node(root, Vector3.ZERO, LevelKit.tinted(true))

## A dump truck whose back half never came out of the dune again.
func _mark_truck(pos: Vector3) -> void:
	var root := _front(pos, 0.45)
	var kit := LevelKit.new()
	_drift(kit, Vector3(-1.3, 0, -0.1), 2.6, 1.3, Vector3(1.0, 1.0, 0.85))
	var turn := Basis(Vector3.BACK, 0.24)
	var at := Vector3(0.3, 0.55, 0)
	kit.at(at, turn)
	kit.box(Vector3(4.6, 0.35, 1.5), Vector3(0, 0.45, 0), INK.lightened(0.15), 0.08)
	# Cab with windows, grille, lamps and a bumper.
	kit.box(Vector3(1.4, 1.5, 1.75), Vector3(1.35, 1.35, 0), SUN, 0.16).box(Vector3(0.85, 0.75, 1.65), Vector3(2.35, 0.95, 0), SUN, 0.14)
	kit.box(Vector3(1.0, 0.62, 1.8), Vector3(1.4, 1.62, 0), Color("bfeee8"), 0.05).box(Vector3(0.12, 0.62, 1.4), Vector3(2.04, 1.65, 0), Color("bfeee8"), 0.04)
	kit.box(Vector3(1.55, 0.14, 1.9), Vector3(1.35, 2.13, 0), CORAL, 0.05).box(Vector3(0.25, 0.3, 1.9), Vector3(2.8, 0.55, 0), CREAM, 0.08)
	for z: float in [-0.5, 0.5]:
		kit.ball(0.19, Vector3(2.78, 1.02, z), CREAM, 9)
	for i in 3:
		kit.box(Vector3(0.08, 0.07, 0.6), Vector3(2.79, 0.88 + i * 0.13, 0), INK, 0.01)
	# The skip, full of sand, with a stripe along its side.
	kit.box(Vector3(2.7, 0.18, 1.9), Vector3(-0.85, 0.85, 0), CORAL, 0.05)
	for z: float in [-0.95, 0.95]:
		kit.box(Vector3(2.7, 1.1, 0.16), Vector3(-0.85, 1.35, z), CORAL, 0.05).box(Vector3(2.3, 0.2, 0.2), Vector3(-0.85, 1.35, z), CREAM, 0.04)
	kit.box(Vector3(0.16, 1.35, 1.9), Vector3(0.48, 1.45, 0), CORAL, 0.05)
	kit.ball(1.15, Vector3(-0.85, 1.55, 0), SAND, 12, Vector3(1.1, 0.7, 0.78))
	for wheel in [[1.75, 1.0], [1.75, -1.0], [-1.2, 1.0]]:
		kit.at(at + turn * Vector3(wheel[0], 0.35, wheel[1]), turn * Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, -0.24, INK], [0.68, -0.22, INK], [0.74, 0.0, INK.lightened(0.08)], [0.68, 0.22, INK], [0.42, 0.24, SUN], [0.36, 0.28, CREAM], [0.0, 0.3, CREAM]], 16)
	kit.at(Vector3.ZERO)
	_drift(kit, Vector3(1.9, 0, 1.0), 1.1, 0.4)
	kit.node(root, Vector3.ZERO, LevelKit.tinted(true))
	var key := Toy.wind_up_key(GOLD)
	key.scale = Vector3.ONE * 2.0
	key.position = at + turn * Vector3(1.35, 2.35, 0)
	key.rotation = Vector3(PI / 2.0, 0, 0)
	root.add_child(key)
	realm.spin(key, Vector3.BACK, 0.7)

## A bath duck a very long way from the bath. It has made the best of it.
func _duck(kit: LevelKit, s: float) -> void:
	var skin := Color("ffd23f")
	_drift(kit, Vector3.ZERO, 2.4 * s, 0.55 * s)
	kit.ball(1.75 * s, Vector3(0, 0.95 * s, -0.2 * s), skin, 18, Vector3(1.0, 0.75, 1.15))
	kit.ball(0.6 * s, Vector3(0, 1.6 * s, -2.0 * s), skin, 10, Vector3(0.9, 0.8, 1.1))
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 1.6 * s, 1.15 * s, -0.35 * s), Basis(Vector3.BACK, side * 0.3) * Basis(Vector3.RIGHT, 0.25)).ball(0.85 * s, Vector3.ZERO, skin.lightened(0.12), 12, Vector3(0.36, 0.68, 1.15))
	kit.at(Vector3.ZERO).ball(1.08 * s, Vector3(0, 2.75 * s, 0.65 * s), skin.lightened(0.06), 16)
	kit.ball(0.5 * s, Vector3(0, 2.5 * s, 1.75 * s), CORAL, 12, Vector3(1.15, 0.36, 0.9)).ball(0.42 * s, Vector3(0, 2.36 * s, 1.65 * s), CORAL.darkened(0.12), 12, Vector3(1.05, 0.3, 0.8))
	# Sunglasses, of course.
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 0.46 * s, 3.0 * s, 1.52 * s), Basis(Vector3.UP, side * 0.36) * Basis(Vector3.RIGHT, -0.12)).box(Vector3(0.78, 0.54, 0.14) * s, Vector3.ZERO, TEAL, 0.06 * s).box(Vector3(0.6, 0.38, 0.16) * s, Vector3(0, 0, 0.02 * s), INK, 0.05 * s)
		kit.box(Vector3(0.1, 0.24, 0.02) * s, Vector3(-0.14 * s, 0.03 * s, 0.11 * s), Color("9fe8e0"), 0.01)
		_rod(kit, Vector3(side * 0.82, 3.05, 1.4) * s, Vector3(side * 1.06, 3.0, 0.5) * s, 0.06 * s, TEAL)
	kit.box(Vector3(0.2, 0.1, 0.1) * s, Vector3(0, 3.06, 1.66) * s, TEAL, 0.02)
	for i in 3:
		kit.at(Vector3(0, 3.75 * s, 0.5 * s), Basis(Vector3.RIGHT, -0.5 - i * 0.35)).lathe([[0.16 * s, 0.0, skin], [0.12 * s, 0.3 * s, skin.lightened(0.1)], [0.0, 0.52 * s, skin.lightened(0.1)]], 7, Vector3.ZERO, Vector3(1, 1, 0.6))
	kit.at(Vector3.ZERO)

func _mark_duck(pos: Vector3) -> void:
	var root := _front(pos, 0.25)
	var kit := LevelKit.new()
	_duck(kit, 0.98)
	# Its towel, and a drink with a straw.
	for i in 6:
		kit.box(Vector3(0.26, 0.05, 1.7), Vector3(1.55 + i * 0.25, 0.05, 1.9 - i * 0.03), [TEAL, CREAM][i % 2], 0.02)
	kit.lathe([[0.2, 0.0, CORAL], [0.27, 0.6, CREAM], [0.27, 0.64, CREAM], [0.0, 0.6, Color("ffb35a")]], 10, Vector3(-2.0, 0, 2.0))
	_rod(kit, Vector3(-2.0, 0.3, 2.0), Vector3(-1.86, 1.05, 2.0), 0.035, TEAL)
	kit.node(root, Vector3.ZERO, LevelKit.tinted(true))

## A wooden dinosaur skeleton, half dug out by somebody who went home for dinner.
func _mark_dino(pos: Vector3) -> void:
	var root := _front(pos, 0.2)
	var kit := LevelKit.new()
	_drift(kit, Vector3(-0.3, 0, -0.4), 2.7, 0.5)
	# The spine goes up from the tail to the neck, one wooden vertebra after the other.
	var spine := []
	for i in 15:
		var t := i / 14.0
		spine.append(Vector3(-2.7 + t * 4.5, 0.25 + 1.75 * sin(t * PI * 0.62) + maxf(t - 0.72, 0.0) * 5.0, -0.3 + sin(t * 3.0) * 0.15))
	for i in spine.size():
		var r := 0.12 + 0.17 * sin(clampf(i / 14.0, 0.0, 1.0) * PI)
		kit.ball(r, spine[i], BONE, 8)
		if i > 0:
			_rod(kit, spine[i - 1], spine[i], r * 0.45, BONE.darkened(0.08))
		if i > 2 and i < 13:
			kit.at(spine[i] + Vector3.UP * r * 0.8).lathe([[r * 0.5, 0.0, TEAL if i % 2 else CORAL], [0.0, r * 1.7, TEAL if i % 2 else CORAL]], 5, Vector3.ZERO, Vector3(1, 1, 0.45))
			kit.at(Vector3.ZERO)
	for i in range(4, 10):       # ribs
		var deep := 0.95 - absf(i - 6.5) * 0.1
		for side: float in [-1.0, 1.0]:
			var from: Vector3 = spine[i]
			var out := from + Vector3(0.06, -deep * 0.45, side * deep * 0.75)
			_rod(kit, from, out, 0.075, BONE)
			_rod(kit, out, from + Vector3(0.12, -deep * 1.25, side * deep * 0.5), 0.065, BONE)
	for leg in [[4, 0.55], [9, 0.5]]:
		for side: float in [-1.0, 1.0]:
			var hip: Vector3 = spine[leg[0]] + Vector3(0, -0.1, side * 0.4)
			var knee := hip + Vector3(0.4, -hip.y * 0.45, side * 0.16)
			_rod(kit, hip, knee, 0.11, BONE)
			_rod(kit, knee, Vector3(hip.x + 0.1, 0.05, knee.z), 0.095, BONE)
			kit.ball(0.16, knee, BONE, 7)
	# The skull, friendly, with round teeth.
	var head: Vector3 = spine[-1] + Vector3(0.35, 0.22, 0.1)
	var turn := Basis(Vector3.UP, 0.75) * Basis(Vector3.RIGHT, 0.1)
	kit.at(head, turn).ball(0.55, Vector3.ZERO, BONE, 12, Vector3(0.9, 0.85, 1.0)).box(Vector3(0.72, 0.36, 0.95), Vector3(0, -0.12, 0.62), BONE, 0.12).box(Vector3(0.6, 0.16, 0.85), Vector3(0, -0.46, 0.5), BONE.darkened(0.06), 0.07)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.17, Vector3(side * 0.32, 0.12, 0.34), INK, 9, Vector3(0.6, 1, 1)).ball(0.05, Vector3(side * 0.4, 0.17, 0.42), CREAM, 5)
		kit.ball(0.05, Vector3(side * 0.16, 0.06, 1.08), INK, 5)
		for i in 4:
			kit.ball(0.07, Vector3(side * 0.31, -0.33, 0.3 + i * 0.22), Color.WHITE, 6)
	kit.at(Vector3.ZERO)
	# String on pegs, a brush, and a sign.
	var pegs := [Vector3(-2.7, 0, 1.6), Vector3(0.2, 0, 2.1), Vector3(2.6, 0, 1.3)]
	for i in 3:
		kit.post(0.06, 0.6, pegs[i], CORAL, 6)
		if i > 0:
			_rope(kit, pegs[i - 1] + Vector3.UP * 0.5, pegs[i] + Vector3.UP * 0.5, 0.12, CREAM, 0.03)
	kit.box(Vector3(1.25, 0.8, 0.1), Vector3(-1.5, 1.0, 1.95), STICK, 0.05).post(0.06, 0.7, Vector3(-1.5, 0, 1.9), SHADE, 6)
	kit.node(root, Vector3.ZERO, LevelKit.tinted(true))
	_letters(root, tr("Do not\nwind up!"), 0.27, Vector3(-1.5, 1.0, 2.02), INK)
	var key := Toy.wind_up_key(GOLD)
	key.scale = Vector3.ONE * 1.9
	key.position = spine[7] + Vector3(0, 0.35, 0)
	key.rotation.x = PI / 2.0
	root.add_child(key)
	realm.spin(key, Vector3.BACK, 0.35)

## Sand runs from the funnel over two wheels, and nobody knows who fills it up again.
func _mark_mill(pos: Vector3) -> void:
	var root := _front(pos)
	var kit := LevelKit.new()
	_drift(kit, Vector3.ZERO, 2.0, 0.4)
	kit.box(Vector3(2.7, 0.3, 1.5), Vector3(0, 0.3, 0), TEAL, 0.1)
	for x: float in [-1.15, 1.15]:
		kit.box(Vector3(0.22, 4.1, 0.34), Vector3(x, 2.4, -0.1), SUN, 0.07)
	kit.box(Vector3(2.7, 0.24, 0.5), Vector3(0, 4.45, -0.1), SUN, 0.07)
	kit.lathe([[0.16, 3.75, CORAL], [0.22, 4.1, CORAL], [1.15, 5.0, CORAL], [1.26, 5.0, CORAL.lightened(0.16)], [1.26, 5.16, CORAL.lightened(0.16)], [1.08, 5.16, SAND], [0.6, 5.42, SAND.lightened(0.1)], [0.0, 5.6, SAND.lightened(0.1)]], 18, Vector3(0, 0, -0.1))
	# The trickle, from wheel to wheel, and the heap below.
	for drop in [[Vector3(0, 3.8, -0.1), 0.5], [Vector3(0.5, 2.7, 0.0), 0.75], [Vector3(-0.35, 1.4, 0.05), 0.85]]:
		kit.lathe([[0.1, -drop[1], SAND.lightened(0.1)], [0.07, 0.0, SAND.lightened(0.1)]], 7, drop[0])
	kit.lathe([[0.85, 0.42, SAND], [0.4, 0.85, SAND.lightened(0.1)], [0.0, 1.0, SAND.lightened(0.1)]], 12, Vector3(-0.3, 0, 0.1))
	kit.node(root, Vector3.ZERO, LevelKit.tinted(true))
	for info in [[Vector3(0.12, 2.95, 0.12), 0.72, 1.5, PINK], [Vector3(-0.1, 1.6, 0.12), 0.72, -1.3, TEAL]]:
		var wheel := LevelKit.new()
		var lying := Basis(Vector3.RIGHT, PI / 2.0)
		wheel.at(Vector3.ZERO, lying).lathe([[0.0, -0.1, info[3]], [0.3, -0.1, info[3]], [0.3, 0.1, info[3]], [0.12, 0.16, SUN], [0.0, 0.18, SUN]], 12)
		for i in 6:
			var a := TAU * i / 6.0
			wheel.at(Vector3(sin(a), cos(a), 0) * info[1] * 0.62, Basis(Vector3.BACK, -a)).box(Vector3(0.13, info[1] * 0.75, 0.42), Vector3.ZERO, info[3].lightened(0.1 * (i % 2)), 0.03)
			wheel.box(Vector3(0.36, 0.1, 0.42), Vector3(0.12, info[1] * 0.36, 0), CREAM, 0.03)
		realm.spin(wheel.node(root, info[0], LevelKit.tinted(true)), Vector3.BACK, info[2])

# --- The island in the globe ---------------------------------------------------------------------------------

## A castle, a duck, a parasol and a bucket: recognised even at the size of a snow globe.
func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	var castle := LevelKit.new()
	_castle(castle)
	var keep := castle.node(root, Vector3(-0.6, 0, -1.6))
	keep.scale = Vector3.ONE * 1.35
	var bucket := LevelKit.new()
	_big_bucket(bucket)
	var pail := bucket.node(root, Vector3(5.3, 0, 2.2))
	pail.scale = Vector3.ONE * 0.85
	var duck := LevelKit.new()
	_duck(duck, 0.72)
	duck.node(root, Vector3(-5.6, 0, 3.0)).rotation.y = 0.4
	for info in [[2, TEAL, Vector3(-7.4, 0, -1.8), 6.4], [1, LEAF, Vector3(5.6, 0, -4.4), 7.0], [0, LEAF, Vector3(-4.6, 0, -6.2), 6.6], [2, SUN, Vector3(1.6, 0, 6.4), 4.6]]:
		var node := LevelKit.place(root, _tree_mesh(info[0], info[1]), info[2])
		node.scale = Vector3.ONE * info[3]

# --- Far away ---------------------------------------------------------------------------------------------------

func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.4)
	var sand := Color(colors.grass)
	var rock: Array = realm.plan.world.ground.rock
	var kit := LevelKit.new()
	kit.lathe([[0.1, -size * 1.7, Color(rock[2])], [size * 0.45, -size * 1.1, Color(rock[1])], [size * 0.8, -size * 0.5, Color(colors.soil[0])],
		[size * 0.97, -0.3, Color(colors.lip)], [size, 0.0, sand], [0.0, 0.0, sand]], 11)
	match rng.randi() % 3:
		0:
			_tower(kit, Vector3(-size * 0.2, 0, 0), size * 0.36, size * 0.27, size * 0.62)
			_tower(kit, Vector3(size * 0.32, 0, size * 0.2), size * 0.24, size * 0.18, size * 0.4)
			_paper_flag(kit, Vector3(-size * 0.2, size * 0.62, 0), size * 0.4, CORAL)
		1: _duck(kit, size * 0.24)
		_:
			_bucket(kit, size * 0.3, size * 0.55, TEAL, SUN, Vector3(-size * 0.2, 0, 0))
			_spade(kit, Vector3(size * 0.35, -0.3, size * 0.2), size * 0.95, CORAL, Basis(Vector3.BACK, -0.25))
	kit.node(root)
	for i in rng.randi_range(1, 2):
		var a := PI * 0.75 + i * 1.3 + rng.randf() * 0.4      # behind, so the toys stay in view
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(sin(a), 0, cos(a)) * size * 0.65)
		node.scale = Vector3.ONE * rng.randf_range(2.0, 3.2)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
