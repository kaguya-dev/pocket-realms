extends DesertKnightLook
## Genie Whoosh: all chest and turban, and nothing but smoke below. His lamp lies half in the sand and
## the smoke winds up out of it.

const SKIN := Color("5a8df0")
const SMOKE := Color("b7a4ff")
const VEST := Color("d8436a")
const SILK := Color("fff4e4")
const GOLD := Color("ffc53d")

func _shape(part: String) -> Mesh:
	return HauntedKit.once("genie_" + part, {"keep": _lamp, "chest": _torso, "tower1": _pad, "tower-1": _pad, "helmet": _turban,
		"eyes": _merry_eyes, "arm": _big_arm, "fist": _big_fist, "spade": _palm, "shield": _bangle}[part])

func _lift() -> float: return 0.55
func _tilt() -> float: return -0.28

func _lamp() -> Mesh:
	var kit := HauntedKit.new().ball(1.0, DRY, Vector3.ZERO, Vector3(1.0, 0.13, 1.0))
	kit.ball(0.55, GOLD, Vector3(0, 0.16, 0.1), Vector3(1.25, 0.46, 0.95)).tube(0.36, 0.44, 0.1, GOLD.lightened(0.25), Vector3(0, 0.38, 0.1)).ring(0.62, 0.045, VEST, Vector3(0, 0.18, 0.1), Vector3.ZERO, Vector3(1.12, 1, 0.86))
	# The spout at one side, the handle at the other.
	for i in 6:
		kit.ball(0.17 - i * 0.014, GOLD, Vector3(0.62 + i * 0.1, 0.17 + i * i * 0.013, 0.1))
	kit.ring(0.2, 0.05, GOLD.darkened(0.1), Vector3(-0.8, 0.26, 0.1), Vector3(PI / 2, 0, 0))
	# Smoke, in turns that get wider toward his belt.
	for i in 16:
		var t := i / 15.0
		var a := t * 9.0
		kit.ball(lerpf(0.17, 0.36, t), SMOKE.lerp(SKIN, t * 0.8).lightened(0.12 * (i % 2)), Vector3(sin(a) * 0.24 * (1.0 - t * 0.6), 0.34 + t * 1.0, cos(a) * 0.24 * (1.0 - t * 0.6)), Vector3(1.1, 0.7, 1.1))
	return kit.mesh()

func _torso() -> Mesh:
	var kit := HauntedKit.new().tube(0.32, 0.5, 0.56, SKIN, Vector3(0, -0.08, 0), Vector3.ZERO, Vector3(1.12, 1, 0.9)).ball(0.52, SKIN, Vector3(0, 0.18, 0), Vector3(1.2, 0.55, 0.92))
	kit.tube(0.385, 0.36, 0.17, SILK, Vector3(0, -0.34, 0)).box(Vector3(0.22, 0.2, 0.1), GOLD, Vector3(0, -0.34, 0.35)).ball(0.065, VEST, Vector3(0, -0.34, 0.41))
	kit.box(Vector3(0.16, 0.42, 0.05), SILK, Vector3(-0.22, -0.55, 0.34), Vector3(-0.25, -0.3, 0.15))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.25, SKIN.lightened(0.12), Vector3(side * 0.22, 0.13, 0.34), Vector3(1.05, 0.78, 0.55))
		# An open vest with a golden hem.
		kit.ball(0.5, VEST, Vector3(side * 0.24, 0.02, -0.07), Vector3(0.82, 0.88, 0.92))
		kit.tube(0.035, 0.035, 0.66, GOLD, Vector3(side * 0.47, 0.04, 0.33), Vector3(-0.08, 0, side * 0.2))
	kit.ring(0.36, 0.05, GOLD, Vector3(0, 0.36, 0.1), Vector3(0.5, 0, 0)).ball(0.1, DesertKit.TEAL, Vector3(0, 0.2, 0.5), Vector3(1, 1.2, 0.6))
	return kit.mesh()

## A cloud on a golden shoulder plate.
func _pad() -> Mesh:
	var kit := HauntedKit.new().ball(0.27, GOLD, Vector3.ZERO, Vector3(1.15, 0.6, 1.15))
	for i in 5:
		var a := TAU * i / 5.0
		kit.ball(0.15, SMOKE.lightened(0.15 * (i % 2)), Vector3(sin(a) * 0.17, 0.2, cos(a) * 0.17))
	kit.ball(0.18, SMOKE.lightened(0.2), Vector3(0, 0.34, 0)).ball(0.1, SMOKE.lightened(0.3), Vector3(0.06, 0.54, 0))
	return kit.mesh()

