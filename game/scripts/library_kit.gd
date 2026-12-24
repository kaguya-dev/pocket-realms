class_name LibraryKit
## Colours and shapes that the toys of The Whispering Stacks share: books, pages, ribbons, paper stars.
## They are made with a LevelKit; TableKit.pour() puts one into a HauntedKit, so islands and toys use the
## same pieces. Red, orange and pink are left to the warnings on the floor.

const PAPER := Color("f6ead0")
const EDGE := Color("dcc89c")            ## the lines between the pages
const GREEN := Color("2f7a62")
const NAVY := Color("35568c")
const TEAL := Color("2f8088")
const OCHRE := Color("c9973f")
const BRASS := Color("e8b04a")
const OAK := Color("8a5f42")
const DARK := Color("4a3a38")
const INK := Color("1f3a6e")             ## wet ink; outlines and eyes use HauntedKit.INK
const GLOW := Color("ffdc8c")            ## lamplight
const COVERS := [GREEN, NAVY, TEAL, OCHRE]

## A closed book lying on its back: `size` is width (x), thickness (y) and height (z). The spine is at -x.
## `pos` is the middle of its foot. `clasp` adds brass corners.
static func book(kit: LevelKit, size: Vector3, pos: Vector3, turn: Basis, color: Color, clasp := false) -> LevelKit:
	var board := minf(size.y * 0.16, 0.09)
	var up := Vector3.UP
	var lip := size.x * 0.04
	kit.at(pos, turn)
	for y: float in [board * 0.5, size.y - board * 0.5]:
		kit.box(Vector3(size.x, board, size.z), up * y, color, board * 0.35)
	kit.box(Vector3(board * 1.4, size.y, size.z), Vector3(-size.x * 0.5, size.y * 0.5, 0), color.darkened(0.1), board * 0.5)
	kit.box(Vector3(size.x - lip, size.y - board * 2.0, size.z - lip * 2.0), Vector3(-lip * 0.5, size.y * 0.5, 0), PAPER, 0.002)
	var lines := clampi(int(size.y / 0.12), 1, 4)
	for i in lines:
		kit.box(Vector3(size.x - lip + 0.006, 0.014, size.z - lip * 2.0 + 0.012), Vector3(-lip * 0.5, lerpf(board, size.y - board, (i + 1.0) / (lines + 1.0)), 0), EDGE, 0.001)
	for z: float in [-0.3, 0.3]:         # bands around the spine
		kit.box(Vector3(board * 0.8, size.y * 1.02, size.z * 0.05), Vector3(-size.x * 0.5 - board * 0.6, size.y * 0.5, size.z * z), BRASS, 0.004)
	if clasp:
		for x: float in [0.44, -0.42]:
			for z: float in [-0.44, 0.44]:
				kit.box(Vector3(size.x * 0.13, size.y * 1.03, size.z * 0.13), Vector3(size.x * x, size.y * 0.5, size.z * z), BRASS, 0.01)
	return kit.at(Vector3.ZERO)

## The same book on its feet, its spine toward +Z. `size` is thickness (x), height (y) and depth (z).
static func upright(kit: LevelKit, size: Vector3, pos: Vector3, turn: Basis, color: Color) -> LevelKit:
	var stand := Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT)        # thickness to x, height to y, spine to +z
	stand = Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	return book(kit, Vector3(size.z, size.x, size.y), pos + turn * Vector3(-size.x * 0.5, size.y * 0.5, 0), turn * stand, color)

## A loose sheet of paper lying flat, with a few lines nobody can read.
static func page(kit: LevelKit, size: Vector2, pos: Vector3, turn: Basis, lines := 4, color := PAPER) -> LevelKit:
	kit.at(pos, turn).box(Vector3(size.x, 0.02, size.y), Vector3.ZERO, color, 0.004)
	for i in lines:
		var wide := size.x * (0.72 if i < lines - 1 else 0.4)
		kit.box(Vector3(wide, 0.012, size.y * 0.035), Vector3((wide - size.x * 0.72) * 0.5, 0.008, size.y * (0.34 - 0.68 * i / maxf(lines - 1, 1)) * -1.0), NAVY.lightened(0.3), 0.001)
	return kit.at(Vector3.ZERO)

## A ribbon through these places, `wide` across, with a swallow tail at its end.
static func ribbon(kit: LevelKit, places: Array, wide: float, color: Color, across := Vector3.RIGHT, tail := true) -> LevelKit:
	for i in places.size() - 1:
		var a: Vector3 = places[i]
		var b: Vector3 = places[i + 1]
		var side := across * wide * 0.5
		var out := (b - a).cross(across)
		for face: float in [-1.0, 1.0]:
			var lift := out.normalized() * 0.008 * face
			var shade := color if i % 2 else color.lightened(0.05)
			if tail and i == places.size() - 2:
				var notch := a.lerp(b, 0.45)
				kit.tri(a - side + lift, b - side + lift, notch + lift, shade, out * face)
				kit.tri(a + side + lift, b + side + lift, notch + lift, shade, out * face)
				kit.tri(a - side + lift, a + side + lift, notch + lift, shade, out * face)
			else:
				kit.quad(a - side + lift, a + side + lift, b + side + lift, b - side + lift, shade, out * face)
	return kit

## A folded paper star with five points that looks toward +Z.
static func star(kit: LevelKit, r: float, pos: Vector3, turn: Basis, color := GLOW) -> LevelKit:
	kit.at(pos, turn)
	for face: float in [-1.0, 1.0]:
		for i in 10:
			var a := TAU * i / 10.0
			var b := TAU * (i + 1) / 10.0
			var one := Vector3(sin(a), cos(a), 0) * r * (1.0 if i % 2 == 0 else 0.46)
			var two := Vector3(sin(b), cos(b), 0) * r * (0.46 if i % 2 == 0 else 1.0)
			kit.tri(Vector3(0, 0, r * 0.22 * face), one, two, color if i % 2 else color.lightened(0.2), Vector3(0, 0, face))
	return kit.at(Vector3.ZERO)

## For toys: any of the above in a HauntedKit.
static func pour(shape: Callable, to: HauntedKit, pos := Vector3.ZERO, turn := Vector3.ZERO) -> HauntedKit:
	var kit := LevelKit.new()
	shape.call(kit)
	return TableKit.pour(kit, to, pos, turn)
