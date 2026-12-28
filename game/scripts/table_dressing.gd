class_name TableDressing
extends LevelDressing
## Dicey Heights: a game night that got out of hand. Boards float where the table should be, with
## miniature trees, piles of dice, domino bridges and games that nobody put back in their box.

const IVORY := TableKit.IVORY
const NAVY := TableKit.NAVY
const PLUM := TableKit.PLUM
const BRASS := TableKit.BRASS
const PINE := TableKit.WOOD
const OAK := TableKit.DARK
const SKY := TableKit.SKY
const FELT := TableKit.FELT
const MOSS := Color("3f8f5e")
const INK := TableKit.INK
const PRIMER := Color("a9a6b8")            ## a miniature before anybody painted it
const SPACES := [IVORY, SKY, IVORY, Color("b59ad0"), IVORY, Color("9fd0a0")]

var _snack := Vector3.ZERO                 ## the mug on a rest island: x, z and radius

func dress(island: Dictionary) -> void:
	_snack = _find_room(island, [2.0, 1.7, 1.4]) if island.kind == "rest" else Vector3.ZERO
	# Things with a front look toward the camera.
	for thing in island.trees + island.bushes:
		thing.yaw = GameCamera.YAW + rng.randf_range(-0.6, 0.6)
	# Dice lie where the forest has rocks.
	var rocks: Array = island.rocks
	island.rocks = []
	super(island)
	island.rocks = rocks
	for rock in rocks:
		_batch(_dice_mesh(rock.look), _stand(rock.pos, rock.yaw, rock.size * 0.23))
	match island.kind:
		"home": _home(island)
		"side": _drawer(island)
		"rest": _snacks(island)
		"arena": _frame(island)
		"fight": _strays(island, 6)
	_flush(island, true)
	if TableClock.is_here(realm.plan, island):
		TableClock.hide(realm, island, rng)

# --- Small helpers --------------------------------------------------------------------------------

static func _is_green(c: Color) -> bool: return c.g > c.r and c.g > c.b
func _paint(leaves: Color) -> Color: return leaves if not _is_green(leaves) else [NAVY, PLUM, BRASS][int(leaves.r * 255.0) % 3]

func _rod(kit: LevelKit, a: Vector3, b: Vector3, thick: float, color: Color, sides := 8) -> void:
	var way := b - a
	kit.at(a, Basis(Quaternion(Vector3.UP, way.normalized()))).lathe([[thick, 0.0, color], [thick, way.length(), color]], sides)
	kit.at(Vector3.ZERO)

## The round foot every miniature stands on, with a little flock.
func _foot(kit: LevelKit, r: float, pos := Vector3.ZERO, top := MOSS) -> void:
	kit.lathe([[r, 0.0, INK], [r, r * 0.12, INK], [r * 0.9, r * 0.2, INK], [r * 0.86, r * 0.21, top], [r * 0.4, r * 0.27, top.lightened(0.08)], [0.0, r * 0.28, top.lightened(0.08)]], 14, pos)

func _pencil(kit: LevelKit, tall: float, color: Color, pos: Vector3, turn := Basis.IDENTITY) -> void:
	var r := 0.11
	kit.at(pos, turn).lathe([[r * 0.9, 0.0, Color("e88fa8")], [r * 0.9, 0.12, BRASS], [r, 0.13, BRASS], [r, 0.26, [color, color.lightened(0.15)]], [r, tall - 0.3, Color("f0cf98")], [r * 0.3, tall - 0.08, INK], [0.0, tall, INK]], 6)
	kit.at(Vector3.ZERO)

## The spot with the most room beside the paths: x, z and size.
func _find_room(island: Dictionary, sizes: Array) -> Vector3:
	var best := Vector3.ZERO
	for i in 40:
		var p := LevelPlan.rim(island, TAU * i / 40.0, 0.56)
		for size: float in sizes:
			if size > best.z and LevelPlan.is_clear(island, p, size, true):
				best = Vector3(p.x, p.z, size)
				break
	return best

