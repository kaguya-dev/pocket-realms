class_name TableKit
## Colours and shapes that the toys of Dicey Heights share: dice, pawns, cards, dominoes. They are made
## with a LevelKit; pour() puts one into a HauntedKit, so islands and toys use the same pieces.

const IVORY := Color("fff2d8")
const FELT := Color("4b9270")
const NAVY := Color("3f5f94")
const PLUM := Color("8a4a86")
const BRASS := Color("e8b04a")
const WOOD := Color("c98a56")
const DARK := Color("6b3f30")
const SKY := Color("7fc4d8")
const INK := HauntedKit.INK

## Where the pips of each number sit, in thirds of a side.
const PIPS := [[], [[0, 0]], [[-1, 1], [1, -1]], [[-1, 1], [0, 0], [1, -1]], [[-1, -1], [-1, 1], [1, -1], [1, 1]],
	[[-1, -1], [-1, 1], [0, 0], [1, -1], [1, 1]], [[-1, -1], [-1, 0], [-1, 1], [1, -1], [1, 0], [1, 1]]]

## Turns a die so that this number is on top. Opposite sides always make seven.
static func turn_up(number: int) -> Basis:
	match number:
		2: return Basis(Vector3.RIGHT, -PI / 2.0)
		3: return Basis(Vector3.BACK, PI / 2.0)
		4: return Basis(Vector3.BACK, -PI / 2.0)
		5: return Basis(Vector3.RIGHT, PI / 2.0)
		6: return Basis(Vector3.RIGHT, PI)
	return Basis.IDENTITY

## A die with soft edges; `pos` is its middle.
static func die(kit: LevelKit, size: float, pos: Vector3, turn := Basis.IDENTITY, color := IVORY, ink := INK, sides := 8) -> LevelKit:
	kit.at(pos, turn).box(Vector3.ONE * size, Vector3.ZERO, color, size * 0.11)
	for number in range(1, 7):
		var face := turn * turn_up(number).inverse() * Basis(Vector3.RIGHT, -PI / 2.0)
		kit.at(pos, face)
		pips(kit, number, size * 0.27, size * (0.13 if number == 1 else 0.092), size * 0.5, ink, sides)
	return kit.at(Vector3.ZERO)

## The dots of one number, looking toward +Z from the place the kit is at.
static func pips(kit: LevelKit, number: int, apart: float, r: float, z: float, ink: Color, sides := 8) -> void:
	for spot in PIPS[number]:
		kit.ball(r, Vector3(spot[0] * apart, spot[1] * apart, z), ink, sides, Vector3(1, 1, 0.22))

## A pawn like the ones from any old box of games: a foot, a waist, a collar and a round head.
static func pawn(kit: LevelKit, tall: float, color: Color, pos := Vector3.ZERO, sides := 12) -> LevelKit:
	var t := tall
	var light := color.lightened(0.14)
	kit.lathe([[t * 0.27, 0.0, color.darkened(0.1)], [t * 0.29, t * 0.05, light], [t * 0.26, t * 0.11, color], [t * 0.17, t * 0.24, color], [t * 0.1, t * 0.48, color], [t * 0.095, t * 0.58, light], [t * 0.18, t * 0.61, light], [t * 0.17, t * 0.66, color], [t * 0.09, t * 0.68, color]], sides, pos)
	return kit.ball(t * 0.18, pos + Vector3.UP * t * 0.82, light, sides)

## A domino standing on its short side; +Z shows the numbers.
static func domino(kit: LevelKit, tall: float, pos: Vector3, turn: Basis, high: int, low: int, color := IVORY) -> LevelKit:
	kit.at(pos, turn).box(Vector3(tall * 0.5, tall, tall * 0.15), Vector3.ZERO, color, tall * 0.035)
	kit.box(Vector3(tall * 0.42, tall * 0.02, tall * 0.165), Vector3.ZERO, INK, 0.002)
	for half in [[high, 1.0], [low, -1.0]]:
		kit.at(pos + turn * Vector3(0, tall * 0.25 * half[1], 0), turn)
		pips(kit, half[0], tall * 0.135, tall * 0.042, tall * 0.075, INK, 6)
	return kit.at(Vector3.ZERO)

## A card, `wide` across and 1.45 times as tall, looking toward +Z with a sign, and a pattern behind.
static func card(kit: LevelKit, wide: float, pos: Vector3, turn: Basis, suit: int, color: Color, back := NAVY) -> LevelKit:
	var tall := wide * 1.45
	var thick := wide * 0.035
	kit.at(pos, turn).box(Vector3(wide, tall, thick), Vector3.ZERO, IVORY, thick * 0.4)
	kit.box(Vector3(wide * 0.84, tall * 0.88, thick), Vector3(0, 0, -thick * 0.3), back, thick * 0.3)
	kit.at(pos + turn * Vector3(0, 0, -thick * 0.8), turn * Basis(Vector3.BACK, PI / 4.0)).box(Vector3(wide * 0.36, wide * 0.36, thick * 0.4), Vector3.ZERO, BRASS, thick * 0.1)
	sign_(kit, suit, wide * 0.27, pos + turn * Vector3(0, 0, thick * 0.55), turn, color)
	for corner: float in [-1.0, 1.0] if wide > 0.65 else []:      # too small to be seen on the others
		sign_(kit, suit, wide * 0.09, pos + turn * Vector3(corner * wide * 0.35, -corner * tall * 0.38, thick * 0.55), turn * Basis(Vector3.BACK, PI if corner > 0.0 else 0.0), color)
	return kit.at(Vector3.ZERO)

