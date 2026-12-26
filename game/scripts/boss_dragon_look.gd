extends TableBaronLook
## The Half-Painted Dragon, a miniature that somebody will finish next weekend. Its right half is still
## grey. It has borrowed the brush, to do the rest itself.

const SCALE := Color("3f9a8c")
const BELLY := Color("f0dca0")
const WING := Color("9a6ac8")
const GREY := Color("a9a6b8")

func _shape(part: String) -> Mesh:
	return HauntedKit.once("dragon_" + part, {"keep": _legs, "chest": _belly, "tower1": _wing.bind(1.0), "tower-1": _wing.bind(-1.0), "helmet": _snout,
		"eyes": _lizard_eyes, "arm": _claw_arm, "fist": _claw, "spade": _brush, "shield": _palette}[part])

func _lift() -> float: return 0.25
func _tilt() -> float: return -0.26

## Everything left of the middle (its own left) keeps its paint, the rest is undercoat.
static func _half(kit: HauntedKit, edge := 0.0) -> HauntedKit:
	for i in kit._verts.size():
		if kit._verts[i].x < edge:
			kit._colors[i] = GREY.lightened((kit._colors[i].get_luminance() - 0.45) * 0.7) if kit._colors[i].get_luminance() > 0.45 else GREY.darkened((0.45 - kit._colors[i].get_luminance()) * 0.7)
	return kit

## Shapes come in pairs, so the seam runs straight down the middle.
static func _pair(kit: HauntedKit, r: float, color: Color, pos: Vector3, stretch := Vector3.ONE) -> void:
	for side: float in [-1.0, 1.0]:
		kit.ball(r, color, Vector3(pos.x * side, pos.y, pos.z), stretch)

func _legs() -> Mesh:
	var kit := HauntedKit.new()
	_pair(kit, 0.42, SCALE.darkened(0.06), Vector3(0.38, 0.46, 0.05), Vector3(0.85, 1.05, 1.15))
	_pair(kit, 0.42, SCALE, Vector3(0.18, 0.72, -0.08), Vector3(0.9, 1.0, 1.0))
	_pair(kit, 0.24, SCALE, Vector3(0.45, 0.24, 0.42), Vector3(1.0, 0.6, 1.4))
	for i in 3:
		_pair(kit, 0.07, BELLY, Vector3(0.32 + i * 0.13, 0.22, 0.74))
	_half(kit)
	for i in 9:
		var a := i * 0.24
		kit.ball(0.32 - i * 0.03, SCALE.lightened(0.02 * i), Vector3(sin(a) * 1.0, 0.36 - i * 0.012, -0.45 - sin(a * 1.4) * 0.35))
	kit.tube(0.2, 0.0, 0.34, WING, Vector3(1.08, 0.4, -0.45), Vector3(0, 0, -0.9), Vector3(1, 1, 0.4))
	return kit.tube(1.1, 1.04, 0.16, HauntedKit.INK, Vector3(0, 0.08, 0)).ball(1.02, Color("6f8a5a"), Vector3(0, 0.14, 0), Vector3(1, 0.1, 1)).mesh()

func _belly() -> Mesh:
	var kit := HauntedKit.new()
	_pair(kit, 0.46, SCALE, Vector3(0.13, -0.04, -0.04), Vector3(0.85, 1.05, 0.95))
	for i in 4:
		_pair(kit, 0.24, BELLY if i % 2 else BELLY.darkened(0.06), Vector3(0.09, 0.26 - i * 0.18, 0.3 + sin(i * 1.0) * 0.06), Vector3(1.0, 0.5, 0.6))
	_half(kit)
	for i in 3:
		kit.tube(0.1, 0.0, 0.24, WING, Vector3(0, 0.3 - i * 0.26, -0.5), Vector3(-1.2, 0, 0), Vector3(0.5, 1, 1))
	return kit.mesh()

## `side` 1 is its left: painted. Three fingers with cloth between them.
func _wing(side: float) -> Mesh:
	var kit := HauntedKit.new()
	var bone := SCALE if side > 0.0 else GREY
	var cloth := WING if side > 0.0 else GREY.lightened(0.14)
	kit.ball(0.2, bone)
	var tips := [Vector3(side * 0.35, 1.25, -0.3), Vector3(side * 1.05, 0.95, -0.35), Vector3(side * 1.15, 0.3, -0.3)]
	for i in 3:
		var way: Vector3 = tips[i]
		kit.tube(0.06, 0.04, way.length(), bone, way * 0.5, Basis(Quaternion(Vector3.UP, way.normalized())).get_euler()).ball(0.07, BELLY if side > 0.0 else GREY.lightened(0.25), way)
		if i < 2:
			var other: Vector3 = tips[i + 1]
			for face: float in [0.0, 1.0]:
				kit.sheet(func(u: float, v: float) -> Vector3:
					var t := u if (face > 0.0) == (side > 0.0) else 1.0 - u
					return way.lerp(other, t) * (0.06 + v * (0.94 - 0.22 * sin(t * PI))) + Vector3(0, 0, 0.02 * (1.0 if face > 0.0 else -1.0)),
					func(_u: float, v: float) -> Color: return cloth.lightened(0.16 * v), 6, 3)
	return kit.mesh()