func _turban() -> Mesh:
	var kit := HauntedKit.new().ball(0.45, SKIN, Vector3(0, 0.34, 0.04), Vector3(0.95, 1.0, 0.95)).tube(0.2, 0.24, 0.16, SKIN.darkened(0.12), Vector3(0, -0.06, 0))
	# Folds that cross in front, a jewel and a plume.
	for i in 5:
		kit.ring(0.5 - i * 0.055, 0.15, SILK if i % 2 == 0 else Color("ffd9a8"), Vector3(0, 0.76 + i * 0.12, -0.06), Vector3(0.1, 0, 0.16 * (1 if i % 2 else -1)))
	kit.ball(0.36, SILK, Vector3(0, 1.22, -0.08), Vector3(1, 0.75, 1)).ball(0.12, VEST, Vector3(0, 1.5, -0.08))
	kit.ball(0.17, GOLD, Vector3(0, 0.88, 0.53), Vector3(1, 1.15, 0.5)).ball(0.11, DesertKit.TEAL, Vector3(0, 0.88, 0.6), Vector3(1, 1.15, 0.6))
	for i in 7:
		kit.ball(0.15 - i * 0.008, VEST.lightened(0.12 * (i % 2)), Vector3(0, 1.08 + i * 0.13, 0.44 - 0.022 * i * i), Vector3(1.0 + 0.1 * i, 1.0, 0.4), Vector3(-0.12 * i, 0, 0))
	# Big grin, curled moustache, pointed beard, one earring.
	kit.ball(0.2, Color("37254f"), Vector3(0, 0.13, 0.41), Vector3(1.05, 0.5, 0.4)).box(Vector3(0.28, 0.05, 0.05), Color.WHITE, Vector3(0, 0.17, 0.48))
	kit.ball(0.1, SKIN.lightened(0.2), Vector3(0, 0.32, 0.5), Vector3(1.1, 1, 1))
	kit.tube(0.0, 0.11, 0.36, Color("37254f"), Vector3(0, -0.13, 0.42), Vector3(-0.35, 0, 0))
	for side: float in [-1.0, 1.0]:
		for i in 5:
			kit.ball(0.065 - i * 0.007, Color("37254f"), Vector3(side * (0.07 + i * 0.09), 0.23 + 0.016 * i * i, 0.5 - 0.022 * i * i))
		kit.box(Vector3(0.2, 0.05, 0.06), Color("37254f"), Vector3(side * 0.18, 0.585, 0.43), Vector3(0, side * 0.35, side * 0.25))
		kit.ball(0.1, SKIN, Vector3(side * 0.45, 0.34, 0.02), Vector3(0.6, 1.5, 0.8))
	kit.ring(0.1, 0.028, GOLD, Vector3(0.5, 0.12, 0.03), Vector3(PI / 2, 0, 0))
	return kit.mesh()

func _merry_eyes() -> Mesh:
	return BossParts.eyes(HauntedKit.new(), 0.43, 0.42, 0.17, 0.1).mesh()

func _big_arm() -> Mesh:
	return HauntedKit.new().ball(0.23, SKIN).ball(0.2, SKIN.lightened(0.08), Vector3(0, 0.15, 0), Vector3(1, 1.25, 1)).tube(0.215, 0.215, 0.07, GOLD, Vector3(0, 0.1, 0)).mesh()

func _big_fist() -> Mesh:
	var kit := HauntedKit.new().ball(0.17, SKIN).tube(0.17, 0.21, 0.24, SKIN, Vector3(0, 0.12, 0)).tube(0.23, 0.23, 0.15, GOLD, Vector3(0, 0.25, 0)).ball(0.23, SKIN.lightened(0.1), Vector3(0, 0.44, 0))
	for i in 3:
		kit.ball(0.085, SKIN.lightened(0.22), Vector3((i - 1) * 0.13, 0.55, 0.13))
	return kit.mesh()

## A fan of palm leaves on a long stick: his spade.
func _palm() -> Mesh:
	var kit := HauntedKit.new().tube(0.055, 0.055, 1.6, GOLD, Vector3(0, 0.45, 0)).ball(0.1, VEST, Vector3(0, -0.36, 0))
	for i in 7:
		var a := (i - 3) * 0.36
		kit.ball(0.34, Color("3fae74") if i % 2 else Color("6fcf7f"), Vector3(sin(a) * 0.52, 1.28 + cos(a) * 0.52, 0), Vector3(0.42, 1.45, 0.16), Vector3(0, 0, -a))
	kit.ball(0.17, GOLD, Vector3(0, 1.24, 0), Vector3(1.1, 0.9, 0.8))
	return kit.mesh()

func _bangle() -> Mesh:
	return HauntedKit.new().ring(0.16, 0.05, GOLD, Vector3(-0.3, -0.1, 0)).mesh()