func _front(pos: Vector3, turn := 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + turn
	realm.add_child(root)
	return root

func _solid(kit: LevelKit, root: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	return kit.node(root, pos, LevelKit.tinted(true))

# --- What grows -----------------------------------------------------------------------------------

func _tree_mesh(look: int, leaves: Color) -> Mesh:
	return _once(["tree", look, leaves], func():
		var kit := LevelKit.new()
		match look:
			0: _fir(kit, leaves if _is_green(leaves) else MOSS)
			1: _chips(kit, _paint(leaves))
			2: _hand(kit, _paint(leaves))
			_: TableKit.pawn(kit, 0.88, _paint(leaves))
		return kit.mesh(LevelKit.tinted(true, 0.04 if look == 0 else 0.0)))

## A model tree: a wire trunk, flocked skirts, and frost from a brush that was nearly dry.
func _fir(kit: LevelKit, green: Color) -> void:
	_foot(kit, 0.2)
	kit.lathe([[0.035, 0.04, OAK], [0.03, 0.3, OAK]], 6)
	for row in [[0.27, 0.2, 0.3], [0.215, 0.4, 0.27], [0.155, 0.58, 0.26]]:
		var r: float = row[0]
		kit.lathe([[r * 0.55, row[1] + 0.03, green.darkened(0.22)], [r, row[1], [green, green.lightened(0.09)]], [r * 0.62, row[1] + row[2] * 0.45, [green.lightened(0.16), green.lightened(0.05)]], [0.0, row[1] + row[2], green]], 10)

## Wooden tokens, stacked by somebody who is winning.
func _chips(kit: LevelKit, color: Color) -> void:
	for i in 10:
		var lean := Vector3(sin(i * 1.7) * 0.012 + i * 0.004, i * 0.072, cos(i * 2.3) * 0.012)
		var c := color if i % 3 else IVORY
		kit.lathe([[0.165, 0.0, c.darkened(0.12)], [0.18, 0.012, c], [0.18, 0.056, c.lightened(0.1)], [0.165, 0.069, c.lightened(0.16)], [0.0, 0.069, c.lightened(0.16)]], 14, lean)
	TableKit.sign_(kit, 1, 0.1, Vector3(0.036, 0.722, 0), Basis(Vector3.RIGHT, -PI / 2.0), IVORY if color != IVORY else NAVY)

## Five cards in a wooden rack: a bad hand, held up high.
func _hand(kit: LevelKit, color: Color) -> void:
	kit.box(Vector3(0.44, 0.09, 0.2), Vector3(0, 0.045, 0), PINE, 0.02)
	for i in 5:
		var a := (i - 2) * -0.3
		var turn := Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, -0.12)
		TableKit.card(kit, 0.34, Vector3(0, 0.08, -0.03 + i * 0.022) + turn * Vector3(0, 0.42, 0), turn, i, INK if i % 2 else PLUM, color)

func _bush_mesh(leaves: Color) -> Mesh:
	return _once(["bush", leaves], func():
		var kit := LevelKit.new()
		if _is_green(leaves):
			_foot(kit, 0.62, Vector3.ZERO, leaves.darkened(0.1))
			for ball in [[0.4, Vector3(0, 0.36, 0)], [0.28, Vector3(0.32, 0.26, 0.14)], [0.25, Vector3(-0.32, 0.25, 0.12)]]:
				kit.ball(ball[0], ball[1], leaves.lightened(0.05 + ball[1].x * 0.2), 7, Vector3(1, 0.85, 1))
		else:
			# Tokens that fell over.
			for i in 6:
				var c: Color = [leaves, IVORY, leaves.lightened(0.18)][i % 3]
				kit.at(LevelPlan.toward(i * 2.4) * (0.12 + i * 0.07) + Vector3.UP * (0.4 - i * 0.055), Basis(Vector3.UP, i * 1.1) * Basis(Vector3.RIGHT, 0.1 + 0.09 * i))
				kit.lathe([[0.24, -0.04, c.darkened(0.12)], [0.26, -0.02, c], [0.26, 0.03, c.lightened(0.1)], [0.23, 0.05, c.lightened(0.16)], [0.0, 0.05, c.lightened(0.16)]], 12)
				kit.lathe([[0.24, -0.33, c.darkened(0.2)], [0.24, -0.04, c.darkened(0.2)]], 12)
			kit.at(Vector3.ZERO)
		return kit.mesh(LevelKit.tinted(true)))

## Four ways dice can lie about; one unit is a big die.
func _dice_mesh(look: int) -> Mesh:
	return _once(["dice", look], func():
		var kit := LevelKit.new()
		var spin := func(a: float, n: int) -> Basis: return Basis(Vector3.UP, a) * TableKit.turn_up(n)
		match look:
			0: TableKit.die(kit, 0.95, Vector3(0, 0.47, 0), spin.call(0.3, 5), IVORY)
			1:
				TableKit.die(kit, 0.8, Vector3(-0.3, 0.4, 0), spin.call(0.2, 3), NAVY, IVORY)
				TableKit.die(kit, 0.62, Vector3(0.48, 0.31, 0.25), spin.call(0.9, 6), IVORY)
			2:
				TableKit.die(kit, 0.85, Vector3(0, 0.42, 0), spin.call(0.6, 2), IVORY)
				TableKit.die(kit, 0.6, Vector3(0.05, 1.15, 0), spin.call(0.15, 4), PLUM, IVORY)
			_:
				# This one has more sides than most.
				kit.lathe([[0.0, 0.0, MOSS], [0.42, 0.18, [MOSS, MOSS.lightened(0.12)]], [0.52, 0.55, [MOSS.lightened(0.2), MOSS.lightened(0.06)]], [0.3, 0.94, MOSS.lightened(0.24)], [0.0, 1.0, MOSS.lightened(0.24)]], 5)
				TableKit.sign_(kit, 1, 0.2, Vector3(0, 0.99, 0), Basis(Vector3.RIGHT, -PI / 2.0), IVORY)
		return kit.mesh(LevelKit.tinted(true)))

## Static grass near the edge, and wooden cubes that rolled out of some box. The board itself stays clean.
func _grass(island: Dictionary, colors: Dictionary) -> void:
	var r: float = island.fill     # not its whole width: a wider island has hardly more on it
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
			0, 1: kit.box(Vector3.ONE * 0.24, Vector3(0, 0.12, 0), color, 0.03)
			2:         # a little wooden house
				kit.box(Vector3(0.26, 0.2, 0.24), Vector3(0, 0.1, 0), color, 0.02)
				kit.at(Vector3(0, 0.2, 0), Basis(Vector3.BACK, PI / 4.0)).box(Vector3(0.2, 0.2, 0.26), Vector3.ZERO, color.darkened(0.12), 0.02)
			3: TableKit.pawn(kit, 0.36, color, Vector3.ZERO, 7)
			_:         # a cube that found a friend
				kit.box(Vector3.ONE * 0.22, Vector3(-0.1, 0.11, 0), color, 0.03)
				kit.at(Vector3(0.14, 0.11, 0.08), Basis(Vector3.UP, 0.7)).box(Vector3.ONE * 0.22, Vector3.ZERO, color.darkened(0.14), 0.03)
		return kit.at(Vector3.ZERO).mesh())

# --- What people made -------------------------------------------------------------------------------

## The path is a track of spaces, one square after the other, as if to be counted.
func _stepping_stones(island: Dictionary) -> void:
	for path: PackedVector2Array in island.paths:
		var left := 0.7
		var number := rng.randi() % 6
		for i in range(0, path.size() - 1):
			var way := path[i + 1] - path[i]
			while left < way.length():
				var p := path[i] + way.normalized() * left
				if p.length() > 1.2:
					_batch(_space_mesh(number % SPACES.size()), _stand(Vector3(p.x, 0.0, p.y), atan2(way.x, way.y), 1.0))
				number += 1
				left += 1.4
			left -= way.length()

func _space_mesh(number: int) -> Mesh:
	return _once(["space", number], func():
		var color: Color = SPACES[number]
		var kit := LevelKit.new().box(Vector3(1.55, 0.1, 1.2), Vector3(0, 0.0, 0), color.darkened(0.2), 0.03).box(Vector3(1.36, 0.1, 1.0), Vector3(0, 0.012, 0), color, 0.02)
		if number % 2:
			TableKit.sign_(kit, number / 2 + 1, 0.3, Vector3(0, 0.065, 0), Basis(Vector3.RIGHT, -PI / 2.0), IVORY)
		return kit.mesh())

