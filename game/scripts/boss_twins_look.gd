class_name BossTwinsLook
extends DesertKnightLook
## Pim on Pom. Below a round one in red who carries everything, above a thin one in teal who thinks it is about him. Same nose,
## same curl, same collar: one look, and you know whose brothers they are.

const RED := CircusKit.RED
const SEA := CircusKit.TEAL
const SKIN := Color("f7cfa6")
const CURL := Color("f08a3c")

func _init(visual: CharacterVisual) -> void:
	super(visual)
	visual.key.scale = Vector3.ONE * 0.95
	visual.key.position = Vector3(0, -0.02, -0.72)

func _shape(part: String) -> Mesh:
	return HauntedKit.once("twins_" + part, {"keep": _pom, "chest": _shirt, "tower1": _ball.bind(CircusKit.GOLD), "tower-1": _ball.bind(CircusKit.PINK), "helmet": _pim,
		"eyes": _stare, "arm": _sleeve, "fist": _glove, "spade": _club, "shield": _hoop}[part])

func _lift() -> float: return 0.95
func _tilt() -> float: return -0.26

static func _face(kit: HauntedKit, at: Vector3, size: float, mouth := true) -> void:
	kit.ball(0.12 * size, RED.lightened(0.1), at + Vector3(0, -0.02, 0.5) * size)
	if mouth: kit.ball(0.2 * size, HauntedKit.INK, at + Vector3(0, -0.21, 0.41) * size, Vector3(1.1, 0.42, 0.4)).ball(0.17 * size, Color.WHITE, at + Vector3(0, -0.175, 0.44) * size, Vector3(1.05, 0.22, 0.4))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.17 * size, Color.WHITE, at + Vector3(side * 0.19, 0.14, 0.36) * size, Vector3(0.95, 1.2, 0.5), Vector3(0, side * 0.35, 0))
		kit.ball(0.1 * size, CircusKit.PINK, at + Vector3(side * 0.36, -0.08, 0.32) * size, Vector3(1, 0.75, 0.4), Vector3(0, side * 0.7, 0))
		kit.ball(0.12 * size, CURL.darkened(0.15), at + Vector3(side * 0.2, 0.37, 0.36) * size, Vector3(1.0, 0.3, 0.5), Vector3(0, 0, side * -0.3))

## Pom: a ball with feet, a wide grin, and arms that hold on to his brother's shoes.
func _pom() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.3, HauntedKit.INK, Vector3(side * 0.42, 0.16, 0.2), Vector3(1.0, 0.55, 1.6), Vector3(0, side * 0.25, 0)).tube(0.17, 0.2, 0.2, CircusKit.CREAM, Vector3(side * 0.38, 0.34, 0.02))
		# Arms up, hands around the shoes of the other.
		kit.ball(0.22, RED, Vector3(side * 0.86, 0.98, 0.05)).tube(0.17, 0.15, 0.5, RED, Vector3(side * 0.88, 1.24, 0.08), Vector3(0.05, 0, side * 0.35)).tube(0.19, 0.19, 0.09, CircusKit.GOLD, Vector3(side * 0.8, 1.46, 0.1), Vector3(0, 0, side * 0.35)).ball(0.19, Color.WHITE, Vector3(side * 0.68, 1.58, 0.12), Vector3(1.1, 0.95, 1))
	kit.ball(0.92, RED, Vector3(0, 0.98, 0), Vector3(1.0, 0.86, 0.95))
	for i in 10:          # big yellow diamonds all the way round
		var a := TAU * i / 10.0
		kit.box(Vector3(0.3, 0.3, 0.08), CircusKit.GOLD if i % 2 else CircusKit.CREAM, Vector3(sin(a) * 0.84, 0.62, cos(a) * 0.8), (Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.4) * Basis(Vector3.BACK, PI / 4.0)).get_euler())
	CircusLook.ruff(kit, 0.6, Vector3(0, 1.02, 0.28), CircusKit.CREAM, CircusKit.PINK, 12)
	kit.ball(0.62, SKIN, Vector3(0, 1.2, 0.36), Vector3(1.08, 0.92, 0.9))
	_face(kit, Vector3(0, 1.16, 0.38), 1.2)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.075, HauntedKit.INK, Vector3(side * 0.215, 1.32, 0.9), Vector3(0.9, 1.35, 0.5))
		kit.ball(0.24, CURL, Vector3(side * 0.62, 1.36, 0.3)).ball(0.18, CURL.lightened(0.1), Vector3(side * 0.72, 1.2, 0.34))
	# A flat board on his head, or it would hurt.
	return kit.tube(0.62, 0.62, 0.1, CircusKit.WOOD, Vector3(0, 1.74, 0.1)).ring(0.62, 0.05, CircusKit.GOLD, Vector3(0, 1.74, 0.1)).mesh()

