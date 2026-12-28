class_name BossLionessLook
extends DesertKnightLook
## Leona sits up on her drum, as she was taught, but the collar of gold is her own: she took the hoop, bent it round her neck, and
## wears it like a sun. Tawny, round ears, a nose with an opinion.

const FUR := Color("e9a24c")
const PALE := Color("ffe2ae")
const DARK := Color("7a3f34")

func _init(visual: CharacterVisual) -> void:
	super(visual)
	visual.key.scale = Vector3.ONE * 1.05
	visual.key.position = Vector3(0, -0.1, -0.8)

func _shape(part: String) -> Mesh:
	return HauntedKit.once("lioness_" + part, {"keep": _drum, "chest": _chest_fur, "tower1": _plume.bind(1.0), "tower-1": _plume.bind(-1.0), "helmet": _head,
		"eyes": _glare, "arm": _leg, "fist": _paw, "spade": _torch, "shield": _tassel}[part])

func _lift() -> float: return 0.4
func _tilt() -> float: return -0.36

func _drum() -> Mesh:
	var kit := TableKit.pour(CircusKit.pedestal(LevelKit.new(), 0.98, 0.5, Vector3.ZERO, CircusKit.RED, CircusKit.CREAM, 20), HauntedKit.new())
	for i in 10: DesertKit.star(kit, 0.11, CircusKit.GOLD, LevelPlan.toward(i * TAU / 10.0) * 0.95 + Vector3.UP * 0.25, Vector3(0, i * TAU / 10.0, 0))
	# Haunches, hind paws, and a tail that hangs over the edge and curls up again.
	kit.ball(0.6, FUR, Vector3(0, 0.86, -0.12), Vector3(1.1, 0.82, 1.0))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.36, FUR.lightened(0.05), Vector3(side * 0.52, 0.8, 0.12), Vector3(0.8, 1.0, 1.2)).ball(0.23, PALE, Vector3(side * 0.5, 0.6, 0.56), Vector3(1, 0.62, 1.4))
		for i in 3: kit.ball(0.06, DARK, Vector3(side * 0.5 + (i - 1) * 0.12, 0.6, 0.86), Vector3(0.7, 0.9, 0.6))
	for i in 14:
		var t := i / 13.0
		kit.ball(0.12 - 0.03 * t, FUR if i < 11 else DARK, Vector3(0.45 + sin(t * 4.2) * 0.62, 0.82 - sin(t * 3.4) * 0.5 + t * t * 0.95, -0.62 - 0.35 * sin(t * PI)))
	return kit.ball(0.2, DARK, Vector3(-0.1, 1.72, -0.64), Vector3(0.9, 1.3, 0.9)).mesh()

func _chest_fur() -> Mesh:
	var kit := HauntedKit.new().tube(0.4, 0.44, 0.7, FUR, Vector3(0, -0.12, 0)).ball(0.46, FUR.lightened(0.05), Vector3(0, 0.18, 0), Vector3(1.04, 0.55, 1.0)).ball(0.34, PALE, Vector3(0, -0.02, 0.2), Vector3(0.95, 1.25, 0.8))
	return CircusLook.ruff(kit, 0.42, Vector3(0, 0.44, 0), CircusKit.RED, CircusKit.GOLD, 12).mesh()

## Feathers on her shoulders. She loses one with every phase.
func _plume(side: float) -> Mesh:
	var kit := HauntedKit.new().ball(0.2, CircusKit.RED, Vector3.ZERO, Vector3(1.2, 0.7, 1.1)).ring(0.19, 0.045, CircusKit.GOLD, Vector3(0, 0.05, 0))
	for i in 5: kit.ball(0.12 - 0.008 * i, CircusKit.TEAL.lightened(0.1 * (i % 2)), Vector3(side * 0.035 * i * i * 0.5, 0.14 + i * 0.13, -0.02 * i), Vector3(0.7, 1.2, 0.8), Vector3(0, 0, -side * 0.12 * i))
	return kit.mesh()

