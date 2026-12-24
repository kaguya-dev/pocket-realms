extends HauntedCountLook
## Doctor Patchwork: sewn together from many toys, by himself. A square head with bolts, a long
## white coat, goggles and two coils on his back that hum.

const GREEN := Color("8fcf7a")
const PINK := Color("f29ab5")
const COAT := Color("f6f3ea")
const THREAD := Color("5a3a5e")
const COPPER := Color("e08a4a")
const SPARK := Color("8ff7ff")
const COLORS := {"joint": THREAD, "sleeve": COAT, "cuff": Color("bfe3ea"), "glove": Color("e65a7a"), "trousers": Color("6a6fb0"), "shoe": THREAD, "trim": COPPER}

func _shape(part: String) -> Mesh:
	return HauntedKit.once("patch_" + part, {"body": _body, "cape": _tails, "head": _block, "eyes": _lamps,
		"arm": BossParts.arm.bind(COLORS, 1.3), "hand": BossParts.hand.bind(COLORS, 1.35), "thigh": BossParts.thigh.bind(COLORS, 1.2), "shoe": BossParts.shoe.bind(COLORS, 1.3)}[part])

func _put_bow(_chest: Node3D, head: Node3D, mat: Material) -> MeshInstance3D:
	return HauntedKit.put(head, HauntedKit.once("patch_goggles", func():
		var kit := HauntedKit.new().ring(0.47, 0.05, THREAD, Vector3.ZERO, Vector3.ZERO, Vector3(1.04, 1, 0.92))
		for side: float in [-1.0, 1.0]:
			kit.tube(0.17, 0.17, 0.16, COPPER, Vector3(side * 0.19, 0.03, 0.43), Vector3(PI / 2 - 0.25, 0, 0)).tube(0.13, 0.13, 0.03, SPARK, Vector3(side * 0.19, 0.05, 0.52), Vector3(PI / 2 - 0.25, 0, 0))
		return kit.mesh()), mat, Vector3(0, 0.78, 0))

func _body() -> Mesh:
	var kit := HauntedKit.new().tube(0.4, 0.47, 0.66, COAT, Vector3(0, -0.14, 0)).ball(0.47, COAT, Vector3(0, 0.18, 0), Vector3(1.05, 0.4, 0.95))
	# Shirt and tie between the lapels.
	kit.box(Vector3(0.26, 0.5, 0.06), PINK, Vector3(0, 0.0, 0.43)).box(Vector3(0.1, 0.36, 0.05), THREAD, Vector3(0, 0.0, 0.475)).ball(0.08, THREAD, Vector3(0, 0.19, 0.46))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.12, 0.5, 0.06), COAT.darkened(0.12), Vector3(side * 0.19, 0.02, 0.43), Vector3(0, side * 0.3, side * 0.2))
		kit.box(Vector3(0.2, 0.17, 0.05), COAT.darkened(0.1), Vector3(side * 0.24, -0.32, 0.36), Vector3(0, side * 0.55, 0))
	kit.tube(0.03, 0.03, 0.2, Color("e65a7a"), Vector3(0.22, -0.2, 0.4)).tube(0.03, 0.03, 0.16, Color("4f8dff"), Vector3(0.29, -0.21, 0.36))
	# The coils.
	kit.box(Vector3(0.7, 0.5, 0.26), THREAD, Vector3(0, 0.05, -0.52))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.05, 0.05, 1.15, Color("7a6a96"), Vector3(side * 0.42, 0.72, -0.6), Vector3(0, 0, side * -0.18))
		for i in 5:
			kit.ring(0.13 - i * 0.008, 0.035, COPPER, Vector3(side * (0.35 + i * 0.035), 0.4 + i * 0.16, -0.6), Vector3(0, 0, side * -0.18))
		kit.ball(0.2, SPARK, Vector3(side * 0.53, 1.34, -0.6))
	return kit.mesh()

## The long tails of his coat, with a few stitched squares.
func _tails() -> Mesh:
	var kit := HauntedKit.new()
	for flip: float in [0.0, 1.0]:
		kit.sheet(func(u: float, v: float) -> Vector3:
			var t := (1.0 - u if flip > 0.0 else u) - 0.5
			var a := PI + t * 5.0
			var wide := lerpf(0.45, 0.72, v) - flip * 0.04 + sin(t * 26.0) * 0.03 * v
			return Vector3(-sin(a) * wide, -0.48 - v * 0.62, cos(a) * wide * 0.95),
			func(u: float, v: float) -> Color:
				var square := int(u * 10.0) + int(v * 3.0) * 7
				return ([PINK, GREEN, Color("8ab8f0")][square % 3] if square % 5 == 1 else COAT).darkened(flip * 0.25), 60, 12)
	return kit.mesh()

func _block() -> Mesh:
	var kit := HauntedKit.new()
	# Square, with round edges: a pillow of a head, half green and half pink.
	kit.tube(0.42, 0.46, 0.66, GREEN, Vector3(0, 0.42, 0), Vector3(0, PI / 4, 0), Vector3(1.0, 1, 0.95)).ball(0.44, GREEN, Vector3(0, 0.14, 0.02), Vector3(1.05, 0.55, 1))
	kit.tube(0.47, 0.45, 0.2, THREAD, Vector3(0, 0.82, 0), Vector3.ZERO, Vector3(1.0, 1, 0.95))
	for i in 9:
		var a := (i - 4) * 0.36
		kit.tube(0.0, 0.085, 0.2, THREAD, Vector3(sin(a) * 0.43, 0.68, cos(a) * 0.41))
	kit.ball(0.2, PINK, Vector3(-0.27, 0.2, 0.28), Vector3(0.9, 1.0, 0.6), Vector3(0, -0.7, 0))
	for i in 4:
		kit.box(Vector3(0.1, 0.028, 0.03), THREAD, Vector3(-0.13 - i * 0.02, 0.36 - i * 0.09, 0.435), Vector3(0, -0.3, 0.2)).box(Vector3(0.028, 0.11, 0.04), THREAD, Vector3(0.09 * i - 0.05, 0.12, 0.44 - i * 0.02))
	kit.box(Vector3(0.36, 0.03, 0.04), THREAD, Vector3(0.09, 0.12, 0.435))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.09, 0.09, 0.28, COPPER, Vector3(side * 0.5, 0.2, 0), Vector3(0, 0, PI / 2)).tube(0.15, 0.15, 0.08, COPPER.lightened(0.2), Vector3(side * 0.66, 0.2, 0), Vector3(0, 0, PI / 2))
		kit.box(Vector3(0.24, 0.07, 0.08), THREAD, Vector3(side * 0.18, 0.6, 0.42), Vector3(0, side * 0.3, side * 0.18))
	return kit.mesh()

func _lamps() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		var size := 0.13 if side < 0.0 else 0.095
		kit.ball(size, Color("fff59a"), Vector3(side * 0.18, 0.46, 0.4), Vector3(1, 1, 0.55), Vector3(0, side * 0.3, 0)).ball(size * 0.42, HauntedKit.INK, Vector3(side * 0.17, 0.46, 0.4 + size * 0.5))
	return kit.mesh()
