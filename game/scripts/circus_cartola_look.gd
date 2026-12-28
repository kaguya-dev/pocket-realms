class_name CircusCartolaLook
extends DesertKnightLook
## Dona Cartola: tall, thin, white-faced, and much too calm. She grows out of a giant top hat like something it couldn't swallow, and
## wears another one with a band that lights up. Red tailcoat, gold cords, a cane with a star, and a rabbit in her pocket that has
## been trying to get your attention all evening.

const BLACK := Color("4a3866")
const COAT := Color("d23a4c")
const FACE := Color("fff3e6")
const HAIR := Color("5b2a55")

func _init(visual: CharacterVisual) -> void:
	super(visual)
	visual.key.scale = Vector3.ONE * 0.95
	visual.key.position = Vector3(0, 0.0, -0.62)

func _shape(part: String) -> Mesh:
	return HauntedKit.once("cartola_" + part, {"keep": _hat_below, "chest": _tailcoat, "tower1": _epaulette, "tower-1": _epaulette, "helmet": _head,
		"eyes": _looks, "arm": _sleeve, "fist": _glove, "spade": _cane, "shield": _umbrella}[part])

func _lift() -> float: return 0.78
func _tilt() -> float: return -0.4

func set_phase(number: int) -> void:
	super(number)
	helmet.rotation.z = [0.06, -0.08, 0.14, -0.18][clampi(number, 0, 3)]

## A top hat standing on its crown, brim up. Stars come out of it, and a pair of ears.
func _hat_below() -> Mesh:
	var kit := HauntedKit.new().tube(0.82, 0.72, 0.94, BLACK, Vector3(0, 0.49, 0)).tube(0.84, 0.82, 0.06, BLACK.lightened(0.14), Vector3(0, 0.04, 0)).tube(0.755, 0.735, 0.24, CircusKit.GOLD, Vector3(0, 0.76, 0))
	kit.tube(1.12, 1.2, 0.09, BLACK.lightened(0.07), Vector3(0, 0.98, 0)).ring(1.18, 0.065, BLACK.lightened(0.2), Vector3(0, 1.0, 0)).tube(0.72, 0.72, 0.03, CircusKit.WINE.darkened(0.25), Vector3(0, 1.035, 0))
	for i in 7: DesertKit.star(kit, 0.12 + 0.03 * (i % 2), CircusKit.CREAM, LevelPlan.toward(i * TAU / 7.0) * 0.79 + Vector3.UP * (0.42 if i % 2 else 0.28), Vector3(0, i * TAU / 7.0, 0))
	# The rabbit looks over the edge on one side.
	kit.ball(0.2, Color("fffaf2"), Vector3(-0.62, 1.16, 0.62), Vector3(1.05, 0.95, 0.95))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.085, Color("fffaf2"), Vector3(-0.62 + side * 0.09, 1.44, 0.58), Vector3(0.75, 2.3, 0.6), Vector3(-0.1, 0, -side * 0.2)).ball(0.05, CircusKit.PINK, Vector3(-0.62 + side * 0.09, 1.44, 0.625), Vector3(0.7, 2.5, 0.5), Vector3(-0.1, 0, -side * 0.2))
		kit.ball(0.03, HauntedKit.INK, Vector3(-0.67 + side * 0.075, 1.2, 0.79)).ball(0.075, Color("fffaf2"), Vector3(-0.66 + side * 0.2, 1.04, 0.86), Vector3(1, 0.8, 1.2))
	return kit.ball(0.03, CircusKit.PINK, Vector3(-0.68, 1.13, 0.81)).mesh()

