extends DesertKnightLook
## Diggory Scoop: a toy excavator. Two crawler tracks, a cab with eyes in the windscreen, a boom for
## an arm with a scoop as big as you, and a stop sign that nobody obeys.

const PAINT := Color("ffc02e")
const DARK := Color("4a4468")
const STEEL := Color("b9c4dc")
const GLASS := Color("35506f")
const RED := Color("f2694a")

func _shape(part: String) -> Mesh:
	return HauntedKit.once("digger_" + part, {"keep": _tracks, "chest": _engine, "tower1": _exhaust, "tower-1": _exhaust, "helmet": _cab,
		"eyes": _lights, "arm": _boom, "fist": _joint, "spade": _scoop, "shield": _sign}[part])

func _tilt() -> float: return -0.12

func _tracks() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		var x := side * 0.62
		var flat := Vector3(0, 0, PI / 2)
		kit.box(Vector3(0.44, 0.46, 1.25), DARK, Vector3(x, 0.27, 0))
		for end: float in [-1.0, 1.0]:
			kit.tube(0.23, 0.23, 0.44, DARK, Vector3(x, 0.27, end * 0.62), flat).tube(0.14, 0.14, 0.48, PAINT, Vector3(x, 0.27, end * 0.62), flat)
		kit.tube(0.14, 0.14, 0.48, PAINT, Vector3(x, 0.22, 0), flat)
		for i in 7:
			kit.box(Vector3(0.48, 0.06, 0.1), DARK.lightened(0.22), Vector3(x, 0.52, (i - 3) * 0.2))
			kit.box(Vector3(0.48, 0.1, 0.06), DARK.lightened(0.22), Vector3(x, 0.14 + 0.1 * (i % 3), (0.86 if i < 3 else -0.86) if i != 3 else 0.0))
	kit.box(Vector3(0.9, 0.24, 1.0), PAINT.darkened(0.18), Vector3(0, 0.36, 0)).tube(0.42, 0.42, 0.2, STEEL, Vector3(0, 0.56, 0))
	# A bumper with black stripes.
	kit.box(Vector3(0.86, 0.2, 0.12), PAINT, Vector3(0, 0.3, 0.56))
	for i in 4:
		kit.box(Vector3(0.1, 0.21, 0.13), DARK, Vector3((i - 1.5) * 0.22, 0.3, 0.562), Vector3(0, 0, 0.45))
	return kit.mesh()

func _engine() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(1.05, 0.6, 0.86), PAINT, Vector3(0, -0.08, -0.05)).box(Vector3(1.12, 0.12, 0.93), PAINT.lightened(0.25), Vector3(0, 0.24, -0.05)).box(Vector3(1.12, 0.1, 0.93), DARK, Vector3(0, -0.38, -0.05))
	# A grille that looks like a chin, bolts, and the heavy weight behind.
	kit.box(Vector3(0.6, 0.32, 0.08), DARK, Vector3(0, -0.1, 0.4))
	for i in 4:
		kit.box(Vector3(0.54, 0.035, 0.1), STEEL, Vector3(0, -0.21 + i * 0.075, 0.41))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.075, Color("fff3b0"), Vector3(side * 0.42, 0.0, 0.4), Vector3(1, 1, 0.5)).ball(0.05, RED, Vector3(side * 0.42, -0.2, 0.4), Vector3(1, 1, 0.5))
	kit.ball(0.52, DARK, Vector3(0, -0.08, -0.45), Vector3(1.0, 0.6, 0.5))
	return kit.mesh()

func _exhaust() -> Mesh:
	var kit := HauntedKit.new().ball(0.2, PAINT.darkened(0.12), Vector3.ZERO, Vector3(1.1, 0.7, 1.1)).tube(0.12, 0.12, 0.5, STEEL, Vector3(0, 0.26, 0)).tube(0.15, 0.17, 0.12, DARK, Vector3(0, 0.55, 0))
	for i in 3:
		kit.ball(0.09 + i * 0.03, Color("c9bfdc").lightened(0.2 * i), Vector3(0.09 * i, 0.68 + i * 0.17, -0.09 * i))
	return kit.mesh()