func _shirt() -> Mesh:
	var kit := HauntedKit.new().tube(0.3, 0.42, 0.62, SEA, Vector3(0, -0.06, 0)).ball(0.42, SEA.lightened(0.07), Vector3(0, 0.22, 0), Vector3(1.05, 0.5, 0.95))
	kit.tube(0.36, 0.33, 0.12, CircusKit.GOLD, Vector3(0, -0.36, 0))
	for side: float in [-1.0, 1.0]: kit.tube(0.17, 0.15, 0.5, SEA.darkened(0.08), Vector3(side * 0.17, -0.62, 0.02)).ball(0.2, HauntedKit.INK, Vector3(side * 0.2, -0.86, 0.1), Vector3(0.95, 0.55, 1.5))
	for i in 3: kit.ball(0.085, [CircusKit.CREAM, CircusKit.GOLD, CircusKit.CREAM][i], Vector3(0, 0.16 - i * 0.2, 0.39 - i * 0.03), Vector3(1, 1, 0.6))
	return CircusLook.ruff(kit, 0.4, Vector3(0, 0.38, 0), CircusKit.CREAM, CircusKit.GOLD, 11).mesh()

## The next one to be thrown sits on his shoulder. One goes with every phase.
func _ball(color: Color) -> Mesh:
	return TableKit.pour(CircusKit.play_ball(LevelKit.new(), 0.27, Vector3(0, 0.22, 0), color, CircusKit.CREAM, 12), HauntedKit.new().tube(0.2, 0.14, 0.07, CircusKit.GOLD, Vector3(0, -0.04, 0))).mesh()

func _pim() -> Mesh:
	var kit := HauntedKit.new().ball(0.5, SKIN, Vector3(0, 0.38, 0), Vector3(0.94, 1.06, 0.95))
	_face(kit, Vector3(0, 0.38, 0), 1.0)
	for side: float in [-1.0, 1.0]: kit.ball(0.17, CURL, Vector3(side * 0.47, 0.5, -0.02)).ball(0.13, CURL.lightened(0.1), Vector3(side * 0.56, 0.38, 0.0))
	# A cone with three pompoms, a little to the side.
	kit.tube(0.36, 0.06, 0.78, CircusKit.CREAM, Vector3(0.06, 1.14, -0.05), Vector3(-0.05, 0, -0.14)).ring(0.36, 0.06, RED, Vector3(0.0, 0.78, -0.03), Vector3(-0.05, 0, -0.14))
	for i in 3: kit.ball(0.09, [RED, SEA, CircusKit.GOLD][i], Vector3(0.03 + i * 0.035, 0.94 + i * 0.19, 0.26 - i * 0.085))
	return kit.ball(0.14, RED, Vector3(0.12, 1.56, -0.07)).mesh()

func _stare() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]: kit.ball(0.062, HauntedKit.INK, Vector3(side * 0.18, 0.52, 0.45), Vector3(0.9, 1.35, 0.5))
	return kit.mesh()

func _sleeve() -> Mesh: return HauntedKit.new().ball(0.17, SEA).tube(0.12, 0.16, 0.26, SEA.lightened(0.08), Vector3(0, 0.12, 0)).mesh()

func _glove() -> Mesh:
	var kit := HauntedKit.new().ball(0.12, SEA).tube(0.12, 0.15, 0.22, SEA.lightened(0.08), Vector3(0, 0.12, 0)).tube(0.2, 0.22, 0.09, CircusKit.GOLD, Vector3(0, 0.24, 0)).ball(0.19, Color.WHITE, Vector3(0, 0.39, 0))
	for i in 3: kit.ball(0.075, Color.WHITE, Vector3((i - 1) * 0.11, 0.49, 0.1))
	return kit.mesh()

func _club() -> Mesh: return TableKit.pour(CircusKit.club(LevelKit.new(), 1.95, RED, Vector3(0, -0.35, 0), Basis.IDENTITY, 14), HauntedKit.new()).mesh()

## Three rings over his wrist, for later.
func _hoop() -> Mesh:
	var kit := HauntedKit.new()
	for i in 3: kit.ring(0.42 - i * 0.06, 0.055, [CircusKit.GOLD, RED, SEA][i], Vector3(0.06 + i * 0.09, 0, 0), Vector3(0, 0, PI / 2.0 + 0.12 * (i - 1)))
	return kit.mesh()
