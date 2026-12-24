extends HauntedCountLook
## Lady Mothilda: a moth in a ball gown. Broad wings with eyes on them, feathery feelers and a fur
## collar. She hangs on strings like her cousin the Count.

const FUR := Color("fff3dc")
const WING := Color("f2b872")
const WING_EDGE := Color("8a4f78")
const GOWN := Color("3fa594")
const FACE := Color("d9c7ea")
const COLORS := {"joint": WOOD, "sleeve": FUR, "cuff": GOWN, "glove": Color("fffaf0"), "trousers": GOWN, "shoe": WING_EDGE, "trim": GOLD}

func _shape(part: String) -> Mesh:
	return HauntedKit.once("moth_" + part, {"body": _gown, "cape": _wings, "head": _head_shape, "eyes": _big_eyes,
		"arm": BossParts.arm.bind(COLORS, 0.85), "hand": BossParts.hand.bind(COLORS, 0.85), "thigh": BossParts.thigh.bind(COLORS, 0.85), "shoe": BossParts.shoe.bind(COLORS, 0.85)}[part])

func _put_bow(_chest: Node3D, head: Node3D, mat: Material) -> MeshInstance3D:
	var tiara := HauntedKit.put(head, HauntedKit.once("moth_tiara", func():
		var kit := HauntedKit.new()
		for i in 5:
			var a := (i - 2) * 0.42
			kit.tube(0.075, 0.0, 0.34 - absf(i - 2) * 0.06, GOLD, Vector3(sin(a) * 0.4, 0.12, cos(a) * 0.4)).ball(0.055, Color("ff7eb0"), Vector3(sin(a) * 0.42, 0.32 - absf(i - 2) * 0.05, cos(a) * 0.42))
		return kit.mesh()), mat, Vector3(0, 0.72, 0.02))
	tiara.rotation.x = -0.15
	return tiara

func _gown() -> Mesh:
	var kit := HauntedKit.new().tube(0.24, 0.31, 0.42, GOWN, Vector3(0, -0.02, 0))
	# A wide skirt with a wavy hem.
	for layer in [[0.0, 0.98, GOWN], [0.05, 0.62, GOWN.lightened(0.28)]]:
		for flip: float in [0.0, 1.0]:
			kit.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * (1.0 - u if flip > 0.0 else u)
				var wide: float = lerpf(0.25, 0.86 * lerpf(1.0, layer[1], 0.35), pow(v, 0.75)) + sin(a * 9.0) * 0.045 * v + layer[0] - flip * 0.03
				return Vector3(-sin(a) * wide, -0.14 - v * 0.8 * layer[1], cos(a) * wide),
				func(_u: float, v: float) -> Color: return GOLD if v > 0.9 else (layer[2] as Color).darkened(flip * 0.3), 54, 8)
	kit.tube(0.27, 0.27, 0.09, GOLD, Vector3(0, -0.16, 0))
	# The collar.
	for i in 11:
		var a := i * TAU / 11
		kit.ball(0.17, FUR, Vector3(sin(a) * 0.32, 0.2 + 0.03 * (i % 2), cos(a) * 0.32))
	return kit.mesh()

## Two big wings and two small ones, wide open. The eyes on them look at everybody.
func _wings() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		for wing in [[Vector3(1.02, 0.42, -0.42), 0.88, 0.62, 0.5], [Vector3(0.78, -0.5, -0.4), 0.58, 0.5, -0.55]]:
			var at: Vector3 = wing[0] * Vector3(side, 1, 1)
			var turn := Vector3(0, side * 0.22, side * wing[3])
			var tilt := Basis.from_euler(turn)
			kit.ball(1.0, WING_EDGE, at, Vector3(wing[1], wing[2], 0.05), turn)
			for front: float in [1.0, -1.0]:
				var out := tilt * Vector3(0, 0, 0.035 * front)
				kit.ball(1.0, WING, at + out, Vector3(wing[1] * 0.86, wing[2] * 0.82, 0.04), turn)
				kit.ball(1.0, FUR, at + out * 1.6 + tilt * Vector3(side * 0.18, 0, 0), Vector3(0.27, 0.27, 0.04) * wing[2] * 1.7, turn)
				kit.ball(1.0, HauntedKit.INK, at + out * 2.2 + tilt * Vector3(side * 0.18, 0, 0), Vector3(0.14, 0.14, 0.04) * wing[2] * 1.7, turn)
	return kit.mesh()

func _head_shape() -> Mesh:
	var kit := HauntedKit.new().ball(0.45, FACE, Vector3(0, 0.42, 0), Vector3(1.02, 1.0, 0.95)).ball(0.4, FUR, Vector3(0, 0.62, -0.12), Vector3(1.1, 0.8, 1.0))
	for side: float in [-1.0, 1.0]:
		# Feelers like feathers: a curved stem with short barbs.
		for i in 8:
			var t := i / 7.0
			var at := Vector3(side * (0.16 + t * 0.62), 0.86 + sin(t * 2.2) * 0.62, 0.1 + t * 0.12)
			kit.ball(0.055, WING_EDGE, at, Vector3(1.6, 1.2, 1.0), Vector3(0, 0, side * (1.1 - t * 1.4)))
			kit.tube(0.03, 0.0, 0.3 - absf(t - 0.5) * 0.25, WING, at + Vector3(0, 0.12, 0), Vector3(0, 0, -side * 0.3)).tube(0.0, 0.03, 0.26 - absf(t - 0.5) * 0.2, WING, at - Vector3(0, 0.1, 0), Vector3(0, 0, -side * 0.3))
		kit.ball(0.08, Color("ff9ab8"), Vector3(side * 0.3, 0.24, 0.32), Vector3(1, 0.7, 0.4), Vector3(0, side * 0.7, 0))
	kit.ball(0.07, Color("e0486e"), Vector3(0, 0.17, 0.41), Vector3(1.0, 0.7, 0.6))
	return kit.mesh()

func _big_eyes() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.17, Color("ff7a4a"), Vector3(side * 0.21, 0.44, 0.34), Vector3(1.0, 1.25, 0.6), Vector3(0, side * 0.45, side * 0.25))
		kit.ball(0.05, Color.WHITE, Vector3(side * 0.18, 0.53, 0.45))
	return kit.mesh()
