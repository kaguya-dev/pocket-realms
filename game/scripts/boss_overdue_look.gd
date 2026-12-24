class_name BossOverdueLook
extends LibraryKeeperLook
## Inspector Overdue: a returns box with a flap for a mouth, on a cart, under a conductor's cap. He has a
## stamp for a hammer and a pad of tickets without an end.

const COAT := Color("3f7d8c")
const LIGHT := Color("5fa3ae")

func _shape(part: String) -> Mesh:
	return HauntedKit.once("late_" + part, {"keep": _cart, "chest": _box, "tower1": _spike.bind(0), "tower-1": _spike.bind(1), "helmet": _head, "eyes": _strict_eyes,
		"arm": _sleeve_late, "fist": _hand_late, "spade": _hammer, "shield": _pad, "open": _spill}[part])

func _lift() -> float: return 0.95
func _tilt() -> float: return -0.4

func _cart() -> Mesh:
	var kit := spring(HauntedKit.new(), 1.0, 1.85)
	for x: float in [-0.74, 0.74]:
		for z: float in [-0.48, 0.48]:
			kit.tube(0.27, 0.27, 0.15, HauntedKit.INK, Vector3(x, 0.27, z), Vector3(0, 0, PI / 2.0)).tube(0.17, 0.17, 0.18, BRASS, Vector3(x, 0.27, z), Vector3(0, 0, PI / 2.0)).ball(0.06, BossPaper.WINE, Vector3(x * 1.13, 0.27, z))
	kit.box(Vector3(1.5, 0.12, 1.36), WOOD, Vector3(0, 0.42, 0)).box(Vector3(1.5, 0.1, 1.36), WOOD.lightened(0.14), Vector3(0, 0.98, 0))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.1, 0.62, 1.36), WOOD, Vector3(side * 0.72, 0.7, 0))
	for i in 8:
		var tall := 0.38 + 0.09 * absf(sin(i * 2.1))
		BossPaper.book(kit, Vector3(0.5, 0.155, tall), BossPaper.COVERS[(i * 3) % 4], Vector3(-0.58 + i * 0.165, 0.49 + tall * 0.5, 0.36), STANDING)
	return kit.mesh()

## The box itself: round on top, a slot, and what it caught last sticks out of it like a tongue.
func _box() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(1.14, 0.86, 0.8), COAT, Vector3(0, -0.12, 0)).tube(0.57, 0.57, 0.8, COAT, Vector3(0, 0.3, 0), Vector3(PI / 2.0, 0, 0), Vector3(1, 1, 0.62)).box(Vector3(1.24, 0.12, 0.9), COAT.darkened(0.2), Vector3(0, -0.52, 0))
	kit.box(Vector3(0.9, 0.24, 0.08), HauntedKit.INK, Vector3(0, 0.2, 0.39)).box(Vector3(0.98, 0.08, 0.2), BRASS, Vector3(0, 0.35, 0.44), Vector3(0.3, 0, 0)).box(Vector3(0.98, 0.07, 0.14), BRASS, Vector3(0, 0.07, 0.42))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.07, 0.3, 0.12), BRASS, Vector3(side * 0.47, 0.2, 0.42))
	BossPaper.book(kit, Vector3(0.5, 0.13, 0.42), BossPaper.WINE, Vector3(0.08, 0.17, 0.52), Vector3(0.2, 0.2, 0.06))
	# A small calendar on his chest, and the day is always yesterday.
	kit.box(Vector3(0.44, 0.38, 0.05), PAPER, Vector3(-0.2, -0.22, 0.42)).box(Vector3(0.44, 0.1, 0.07), BossPaper.WINE, Vector3(-0.2, -0.06, 0.42))
	for i in 6:
		kit.box(Vector3(0.08, 0.07, 0.03), BossPaper.WET if i != 4 else BossPaper.WINE, Vector3(-0.32 + (i % 3) * 0.12, -0.2 - (i / 3) * 0.12, 0.45))
	return kit.ball(0.07, BRASS, Vector3(0.32, -0.12, 0.42)).ball(0.07, BRASS, Vector3(0.32, -0.34, 0.42)).mesh()

