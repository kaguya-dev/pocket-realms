extends FrozenMaestroLook
## Big Brrr: a yeti, all shaggy snow, with blue skin, horns and fists like boulders. He conducts with
## a half-eaten ice lolly and sits on a sledge drum.

const FUR := Color("f2f7ff")
const TIP := Color("b9d6f5")
const SKIN := Color("6f9fe0")
const HORN := Color("ffd98a")
const SCARF := Color("ff6b57")

func _shape(part: String) -> Mesh:
	return HauntedKit.once("yeti_" + part, {"box": _drum, "body": _shag, "head": _mug, "eyes": _glare, "lids": _shut, "arm": _paw}[part])

func _spot(part: String) -> Vector3:
	return {"head": Vector3(0, 1.22, 0.34), "arm": Vector3(0.94, 1.18, 0.12), "key": Vector3(0, 0.75, -1.12)}[part]

func _add_more(_mat: Material, ice: Material) -> void:
	_lines.append(FrozenKit.piece("yeti_icicles", upper, _icicles, ice, Vector3.ZERO, 0.03).get_child(0))

func _put_baton(hand: Node3D, mat: Material, _ice: Material) -> MeshInstance3D:
	return HauntedKit.put(hand, HauntedKit.once("yeti_lolly", _lolly), mat, Vector3(0, -1.0, 0.12))

## Rows of pointed tufts that hang down around a round body.
func _tufts(kit: FrozenKit, wide: float, y: float, many: int, size: float, shift := 0.0, deep := 0.95) -> void:
	for i in many:
		var a := TAU * (i + shift) / many
		var long := size * (1.0 + 0.3 * sin(i * 2.3 + y * 9.0))      # shaggy, not a row of teeth
		kit.tube(0.0, size * 0.5, long, TIP if i % 3 == 0 else FUR, Vector3(sin(a) * wide, y, cos(a) * wide * deep), Vector3(cos(a) * -0.42, 0, sin(a) * 0.42))

func _drum() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(1.06, 1.06, 0.34, FrozenKit.DEEP, Vector3(0, 0.22, 0)).ring(1.06, 0.07, FrozenKit.GOLD, Vector3(0, 0.07, 0)).ring(1.06, 0.07, FrozenKit.GOLD, Vector3(0, 0.39, 0))
	for i in 12:
		var a := TAU * i / 12.0
		kit.tube(0.03, 0.03, 0.36, FrozenKit.SNOW, Vector3(sin(a) * 1.07, 0.23, cos(a) * 1.07), Vector3(0, a, 0.5 if i % 2 else -0.5))
	kit.tube(1.0, 0.98, 0.06, FrozenKit.SNOW, Vector3(0, 0.44, 0))
	return kit.mesh()

func _shag() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.98, FUR, Vector3(0, 0.66, -0.05), Vector3(1.08, 0.88, 0.96)).ball(0.8, FUR, Vector3(0, 1.14, -0.04), Vector3(1.2, 0.68, 0.98))
	_tufts(kit, 0.98, 0.3, 20, 0.42)
	_tufts(kit, 1.06, 0.68, 20, 0.42, 0.5)
	_tufts(kit, 1.03, 1.05, 18, 0.4)
	# A bare blue belly with a navel, and big blue feet.
	kit.ball(0.66, SKIN, Vector3(0, 0.55, 0.42), Vector3(0.95, 0.85, 0.85)).ball(0.05, SKIN.darkened(0.35), Vector3(0, 0.45, 0.97))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.3, FUR, Vector3(side * 0.48, 0.1, 0.72)).ball(0.27, SKIN, Vector3(side * 0.52, 0.06, 0.98), Vector3(1.05, 0.55, 1.3), Vector3(0, side * 0.3, 0))
		for i in 3:
			kit.ball(0.1, SKIN.lightened(0.25), Vector3(side * 0.6 + (i - 1) * 0.17, 0.06, 1.3 - absf(i - 1) * 0.05))
	# His scarf, with a loose end.
	kit.ring(0.72, 0.15, SCARF, Vector3(0, 1.32, 0.1), Vector3(0.18, 0, 0), Vector3(1.05, 1.0, 0.95))
	kit.box(Vector3(0.3, 0.7, 0.12), SCARF, Vector3(-0.52, 0.93, 0.83), Vector3(-0.1, -0.5, -0.1)).box(Vector3(0.31, 0.12, 0.13), CREAM, Vector3(-0.54, 0.78, 0.85), Vector3(-0.1, -0.5, -0.1))
	return kit.mesh()