## Boxes of games, tins and cups to smash. See LevelCrate.
static func crate_mesh(look: int) -> Mesh:
	return HauntedKit.once("t_crate%d" % look, func():
		var kit := LevelKit.new()
		match look:
			0:         # two games on top of each other
				for box in [[Vector3(0.94, 0.4, 0.78), 0.2, NAVY, 0.0], [Vector3(0.84, 0.34, 0.68), 0.57, FELT, 0.3]]:
					kit.at(Vector3(0, box[1], 0), Basis(Vector3.UP, box[3])).box(box[0], Vector3.ZERO, box[2], 0.03)
					kit.box(box[0] * Vector3(1.03, 0.5, 1.03), Vector3(0, box[0].y * 0.26, 0), box[2].lightened(0.14), 0.03)
					for turn in 4:
						var out: float = box[0].z * 0.53 if turn % 2 == 0 else box[0].x * 0.53
						var here := Basis(Vector3.UP, box[3] + turn * PI / 2.0)
						TableKit.sign_(kit, turn, 0.1, Vector3(0, box[1] + 0.02, 0) + here * Vector3(0, 0, out), here, IVORY)
						kit.at(Vector3(0, box[1], 0), Basis(Vector3.UP, box[3]))
				kit.at(Vector3(0, 0.75, 0), Basis(Vector3.UP, 0.3)).box(Vector3(0.6, 0.02, 0.46), Vector3.ZERO, IVORY, 0.005)
				TableKit.sign_(kit, 1, 0.17, Vector3(0, 0.77, 0), Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, -PI / 2.0), PLUM)
			1:         # a tin for tokens
				kit.lathe([[0.42, 0.0, BRASS], [0.44, 0.04, PLUM], [0.44, 0.26, IVORY], [0.445, 0.36, PLUM], [0.44, 0.56, BRASS], [0.48, 0.57, BRASS], [0.48, 0.72, PLUM.lightened(0.15)], [0.36, 0.78, PLUM.lightened(0.15)], [0.1, 0.79, BRASS], [0.09, 0.88, BRASS], [0.0, 0.92, BRASS]], 16)
			_:         # a leather cup, full to the brim
				kit.lathe([[0.32, 0.0, OAK], [0.36, 0.08, Color("a86a44")], [0.4, 0.62, BRASS], [0.42, 0.63, BRASS], [0.42, 0.72, OAK], [0.36, 0.72, OAK], [0.32, 0.55, INK], [0.0, 0.55, INK]], 16)
				TableKit.die(kit, 0.34, Vector3(-0.1, 0.74, 0.06), Basis(Vector3(1, 1, 0).normalized(), 0.5), IVORY, INK, 6)
				TableKit.die(kit, 0.3, Vector3(0.15, 0.72, -0.09), Basis(Vector3(0, 1, 1).normalized(), 0.9), SKY, INK, 6)
		return kit.mesh())

## A reading lamp with a green shade.
func _lamp_mesh() -> Mesh:
	return _once("lamp", func():
		var kit := LevelKit.new()
		kit.lathe([[0.36, 0.0, OAK], [0.36, 0.08, OAK], [0.28, 0.14, BRASS], [0.09, 0.2, BRASS], [0.055, 0.32, BRASS], [0.055, 1.1, OAK], [0.1, 1.14, OAK], [0.1, 1.24, BRASS], [0.055, 1.28, BRASS], [0.05, 2.3, BRASS]], 10)
		kit.lathe([[0.52, 2.12, IVORY], [0.52, 2.18, FELT.darkened(0.12)], [0.3, 2.52, FELT.darkened(0.05)], [0.2, 2.58, BRASS], [0.12, 2.64, BRASS], [0.0, 2.72, BRASS]], 16)
		return kit.lathe([[0.0, 2.2, IVORY], [0.5, 2.14, IVORY]], 16).mesh())

func _bulb_mesh() -> Mesh:
	return _once("bulb", func(): return LevelKit.new().ball(0.19, Vector3(0, 2.06, 0), Color("ffe6a8"), 9).mesh(LevelKit.tinted(false, 0.0, 1.1)))

## Pawns that hold a cord.
func _fence(a: Vector3, b: Vector3) -> void:
	for p: Vector3 in [a, b]:
		var color: Color = [NAVY, IVORY, PLUM, BRASS][rng.randi() % 4]
		_batch(_once(["post", color], func(): return TableKit.pawn(LevelKit.new(), 0.95, color, Vector3.ZERO, 9).mesh()), _stand(p, 0.0, 1.0))
	var cord := _once("cord", func():
		var kit := LevelKit.new()
		_rope(kit, Vector3(0, 0.6, -0.5), Vector3(0, 0.6, 0.5), 0.1, IVORY, 0.03)
		return kit.mesh())
	var along := b - a
	_batch(cord, Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)) * Basis.from_scale(Vector3(1, 1, along.length())), (a + b) / 2.0))

## Dominoes side by side, with pencils to hold on to.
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
	var planks := int(length / 1.1)
	var ends := rng.randi_range(1, 6)
	for i in planks:
		var z := -length / 2.0 + (i + 0.5) * length / planks
		var next := rng.randi_range(1, 6)
		_plank(kit, Vector3(rng.randf_range(-0.08, 0.08), -0.06, z), rng.randf_range(-0.03, 0.03), Vector2(3.4, length / planks - 0.07), ends, next)
		ends = next
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		var posts := maxi(int(length / 2.4), 3)
		for i in posts + 1:
			var z := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i) / posts)
			_pencil(kit, 1.75, [NAVY, BRASS, PLUM][(i + int(side > 0.0)) % 3], Vector3(side, -0.5, z))
			if i == posts:
				continue
			var next := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i + 1) / posts)
			for height: float in [0.8, 0.42]:
				_rope(kit, Vector3(side, height, z), Vector3(side, height, next), 0.16, IVORY)
	kit.node(root)

