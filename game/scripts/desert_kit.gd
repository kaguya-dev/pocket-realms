class_name DesertKit
## Colours and shapes that the toys of Sandbox Desert share. Everything is added to a HauntedKit,
## which joins it into one mesh.

const SAND := Color("f0be6e")
const PACKED := Color("dda052")          ## damp sand, pressed into a bucket
const SHADE := Color("b87a42")
const CLAY := Color("cf6844")
const TEAL := Color("22a99c")
const CORAL := Color("f2694a")
const SUN := Color("ffc53d")
const CREAM := Color("fff0d2")
const WOOD := Color("c98a4e")
const INK := HauntedKit.INK

## What comes out of a bucket turned upside down: a tower with teeth around the top. `pos` is its foot.
static func tower(kit: HauntedKit, wide: float, narrow: float, tall: float, pos: Vector3, color := PACKED, teeth := 6) -> HauntedKit:
	kit.tube(wide, narrow, tall, color, pos + Vector3.UP * tall * 0.5)
	kit.tube(narrow * 1.12, narrow * 1.16, tall * 0.14, color.lightened(0.14), pos + Vector3.UP * tall * 0.96)
	for i in teeth:
		var a := TAU * i / teeth
		var size := narrow * 1.05 * TAU / teeth * 0.52
		kit.box(Vector3(size, tall * 0.2, narrow * 0.34), color.lightened(0.14), pos + Vector3(sin(a) * narrow * 0.98, tall * 1.1, cos(a) * narrow * 0.98), Vector3(0, a, 0))
	kit.tube(narrow * 0.8, narrow * 0.8, 0.02, color.darkened(0.25), pos + Vector3.UP * (tall * 1.03 + 0.012))
	return kit

## A plastic bucket standing on its rim, seen from outside, with a fat rim and a pressed-in star.
static func pail(kit: HauntedKit, rim: float, base: float, tall: float, color: Color, badge: Color, pos := Vector3.ZERO) -> HauntedKit:
	kit.tube(rim, base, tall, color, pos + Vector3.UP * tall * 0.5)
	kit.ring(rim, rim * 0.11, color.lightened(0.16), pos)
	kit.ring(base * 0.94, rim * 0.07, color.lightened(0.16), pos + Vector3.UP * tall)
	kit.tube(base * 0.72, base * 0.72, 0.05, color.darkened(0.14), pos + Vector3.UP * (tall + 0.01))
	kit.tube(lerpf(rim, base, 0.62) * 1.025, lerpf(rim, base, 0.74) * 1.025, tall * 0.12, badge, pos + Vector3.UP * tall * 0.68)
	return kit

## A five-pointed star that faces +Z.
static func star(kit: HauntedKit, size: float, color: Color, pos: Vector3, turn := Vector3.ZERO) -> HauntedKit:
	var face := Basis.from_euler(turn)
	kit.ball(size * 0.46, color, pos, Vector3(1, 1, 0.4), turn)
	for i in 5:
		var a := TAU * i / 5.0
		kit.tube(size * 0.3, size * 0.06, size * 0.75, color, pos + face * Vector3(sin(a), cos(a), 0) * size * 0.6, (face * Basis(Vector3.BACK, -a)).get_euler(), Vector3(1, 1, 0.42))
	return kit

## A paper flag on a stick; it blows toward +X.
static func flag(kit: HauntedKit, tall: float, color: Color, pos: Vector3, size := 1.0) -> HauntedKit:
	kit.tube(0.025 * size, 0.025 * size, tall, CREAM, pos + Vector3.UP * tall * 0.5)
	kit.tube(0.2 * size, 0.0, 0.42 * size, color, pos + Vector3(0.21 * size, tall - 0.2 * size, 0), Vector3(0, 0, -PI / 2), Vector3(1, 1, 0.12))
	kit.ball(0.045 * size, SUN, pos + Vector3.UP * tall)
	return kit

## Two shiny eyes that look along +Z.
static func eyes(kit: HauntedKit, apart: float, size: float, pos: Vector3, lids := Color(0, 0, 0, 0)) -> HauntedKit:
	for side: float in [-1.0, 1.0]:
		var at := pos + Vector3(side * apart, 0, 0)
		kit.ball(size, Color.WHITE, at, Vector3(0.95, 1.1, 0.7))
		kit.ball(size * 0.58, INK, at + Vector3(-side * size * 0.12, 0, size * 0.45), Vector3(0.9, 1.15, 0.6))
		kit.ball(size * 0.2, Color.WHITE, at + Vector3(size * 0.12, size * 0.28, size * 0.76))
		if lids.a > 0.0:
			kit.ball(size * 1.08, lids, at + Vector3(0, size * 0.42, -size * 0.06), Vector3(1.0, 0.72, 0.8), Vector3(0.1, 0, -side * 0.35))
	return kit

## A low heap of loose sand, 1 m across at scale 1. Shows where something moves underneath.
static func mound() -> Mesh:
	return HauntedKit.once("d_mound", func():
		var kit := HauntedKit.new().ball(1.0, SAND, Vector3(0, -0.12, 0), Vector3(1, 0.5, 1))
		for i in 7:
			var a := i * TAU / 7.0
			kit.ball(0.34, SAND.darkened(0.06) if i % 2 else SAND.lightened(0.12), Vector3(sin(a) * 0.82, -0.02, cos(a) * 0.82), Vector3(1.1, 0.6, 1.1))
		for i in 4:
			kit.ball(0.12, PACKED, Vector3(sin(i * 1.9) * 0.45, 0.32 - 0.03 * i, cos(i * 1.9) * 0.45))
		return kit.mesh())

## Clay without a flash of its own, shared by loose sand and things thrown.
static func clay(outline := 0.045) -> ShaderMaterial:
	var mat := FoeFx.ink_ball(Color.WHITE, outline)
	mat.set_shader_parameter("vertex_tint", true)
	mat.set_shader_parameter("glow", 0.08)
	return CraftThings.plain(mat) if outline > 0.0 else mat

## Gives a flying shot another shape. See FoeCactus and the knight.
static func wrap(world: Node, shot: int, what: Mesh, size := 1.0) -> void:
	if world._shots.has(shot):
		var ball: MeshInstance3D = world._shots[shot]._ball
		CraftThings.wrap(ball, what, clay())
		if what.has_meta("dyed"): ball.material_override = null      # it brings its own colour
		ball.scale = Vector3.ONE * size