func _mug() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.6, FUR, Vector3(0, 0.36, -0.08), Vector3(1.12, 0.98, 0.95))
	for i in 15:
		var a := -2.5 + i * 5.0 / 14.0
		kit.tube(0.17, 0.0, 0.42, TIP if i % 3 == 0 else FUR, Vector3(sin(a) * 0.62, 0.38 + cos(a) * 0.55, 0.08), Vector3(0.15, 0, -a))
	kit.ball(0.45, SKIN, Vector3(0, 0.32, 0.22), Vector3(1.05, 0.9, 0.72))
	# A wide mouth with two teeth that stick up.
	kit.ball(0.3, Color("37305c"), Vector3(0, 0.12, 0.45), Vector3(1.0, 0.36, 0.4)).ball(0.32, SKIN.lightened(0.12), Vector3(0, 0.02, 0.42), Vector3(1.05, 0.4, 0.5))
	kit.ball(0.12, SKIN.darkened(0.28), Vector3(0, 0.33, 0.56), Vector3(1.4, 0.8, 0.7))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.075, 0.0, 0.26, CREAM, Vector3(side * 0.19, 0.2, 0.6))
		kit.ball(0.17, FUR, Vector3(side * 0.21, 0.66, 0.47), Vector3(1.35, 0.48, 0.6), Vector3(0, side * 0.3, side * 0.35))
		# Horns that curl up and out.
		var at := Vector3(side * 0.5, 0.72, -0.05)
		for i in 9:
			var t := i / 8.0
			kit.ball(0.19 - 0.014 * i, HORN if i % 2 else HORN.darkened(0.14), at + Vector3(side * sin(t * 1.9) * 0.42, t * t * 0.75, 0))
	return kit.mesh()

func _glare() -> Mesh:
	return BossParts.eyes(FrozenKit.new(), 0.5, 0.5, 0.2, 0.125).mesh()

func _shut() -> Mesh:
	var kit := FrozenKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.14, SKIN.lightened(0.1), Vector3(side * 0.2, 0.5, 0.5), Vector3(1.0, 1.2, 0.7), Vector3(0, side * 0.35, 0)).box(Vector3(0.2, 0.03, 0.03), HauntedKit.INK, Vector3(side * 0.21, 0.46, 0.6), Vector3(0, side * 0.35, 0))
	return kit.mesh()

func _paw() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.36, FUR).tube(0.3, 0.33, 0.6, FUR, Vector3(0, -0.34, 0)).ball(0.34, FUR, Vector3(0, -0.66, 0))
	for y: float in [-0.2, -0.5, -0.8]:
		_tufts(kit, 0.3, y, 9, 0.3, y, 1.0)
	kit.ball(0.36, SKIN, Vector3(0, -1.0, 0), Vector3(1.0, 0.95, 0.9))
	for i in 3:
		kit.ball(0.14, SKIN.lightened(0.12), Vector3((i - 1) * 0.2, -1.26, 0.1), Vector3(0.9, 1.1, 1.0))
	return kit.mesh()

func _icicles(kit: FrozenKit) -> void:
	for i in 9:
		var a := 1.1 + i * (TAU - 2.2) / 8.0
		kit.gem([[0.09, 0.0], [0.07, -0.14], [0.0, -0.4 - 0.12 * (i % 3)]], 5, Color("cdf0ff"), Vector3(sin(a) * 1.02, 0.36, cos(a) * 0.95))

## Points forward out of his fist, like a baton. Somebody has bitten off a corner.
func _lolly() -> Mesh:
	var kit := FrozenKit.new()
	var lie := Vector3(PI / 2 + 0.2, 0, 0)
	var out := Basis.from_euler(lie)
	kit.box(Vector3(0.12, 0.8, 0.07), Color("e6b877"), out * Vector3(0, 0.3, 0), lie)
	for i in 3:
		kit.box(Vector3(0.52, 0.32, 0.26), [Color("ff7a4d"), Color("ffc53d"), Color("ff6f9c")][i], out * Vector3(0, 0.78 + i * 0.3, 0), lie)
	kit.ball(0.26, Color("ff6f9c"), out * Vector3(-0.02, 1.54, 0), Vector3(0.95, 0.75, 0.5), lie).ball(0.17, FUR, out * Vector3(0.24, 1.58, 0))
	return kit.mesh()