## A domino on its back, its long side across the way.
func _plank(kit: LevelKit, pos: Vector3, yaw: float, size: Vector2, one: int, two: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	kit.at(pos, turn).box(Vector3(size.x, 0.16, size.y), Vector3.ZERO, IVORY, 0.04).box(Vector3(0.05, 0.165, size.y * 0.84), Vector3.ZERO, INK, 0.002)
	for half in [[one, -1.0], [two, 1.0]]:
		kit.at(pos + turn * Vector3(size.x * 0.25 * half[1], 0, 0), turn * Basis(Vector3.RIGHT, -PI / 2.0))
		TableKit.pips(kit, half[0], size.y * 0.29, 0.085, 0.08, INK, 6)
	kit.at(Vector3.ZERO)

## A spinner from a game without dice.
func _pinwheel(pos: Vector3) -> void:
	var stand := _once("spin_stand", func():
		var kit := LevelKit.new()
		_foot(kit, 0.3)
		kit.post(0.05, 0.9, Vector3.ZERO, PINE, 6)
		kit.at(Vector3(0, 1.4, 0), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, -0.05, OAK], [0.6, -0.05, OAK], [0.6, 0.02, OAK], [0.55, 0.03, [NAVY, NAVY, NAVY, IVORY, IVORY, IVORY, PLUM, PLUM, PLUM, SKY, SKY, SKY, BRASS, BRASS, BRASS, IVORY, IVORY, IVORY]], [0.0, 0.03, IVORY]], 18)
		return kit.at(Vector3.ZERO).mesh())
	var arrow := _once("spin_arrow", func():
		var kit := LevelKit.new().box(Vector3(0.07, 0.6, 0.03), Vector3(0, 0.02, 0), INK, 0.01).ball(0.09, Vector3(0, 0, 0.03), BRASS, 8)
		kit.tri(Vector3(-0.14, 0.27, 0.0), Vector3(0.14, 0.27, 0.0), Vector3(0, 0.5, 0.0), INK, Vector3.BACK)
		return kit.mesh())
	var root := _front(pos, rng.randf_range(-0.4, 0.4))
	LevelKit.place(root, stand)
	realm.spin(LevelKit.place(root, arrow, Vector3(0, 1.4, 0.07)), Vector3.BACK, rng.randf_range(1.2, 2.8))

## Cards on a line, all around the great board.
func _garlands(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 1.95
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 1.95
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		_rope(kit, a, b, 0.7, IVORY, 0.03)
		var turn := Basis(Vector3.UP, atan2(-middle.x, -middle.z))
		for j in range(1, 7):
			var t := j / 7.0
			var p := a.lerp(b, t) + Vector3.DOWN * (0.7 * 4.0 * t * (1.0 - t) + 0.3)
			var color: Color = [NAVY, PLUM, FELT, INK][(i + j) % 4]
			kit.at(p, turn * Basis(Vector3.BACK, sin(j * 2.1) * 0.12)).box(Vector3(0.42, 0.6, 0.025), Vector3.ZERO, IVORY, 0.01).box(Vector3(0.2, 0.2, 0.04), Vector3.ZERO, color, 0.005)
			kit.at(Vector3.ZERO)
	kit.node(realm, island.center, LevelKit.tinted(true))

## The wooden edge of the great board, with brass corners.
func _frame(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var many := 40
	for i in many:
		var a := TAU * (i + 0.5) / many
		if absf(angle_difference(a, island.exits[0].angle)) < 0.17:
			continue
		var from := LevelPlan.rim(island, TAU * i / many, 0.992)
		var to := LevelPlan.rim(island, TAU * (i + 1) / many, 0.992)
		kit.at((from + to) / 2.0 + Vector3.UP * 0.1, Basis(Vector3.UP, atan2(to.x - from.x, to.z - from.z)))
		kit.box(Vector3(0.34, 0.56, from.distance_to(to) + 0.03), Vector3.ZERO, OAK, 0.04).box(Vector3(0.52, 0.1, from.distance_to(to) + 0.05), Vector3(0, 0.3, 0), OAK.lightened(0.16), 0.03)
		if i % 5 == 0:
			kit.at(from + Vector3.UP * 0.1).lathe([[0.3, -0.3, BRASS], [0.3, 0.4, BRASS], [0.22, 0.48, BRASS.lightened(0.2)], [0.0, 0.5, BRASS.lightened(0.2)]], 8)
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
			0: TableKit.card(kit, 0.8, Vector3(0, 0.05, 0), Basis(Vector3.RIGHT, -PI / 2.0 + 0.04), 0, PLUM)
			1:         # dominoes that wait for a push
				for k in 3:
					TableKit.domino(kit, 0.62, Vector3((k - 1) * 0.12, 0.31, 0.34 - k * 0.3), Basis(Vector3.UP, 0.2 * (k - 1)), 1 + k * 2, 4 - k)
			2: kit.lathe([[0.26, 0.0, BRASS], [0.26, 0.1, BRASS], [0.08, 0.14, IVORY], [0.2, 0.32, IVORY], [0.2, 0.36, IVORY], [0.04, 0.5, IVORY], [0.2, 0.64, IVORY], [0.2, 0.68, IVORY], [0.08, 0.84, IVORY], [0.26, 0.88, BRASS], [0.26, 0.98, BRASS], [0.0, 0.98, BRASS]], 12)
			3:         # a button that stands in for a pawn
				TableKit.sign_(kit, 3, 0.34, Vector3(0, 0.3, 0), Basis(Vector3.RIGHT, -0.35), SKY.darkened(0.1))
			4: _jigsaw(kit, Vector3(0, 0.34, 0), Basis(Vector3.RIGHT, -0.4), 0.55, FELT)
			5: _pencil(kit, 1.3, NAVY, Vector3(-0.6, 0.12, 0), Basis(Vector3.BACK, -PI / 2.0))
			_: TableKit.die(kit, 0.42, Vector3(0, 0.21, 0), Basis(Vector3.UP, 0.4) * TableKit.turn_up(4), SKY)
		return kit.mesh(LevelKit.tinted(true)))

## One piece of a jigsaw, `wide` across without its knobs, looking toward +Z.
func _jigsaw(kit: LevelKit, pos: Vector3, turn: Basis, wide: float, color: Color, knobs := [1, -1, 1, -1]) -> void:
	kit.at(pos, turn).box(Vector3(wide, wide, wide * 0.16), Vector3.ZERO, color, wide * 0.02)
	for side in 4:
		var out := Basis(Vector3.BACK, side * PI / 2.0) * Vector3(0, wide * 0.5, 0)
		if knobs[side] > 0:
			kit.at(pos + turn * out * 1.24, turn * Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, -wide * 0.08, color], [wide * 0.17, -wide * 0.08, color], [wide * 0.17, wide * 0.08, color.lightened(0.1)], [0.0, wide * 0.08, color.lightened(0.1)]], 10)
		elif knobs[side] < 0:
			kit.at(pos + turn * out * 0.76, turn).ball(wide * 0.15, Vector3(0, 0, wide * 0.07), INK, 9, Vector3(1, 1, 0.12))
	kit.at(Vector3.ZERO)