func _cab() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.98, 0.2, 0.86), PAINT, Vector3(0, 0.1, 0)).box(Vector3(0.88, 0.6, 0.74), GLASS, Vector3(0, 0.46, 0)).box(Vector3(1.08, 0.15, 0.98), PAINT, Vector3(0, 0.82, 0.02)).box(Vector3(0.94, 0.08, 0.84), PAINT.lightened(0.28), Vector3(0, 0.92, 0.02))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.box(Vector3(0.1, 0.62, 0.1), PAINT, Vector3(x * 0.43, 0.46, z * 0.36))
		kit.box(Vector3(0.3, 0.07, 0.1), DARK, Vector3(x * 0.2, 0.7, 0.42), Vector3(0, 0, x * 0.28))
		# Mirrors stick out like ears.
		kit.box(Vector3(0.22, 0.04, 0.04), DARK, Vector3(x * 0.58, 0.62, 0.3)).ball(0.12, STEEL, Vector3(x * 0.7, 0.55, 0.3), Vector3(0.7, 1.3, 0.5))
	# A grin across the hood, and the beacon.
	for i in 7:
		var t := (i - 3) / 3.0
		kit.ball(0.04, DARK, Vector3(t * 0.24, 0.07 + t * t * 0.07, 0.44))
	kit.tube(0.17, 0.17, 0.06, DARK, Vector3(0, 0.98, 0)).ball(0.17, RED, Vector3(0, 1.05, 0), Vector3(1, 1.15, 1)).ball(0.06, Color.WHITE, Vector3(-0.06, 1.15, 0.1))
	return kit.mesh()

func _lights() -> Mesh:
	return BossParts.eyes(HauntedKit.new(), 0.47, 0.38, 0.19, 0.15).mesh()

func _boom() -> Mesh:
	return HauntedKit.new().tube(0.2, 0.2, 0.3, DARK, Vector3.ZERO, Vector3(PI / 2, 0, 0)).box(Vector3(0.24, 0.4, 0.24), PAINT, Vector3(0, 0.17, 0)).tube(0.05, 0.05, 0.34, STEEL, Vector3(0, 0.16, 0.17)).mesh()

func _joint() -> Mesh:
	var kit := HauntedKit.new().tube(0.17, 0.17, 0.28, DARK, Vector3.ZERO, Vector3(PI / 2, 0, 0)).box(Vector3(0.21, 0.36, 0.21), PAINT, Vector3(0, 0.17, 0)).tube(0.045, 0.045, 0.3, STEEL, Vector3(0, 0.16, 0.15))
	return kit.tube(0.16, 0.16, 0.3, DARK, Vector3(0, 0.38, 0), Vector3(PI / 2, 0, 0)).mesh()

## The stick goes on past his fist; the scoop at its end opens to the front.
func _scoop() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.2, 1.2, 0.2), PAINT, Vector3(0, 0.45, 0)).tube(0.05, 0.05, 0.8, STEEL, Vector3(0, 0.6, -0.17)).tube(0.17, 0.17, 0.34, DARK, Vector3(0, 1.08, 0), Vector3(0, 0, PI / 2))
	kit.box(Vector3(0.92, 0.12, 0.6), RED, Vector3(0, 1.18, 0.16)).box(Vector3(0.92, 0.72, 0.12), RED, Vector3(0, 1.5, -0.14), Vector3(0.12, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.1, 0.66, 0.52), RED.darkened(0.12), Vector3(side * 0.43, 1.46, 0.12))
	for i in 4:
		kit.tube(0.085, 0.0, 0.3, STEEL, Vector3((i - 1.5) * 0.25, 1.97, -0.08))
	kit.ball(0.36, DRY, Vector3(0, 1.42, 0.12), Vector3(1.05, 0.8, 0.7)).ball(0.13, DRY.lightened(0.12), Vector3(0.18, 1.62, 0.3))
	return kit.mesh()

## Faces +X, away from his arm.
func _sign() -> Mesh:
	var kit := HauntedKit.new()
	var flat := Vector3(0, 0, -PI / 2)
	kit.tube(0.045, 0.045, 0.7, STEEL, Vector3(-0.06, -0.3, 0)).tube(0.42, 0.42, 0.07, Color.WHITE, Vector3(0, 0.12, 0), flat).tube(0.36, 0.36, 0.09, RED, Vector3(0, 0.12, 0), flat)
	return kit.box(Vector3(0.12, 0.13, 0.5), Color.WHITE, Vector3(0, 0.12, 0)).mesh()
