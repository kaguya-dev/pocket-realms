class_name CircusKit
## Colours and shapes that the Wind-Up Circus shares: striped cloth, stars, light bulbs, juggling clubs. Made with a
## LevelKit; TableKit.pour() puts one into a HauntedKit, so islands and toys use the same pieces.

const RED := Color("dc4640")
const CREAM := Color("fff0d4")
const GOLD := Color("f5b83c")
const NAVY := Color("33458f")
const TEAL := Color("2ca59c")
const PINK := Color("f083ab")
const WINE := Color("8c2f4b")
const WOOD := Color("bd7c48")
const DARK := Color("5f3042")
const BULB := Color("ffe6a0")
const INK := HauntedKit.INK
const PARTY := [RED, GOLD, TEAL, PINK, NAVY]

## Two colours in turn around a lathe with this many sides; every stripe is `wide` sides broad.
static func stripes(one: Color, two: Color, sides: int, wide := 2) -> Array:
	var out := []
	for i in sides: out.append(one if (i / wide) % 2 == 0 else two)
	return out

## A five-pointed star that looks toward +Z, thick enough to be seen from above.
static func star(kit: LevelKit, r: float, pos: Vector3, turn: Basis, color: Color, thick := 0.22) -> LevelKit:
	kit.at(pos, turn)
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var one := Vector3(sin(a), cos(a), 0) * r * (1.0 if i % 2 == 0 else 0.5)
		var two := Vector3(sin(b), cos(b), 0) * r * (0.5 if i % 2 == 0 else 1.0)
		var deep := Vector3.BACK * r * thick * 0.5
		kit.tri(deep * 1.6, one + deep, two + deep, color.lightened(0.1), Vector3.BACK)
		kit.tri(-deep * 1.6, one - deep, two - deep, color, Vector3.FORWARD)
		kit.quad(one - deep, two - deep, two + deep, one + deep, color.darkened(0.12), one + two)
	return kit.at(Vector3.ZERO)

## A round tent roof with scalloped edge: `foot` is the height of the edge.
static func roof(kit: LevelKit, r: float, foot: float, tall: float, one: Color, two: Color, pos := Vector3.ZERO, sides := 16, wide := 2) -> LevelKit:
	var cloth := stripes(one, two, sides, wide)
	kit.lathe([[r, foot, cloth], [r * 0.52, foot + tall * 0.36, cloth], [r * 0.2, foot + tall * 0.74, cloth], [0.0, foot + tall, cloth]], sides, pos)
	for i in sides / wide:         # the cloth hangs down in tongues
		var a := TAU * (i + 0.5) * wide / sides
		var half := PI * wide / sides
		var color: Color = [two, one][i % 2]
		var from := LevelPlan.toward(a - half) * r + Vector3.UP * foot
		var to := LevelPlan.toward(a + half) * r + Vector3.UP * foot
		var out := LevelPlan.toward(a)
		var low := (from + to) * 0.5 + Vector3.DOWN * r * 0.2 + out * r * 0.02
		kit.at(pos).tri(from, to, low, color, out)
		kit.tri(from, to, low, color.darkened(0.2), -out)
	return kit.at(Vector3.ZERO)

## A pennant that blows toward +X.
static func pennant(kit: LevelKit, tall: float, color: Color, pos: Vector3, size := 1.0) -> LevelKit:
	kit.at(Vector3.ZERO).post(0.045 * size, tall, pos, CREAM, 6).ball(0.09 * size, pos + Vector3.UP * tall, GOLD, 7)
	var top := pos + Vector3.UP * (tall - 0.08 * size)
	for face: float in [-1.0, 1.0]:
		kit.tri(top, top + Vector3.DOWN * 0.46 * size, top + Vector3(0.8, -0.23, 0.05) * size, color, Vector3(0, 0, face))
	return kit

## A juggling club, standing on its handle's knob, `tall` high.
static func club(kit: LevelKit, tall: float, color: Color, pos := Vector3.ZERO, turn := Basis.IDENTITY, sides := 9) -> LevelKit:
	var t := tall
	kit.at(pos, turn).lathe([[0.0, 0.0, CREAM], [t * 0.055, t * 0.02, CREAM], [t * 0.05, t * 0.07, color], [t * 0.032, t * 0.12, CREAM], [t * 0.045, t * 0.42, color], [t * 0.11, t * 0.62, CREAM], [t * 0.125, t * 0.72, color], [t * 0.1, t * 0.9, color], [t * 0.05, t * 0.98, color.lightened(0.12)], [0.0, t, color.lightened(0.12)]], sides)
	return kit.at(Vector3.ZERO)

## A ball with a band around its middle and a star on two sides.
static func play_ball(kit: LevelKit, r: float, pos: Vector3, one: Color, two: Color, sides := 14) -> LevelKit:
	var rows := []
	for i in 9:
		var a := PI * i / 8.0 - PI / 2.0
		rows.append([cos(a) * r, sin(a) * r, stripes(one, two, sides, sides / 6 if sides % 6 == 0 else 2)])
	return kit.at(Vector3.ZERO).lathe(rows, sides, pos)