func _tailcoat() -> Mesh:
	var kit := HauntedKit.new().tube(0.27, 0.4, 0.66, COAT, Vector3(0, -0.02, 0)).ball(0.4, COAT.lightened(0.06), Vector3(0, 0.24, 0), Vector3(1.12, 0.5, 0.9)).tube(0.5, 0.29, 0.4, COAT, Vector3(0, -0.5, 0))
	kit.tube(0.3, 0.29, 0.1, CircusKit.GOLD, Vector3(0, -0.32, 0))
	kit.ball(0.24, FACE, Vector3(0, 0.12, 0.24), Vector3(0.8, 1.35, 0.6))
	for i in 3:
		kit.box(Vector3(0.5 - i * 0.07, 0.05, 0.05), CircusKit.GOLD, Vector3(0, 0.12 - i * 0.14, 0.4 - i * 0.045), Vector3(-0.2, 0, 0))
		for side: float in [-1.0, 1.0]: kit.ball(0.05, CircusKit.GOLD, Vector3(side * (0.25 - i * 0.035), 0.12 - i * 0.14, 0.385 - i * 0.045))
	# Two tails behind her, a lace collar that stands up, a bow with a stone.
	for side: float in [-1.0, 1.0]:
		kit.tube(0.05, 0.2, 0.9, COAT.darkened(0.08), Vector3(side * 0.22, -0.72, -0.36), Vector3(0.42, 0, -side * 0.12), Vector3(1, 1, 0.4))
		kit.ball(0.17, CircusKit.CREAM, Vector3(side * 0.16, 0.4, 0.26), Vector3(1.3, 0.75, 0.5), Vector3(0, 0, side * 0.3))
	for i in 9:
		var a := (i - 4) * 0.36 + PI
		kit.ball(0.17, FACE if i % 2 else CircusKit.GOLD, Vector3(sin(a) * 0.4, 0.52, cos(a) * 0.4), Vector3(0.8, 1.35, 0.35), Vector3(0.35, a, 0))
	return kit.ball(0.075, CircusKit.TEAL, Vector3(0, 0.4, 0.33)).mesh()

func _epaulette() -> Mesh:
	var kit := HauntedKit.new().ball(0.24, CircusKit.GOLD, Vector3.ZERO, Vector3(1.2, 0.5, 1.1))
	for i in 9: kit.tube(0.035, 0.03, 0.2, CircusKit.GOLD.lightened(0.15), LevelPlan.toward(i * TAU / 9.0) * 0.24 + Vector3.DOWN * 0.1)
	return kit.ball(0.09, COAT, Vector3(0, 0.12, 0)).mesh()

func _head() -> Mesh:
	var kit := HauntedKit.new().tube(0.13, 0.12, 0.2, FACE.darkened(0.04), Vector3(0, -0.06, 0)).ball(0.44, FACE, Vector3(0, 0.36, 0), Vector3(0.94, 1.1, 0.92)).ball(0.06, FACE.darkened(0.05), Vector3(0, 0.33, 0.42), Vector3(0.8, 1.3, 1.2))
	# Hair rolled up at both sides, like the ends of a scroll.
	kit.ball(0.45, HAIR, Vector3(0, 0.45, -0.1), Vector3(1.02, 1.0, 0.95))
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var a := i * 0.95
			kit.ball(0.15 - 0.012 * i, HAIR.lightened(0.06 * (i % 2)), Vector3(side * (0.46 + sin(a) * 0.1 * (1.0 - i * 0.1)), 0.24 + cos(a) * 0.14 * (1.0 - i * 0.1), 0.05 + 0.03 * i))
		# Lids like curtains, one thin brow each, a red spot on the cheek.
		kit.ball(0.1, Color.WHITE, Vector3(side * 0.16, 0.42, 0.36), Vector3(1.05, 0.95, 0.4), Vector3(0, side * 0.35, 0)).ball(0.105, CircusKit.TEAL, Vector3(side * 0.165, 0.475, 0.36), Vector3(1.12, 0.62, 0.5), Vector3(0, side * 0.35, side * 0.25))
		kit.ball(0.12, HAIR, Vector3(side * 0.18, 0.6, 0.345), Vector3(1.05, 0.17, 0.4), Vector3(0, side * 0.3, side * 0.42)).ball(0.075, CircusKit.PINK, Vector3(side * 0.26, 0.27, 0.32), Vector3(1, 1, 0.35), Vector3(0, side * 0.6, 0))
	kit.ring(0.115, 0.018, CircusKit.GOLD, Vector3(0.16, 0.42, 0.41), Vector3(PI / 2.0, 0.3, 0)).tube(0.008, 0.008, 0.34, CircusKit.GOLD, Vector3(0.29, 0.24, 0.37), Vector3(0, 0, 0.2))
	kit.ball(0.085, CircusKit.RED, Vector3(0, 0.15, 0.37), Vector3(1.15, 0.5, 0.5)).ball(0.045, CircusKit.RED, Vector3(0.09, 0.175, 0.36), Vector3(1.3, 0.4, 0.5), Vector3(0, 0, 0.5))
	# The other hat.
	kit.tube(0.7, 0.72, 0.07, BLACK, Vector3(0, 0.78, -0.02), Vector3(-0.06, 0, 0)).ring(0.7, 0.045, BLACK.lightened(0.18), Vector3(0, 0.79, -0.02), Vector3(-0.06, 0, 0)).tube(0.4, 0.5, 0.86, BLACK, Vector3(0, 1.22, -0.05), Vector3(-0.06, 0, 0)).tube(0.51, 0.47, 0.06, BLACK.lightened(0.14), Vector3(0, 1.66, -0.08), Vector3(-0.06, 0, 0))
	kit.tube(0.42, 0.435, 0.2, COAT, Vector3(0, 0.92, -0.03), Vector3(-0.06, 0, 0))
	for i in 3: kit.ball(0.12 - 0.02 * i, CircusKit.CREAM, Vector3(0.44 + 0.07 * i, 1.04 + 0.2 * i, 0.0 - 0.05 * i), Vector3(0.6, 1.4, 1.0), Vector3(0, 0, -0.3 - 0.12 * i))
	return kit.mesh()