## The secret room: everything that was ever missing from a box, and the jigsaw's last piece.
func _drawer(island: Dictionary) -> void:
	_strays(island, 30)
	var spot := _find_room(island, [1.6, 1.3, 1.0])
	if spot.z == 0.0:
		return
	var root := _front(island.center + Vector3(spot.x, 0, spot.y), 0.1)
	var kit := LevelKit.new()
	kit.lathe([[0.95, 0.0, PLUM], [0.95, 0.16, BRASS], [0.9, 0.2, PLUM.lightened(0.1)], [0.62, 0.24, PLUM.lightened(0.1)], [0.6, 0.42, BRASS], [0.55, 0.46, IVORY], [0.0, 0.46, IVORY]], 16)
	_solid(kit, root)
	var piece := LevelKit.new()
	_jigsaw(piece, Vector3.ZERO, Basis.IDENTITY, 0.95, BRASS)
	var node := _solid(piece, root, Vector3(0, 1.45, 0))
	realm.spin(node, Vector3.UP, 0.8)
	realm.bob(node, 0.1)

## Cocoa and cookies. No crumbs on the board, please.
func _snacks(island: Dictionary) -> void:
	if _snack.z == 0.0:
		return
	var root := _front(island.center + Vector3(_snack.x, 0, _snack.y))
	var kit := LevelKit.new()
	_mug(kit, Vector3(-0.35, 0, -0.2), _snack.z * 0.5)
	for i in 3:
		_cookie(kit, Vector3(_snack.z * 0.62, 0.12 + i * 0.2, 0.35 + 0.05 * sin(i * 2.0)), 0.52)
	_solid(kit, root)

func _mug(kit: LevelKit, pos: Vector3, s: float) -> void:
	kit.lathe([[s * 1.5, 0.0, PINE.darkened(0.1)], [s * 1.5, 0.08, PINE], [0.0, 0.08, PINE]], 18, pos)
	kit.lathe([[s * 0.86, 0.08, NAVY], [s * 0.98, s * 0.3, NAVY], [s, s * 0.8, IVORY], [s, s * 1.05, NAVY], [s, s * 1.9, NAVY.lightened(0.2)], [s * 0.88, s * 1.92, NAVY.lightened(0.2)], [s * 0.86, s * 1.68, Color("8a5138")], [0.0, s * 1.7, Color("9a6044")]], 18, pos)
	for i in 4:
		kit.box(Vector3.ONE * s * 0.26, pos + LevelPlan.toward(i * 1.8) * s * 0.42 + Vector3.UP * s * 1.74, Color("fff6ea"), s * 0.07)
	var before := Vector3.INF
	for i in 8:
		var a := PI * i / 7.0
		var here := pos + Vector3(s * 0.94 + sin(a) * s * 0.6, s * 1.05 + cos(a) * s * 0.5, 0)
		if before != Vector3.INF:
			_rod(kit, before, here, s * 0.13, NAVY)
		before = here

func _cookie(kit: LevelKit, pos: Vector3, r: float) -> void:
	var dough := Color("dba868")
	kit.lathe([[r * 0.92, -0.08, dough.darkened(0.14)], [r, 0.0, dough], [r * 0.8, 0.09, dough.lightened(0.08)], [0.0, 0.12, dough.lightened(0.08)]], 13, pos)
	for i in 6:
		kit.ball(r * 0.13, pos + LevelPlan.toward(i * 2.4) * r * (0.25 + 0.1 * i) + Vector3.UP * 0.1, OAK, 5)

# --- Landmarks ------------------------------------------------------------------------------------------

## Dice go in at the top and come out at the gate. It has not once helped.
func _tower(kit: LevelKit) -> void:
	kit.box(Vector3(4.6, 0.3, 3.9), Vector3(0, 0.15, 0.3), OAK, 0.06).box(Vector3(4.1, 0.1, 3.3), Vector3(0, 0.3, 0.35), FELT, 0.02)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.25, 0.55, 3.9), Vector3(side * 2.2, 0.35, 0.3), PINE, 0.05)
	kit.box(Vector3(4.6, 0.55, 0.25), Vector3(0, 0.35, 2.15), PINE, 0.05)
	kit.box(Vector3(2.5, 4.1, 2.0), Vector3(0, 2.3, -0.9), PINE, 0.08)
	for y: float in [1.95, 3.3]:
		kit.box(Vector3(2.62, 0.16, 2.12), Vector3(0, y, -0.9), OAK, 0.03)
	kit.box(Vector3(2.8, 0.3, 2.3), Vector3(0, 4.4, -0.9), OAK, 0.05)
	for x in 4:
		for z: float in [0.0, 1.0]:
			kit.box(Vector3(0.44, 0.45, 0.4), Vector3((x - 1.5) * 0.76, 4.72, -1.85 + z * 1.9), PINE.lightened(0.08), 0.05)
	# The gate, a ramp, and windows shaped like our signs.
	kit.box(Vector3(1.6, 1.35, 0.1), Vector3(0, 1.05, 0.1), INK, 0.02)
	kit.at(Vector3(0, 0.62, 0.55), Basis(Vector3.RIGHT, 0.5)).box(Vector3(1.55, 0.1, 1.3), Vector3.ZERO, PLUM, 0.03)
	kit.at(Vector3.ZERO)
	for i in 3:
		TableKit.sign_(kit, i, 0.3, Vector3((i - 1) * 0.8, 2.65, 0.12), Basis.IDENTITY, INK)
	TableKit.sign_(kit, 1, 0.42, Vector3(0, 3.82, 0.12), Basis.IDENTITY, BRASS)
	TableKit.die(kit, 0.75, Vector3(-1.1, 0.72, 1.25), Basis(Vector3.UP, 0.5) * TableKit.turn_up(1), IVORY)
	TableKit.die(kit, 0.75, Vector3(0.9, 0.72, 1.45), Basis(Vector3.UP, -0.3) * TableKit.turn_up(2), NAVY, IVORY)
	TableKit.die(kit, 0.7, Vector3(0.2, 4.95, -0.9), Basis(Vector3(1, 0, 1).normalized(), 0.6), SKY)

