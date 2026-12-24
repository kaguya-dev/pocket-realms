class_name BossBlotchLook
extends LibraryKeeperLook
## Mister Blotch: a drop of ink that climbed out of its glass, with paper cuffs so nobody says he has no
## manners, a pen for a spear, and two small blots riding on his shoulders.

const WET := BossPaper.WET
const SHINE := BossPaper.SHINE

func _shape(part: String) -> Mesh:
	if part == "open":
		return null
	return HauntedKit.once("blotch_" + part, {"keep": _glass, "chest": _belly, "tower1": _little.bind(1.0), "tower-1": _little.bind(-1.0), "helmet": _drop, "eyes": _wide_eyes,
		"arm": _ink_arm, "fist": _ink_hand, "spade": _pen, "shield": _cork}[part])

func _lift() -> float: return 0.72

## The ink glass, square and heavy, with a label and a rim that has seen better days.
func _glass() -> Mesh:
	var kit := HauntedKit.new()
	var glass := Color("a9dce6")
	kit.box(Vector3(1.66, 0.16, 1.66), glass.darkened(0.18), Vector3(0, 0.08, 0)).box(Vector3(1.54, 0.62, 1.54), glass, Vector3(0, 0.42, 0)).box(Vector3(1.4, 0.5, 1.58), WET.lightened(0.08), Vector3(0, 0.38, 0)).box(Vector3(1.58, 0.5, 1.4), WET.lightened(0.08), Vector3(0, 0.38, 0))
	for x: float in [-0.74, 0.74]:
		for z: float in [-0.74, 0.74]:
			kit.tube(0.1, 0.1, 0.66, glass.lightened(0.35), Vector3(x, 0.42, z))
	kit.tube(0.78, 0.62, 0.16, glass, Vector3(0, 0.8, 0)).ring(0.66, 0.1, glass.lightened(0.3), Vector3(0, 0.92, 0))
	kit.tube(0.6, 0.4, 0.8, WET, Vector3(0, 1.25, 0))
	kit.box(Vector3(0.86, 0.42, 0.06), PAPER, Vector3(0, 0.4, 0.8)).box(Vector3(0.94, 0.05, 0.07), BRASS, Vector3(0, 0.63, 0.8)).box(Vector3(0.94, 0.05, 0.07), BRASS, Vector3(0, 0.17, 0.8))
	kit.ball(0.12, WET, Vector3(-0.12, 0.42, 0.83), Vector3(1.2, 1, 0.3)).ball(0.05, WET, Vector3(0.12, 0.34, 0.83), Vector3(1, 1, 0.4)).ball(0.035, WET, Vector3(0.22, 0.47, 0.83), Vector3(1, 1, 0.4))
	# What ran over.
	for i in 7:
		var a := i * 0.9 + 0.35
		var long := 0.24 + 0.14 * absf(sin(i * 2.2))
		kit.tube(0.07, 0.09, long, WET, Vector3(sin(a) * 0.76, 0.92 - long * 0.5, cos(a) * 0.76)).ball(0.1, WET, Vector3(sin(a) * 0.76, 0.92 - long, cos(a) * 0.76), Vector3(1, 1.25, 1))
	return kit.mesh()

func _belly() -> Mesh:
	var kit := HauntedKit.new().ball(0.62, WET, Vector3(0, -0.08, 0), Vector3(1.05, 1.0, 0.95)).ball(0.54, WET, Vector3(0, -0.42, 0), Vector3(1.12, 0.6, 1.08))
	kit.ball(0.3, SHINE, Vector3(-0.26, 0.16, 0.4), Vector3(0.9, 0.55, 0.4), Vector3(-0.3, -0.5, 0.5)).ball(0.09, SHINE.lightened(0.2), Vector3(-0.44, -0.1, 0.42), Vector3(1, 1.2, 0.5))
	# A paper collar and a tie, both beyond saving.
	kit.tube(0.44, 0.36, 0.14, PAPER, Vector3(0, 0.42, 0)).box(Vector3(0.24, 0.17, 0.08), BossPaper.WINE, Vector3(0, 0.36, 0.44), Vector3(-0.3, 0, 0)).box(Vector3(0.21, 0.5, 0.06), BossPaper.WINE, Vector3(0.02, 0.05, 0.57), Vector3(-0.12, 0, 0.06))
	return kit.ball(0.07, WET, Vector3(0.05, -0.02, 0.61), Vector3(1.2, 1, 0.4)).mesh()

func _little(side: float) -> Mesh:
	var kit := HauntedKit.new().ball(0.27, WET.lightened(0.06), Vector3(0, 0.12, 0), Vector3(1.05, 0.95, 1)).tube(0.17, 0.01, 0.34, WET.lightened(0.06), Vector3(side * 0.05, 0.42, 0), Vector3(0, 0, -side * 0.35)).ball(0.07, SHINE, Vector3(-0.1, 0.28, 0.14), Vector3(1.3, 0.7, 0.7))
	return BossParts.eyes(kit, 0.17, 0.22, 0.1, 0.085).mesh()

