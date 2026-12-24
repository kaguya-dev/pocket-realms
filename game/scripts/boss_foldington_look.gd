class_name BossFoldingtonLook
extends LibraryKeeperLook
## Lord Foldington: a castle that is also a theatre, all of it cut out of cardboard. From the front he is
## very grand. From the side he is hardly there.

const WALL := Color("e6a6b8")
const ROOF := BossPaper.NAVY
const VELOUR := BossPaper.WINE
const GOLD := BossPaper.BRASS

func _shape(part: String) -> Mesh:
	if part == "open":
		return null
	return HauntedKit.once("fold_" + part, {"keep": _pages, "chest": _stage, "tower1": _turret.bind(1.0), "tower-1": _turret.bind(-1.0), "helmet": _gatehouse, "eyes": _paper_eyes,
		"arm": _strip_arm, "fist": _card_hand, "spade": _sun, "shield": _moon}[part])

func _lift() -> float: return 0.85
func _tilt() -> float: return -0.16

## A pointed roof as flat as a playing card, `wide` at its foot.
static func _gable(kit: HauntedKit, wide: float, tall: float, color: Color, pos: Vector3) -> void:
	kit.tube(wide * 0.5, 0.0, tall, color, pos + Vector3.UP * tall * 0.5, Vector3.ZERO, Vector3(1, 1, 0.12))

## The open book he lives in, with hedges, steps and a small paper audience.
func _pages() -> Mesh:
	var kit := spring(HauntedKit.new(), 0.9, 1.75, 0.2)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(1.24, 0.1, 1.66), VELOUR, Vector3(side * 0.62, 0.1, 0), Vector3(0, 0, side * 0.08)).box(Vector3(1.14, 0.16, 1.52), PAPER, Vector3(side * 0.58, 0.21, 0), Vector3(0, 0, side * 0.08))
		for i in 3:
			kit.ball(0.2, BossPaper.PINE.lightened(0.09 * i), Vector3(side * (0.52 + i * 0.23), 0.42, 0.55 - 0.16 * i), Vector3(1, 1.1, 0.22))
		kit.box(Vector3(0.62, 0.62, 0.06), WALL.darkened(0.1), Vector3(side * 0.62, 0.56, -0.26))
		for i in 3:
			kit.box(Vector3(0.13, 0.16, 0.06), WALL.darkened(0.1), Vector3(side * (0.42 + i * 0.2), 0.94, -0.26))
	for i in 3:
		kit.box(Vector3(0.9 - i * 0.14, 0.12, 0.3), PAPER if i % 2 else GOLD, Vector3(0, 0.32 + i * 0.12, 0.42 - i * 0.18))
	return kit.box(Vector3(0.74, 0.7, 0.5), WALL, Vector3(0, 0.62, -0.1)).mesh()

## The stage: four layers of cardboard with air in between, and a small ship behind the curtain.
func _stage() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(1.16, 1.0, 0.06), Color("7fb4e0"), Vector3(0, -0.04, -0.2)).box(Vector3(1.16, 0.1, 0.6), WOOD, Vector3(0, -0.52, 0.08))
	kit.ball(0.15, GOLD, Vector3(0.24, 0.24, -0.15), Vector3(1, 1, 0.2)).ball(0.16, Color.WHITE, Vector3(-0.2, 0.2, -0.14), Vector3(1.5, 0.7, 0.2))
	kit.box(Vector3(1.0, 0.26, 0.04), Color("4f8fc4"), Vector3(0, -0.36, -0.02)).box(Vector3(1.0, 0.16, 0.04), BossPaper.PINE, Vector3(0, -0.42, 0.12))
	kit.tube(0.1, 0.2, 0.14, WOOD.lightened(0.15), Vector3(0.02, -0.19, -0.06), Vector3.ZERO, Vector3(1.3, 1, 0.2)).box(Vector3(0.025, 0.34, 0.025), WOOD, Vector3(0.02, 0.0, -0.06))
	_gable(kit, 0.3, 0.26, PAPER, Vector3(0.02, -0.08, -0.05))
	for side: float in [-1.0, 1.0]:
		for i in 3:
			kit.tube(0.07, 0.06, 0.9, VELOUR.lightened(0.1 * (i % 2)), Vector3(side * (0.5 - i * 0.09), -0.04, 0.24))
		kit.box(Vector3(0.2, 1.1, 0.09), WALL, Vector3(side * 0.62, -0.02, 0.32)).box(Vector3(0.09, 0.96, 0.11), PAPER, Vector3(side * 0.62, -0.04, 0.325)).ball(0.06, GOLD, Vector3(side * 0.42, -0.18, 0.32))
	for i in 5:
		kit.ball(0.15, VELOUR.lightened(0.1 * (i % 2)), Vector3((i - 2) * 0.23, 0.36, 0.26), Vector3(1, 1.1, 0.35))
	kit.box(Vector3(1.44, 0.2, 0.1), WALL, Vector3(0, 0.5, 0.32)).box(Vector3(1.5, 0.06, 0.13), GOLD, Vector3(0, 0.61, 0.32)).box(Vector3(1.5, 0.05, 0.13), GOLD, Vector3(0, 0.41, 0.32))
	for i in 6:      # footlights
		kit.ball(0.05, Color("fff0a8"), Vector3((i - 2.5) * 0.18, -0.44, 0.38))
	return kit.mesh()