func _mark_dicetower(pos: Vector3) -> void:
	var root := _front(pos, 0.2)
	var kit := LevelKit.new()
	_tower(kit)
	_solid(kit, root)
	var key := Toy.wind_up_key(GOLD)
	key.scale = Vector3.ONE * 2.4
	key.position = Vector3(-1.45, 2.6, -0.9)
	key.rotation.y = -PI / 2.0
	root.add_child(key)
	realm.spin(key, Vector3.BACK, 0.8)

## Three storeys, held up by nobody breathing.
func _mark_cards(pos: Vector3) -> void:
	var root := _front(pos, 0.62)
	var kit := LevelKit.new()
	var wide := 1.12
	var tall := wide * 1.45
	var lean := 0.36
	var rise := tall * cos(lean) + 0.05
	var step := tall * sin(lean) * 2.0
	var backs := [NAVY, PLUM, FELT]
	for row in 3:
		var many := 3 - row
		for i in many:
			var x := (i - (many - 1) / 2.0) * step
			for side: float in [-1.0, 1.0]:
				var turn := Basis(Vector3.BACK, side * lean) * Basis(Vector3.UP, side * PI / 2.0)
				TableKit.card(kit, wide * 1.4, Vector3(x + side * step * 0.25, row * rise + tall * cos(lean) * 0.5, 0), turn * Basis.from_scale(Vector3(1, 0.72, 1)), i + row, INK if (i + row) % 2 else PLUM, backs[(i + row) % 3])
			if i < many - 1:
				kit.box(Vector3(tall * 0.98, 0.045, wide * 1.36), Vector3(x + step * 0.5, (row + 1) * rise - 0.02, 0), IVORY, 0.01)
	TableKit.card(kit, 1.2, Vector3(2.3, 0.05, 1.3), Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -PI / 2.0), 3, NAVY)
	_solid(kit, root)

## Everything fits in here. Or used to, before somebody took it out.
func _mark_box(pos: Vector3) -> void:
	var root := _front(pos, 0.25)
	var kit := LevelKit.new()
	for wall in [[Vector3(4.0, 1.2, 0.16), Vector3(0, 0.6, 1.3)], [Vector3(4.0, 1.2, 0.16), Vector3(0, 0.6, -1.3)], [Vector3(0.16, 1.2, 2.7), Vector3(-1.95, 0.6, 0)], [Vector3(0.16, 1.2, 2.7), Vector3(1.95, 0.6, 0)]]:
		kit.box(wall[0], wall[1], NAVY, 0.03)
	kit.box(Vector3(3.8, 0.6, 2.5), Vector3(0, 0.3, 0), IVORY.darkened(0.1), 0.02)
	for i in 5:
		TableKit.sign_(kit, i, 0.3, Vector3((i - 2) * 0.72, 0.6, 1.39), Basis.IDENTITY, [BRASS, IVORY][i % 2])
	TableKit.pawn(kit, 1.9, PLUM, Vector3(-1.3, 0.55, 0.2))
	TableKit.pawn(kit, 1.6, BRASS, Vector3(-0.55, 0.55, 0.65))
	TableKit.die(kit, 0.95, Vector3(0.45, 1.2, 0.55), Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.4), IVORY)
	for i in 4:
		TableKit.card(kit, 0.95, Vector3(1.05 + i * 0.16, 1.35 + i * 0.04, 0.1 - i * 0.12), Basis(Vector3.BACK, 0.25 - i * 0.22), i, INK if i % 2 else PLUM)
	# The lid leans on the back and has a picture of a much better game.
	var lid := Basis(Vector3.RIGHT, -0.32)
	var at := Vector3(0, 1.95, -1.95)
	kit.at(at, lid).box(Vector3(4.3, 3.0, 0.5), Vector3.ZERO, NAVY.lightened(0.08), 0.05).box(Vector3(3.9, 2.6, 0.06), Vector3(0, 0, 0.26), PLUM.darkened(0.1), 0.01)
	kit.ball(0.75, Vector3(1.15, 0.1, 0.27), BRASS, 16, Vector3(1, 1, 0.06))
	kit.at(at + lid * Vector3(0, -1.05, 0.3), lid).box(Vector3(3.9, 0.5, 0.04), Vector3.ZERO, FELT, 0.01)
	kit.at(Vector3.ZERO)
	_solid(kit, root)
	_letters(root, tr("GAME\nNIGHT"), 0.72, at + lid * Vector3(-0.75, 0.2, 0.34), IVORY, lid)

## An hourglass that takes a year for an hour.
func _hourglass(kit: LevelKit, glass: LevelKit) -> void:
	for y: float in [0.0, 4.3]:
		kit.lathe([[1.35, y, OAK], [1.42, y + 0.1, PINE], [1.42, y + 0.28, PINE], [1.3, y + 0.4, OAK], [0.0, y + 0.4, OAK]], 18)
	for i in 4:
		var foot := LevelPlan.toward(PI / 4.0 + i * PI / 2.0) * 1.2
		kit.lathe([[0.13, 0.35, BRASS], [0.09, 0.7, PINE], [0.13, 2.3, BRASS], [0.13, 2.45, PINE], [0.09, 4.0, BRASS], [0.13, 4.35, BRASS]], 8, foot)
	var sand := Color("e8c4e0")
	kit.lathe([[0.95, 0.42, sand.darkened(0.08)], [0.9, 0.8, sand], [0.0, 1.45, sand.lightened(0.1)]], 14)
	kit.lathe([[0.05, 1.3, sand], [0.05, 2.35, sand], [0.75, 3.3, sand], [0.8, 3.45, sand.lightened(0.1)], [0.0, 3.25, sand.lightened(0.1)]], 14)
	glass.lathe([[1.0, 0.42, Color.WHITE], [1.03, 1.2, Color.WHITE], [0.7, 1.9, Color.WHITE], [0.12, 2.35, Color.WHITE], [0.7, 2.8, Color.WHITE], [1.03, 3.5, Color.WHITE], [1.0, 4.3, Color.WHITE]], 18)

func _mark_glass(pos: Vector3) -> void:
	var root := _front(pos)
	var kit := LevelKit.new()
	var glass := LevelKit.new()
	_hourglass(kit, glass)
	_solid(kit, root)
	var pane := glass.node(root, Vector3.ZERO, Toy.shared_flat(Color("bfe8f4", 0.26)))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A miniature that somebody will finish next weekend. The left half has been done for years.
