extends FrozenMaestroLook
## Old Flurry: a snow globe with a face, a nightcap and a whole village in his head. It never stops
## snowing in there.

const GLASS := 0.98              ## radius of the ball
const RIM := Color("7a4a8c")
const VEST := Color("2f9e8f")
const CAP := Color("e8505a")
const WOOL := Color("fff4e4")

var _snow: MeshInstance3D

func _shape(part: String) -> Mesh:
	return HauntedKit.once("globe_" + part, {"box": _base, "body": _vest, "head": _village, "eyes": _old_eyes, "lids": _old_lids, "arm": _mitten}[part])

func _spot(part: String) -> Vector3:
	return {"head": Vector3(0, 0.62, 0.0), "arm": Vector3(0.86, 0.5, 0.12), "key": Vector3(0, 0.36, -0.86)}[part]

func _add_more(mat: Material, _ice: Material) -> void:
	HauntedKit.put(head, HauntedKit.once("globe_ball", func(): return HauntedKit.new().ball(GLASS, Color.WHITE, Vector3(0, 0.95, 0)).mesh()), Toy.flat(Color("cfeeff", 0.24)), Vector3.ZERO, false)
	HauntedKit.put(head, HauntedKit.once("globe_face", _face_and_cap), mat)
	_snow = HauntedKit.put(head, HauntedKit.once("globe_snow", _flurry), mat, Vector3(0, 0.95, 0), false)

func _put_baton(hand: Node3D, mat: Material, _ice: Material) -> MeshInstance3D:
	return HauntedKit.put(hand, HauntedKit.once("globe_candle", _cane), mat, Vector3(0, -0.6, 0.1))

func move(delta: float, beat: float, lean: float) -> void:
	super(delta, beat, lean)
	_snow.rotation += Vector3(0.25, 0.9, 0.1) * delta * maxf(tempo, 0.15)

func _base() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(1.12, 0.98, 0.3, RIM, Vector3(0, 0.17, 0)).ring(1.12, 0.07, FrozenKit.GOLD, Vector3(0, 0.05, 0)).ring(0.98, 0.06, FrozenKit.GOLD, Vector3(0, 0.34, 0)).tube(0.94, 0.8, 0.14, RIM.lightened(0.15), Vector3(0, 0.42, 0))
	for i in 8:
		var a := TAU * i / 8.0
		kit.flake(0.12, WOOL, Vector3(sin(a) * 1.08, 0.18, cos(a) * 1.08), Vector3(-0.4, a, 0), 0.04)
	return kit.mesh()

## A round little vest: he is nearly all head.
func _vest() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(0.78, 0.74, 0.6, VEST, Vector3(0, 0.3, 0)).tube(0.795, 0.79, 0.1, VEST.darkened(0.2), Vector3(0, 0.08, 0)).box(Vector3(0.34, 0.6, 0.12), WOOL, Vector3(0, 0.32, 0.73))
	for y: float in [0.18, 0.4]:
		kit.ball(0.06, FrozenKit.GOLD, Vector3(0, y, 0.81))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.25, RIM, Vector3(side * 0.36, 0.04, 0.84), Vector3(0.95, 0.6, 1.4), Vector3(0, side * 0.3, 0))
		kit.ball(0.24, VEST, Vector3(side * 0.76, 0.5, 0.08))
	kit.ring(0.76, 0.11, FrozenKit.GOLD, Vector3(0, 0.62, 0))
	return kit.mesh()

## What stands inside the glass: a hill, houses with lit windows and fir trees.
func _village() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.84, FrozenKit.SNOW, Vector3(0, 0.34, 0), Vector3(1, 0.34, 1))
	for house in [[Vector3(-0.32, 0.68, -0.2), 0.34, Color("e8505a"), 0.5], [Vector3(0.36, 0.64, -0.28), 0.28, Color("ffc861"), -0.6], [Vector3(0.02, 0.7, -0.55), 0.3, Color("5fb0ea"), 3.0]]:
		var turn := Vector3(0, house[3], 0)
		var wide: float = house[1]
		kit.box(Vector3(wide, wide, wide), house[2], house[0], turn)
		kit.tube(wide * 0.95, 0.0, wide * 0.8, FrozenKit.SNOW, house[0] + Vector3.UP * wide * 0.88, turn)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(wide * 0.3, wide * 0.36, 0.03), Color("fff3a0"), house[0] + Basis(Vector3.UP, house[3]) * Vector3(0, 0, side * wide * 0.51), turn)
	for tree: Vector3 in [Vector3(-0.62, 0.62, 0.05), Vector3(0.66, 0.6, 0.02), Vector3(-0.4, 0.62, -0.58), Vector3(0.46, 0.6, -0.6)]:
		for i in 3:
			kit.tube(0.17 - i * 0.045, 0.0, 0.24, Color("3f9c78"), tree + Vector3.UP * i * 0.15)
		kit.ball(0.045, FrozenKit.SNOW, tree + Vector3.UP * 0.44)
	return kit.mesh()