## The four signs on our cards: a key, a star, a cog and a button. They look toward +Z.
static func sign_(kit: LevelKit, suit: int, r: float, pos: Vector3, turn: Basis, color: Color) -> void:
	var flat := Vector3(1, 1, 0.12)
	kit.at(pos, turn)
	match suit % 4:
		0:
			for side: float in [-1.0, 1.0]:
				kit.ball(r * 0.46, Vector3(side * r * 0.4, r * 0.5, 0), color, 8, flat)
			kit.box(Vector3(r * 0.24, r * 1.5, r * 0.08), Vector3(0, -r * 0.25, 0), color, r * 0.02)
			kit.box(Vector3(r * 0.5, r * 0.2, r * 0.08), Vector3(r * 0.25, -r * 0.8, 0), color, r * 0.02)
		1:
			for i in 10:
				var a := TAU * i / 10.0
				var b := TAU * (i + 1) / 10.0
				kit.tri(Vector3(0, 0, r * 0.08), Vector3(sin(a), cos(a), 0) * r * (1.0 if i % 2 == 0 else 0.45), Vector3(sin(b), cos(b), 0) * r * (0.45 if i % 2 == 0 else 1.0), color, Vector3.BACK)
		2:
			for i in 4:
				kit.at(pos, turn * Basis(Vector3.BACK, PI * i / 4.0)).box(Vector3(r * 0.36, r * 1.9, r * 0.08), Vector3.ZERO, color, r * 0.03)
			kit.at(pos, turn).ball(r * 0.68, Vector3.ZERO, color, 10, flat).ball(r * 0.3, Vector3(0, 0, r * 0.07), IVORY, 8, flat)
		3:
			kit.ball(r * 0.95, Vector3.ZERO, color, 12, flat).ball(r * 0.72, Vector3(0, 0, r * 0.035), color.lightened(0.16), 12, flat)
			for i in 4:
				kit.ball(r * 0.15, Vector3(-0.24 if i % 2 else 0.24, -0.24 if i < 2 else 0.24, 0.12) * r, IVORY, 6, Vector3(1, 1, 0.3))
	kit.at(Vector3.ZERO)

## Puts everything from a LevelKit into a toy's mesh.
static func pour(from: LevelKit, to: HauntedKit, pos := Vector3.ZERO, turn := Vector3.ZERO) -> HauntedKit:
	var place := Transform3D(Basis.from_euler(turn), pos)
	var first := to._verts.size()
	for i in from._verts.size():
		to._verts.append(place * from._verts[i])
		to._normals.append(place.basis * from._normals[i])
		to._colors.append(from._colors[i])
		to._index.append(first + i)
	return to

## The same pawn for a toy, smooth all around.
static func toy_pawn(kit: HauntedKit, tall: float, color: Color, pos := Vector3.ZERO) -> HauntedKit:
	var t := tall
	kit.tube(t * 0.29, t * 0.27, t * 0.1, color.lightened(0.1), pos + Vector3.UP * t * 0.05).tube(t * 0.26, t * 0.15, t * 0.18, color, pos + Vector3.UP * t * 0.19)
	kit.tube(t * 0.15, t * 0.09, t * 0.34, color, pos + Vector3.UP * t * 0.44).tube(t * 0.19, t * 0.17, t * 0.055, color.lightened(0.16), pos + Vector3.UP * t * 0.63)
	return kit.ball(t * 0.19, color.lightened(0.06), pos + Vector3.UP * t * 0.82)

## A toy's die, 0.5 m wide, for throwing.
static func small_die(color := IVORY, ink := INK) -> Mesh:
	return HauntedKit.once("t_die" + color.to_html(), func(): return pour(die(LevelKit.new(), 0.5, Vector3.ZERO, Basis.IDENTITY, color, ink, 6), HauntedKit.new()).mesh())

## A heap of dice and cards, 1 m across at scale 1: what is left of a boss, and somebody small is underneath.
static func heap() -> Mesh:
	return HauntedKit.once("t_heap", func():
		var kit := LevelKit.new()
		var colors := [IVORY, SKY, BRASS, IVORY, NAVY]
		for i in 8:
			var a := i * TAU / 8.0
			card(kit, 0.42, Vector3(sin(a) * 0.82, 0.05 + 0.05 * (i % 2), cos(a) * 0.82), Basis(Vector3.UP, a * 1.7) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.16), i % 4, INK if i % 2 else Color("d8504a"))
		for i in 7:
			var a := i * TAU / 7.0 + 0.3
			die(kit, 0.42, Vector3(sin(a) * 0.55, 0.2, cos(a) * 0.55), Basis(Vector3(1, i, 0.5).normalized(), 0.5 + i), colors[i % 5], IVORY if colors[i % 5] == NAVY else INK, 6)
		for i in 4:
			var a := i * TAU / 4.0
			die(kit, 0.4, Vector3(sin(a) * 0.24, 0.46, cos(a) * 0.24), Basis(Vector3(0.4, 1, i).normalized(), 0.9 * i), colors[(i + 1) % 4], INK, 6)
		return pour(kit, HauntedKit.new()).mesh())