func _dragon(kit: LevelKit) -> void:
	var skin := Color("3f9a8c")
	var belly := Color("f0dca0")
	var done := func(x: float, paint: Color) -> Color: return paint if x < 0.02 else PRIMER.lightened(paint.get_luminance() * 0.35 - 0.12)
	_foot(kit, 2.5, Vector3.ZERO, Color("6f8a5a"))
	for side: float in [-1.0, 1.0]:
		var x := side * 0.42
		kit.ball(0.85, Vector3(x, 1.75, -0.2), done.call(side, skin), 12, Vector3(0.85, 1.15, 1.05))
		kit.ball(0.62, Vector3(side * 0.28, 1.55, 0.42), done.call(side, belly), 10, Vector3(0.75, 1.25, 0.6))
		kit.ball(0.55, Vector3(side * 0.85, 0.95, 0.1), done.call(side, skin.darkened(0.08)), 10, Vector3(0.8, 1.0, 1.15))
		kit.ball(0.36, Vector3(side * 0.95, 0.62, 0.7), done.call(side, skin), 9, Vector3(1.0, 0.55, 1.4))
		for claw in 3:
			kit.ball(0.09, Vector3(side * 0.95 + (claw - 1) * 0.2, 0.55, 1.18), done.call(side, IVORY), 6)
		# Neck and head, one half each.
		for i in 5:
			kit.ball(0.42 - i * 0.03, Vector3(side * 0.16, 2.6 + i * 0.32, 0.25 + sin(i * 0.8) * 0.22), done.call(side, skin.lightened(0.02 * i)), 9)
		kit.ball(0.6, Vector3(side * 0.2, 4.25, 0.6), done.call(side, skin.lightened(0.06)), 12, Vector3(0.8, 0.85, 1.1))
		kit.ball(0.36, Vector3(side * 0.16, 4.05, 1.2), done.call(side, skin.lightened(0.14)), 9, Vector3(0.85, 0.7, 1.0))
		kit.ball(0.15, Vector3(side * 0.42, 4.45, 1.06), done.call(side, Color.WHITE), 8).ball(0.075, Vector3(side * 0.45, 4.45, 1.18), INK if side < 0.0 else PRIMER.darkened(0.25), 6)
		kit.at(Vector3(side * 0.36, 4.7, 0.35), Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, -side * 0.3)).lathe([[0.14, 0.0, done.call(side, BRASS)], [0.0, 0.75, done.call(side, BRASS)]], 7)
		# Wings: three fingers with cloth between them.
		kit.at(Vector3.ZERO)
		var root := Vector3(side * 0.6, 2.5, -0.55)
		var tips := [Vector3(side * 1.5, 4.5, -0.9), Vector3(side * 2.6, 3.7, -1.0), Vector3(side * 2.45, 2.4, -0.9)]
		for i in 3:
			_rod(kit, root, tips[i], 0.075, done.call(side, skin))
			if i < 2:
				var dip: Vector3 = (tips[i] + tips[i + 1]) * 0.5 + (root - tips[i]) * 0.14
				for tri in [[tips[i], dip], [dip, tips[i + 1]]]:
					for face: float in [-1.0, 1.0]:
						kit.tri(root + Vector3(0, 0, face * 0.02), tri[0] + Vector3(0, 0, face * 0.02), tri[1] + Vector3(0, 0, face * 0.02), done.call(side, PLUM.lightened(0.1 * i)), Vector3(0, 0, face))
	for i in 8:         # the tail curls to the side that is done
		var a := i * 0.28
		kit.ball(0.42 - i * 0.045, Vector3(-sin(a) * 1.7, 0.75 - i * 0.03, -1.3 + (1.0 - cos(a)) * 1.5), skin.darkened(0.02 * i), 8)

func _mark_dragon(pos: Vector3) -> void:
	var root := _front(pos, 0.1)
	var kit := LevelKit.new()
	_dragon(kit)
	# The brush, and two pots of paint that have surely dried up.
	var brush := Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, -PI / 2.0 + 0.06)
	kit.at(Vector3(0.6, 0.2, 2.65), brush).lathe([[0.05, 0.0, NAVY], [0.1, 0.8, NAVY], [0.09, 1.5, BRASS], [0.12, 1.75, OAK], [0.13, 1.9, SKY], [0.0, 2.3, SKY]], 9)
	kit.at(Vector3.ZERO)
	for pot in [[Vector3(-2.1, 0, 1.9), Color("3f9a8c")], [Vector3(-1.45, 0, 2.45), PLUM]]:
		kit.lathe([[0.3, 0.0, IVORY], [0.32, 0.4, IVORY], [0.34, 0.42, pot[1]], [0.34, 0.5, pot[1]], [0.27, 0.5, pot[1]], [0.0, 0.47, pot[1].lightened(0.1)]], 12, pot[0])
	_solid(kit, root)

## The score, as written down by the winner.
func _mark_scores(pos: Vector3) -> void:
	var root := _front(pos, 0.1)
	var kit := LevelKit.new()
	var lean := Basis(Vector3.RIGHT, -0.22)
	var at := Vector3(0, 2.0, 0)
	for i in 3:
		kit.at(at + lean * Vector3(0.05 * i - 0.05, 0.03 * i, -0.09 * i), lean * Basis(Vector3.BACK, 0.02 * i)).box(Vector3(3.0, 3.8, 0.08), Vector3.ZERO, IVORY.darkened(0.05 * i), 0.01)
	kit.at(at + lean * Vector3(0, 0, -0.34), lean).box(Vector3(3.2, 4.0, 0.2), Vector3.ZERO, NAVY, 0.04)
	for i in 9:
		kit.at(at + lean * Vector3((i - 4) * 0.33, 1.92, 0), lean * Basis(Vector3.BACK, PI / 2.0)).lathe([[0.11, -0.03, BRASS], [0.11, 0.03, BRASS]], 8)
	for i in 6:
		kit.at(at + lean * Vector3(0, 0.95 - i * 0.48, 0.045), lean).box(Vector3(2.7, 0.02, 0.012), Vector3.ZERO, SKY, 0.002)
	kit.at(at + lean * Vector3(0.25, -0.2, 0.045), lean).box(Vector3(0.03, 3.0, 0.012), Vector3.ZERO, Color("c890b8"), 0.002)
	# A prop behind it, a rubber, and the pencil that did it.
	kit.at(Vector3(0, 1.4, -1.2), Basis(Vector3.RIGHT, 0.36)).box(Vector3(0.5, 3.0, 0.2), Vector3.ZERO, PINE, 0.05)
	kit.at(Vector3(-1.7, 0.2, 1.3), Basis(Vector3.UP, 0.5)).box(Vector3(0.9, 0.4, 0.5), Vector3.ZERO, Color("e8a0b8"), 0.08).box(Vector3(0.5, 0.43, 0.53), Vector3(0.2, 0, 0), SKY, 0.02)
	kit.at(Vector3.ZERO)
	_solid(kit, root)
	var pencil := LevelKit.new()
	_pencil(pencil, 1.6, BRASS, Vector3.ZERO)
	var stick := _solid(pencil, root, Vector3(2.15, 0, 0.5))
	stick.scale = Vector3.ONE * 2.6
	stick.rotation.z = -0.14
	_letters(root, "Tic", 0.52, at + lean * Vector3(-0.75, 1.3, 0.07), INK, lean)
	_letters(root, tr("You"), 0.52, at + lean * Vector3(0.9, 1.3, 0.07), INK, lean)
	for i in 3:
		_letters(root, ["12", "19", "41"][i], 0.42, at + lean * Vector3(-0.75, 0.7 - i * 0.48, 0.07), PLUM if i == 2 else INK, lean)
		_letters(root, ["15", "24", "40"][i], 0.42, at + lean * Vector3(0.9, 0.7 - i * 0.48, 0.07), INK, lean)
	_letters(root, tr("(Tic counted)"), 0.34, at + lean * Vector3(0, -1.32, 0.07), PLUM, lean)