func _head() -> Mesh:
	var kit := HauntedKit.new()
	# The sun she wears: rays all the way round her face, square to the audience.
	for i in 18:
		var a := TAU * i / 18.0
		var out := Vector3(sin(a), cos(a), 0)
		kit.tube(0.15, 0.02, 0.5 if i % 2 else 0.34, CircusKit.GOLD if i % 2 else CircusKit.RED, Vector3(0, 0.42, -0.26) + out * (0.92 if i % 2 else 0.86), Vector3(0, 0, -a), Vector3(1, 1, 0.45))
	kit.ring(0.68, 0.12, CircusKit.GOLD, Vector3(0, 0.42, -0.24), Vector3(PI / 2.0, 0, 0), Vector3(1, 0.8, 1)).ball(0.66, DARK, Vector3(0, 0.42, -0.24), Vector3(1, 1, 0.2))
	kit.ball(0.52, FUR, Vector3(0, 0.38, 0), Vector3(1.04, 0.94, 0.94)).ball(0.3, PALE, Vector3(0, 0.22, 0.34), Vector3(1.15, 0.78, 0.95))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.2, FUR.darkened(0.06), Vector3(side * 0.4, 0.8, -0.04), Vector3(1, 1.05, 0.55)).ball(0.13, CircusKit.PINK, Vector3(side * 0.4, 0.79, 0.04), Vector3(1, 1.05, 0.5))
		kit.ball(0.15, PALE.lightened(0.2), Vector3(side * 0.12, 0.2, 0.55), Vector3(1, 0.8, 0.8)).ball(0.14, Color("fff6e2"), Vector3(side * 0.22, 0.47, 0.42), Vector3(1.0, 1.0, 0.45), Vector3(0, side * 0.4, side * 0.2))
		# Painted lids: the look of somebody who has waited long enough.
		kit.ball(0.15, CircusKit.TEAL, Vector3(side * 0.225, 0.545, 0.42), Vector3(1.08, 0.62, 0.55), Vector3(0, side * 0.4, side * 0.32))
		for i in 2: kit.tube(0.012, 0.012, 0.36, HauntedKit.INK, Vector3(side * 0.42, 0.22 + i * 0.07, 0.5), Vector3(0, side * -0.5, PI / 2.0 + side * (0.1 - i * 0.22)))
		kit.tube(0.05, 0.0, 0.13, Color.WHITE, Vector3(side * 0.11, 0.07, 0.56), Vector3(PI, 0, 0))
	kit.ball(0.1, DARK, Vector3(0, 0.32, 0.64), Vector3(1.35, 0.8, 0.7)).ball(0.14, HauntedKit.INK, Vector3(0, 0.09, 0.5), Vector3(1.2, 0.5, 0.5))
	# A small crown between the ears, with a stone that fell out of somebody else's.
	kit.tube(0.24, 0.27, 0.13, CircusKit.GOLD, Vector3(0, 0.87, 0.02))
	for i in 5: kit.tube(0.065, 0.01, 0.2, CircusKit.GOLD, Vector3((i - 2) * 0.1, 1.0 - absf(i - 2) * 0.02, 0.2 - absf(i - 2) * 0.045)).ball(0.035, CircusKit.CREAM, Vector3((i - 2) * 0.1, 1.11 - absf(i - 2) * 0.02, 0.2 - absf(i - 2) * 0.045))
	return kit.ball(0.07, CircusKit.RED, Vector3(0, 0.88, 0.28), Vector3(1, 1.2, 0.6)).mesh()

func _glare() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]: kit.ball(0.062, HauntedKit.INK, Vector3(side * 0.205, 0.45, 0.485), Vector3(0.75, 1.3, 0.5))
	return kit.mesh()

func _leg() -> Mesh: return HauntedKit.new().ball(0.19, FUR).tube(0.15, 0.18, 0.28, FUR.lightened(0.05), Vector3(0, 0.12, 0)).mesh()

func _paw() -> Mesh:
	var kit := HauntedKit.new().ball(0.15, FUR).tube(0.15, 0.17, 0.24, FUR.lightened(0.05), Vector3(0, 0.12, 0)).tube(0.2, 0.2, 0.07, CircusKit.GOLD, Vector3(0, 0.25, 0)).ball(0.24, PALE, Vector3(0, 0.42, 0), Vector3(1.05, 0.95, 1))
	for i in 3: kit.ball(0.095, PALE.lightened(0.1), Vector3((i - 1) * 0.15, 0.55, 0.08)).tube(0.035, 0.0, 0.14, Color.WHITE, Vector3((i - 1) * 0.15, 0.66, 0.12), Vector3(0.4, 0, 0))
	return kit.mesh()

## The tamer's torch. She has the tamer's hat, too, somewhere.
func _torch() -> Mesh:
	var kit := HauntedKit.new().tube(0.06, 0.06, 1.4, DARK, Vector3(0, 0.3, 0)).tube(0.1, 0.2, 0.26, CircusKit.GOLD, Vector3(0, 1.06, 0))
	for flame in [[0.27, Vector3(0, 1.32, 0), Color("ff7a2e")], [0.2, Vector3(0.05, 1.54, 0), Color("ffa63d")], [0.13, Vector3(-0.02, 1.76, 0), Color("ffe08a")]]: kit.ball(flame[0], flame[2], flame[1], Vector3(0.9, 1.35, 0.9))
	return kit.mesh()

func _tassel() -> Mesh:
	var kit := HauntedKit.new().ring(0.3, 0.05, CircusKit.GOLD, Vector3(0.05, 0, 0), Vector3(0, 0, PI / 2.0))
	for i in 7:
		var a := TAU * i / 7.0
		kit.tube(0.035, 0.0, 0.2, Color("ff9a3d"), Vector3(0.05, cos(a) * 0.42, sin(a) * 0.42), Vector3(a, 0, 0))
	return kit.mesh()

## Who has been inside all along.
static func kitten() -> Mesh:
	var kit := HauntedKit.new().ball(0.26, FUR, Vector3(0, 0.26, 0), Vector3(0.95, 0.9, 1.2)).ball(0.27, FUR.lightened(0.06), Vector3(0, 0.58, 0.18)).ball(0.13, PALE, Vector3(0, 0.51, 0.38), Vector3(1.2, 0.8, 0.8)).ball(0.04, DARK, Vector3(0, 0.56, 0.48))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.1, FUR, Vector3(side * 0.2, 0.8, 0.14), Vector3(1, 1.1, 0.6)).ball(0.09, PALE, Vector3(side * 0.14, 0.06, 0.2), Vector3(1, 0.7, 1.4))
	CircusLook.eyes(kit, 0.12, 0.05, Vector3(0, 0.64, 0.41))
	return kit.tube(0.04, 0.03, 0.4, FUR, Vector3(0, 0.5, -0.34), Vector3(-0.4, 0, 0)).ball(0.08, DARK, Vector3(0, 0.72, -0.43)).mesh()
