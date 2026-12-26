extends HauntedCountLook
## Baron von Straw: a scarecrow who gave himself a title. A sack for a head, a hat as wide as a
## table, a pitchfork, and a crow that isn't scared at all.

const SACK := Color("e8c78a")
const STRAW := Color("ffd860")
const COAT := Color("5f9447")
const PATCH := Color("e2673f")
const FELT := Color("7a4a3a")
const COLORS := {"joint": STRAW, "sleeve": COAT, "cuff": STRAW, "glove": Color("c9854a"), "trousers": Color("5a6fae"), "shoe": FELT, "trim": STRAW}

func _shape(part: String) -> Mesh:
	return HauntedKit.once("straw_" + part, {"body": _coat, "cape": _poncho, "head": _sack, "eyes": _buttons,
		"arm": BossParts.arm.bind(COLORS, 1.0), "hand": _tufted_hand, "thigh": BossParts.thigh.bind(COLORS, 1.0), "shoe": BossParts.shoe.bind(COLORS, 1.0)}[part])

func _put_bow(_chest: Node3D, head: Node3D, mat: Material) -> MeshInstance3D:
	var hat := HauntedKit.put(head, HauntedKit.once("straw_hat", _hat), mat, Vector3(0, 0.7, -0.04))
	hat.rotation = Vector3(-0.2, 0, 0.12)
	if LookParts.crafted:          # pushed back, or the brim hides all of him from the game's camera
		hat.rotation.x = -0.55
		hat.position += Vector3(0, 0.06, -0.14)
	return hat

func _add_more(_chest: Node3D, mat: Material) -> void:
	HauntedKit.put(FoeLook.on_bone(_visual, "handslot.r"), HauntedKit.once("straw_fork", _fork), mat)

func _coat() -> Mesh:
	var kit := HauntedKit.new().tube(0.36, 0.38, 0.62, COAT, Vector3(0, -0.12, 0)).ball(0.38, COAT, Vector3(0, 0.17, 0), Vector3(1.05, 0.45, 1))
	kit.tube(0.39, 0.39, 0.09, WOOD, Vector3(0, -0.34, 0)).ball(0.1, STRAW, Vector3(0.03, -0.34, 0.39))
	kit.box(Vector3(0.24, 0.24, 0.04), PATCH, Vector3(-0.17, -0.08, 0.345), Vector3(-0.05, -0.45, 0.15)).box(Vector3(0.18, 0.18, 0.04), Color("6fb6d9"), Vector3(0.2, 0.05, 0.335), Vector3(-0.05, 0.5, -0.2))
	# Straw sticks out below and at the neck.
	for i in 14:
		var a := i * TAU / 14
		kit.tube(0.0, 0.07, 0.34, STRAW if i % 2 else STRAW.darkened(0.15), Vector3(sin(a) * 0.33, -0.55, cos(a) * 0.33), Vector3(cos(a) * -0.35, 0, sin(a) * 0.35))
		kit.tube(0.06, 0.0, 0.26, STRAW if i % 2 else STRAW.darkened(0.15), Vector3(sin(a) * 0.33, 0.29, cos(a) * 0.3), Vector3(cos(a) * 1.0, 0, -sin(a) * 1.0))
	return kit.mesh()

## A short ragged cloak with a checked pattern.
func _poncho() -> Mesh:
	var kit := HauntedKit.new()
	for flip: float in [0.0, 1.0]:
		kit.sheet(func(u: float, v: float) -> Vector3:
			var t := (1.0 - u if flip > 0.0 else u) - 0.5
			var a := PI + t * 4.4
			var wide := lerpf(0.42, 0.86, pow(v, 0.7)) - flip * 0.04
			var rag := absf(fposmod(t * 14.0, 1.0) - 0.5) * 0.36 * smoothstep(0.75, 1.0, v)
			return Vector3(-sin(a) * wide, 0.02 - v * 0.78 + rag, cos(a) * wide),
			func(u: float, v: float) -> Color: return (PATCH if (int(u * 14.0) + int(v * 4.0)) % 2 == 0 else PATCH.lightened(0.3)).darkened(flip * 0.3), 56, 12)
	return kit.mesh()

func _tufted_hand() -> Mesh:
	var kit := HauntedKit.new().ball(0.11, STRAW).tube(0.13, 0.16, 0.2, COAT, Vector3(0, 0.14, 0)).ball(0.15, Color("c9854a"), Vector3(0, 0.38, 0), Vector3(1, 1.15, 0.9))
	for i in 9:
		var a := i * TAU / 9
		kit.tube(0.05, 0.0, 0.24, STRAW, Vector3(sin(a) * 0.15, 0.28, cos(a) * 0.15), Vector3(cos(a) * 0.8, 0, -sin(a) * 0.8))
	return kit.mesh()