## A thousand pieces, and one hole. The missing one is not under the sofa.
func _mark_puzzle(pos: Vector3) -> void:
	var root := _front(pos, 0.15)
	var kit := LevelKit.new()
	var s := 1.02
	var paint := func(x: int, y: int) -> Color:
		if y == 0: return MOSS
		if y == 1: return MOSS.lightened(0.18) if x % 2 else FELT.lightened(0.14)
		return Color("ffd98a") if x == 3 and y == 3 else SKY.lightened(0.1 * (x % 2))
	kit.box(Vector3(5.0, 0.35, 1.3), Vector3(0, 0.17, 0), OAK, 0.06)
	for x in 4:
		for y in 4:
			if x == 1 and y == 2:
				kit.box(Vector3(s * 0.98, s * 0.98, 0.06), Vector3((x - 1.5) * s, 0.86 + y * s, -0.08), INK, 0.01)
				continue
			_jigsaw(kit, Vector3((x - 1.5) * s, 0.86 + y * s, 0), Basis.IDENTITY, s * 0.97, paint.call(x, y), [1 if y < 3 and not (x == 1 and y == 1) else 0, 0, 0, 1 if x < 3 and not (x == 0 and y == 2) else 0])
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 1.5, 1.2, -0.62), Basis(Vector3.RIGHT, 0.3)).box(Vector3(0.24, 2.6, 0.16), Vector3.ZERO, PINE, 0.04)
	kit.at(Vector3.ZERO)
	for i in 3:
		_jigsaw(kit, Vector3(1.9 - i * 1.5, 0.08, 1.35 + 0.25 * (i % 2)), Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, -PI / 2.0), 0.6, [PLUM, SKY, MOSS][i])
	_solid(kit, root)

# --- The island in the globe ---------------------------------------------------------------------------------

## The dice tower, a die, a pawn and a hand of cards: recognised even at the size of a snow globe.
func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	var tower := LevelKit.new()
	_tower(tower)
	_solid(tower, root, Vector3(-0.8, 0, -1.8)).scale = Vector3.ONE * 1.3
	var things := LevelKit.new()
	TableKit.die(things, 2.6, Vector3(5.4, 1.3, 1.6), Basis(Vector3.UP, 0.35) * TableKit.turn_up(5), IVORY)
	TableKit.pawn(things, 4.2, PLUM, Vector3(-5.8, 0, 2.6), 16)
	TableKit.pawn(things, 3.2, BRASS, Vector3(-3.7, 0, 4.8), 16)
	_solid(things, root)
	for info in [[2, NAVY, Vector3(5.4, 0, -4.2), 7.4], [0, MOSS, Vector3(-6.4, 0, -3.4), 7.0], [0, MOSS, Vector3(-3.8, 0, -7.0), 6.0], [1, NAVY, Vector3(2.4, 0, 6.2), 4.4]]:
		var node := LevelKit.place(root, _tree_mesh(info[0], info[1]), info[2])
		node.scale = Vector3.ONE * info[3]

# --- Far away ---------------------------------------------------------------------------------------------------

func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.4)
	var top := Color(colors.grass)
	var rock: Array = realm.plan.world.ground.rock
	var kit := LevelKit.new()
	kit.lathe([[0.1, -size * 1.7, Color(rock[2])], [size * 0.45, -size * 1.1, Color(rock[1])], [size * 0.8, -size * 0.5, Color(colors.soil[0])],
		[size * 0.97, -0.3, Color(colors.lip)], [size, 0.0, top], [0.0, 0.0, top]], 11)
	match rng.randi() % 4:
		0:
			TableKit.die(kit, size * 0.6, Vector3(-size * 0.25, size * 0.3, 0), Basis(Vector3.UP, 0.4) * TableKit.turn_up(rng.randi_range(1, 6)), IVORY)
			TableKit.pawn(kit, size * 0.75, PLUM, Vector3(size * 0.4, 0, size * 0.25))
		1: _mug(kit, Vector3.ZERO, size * 0.34)
		2:
			for i in 6:
				var a := (i - 2.5) * 0.36
				TableKit.domino(kit, size * 0.45, Vector3(sin(a) * size * 0.6, size * 0.225, size * 0.9 - cos(a) * size * 0.75), Basis(Vector3.UP, PI / 2.0 - a), 1 + i, 6 - i)
		_:
			for i in 2:
				TableKit.pawn(kit, size * (0.9 - i * 0.2), [NAVY, BRASS][i], Vector3((i - 0.5) * size * 0.7, 0, size * 0.1 * i))
	kit.node(root)
	for i in rng.randi_range(1, 2):
		var a := PI * 0.75 + i * 1.3 + rng.randf() * 0.4      # behind, so the toys stay in view
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(sin(a), 0, cos(a)) * size * 0.65)
		node.scale = Vector3.ONE * rng.randf_range(2.0, 3.0)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