## The low round block that animals stand on.
static func pedestal(kit: LevelKit, r: float, tall: float, pos: Vector3, one: Color, two := CREAM, sides := 16) -> LevelKit:
	return kit.at(Vector3.ZERO).lathe([[r, 0.0, GOLD], [r, tall * 0.12, stripes(one, two, sides)], [r * 0.82, tall * 0.84, GOLD], [r * 0.9, tall * 0.86, GOLD], [r * 0.9, tall, one.lightened(0.12)], [0.0, tall, one.lightened(0.12)]], sides, pos)

## Bulbs in a row from here to there.
static func bulbs(kit: LevelKit, from: Vector3, to: Vector3, many: int, r: float) -> LevelKit:
	for i in many:
		kit.ball(r, from.lerp(to, float(i) / maxi(many - 1, 1)), BULB if i % 2 else Color("fffbe6"), 6)
	return kit

## A paper bucket that is far too full of popcorn. `wide` across the top.
static func popcorn(kit: LevelKit, wide: float, tall: float, pos := Vector3.ZERO, sides := 12) -> LevelKit:
	var paper := stripes(RED, CREAM, sides, 1)
	kit.at(Vector3.ZERO).lathe([[wide * 0.34, 0.0, paper], [wide * 0.5, tall, paper], [wide * 0.44, tall, CREAM], [0.0, tall * 0.94, CREAM]], sides, pos)
	for i in 9:
		var a := i * 2.4
		var out := wide * (0.08 + 0.035 * i)
		corn(kit, wide * 0.15, pos + Vector3(sin(a) * out, tall + wide * (0.22 - 0.02 * i), cos(a) * out))
	return kit

## One piece of popcorn: three soft puffs and a brown spot.
static func corn(kit: LevelKit, r: float, pos: Vector3) -> LevelKit:
	for i in 3:
		kit.ball(r * 0.72, pos + LevelPlan.toward(i * TAU / 3.0 + pos.x * 9.0) * r * 0.45 + Vector3.UP * r * 0.12 * i, Color("fff3cf") if i else Color("ffe39a"), 6)
	return kit

## Rounds the light over balls and lathes, so that nothing handmade shows its corners; the edges of boxes stay.
static func soft(kit: LevelKit) -> LevelKit:
	var spots := {}
	var flat: PackedVector3Array = kit._normals
	for i in flat.size():
		var at := Vector3i((kit._verts[i] * 500.0).round())
		if spots.has(at): spots[at].append(i)
		else: spots[at] = PackedInt32Array([i])
	var out := flat.duplicate()
	for here: PackedInt32Array in spots.values():
		for i in here:
			var sum := Vector3.ZERO
			for k in here:
				if flat[i].dot(flat[k]) > 0.72: sum += flat[k]
			out[i] = sum.normalized()
	kit._normals = out
	return kit

static func toy(from: LevelKit) -> Mesh: return TableKit.pour(from, HauntedKit.new()).mesh()

## A tomato that has seen better days; 0.5 m wide, for throwing.
static func tomato() -> Mesh:
	return HauntedKit.once("c_tomato", func():
		var kit := HauntedKit.new().ball(0.27, Color("e2402f"), Vector3.ZERO, Vector3(1.05, 0.88, 1.05))
		for i in 5:
			var a := TAU * i / 5.0
			kit.ball(0.07, Color("4f9a45"), Vector3(sin(a) * 0.11, 0.235, cos(a) * 0.11), Vector3(0.7, 0.35, 1.5), Vector3(0, a, 0))
		return kit.tube(0.03, 0.02, 0.12, Color("3d7a3c"), Vector3(0, 0.28, 0)).mesh())

## What is left where one has landed.
static func splat() -> Mesh:
	return HauntedKit.once("c_splat", func():
		var kit := HauntedKit.new().ball(0.6, Color("e2402f"), Vector3.ZERO, Vector3(1, 0.1, 1))
		for i in 8:
			var a := i * 0.83
			kit.ball(0.2 - 0.012 * i, Color("e2402f") if i % 3 else Color("ff8a5c"), Vector3(sin(a) * (0.6 + 0.05 * i), 0.0, cos(a) * (0.6 + 0.04 * i)), Vector3(1.2, 0.22, 1))
		return kit.mesh())

## A big juggling ball, 1 m wide.
static func ball_of(color: Color) -> Mesh:
	return HauntedKit.once("c_ball_" + color.to_html(false), func(): return toy(play_ball(LevelKit.new(), 0.5, Vector3.ZERO, color, CREAM, 18)))

## A heap of props, 1 m across at scale 1: what is left of a boss, and somebody small is underneath.
static func heap() -> Mesh:
	return HauntedKit.once("c_heap", func():
		var kit := LevelKit.new()
		for i in 6:
			var a := i * TAU / 6.0
			play_ball(kit, 0.3, Vector3(sin(a) * 0.62, 0.24, cos(a) * 0.62), PARTY[i % 5], CREAM, 12)
		for i in 5:
			var a := i * TAU / 5.0 + 0.4
			club(kit, 1.0, PARTY[(i + 2) % 5], Vector3(sin(a) * 0.2, 0.32, cos(a) * 0.2), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 1.0 + 0.12 * i))
		for i in 7:
			var a := i * 2.1
			star(kit, 0.2, Vector3(sin(a) * 0.95, 0.06, cos(a) * 0.95), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI / 2.0), GOLD if i % 2 else PINK)
		return toy(kit.ball(0.45, Vector3(0, 0.32, 0), WINE, 12, Vector3(1.1, 0.8, 1.1))))