func _sack() -> Mesh:
	var kit := HauntedKit.new().ball(0.48, SACK, Vector3(0, 0.4, 0), Vector3(1.0, 0.98, 0.95)).tube(0.33, 0.24, 0.16, SACK.darkened(0.12), Vector3(0, 0.02, 0)).ring(0.27, 0.05, FELT, Vector3(0, 0.05, 0))
	# A stitched grin, a carrot nose and straw hair.
	for i in 7:
		var x := (i - 3) * 0.095
		var y := 0.2 + x * x * 1.3
		kit.box(Vector3(0.105, 0.03, 0.04), HauntedKit.INK, Vector3(x, y, 0.43 - x * x * 0.55), Vector3(0, x * 1.1, x * 2.2)).box(Vector3(0.028, 0.13, 0.04), HauntedKit.INK, Vector3(x, y, 0.44 - x * x * 0.55), Vector3(0, x * 1.1, 0))
	kit.tube(0.085, 0.0, 0.42, Color("ff8a3d"), Vector3(0, 0.36, 0.6), Vector3(PI / 2 + 0.12, 0, 0))
	for i in 12:
		var a := 1.0 + i * (TAU - 2.0) / 11
		kit.tube(0.0, 0.08, 0.4, STRAW if i % 2 else STRAW.darkened(0.15), Vector3(sin(a) * 0.44, 0.38, cos(a) * 0.42), Vector3(cos(a) * -0.4, 0, sin(a) * 0.4))
	kit.box(Vector3(0.2, 0.2, 0.04), PATCH, Vector3(0.3, 0.68, 0.28), Vector3(-0.6, 0.7, 0.2))
	return kit.mesh()

func _buttons() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		var size := 0.14 if side > 0.0 else 0.11
		kit.tube(size, size, 0.06, Color("fff0a0"), Vector3(side * 0.18, 0.49, 0.42), Vector3(PI / 2, side * 0.35, 0))
		for hole: float in [-1.0, 1.0]:
			kit.ball(0.026, HauntedKit.INK, Vector3(side * 0.18 + hole * 0.04, 0.49, 0.458))
	return kit.mesh()

func _hat() -> Mesh:
	var kit := HauntedKit.new()
	for flip: float in [0.0, 1.0]:
		kit.sheet(func(u: float, v: float) -> Vector3:
			var a := TAU * (1.0 - u if flip > 0.0 else u)
			var wide := lerpf(0.4, 1.02, v)
			return Vector3(-sin(a) * wide, 0.05 + sin(a * 2.0 + 0.6) * 0.1 * v - v * v * 0.1 - flip * 0.045, cos(a) * wide),
			func(_u: float, v: float) -> Color: return FELT.lightened(0.18 if v > 0.9 else 0.0).darkened(flip * 0.25), 40, 6)
	kit.tube(0.45, 0.32, 0.36, FELT, Vector3(0, 0.2, 0)).tube(0.46, 0.43, 0.13, PATCH, Vector3(0, 0.11, 0))
	kit.tube(0.32, 0.17, 0.32, FELT.lightened(0.05), Vector3(-0.07, 0.5, -0.03), Vector3(0, 0, 0.28)).tube(0.17, 0.0, 0.36, FELT.lightened(0.1), Vector3(-0.25, 0.74, -0.04), Vector3(0, 0, 0.75))
	# The crow has lived here for years.
	var at := Vector3(0.62, 0.22, 0.12)
	var black := Color("4c3f6e")
	kit.ball(0.19, black, at, Vector3(0.95, 0.95, 1.3)).ball(0.15, black, at + Vector3(0, 0.22, 0.14)).tube(0.06, 0.0, 0.22, GOLD, at + Vector3(0, 0.2, 0.36), Vector3(PI / 2, 0, 0)).tube(0.1, 0.03, 0.3, black, at + Vector3(0, 0.02, -0.32), Vector3(-1.9, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.045, Color.WHITE, at + Vector3(side * 0.09, 0.27, 0.23)).ball(0.02, HauntedKit.INK, at + Vector3(side * 0.1, 0.27, 0.27))
	return kit.mesh()

func _fork() -> Mesh:
	var steel := Color("b8c6dc")
	var kit := HauntedKit.new().tube(0.05, 0.05, 2.0, WOOD, Vector3(0, 0.35, 0)).tube(0.08, 0.08, 0.14, steel, Vector3(0, 1.36, 0)).tube(0.055, 0.055, 0.72, steel, Vector3(0, 1.45, 0), Vector3(PI / 2, 0, 0))
	for i in 3:
		kit.tube(0.055, 0.0, 0.66, steel, Vector3(0, 1.78, (i - 1) * 0.34))
	return kit.mesh()