## A big drop, its tip bent over, and a grin like a torn page.
func _drop() -> Mesh:
	var kit := HauntedKit.new().ball(0.66, WET, Vector3(0, 0.44, 0), Vector3(1.06, 0.95, 0.96))
	for i in 18:      # close together, so the tip is smooth
		var v := i / 17.0
		kit.ball(lerpf(0.53, 0.05, pow(v, 0.8)), WET, Vector3(v * v * 0.34, 0.72 + v * 0.95 - v * v * v * 0.2, -0.02 - v * 0.08))
	kit.ball(0.1, WET, Vector3(0.62, 1.2, -0.1), Vector3(1, 1.3, 1)).ball(0.2, SHINE, Vector3(-0.32, 0.86, 0.36), Vector3(1.0, 0.55, 0.4), Vector3(-0.5, -0.5, 0.6)).ball(0.06, SHINE.lightened(0.25), Vector3(-0.5, 0.66, 0.4), Vector3(1, 1.2, 0.5))
	kit.ball(0.36, HauntedKit.INK, Vector3(0, 0.2, 0.5), Vector3(1.1, 0.5, 0.42))
	for i in 5:
		kit.box(Vector3(0.12, 0.12 if i % 2 else 0.16, 0.05), PAPER, Vector3((i - 2) * 0.135, 0.31 - 0.015 * (i - 2) * (i - 2), 0.635 - 0.03 * absi(i - 2)), Vector3(0, (i - 2) * 0.16, 0.12 * (i - 2)))
	return kit.mesh()

func _wide_eyes() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		var big := 0.2 if side > 0.0 else 0.165
		kit.ball(big, Color("fffbe8"), Vector3(side * 0.23, 0.62, 0.53), Vector3(1, 1.15, 0.5), Vector3(0, side * 0.3, 0)).ball(big * 0.42, HauntedKit.INK, Vector3(side * 0.2, 0.6, 0.53 + big * 0.5), Vector3(1, 1.25, 0.4))
	return kit.mesh()

func _ink_arm() -> Mesh: return HauntedKit.new().ball(0.2, WET).tube(0.13, 0.17, 0.26, WET, Vector3(0, 0.12, 0)).mesh()

func _ink_hand() -> Mesh:
	var kit := HauntedKit.new().ball(0.13, WET).tube(0.12, 0.12, 0.2, WET, Vector3(0, 0.1, 0)).tube(0.23, 0.2, 0.16, PAPER, Vector3(0, 0.22, 0)).ball(0.045, BRASS, Vector3(0, 0.22, 0.21)).ball(0.2, WET, Vector3(0, 0.4, 0))
	for i in 3:
		kit.ball(0.08, WET.lightened(0.1), Vector3((i - 1) * 0.12, 0.5, 0.1))
	return kit.mesh()

func _pen() -> Mesh:
	var kit := HauntedKit.new().tube(0.05, 0.1, 1.5, BossPaper.WINE, Vector3(0, 0.3, 0)).ball(0.08, BRASS, Vector3(0, -0.48, 0)).tube(0.14, 0.15, 0.2, BRASS, Vector3(0, 1.1, 0))
	kit.tube(0.15, 0.34, 0.34, BRASS.lightened(0.15), Vector3(0, 1.36, 0), Vector3.ZERO, Vector3(1, 1, 0.42)).tube(0.34, 0.02, 0.78, BRASS.lightened(0.15), Vector3(0, 1.92, 0), Vector3.ZERO, Vector3(1, 1, 0.42))
	kit.box(Vector3(0.03, 0.62, 0.3), HauntedKit.INK, Vector3(0, 1.85, 0)).tube(0.08, 0.08, 0.3, HauntedKit.INK, Vector3(0, 1.52, 0), Vector3(PI / 2.0, 0, 0))
	return kit.ball(0.13, WET, Vector3(0, 2.26, 0), Vector3(1, 1.3, 0.8)).mesh()

## The cork of his glass. Faces +X, away from his arm.
func _cork() -> Mesh:
	var kit := HauntedKit.new()
	var flat := Vector3(0, 0, -PI / 2.0)
	kit.tube(0.52, 0.45, 0.26, Color("cf9a62"), Vector3.ZERO, flat).ring(0.5, 0.05, BRASS, Vector3(-0.06, 0, 0), flat)
	for i in 6:
		var a := i * 1.7
		kit.ball(0.05, Color("a8733f"), Vector3(0.13, sin(a) * 0.28, cos(a) * 0.28), Vector3(0.5, 1, 1.3))
	return kit.ball(0.2, WET, Vector3(0.13, 0.05, 0.02), Vector3(0.25, 1, 1)).ball(0.08, WET, Vector3(0.13, -0.2, 0.18), Vector3(0.3, 1.2, 1)).mesh()

## All of him, when he has melted. 1 m across at scale 1.
static func puddle() -> Mesh:
	return HauntedKit.once("lb_puddle", func():
		var kit := HauntedKit.new().ball(1.0, WET, Vector3(0, -0.02, 0), Vector3(1, 0.26, 1))
		for i in 9:
			var a := i * TAU / 9.0
			kit.ball(0.3 + 0.07 * sin(i * 2.3), WET, Vector3(sin(a) * 0.92, 0.0, cos(a) * 0.92), Vector3(1.2, 0.4, 1.2))
		for i in 4:
			kit.ball(0.17 - i * 0.02, WET.lightened(0.08), Vector3(sin(i * 1.9) * 0.45, 0.22, cos(i * 1.9) * 0.45)).ball(0.07, SHINE, Vector3(sin(i * 1.9) * 0.45 - 0.05, 0.34 - i * 0.015, cos(i * 1.9) * 0.45 + 0.05), Vector3(1.3, 0.6, 1))
		return kit.mesh())

## What he was going to be.
static func comma() -> Mesh:
	return HauntedKit.once("lb_comma", func():
		var kit := HauntedKit.new().ball(0.4, WET, Vector3(0, 0.72, 0)).ball(0.1, SHINE, Vector3(-0.16, 0.98, 0.18), Vector3(1.3, 0.7, 0.7))
		for i in 6:
			var v := i / 5.0
			kit.ball(lerpf(0.27, 0.07, v), WET, Vector3(0.2 - v * v * 0.42, 0.52 - v * 0.44, 0), Vector3(1, 1, 0.9))
		return BossParts.eyes(kit, 0.76, 0.33, 0.14, 0.11).mesh())