func _turret(side: float) -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.42, 0.86, 0.08), WALL.lightened(0.08), Vector3(side * 0.1, 0.3, 0)).box(Vector3(0.52, 0.12, 0.1), WALL.darkened(0.12), Vector3(side * 0.1, 0.72, 0)).box(Vector3(0.14, 0.24, 0.1), ROOF, Vector3(side * 0.1, 0.42, 0.01))
	_gable(kit, 0.62, 0.56, ROOF, Vector3(side * 0.1, 0.77, 0))
	kit.box(Vector3(0.3, 0.17, 0.03), GOLD, Vector3(side * 0.1 + 0.15, 1.46, 0))
	return kit.box(Vector3(0.03, 0.34, 0.03), PAPER, Vector3(side * 0.1, 1.42, 0)).mesh()

## His face is the gatehouse: battlements for hair, and a door for a mouth.
func _gatehouse() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.36, 0.3, 0.16), PAPER, Vector3(0, -0.02, 0)).box(Vector3(1.34, 0.86, 0.08), WALL.darkened(0.14), Vector3(0, 0.56, -0.1)).box(Vector3(1.12, 0.92, 0.12), WALL, Vector3(0, 0.5, 0.06))
	for i in 5:
		kit.box(Vector3(0.18, 0.22, 0.09), WALL.darkened(0.14), Vector3((i - 2) * 0.29, 1.08, -0.1))
	for i in 3:
		kit.box(Vector3(0.26, 0.2, 0.12), WALL, Vector3((i - 1) * 0.4, 1.05, 0.06))
	kit.box(Vector3(1.18, 0.07, 0.16), GOLD, Vector3(0, 0.91, 0.07))
	_gable(kit, 0.72, 0.72, ROOF, Vector3(0, 1.1, -0.02))
	kit.ball(0.1, GOLD, Vector3(0, 1.86, -0.02)).ball(0.13, GOLD, Vector3(0, 1.36, 0.05), Vector3(1, 1, 0.4))
	# The gate with its teeth, a nose like a drawbridge, a curled moustache.
	kit.box(Vector3(0.42, 0.24, 0.05), HauntedKit.INK, Vector3(0, 0.17, 0.12)).tube(0.21, 0.21, 0.05, HauntedKit.INK, Vector3(0, 0.27, 0.12), Vector3(PI / 2.0, 0, 0))
	for i in 3:
		kit.tube(0.0, 0.055, 0.14, PAPER, Vector3((i - 1) * 0.13, 0.37, 0.155), Vector3.ZERO, Vector3(1, 1, 0.4))
	kit.box(Vector3(0.17, 0.27, 0.13), PAPER, Vector3(0, 0.56, 0.18), Vector3(-0.35, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.36, 0.1, 0.05), VELOUR, Vector3(side * 0.22, 0.43, 0.16), Vector3(0, 0, -side * 0.2)).ring(0.1, 0.035, VELOUR, Vector3(side * 0.44, 0.5, 0.16), Vector3(PI / 2.0, 0, 0))
		kit.box(Vector3(0.3, 0.07, 0.05), ROOF, Vector3(side * 0.28, 0.84, 0.15), Vector3(0, 0, -side * 0.22))
	return kit.mesh()