## Her eyes and the stars on her hatband light up together.
func _looks() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]: kit.ball(0.05, HauntedKit.INK, Vector3(side * 0.155, 0.41, 0.4), Vector3(0.85, 1.2, 0.5))
	for i in 5:
		var a := (i - 2) * 0.62
		DesertKit.star(kit, 0.1 if i != 2 else 0.15, CircusKit.GOLD, Vector3(sin(a) * 0.45, 0.93, cos(a) * 0.45 - 0.03), Vector3(0, a, 0))
	return kit.mesh()

func _sleeve() -> Mesh: return HauntedKit.new().ball(0.16, COAT).tube(0.1, 0.14, 0.28, COAT.lightened(0.07), Vector3(0, 0.12, 0)).mesh()

func _glove() -> Mesh:
	var kit := HauntedKit.new().ball(0.1, COAT).tube(0.1, 0.12, 0.2, COAT.lightened(0.07), Vector3(0, 0.12, 0)).tube(0.13, 0.2, 0.12, CircusKit.GOLD, Vector3(0, 0.25, 0)).ball(0.15, Color.WHITE, Vector3(0, 0.39, 0), Vector3(1, 1.1, 0.9))
	for i in 3: kit.ball(0.055, Color.WHITE, Vector3((i - 1) * 0.085, 0.52, 0.05), Vector3(0.9, 1.7, 0.9))
	return kit.mesh()

func _cane() -> Mesh:
	var kit := HauntedKit.new()
	for i in 9: kit.tube(0.05, 0.05, 0.21, [CircusKit.RED, CircusKit.CREAM][i % 2], Vector3(0, -0.3 + i * 0.2, 0))
	kit.ball(0.1, CircusKit.GOLD, Vector3(0, -0.45, 0)).ball(0.13, CircusKit.GOLD, Vector3(0, 1.45, 0))
	return DesertKit.star(kit, 0.36, CircusKit.GOLD, Vector3(0, 1.82, 0)).mesh()

## Folded now. It brought her down.
func _umbrella() -> Mesh:
	var kit := TableKit.pour(LevelKit.new().lathe([[0.03, -0.75, CircusKit.GOLD], [0.05, -0.62, CircusKit.stripes(CircusKit.TEAL, CircusKit.CREAM, 12)], [0.19, 0.3, CircusKit.stripes(CircusKit.TEAL, CircusKit.CREAM, 12)], [0.05, 0.42, CircusKit.GOLD], [0.035, 0.75, CircusKit.GOLD], [0.0, 0.76, CircusKit.GOLD]], 12), HauntedKit.new(), Vector3(0.04, 0, 0), Vector3(0.9, 0, 0))
	return kit.mesh()

## The rabbit, for the end: free at last.
static func rabbit() -> Mesh:
	var white := Color("fffaf2")
	var kit := HauntedKit.new().ball(0.3, white, Vector3(0, 0.3, 0), Vector3(0.95, 1.0, 0.95)).ball(0.27, white, Vector3(0, 0.74, 0.06), Vector3(1.05, 0.95, 0.95)).ball(0.12, white, Vector3(0, 0.26, -0.3))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.095, white, Vector3(side * 0.12, 1.14, 0.0), Vector3(0.75, 2.5, 0.6), Vector3(0, 0, -side * 0.18)).ball(0.055, CircusKit.PINK, Vector3(side * 0.12, 1.14, 0.05), Vector3(0.7, 2.7, 0.5), Vector3(0, 0, -side * 0.18)).ball(0.13, white, Vector3(side * 0.16, 0.06, 0.12), Vector3(1, 0.6, 1.6))
	CircusLook.eyes(kit, 0.12, 0.05, Vector3(0, 0.79, 0.29))
	kit.ball(0.035, CircusKit.PINK, Vector3(0, 0.71, 0.32)).ball(0.13, CircusKit.RED, Vector3(0, 0.5, 0.2), Vector3(1.6, 0.6, 0.5))
	return kit.mesh()