func _flurry() -> Mesh:
	var kit := FrozenKit.new()
	for i in 34:
		var y := 1.0 - (i + 0.5) / 17.0
		var out := Vector3(sin(i * 2.4) * sqrt(1.0 - y * y), y, cos(i * 2.4) * sqrt(1.0 - y * y))
		kit.ball(0.034, FrozenKit.SNOW, out * (0.5 + 0.36 * absf(sin(i * 5.1))))
	return kit.mesh()

## Sits on the outside of the glass: nose, moustache, brows, cheeks, and the nightcap.
func _face_and_cap() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.17, Color("ff8f7a"), Vector3(0, 0.88, 1.03), Vector3(1.1, 0.95, 0.9))
	for side: float in [-1.0, 1.0]:
		for i in 4:
			kit.ball(0.17 - i * 0.026, WOOL, Vector3(side * (0.13 + i * 0.15), 0.7 - i * 0.02 + i * i * 0.022, 1.0 - i * i * 0.035), Vector3(1.15, 0.8, 0.8))
		kit.ball(0.16, WOOL, Vector3(side * 0.34, 1.32, 0.86), Vector3(1.3, 0.55, 0.6), Vector3(-0.3, side * 0.35, side * 0.25))
		kit.ball(0.12, Color("ff9aa6"), Vector3(side * 0.6, 0.84, 0.78), Vector3(1, 0.75, 0.4), Vector3(0, side * 0.7, 0))
	# The cap, with a bobble that hangs over one side.
	kit.ring(0.66, 0.15, WOOL, Vector3(0, 1.58, 0))
	for i in 9:
		var t := i / 8.0
		kit.ball(lerpf(0.62, 0.15, pow(t, 0.8)), CAP if i % 2 == 0 else CAP.lightened(0.2), Vector3(0.95 * t * t + 0.12 * t, 1.64 + 0.8 * sin(t * 2.3), -0.05 - 0.1 * t), Vector3(1, 0.75, 1))
	kit.ball(0.22, WOOL, Vector3(1.14, 2.12, -0.15))
	return kit.mesh()

func _old_eyes() -> Mesh:
	return BossParts.eyes(FrozenKit.new(), 1.09, 0.93, 0.29, 0.14).mesh()

func _old_lids() -> Mesh:
	var kit := FrozenKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.155, Color("cfe9fa"), Vector3(side * 0.29, 1.09, 0.93), Vector3(1, 1.2, 0.7), Vector3(0, side * 0.35, 0)).box(Vector3(0.24, 0.035, 0.03), HauntedKit.INK, Vector3(side * 0.3, 1.04, 1.04), Vector3(0, side * 0.35, 0))
	return kit.mesh()

func _mitten() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.2, WOOL).tube(0.17, 0.19, 0.36, WOOL, Vector3(0, -0.2, 0)).ring(0.18, 0.07, CAP, Vector3(0, -0.4, 0)).ball(0.23, CAP, Vector3(0, -0.6, 0), Vector3(1.0, 1.15, 0.75)).ball(0.1, CAP.lightened(0.12), Vector3(0.2, -0.54, 0.05))
	return kit.mesh()

## A candy cane to conduct with.
func _cane() -> Mesh:
	var kit := FrozenKit.new()
	var out := Basis.from_euler(Vector3(PI / 2 + 0.35, 0, 0))
	for i in 20:
		var at := Vector3(0, -0.15 + i * 0.09, 0)
		if i > 12:
			var a := (i - 12) / 7.0 * PI
			at = Vector3(0.22 - cos(a) * 0.22, 0.93 + sin(a) * 0.26, 0)
		kit.ball(0.095, CAP if i / 2 % 2 == 0 else Color.WHITE, out * at)
	return kit.mesh()