func _snout() -> Mesh:
	var kit := HauntedKit.new()
	_pair(kit, 0.42, SCALE, Vector3(0.1, 0.42, 0.0), Vector3(0.95, 0.95, 1.0))
	_pair(kit, 0.28, SCALE.lightened(0.1), Vector3(0.1, 0.24, 0.42), Vector3(1.0, 0.72, 1.1))
	_pair(kit, 0.22, BELLY, Vector3(0.08, 0.06, 0.34), Vector3(1.05, 0.6, 1.2))
	_pair(kit, 0.05, HauntedKit.INK, Vector3(0.11, 0.33, 0.71))
	_pair(kit, 0.12, SCALE.darkened(0.12), Vector3(0.22, 0.68, 0.32), Vector3(1.3, 0.5, 0.8))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.11, 0.0, 0.62, BELLY, Vector3(side * 0.3, 0.98, -0.16), Vector3(-0.45, 0, -side * 0.35)).tube(0.13, 0.0, 0.34, WING, Vector3(side * 0.5, 0.42, -0.14), Vector3(-0.3, 0, -side * 1.2), Vector3(1, 1, 0.35))
		for i in 2:
			kit.tube(0.04, 0.0, 0.13, Color.WHITE, Vector3(side * (0.14 + i * 0.1), 0.13, 0.62 - i * 0.12), Vector3(PI, 0, 0))
	_half(kit)
	for i in 3:
		kit.tube(0.1, 0.0, 0.26, WING, Vector3(0, 0.88 - i * 0.2, -0.22 - i * 0.12), Vector3(-0.7 - i * 0.3, 0, 0), Vector3(0.5, 1, 1))
	return kit.mesh()

func _lizard_eyes() -> Mesh: return BossParts.eyes(HauntedKit.new(), 0.56, 0.36, 0.22, 0.11).mesh()
func _claw_arm() -> Mesh: return HauntedKit.new().ball(0.17, SCALE).tube(0.12, 0.15, 0.26, SCALE.lightened(0.06), Vector3(0, 0.12, 0)).mesh()

func _claw() -> Mesh:
	var kit := HauntedKit.new().ball(0.13, SCALE).tube(0.13, 0.15, 0.24, SCALE.lightened(0.06), Vector3(0, 0.12, 0)).ball(0.18, SCALE, Vector3(0, 0.36, 0))
	for i in 3:
		kit.tube(0.055, 0.0, 0.17, BELLY, Vector3((i - 1) * 0.11, 0.5, 0.1), Vector3(0.5, 0, 0))
	return kit.mesh()

func _brush() -> Mesh:
	var kit := HauntedKit.new().tube(0.05, 0.085, 1.7, TableKit.NAVY, Vector3(0, 0.36, 0)).tube(0.1, 0.13, 0.34, TableKit.BRASS, Vector3(0, 1.32, 0))
	return kit.ball(0.2, TableKit.DARK, Vector3(0, 1.6, 0), Vector3(1, 1.1, 1)).tube(0.2, 0.0, 0.5, SCALE, Vector3(0, 1.88, 0)).ball(0.2, SCALE, Vector3(0, 1.66, 0), Vector3(1.03, 0.7, 1.03)).mesh()

## Faces +X, away from its arm.
func _palette() -> Mesh:
	var kit := HauntedKit.new().ball(0.52, TableKit.WOOD, Vector3.ZERO, Vector3(0.13, 1.0, 1.2)).ball(0.1, HauntedKit.INK, Vector3(0.05, -0.18, 0.3), Vector3(0.3, 1, 1))
	for i in 5:
		var a := i * 0.85 + 0.6
		kit.ball(0.11, [SCALE, WING, TableKit.BRASS, TableKit.NAVY, Color("e890bc")][i], Vector3(0.08, sin(a) * 0.32, cos(a) * 0.38), Vector3(0.45, 1, 1))
	return kit.mesh()