## The flap gives up, and out come the books of a hundred years.
func _spill() -> Mesh:
	var kit := HauntedKit.new()
	for i in 6:
		BossPaper.book(kit, Vector3(0.44, 0.12, 0.36), BossPaper.COVERS[i % 4], Vector3(sin(i * 2.4) * 0.34, 0.16 - i * 0.13, 0.62 + 0.1 * sin(i * 1.3) + i * 0.03), Vector3(0.7 + i * 0.12, i * 1.1, 0.3 * sin(i * 3.0)))
	for i in 5:
		kit.box(Vector3(0.24, 0.015, 0.3), PAPER, Vector3(cos(i * 1.9) * 0.5, 0.05 - i * 0.12, 0.66 + 0.07 * i), Vector3(0.9, i * 0.8, 0.2))
	return kit.mesh()

## Unpaid tickets on a spike. One pile goes with every phase.
func _spike(first: int) -> Mesh:
	var kit := HauntedKit.new().tube(0.26, 0.22, 0.09, BRASS, Vector3(0, 0.07, 0)).tube(0.025, 0.01, 0.76, BRASS.lightened(0.2), Vector3(0, 0.46, 0)).ball(0.2, COAT, Vector3(0, -0.02, 0), Vector3(1.2, 0.7, 1.1))
	for i in 7:
		kit.box(Vector3(0.4, 0.035, 0.3), PAPER if (i + first) % 3 else Color("f7b8a8"), Vector3(sin(i * 2.0) * 0.04, 0.16 + i * 0.065, cos(i * 3.0) * 0.03), Vector3(0.1 * sin(i * 1.7), i * 0.75 + first, 0.1 * cos(i * 2.3)))
	return kit.mesh()

## A long nose, a cap that is a size too small, and no patience at all.
func _head() -> Mesh:
	var skin := Color("eec79a")
	var kit := HauntedKit.new()
	for i in 4:
		kit.ring(0.15, 0.035, BRASS.lightened(0.12 * (i % 2)), Vector3(0, -0.06 + i * 0.075, 0))
	kit.ball(0.44, skin, Vector3(0, 0.56, 0), Vector3(0.88, 1.08, 0.9)).ball(0.3, skin, Vector3(0, 0.3, 0.1), Vector3(1.0, 0.8, 0.95))
	kit.tube(0.1, 0.045, 0.52, skin.lightened(0.08), Vector3(0, 0.5, 0.6), Vector3(PI / 2.0 + 0.22, 0, 0)).ball(0.09, Color("f08f70"), Vector3(0, 0.44, 0.86))
	kit.box(Vector3(0.26, 0.045, 0.06), HauntedKit.INK, Vector3(0, 0.23, 0.39), Vector3(0, 0, 0.08))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.27, 0.085, 0.09), BossPaper.DARK, Vector3(side * 0.17, 0.79, 0.37), Vector3(0, side * 0.3, side * 0.34)).ball(0.11, skin, Vector3(side * 0.39, 0.52, 0), Vector3(0.5, 1.2, 0.9))
		kit.ball(0.12, BossPaper.DARK, Vector3(side * 0.34, 0.36, 0.13), Vector3(0.6, 1.6, 0.8))
	# The cap, with the badge of a very small office.
	kit.tube(0.42, 0.42, 0.18, COAT.darkened(0.12), Vector3(0, 0.94, 0), Vector3(-0.08, 0, 0)).tube(0.44, 0.56, 0.2, COAT, Vector3(0, 1.1, -0.01), Vector3(-0.08, 0, 0)).ball(0.55, LIGHT, Vector3(0, 1.2, -0.02), Vector3(1, 0.2, 1), Vector3(-0.08, 0, 0))
	kit.ball(0.42, HauntedKit.INK, Vector3(0, 0.93, 0.2), Vector3(0.95, 0.12, 0.9), Vector3(-0.05, 0, 0)).ring(0.43, 0.03, BRASS, Vector3(0, 1.0, 0), Vector3(-0.08, 0, 0))
	return kit.tube(0.13, 0.13, 0.05, BRASS.lightened(0.15), Vector3(0, 1.12, 0.5), Vector3(PI / 2.0 - 0.2, 0, 0)).mesh()

func _strict_eyes() -> Mesh:
	var kit := BossParts.eyes(HauntedKit.new(), 0.65, 0.35, 0.17, 0.105)
	kit.ring(0.16, 0.03, BRASS, Vector3(0.17, 0.65, 0.42), Vector3(PI / 2.0, 0, 0))
	for i in 4:
		kit.ball(0.022, BRASS, Vector3(0.33 + i * 0.02, 0.58 - i * 0.07, 0.38 - i * 0.02))
	return kit.mesh()