## Two windows with somebody in them.
func _paper_eyes() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.24, 0.22, 0.05), Color("fff3b8"), Vector3(side * 0.28, 0.66, 0.13)).tube(0.12, 0.12, 0.05, Color("fff3b8"), Vector3(side * 0.28, 0.77, 0.13), Vector3(PI / 2.0, 0, 0))
		kit.ball(0.07, HauntedKit.INK, Vector3(side * 0.25, 0.68, 0.165), Vector3(1, 1.4, 0.3))
	return kit.mesh()

func _strip_arm() -> Mesh: return _folds(4, 0.3)

## Paper folded back and forth, like every arm from a craft lesson.
func _folds(many: int, long: float) -> Mesh:
	var kit := HauntedKit.new()
	for i in many:
		kit.box(Vector3(0.26, 0.03, 0.26), WALL if i % 2 else PAPER, Vector3(0, -0.04 + (i + 0.5) * long / many, 0), Vector3(0.3 if i % 2 else -0.3, 0, 0))
	return kit.mesh()

func _card_hand() -> Mesh:
	var kit := HauntedKit.new()
	for i in 4:
		kit.box(Vector3(0.24, 0.03, 0.24), WALL if i % 2 else PAPER, Vector3(0, 0.0 + i * 0.07, 0), Vector3(0.3 if i % 2 else -0.3, 0, 0))
	kit.box(Vector3(0.36, 0.09, 0.3), ROOF, Vector3(0, 0.26, 0)).box(Vector3(0.36, 0.3, 0.14), PAPER, Vector3(0, 0.42, 0))
	for i in 3:
		kit.box(Vector3(0.09, 0.2, 0.12), PAPER, Vector3((i - 1) * 0.125, 0.62, 0))
	return kit.box(Vector3(0.2, 0.09, 0.12), PAPER, Vector3(0.2, 0.42, 0.03), Vector3(0, 0, 0.6)).mesh()

## The sun from act two, on its stick.
func _sun() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.11, 1.8, 0.09), WOOD.lightened(0.15), Vector3(0, 0.4, 0)).tube(0.5, 0.5, 0.12, GOLD, Vector3(0, 1.62, 0), Vector3(PI / 2.0, 0, 0)).tube(0.38, 0.38, 0.16, GOLD.lightened(0.25), Vector3(0, 1.62, 0), Vector3(PI / 2.0, 0, 0))
	for i in 10:
		var a := TAU * i / 10.0
		kit.tube(0.15, 0.0, 0.36, BossPaper.OCHRE, Vector3(sin(a) * 0.62, 1.62 + cos(a) * 0.62, 0), Vector3(0, 0, -a), Vector3(1, 1, 0.3))
	for face: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			kit.ball(0.05, HauntedKit.INK, Vector3(side * 0.14, 1.7, face * 0.09), Vector3(1, 1.4, 0.3))
		kit.ball(0.12, HauntedKit.INK, Vector3(0, 1.48, face * 0.08), Vector3(1.2, 0.35, 0.2))
	return kit.mesh()

## And the moon from act three. Faces +X, away from his arm.
func _moon() -> Mesh:
	var kit := HauntedKit.new()
	for i in 9:
		var a := lerpf(-1.9, 1.9, i / 8.0)
		kit.ball(0.05 + 0.15 * cos(a * 0.75), Color("dfe6f6"), Vector3(0, sin(a) * 0.42, 0.12 - cos(a) * 0.42), Vector3(0.35, 1.15, 1.15))
	kit.ball(0.05, HauntedKit.INK, Vector3(0.07, 0.08, -0.26), Vector3(0.3, 1.3, 1))
	return DesertKit.star(kit, 0.16, GOLD, Vector3(0.02, 0.06, 0.2), Vector3(0, PI / 2.0, 0)).mesh()

## The last page, folded well. It flies toward +Z.
static func plane() -> Mesh:
	return HauntedKit.once("lb_plane", func():
		var kit := HauntedKit.new()
		for side: float in [-1.0, 1.0]:
			kit.tube(0.62, 0.0, 1.7, PAPER, Vector3(side * 0.34, 0.1, 0), Vector3(PI / 2.0, 0, side * 0.25), Vector3(1, 1, 0.05))
			kit.tube(0.26, 0.0, 1.7, PAPER.darkened(0.1), Vector3(side * 0.05, -0.06, 0), Vector3(PI / 2.0, 0, side * 1.35), Vector3(1, 1, 0.08))
		kit.box(Vector3(0.05, 0.05, 1.0), VELOUR, Vector3(0, 0.16, -0.2))
		return BossParts.eyes(kit, 0.22, 0.42, 0.13, 0.1).mesh())