func _sleeve_late() -> Mesh: return HauntedKit.new().ball(0.17, COAT).tube(0.12, 0.15, 0.26, LIGHT, Vector3(0, 0.12, 0)).mesh()

func _hand_late() -> Mesh:
	var kit := HauntedKit.new().ball(0.12, COAT).tube(0.13, 0.16, 0.22, LIGHT, Vector3(0, 0.12, 0)).tube(0.2, 0.2, 0.1, COAT.darkened(0.15), Vector3(0, 0.24, 0)).ring(0.2, 0.02, BRASS, Vector3(0, 0.2, 0)).ball(0.18, PAPER, Vector3(0, 0.39, 0))
	for i in 3:
		kit.ball(0.068, Color.WHITE, Vector3((i - 1) * 0.11, 0.48, 0.11))
	return kit.mesh()

func _hammer() -> Mesh:
	var kit := HauntedKit.new().tube(0.065, 0.065, 1.7, WOOD.lightened(0.12), Vector3(0, 0.4, 0)).ball(0.13, BossPaper.WINE, Vector3(0, -0.46, 0)).tube(0.14, 0.2, 0.2, BRASS, Vector3(0, 1.2, 0))
	kit.box(Vector3(0.74, 0.44, 1.02), WOOD, Vector3(0, 1.5, 0)).box(Vector3(0.8, 0.1, 1.08), BRASS, Vector3(0, 1.5, 0))
	for end: float in [-1.0, 1.0]:
		kit.box(Vector3(0.66, 0.38, 0.14), BossPaper.WET, Vector3(0, 1.5, end * 0.57)).box(Vector3(0.44, 0.07, 0.05), BossPaper.SHINE, Vector3(0, 1.57, end * 0.65)).box(Vector3(0.44, 0.07, 0.05), BossPaper.SHINE, Vector3(0, 1.43, end * 0.65))
	return kit.mesh()

## His tickets. They come out of the pad by the metre. Faces +X, away from his arm.
func _pad() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.18, 0.66, 0.56), COAT.darkened(0.15), Vector3.ZERO).box(Vector3(0.1, 0.56, 0.48), PAPER, Vector3(0.1, 0, 0)).box(Vector3(0.24, 0.1, 0.6), BRASS, Vector3(0.02, 0.32, 0))
	for i in 3:
		kit.box(Vector3(0.02, 0.04, 0.34), BossPaper.WET, Vector3(0.16, 0.14 - i * 0.13, 0))
	return BossPaper.strip(kit, 0.4, 0.95, PAPER, Vector3(0.12, -0.26, 0), PI / 2.0, 6).mesh()

## What a toy wears that did not get out of the way.
static func ticket() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.62, 0.42, 0.05), PAPER).box(Vector3(0.62, 0.1, 0.07), BossPaper.WET, Vector3(0, 0.16, 0))
	for i in 3:      # a clock, past its hour, and what it costs
		kit.box(Vector3(0.26, 0.03, 0.07), BossPaper.WET, Vector3(0.13, 0.04 - i * 0.075, 0))
	return kit.ring(0.09, 0.02, BossPaper.WET, Vector3(-0.17, -0.05, 0.02), Vector3(PI / 2.0, 0, 0)).mesh()

## The lost book, on legs.
static func lost_book() -> Mesh:
	return HauntedKit.once("lb_lost", func():
		var kit := HauntedKit.new()
		BossPaper.book(kit, Vector3(0.8, 0.26, 1.0), BossPaper.WINE, Vector3(0, 0.82, 0), Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)).get_euler())
		for side: float in [-1.0, 1.0]:
			kit.tube(0.05, 0.05, 0.3, HauntedKit.INK, Vector3(side * 0.17, 0.2, 0)).ball(0.12, HauntedKit.INK, Vector3(side * 0.17, 0.08, 0.06), Vector3(1, 0.7, 1.4)).tube(0.045, 0.045, 0.34, HauntedKit.INK, Vector3(side * 0.5, 0.8, 0.05), Vector3(0, 0, side * 0.6)).ball(0.08, PAPER, Vector3(side * 0.6, 0.94, 0.05))
		kit.ball(0.08, HauntedKit.INK, Vector3(0, 0.64, 0.15), Vector3(1, 1.2, 0.4))
		return BossParts.eyes(kit, 0.9, 0.15, 0.17, 0.12).mesh())
