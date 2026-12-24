extends FrozenMaestroLook
## The Mouse King: three heads, three crowns, one very long tail. He wears a red guard's coat and an
## ermine cloak, and his baton is a sword with the last piece of cheese on it.

const GREY := Color("9a8fb8")
const PINK := Color("ffa9b8")
const COAT_RED := Color("d23f55")
const ROYAL := Color("6a3fa0")
const CHEESE := Color("ffd23f")

func _shape(part: String) -> Mesh:
	return HauntedKit.once("mouse_" + part, {"box": _cheese_box, "body": _coat, "head": _heads, "eyes": _looks, "lids": _naps, "arm": _sleeve}[part])

func _spot(part: String) -> Vector3:
	return {"head": Vector3(0, 1.38, 0.1), "arm": Vector3(0.58, 1.08, 0.12), "key": Vector3(0, 0.72, -0.92)}[part]

func _add_more(mat: Material, _ice: Material) -> void:
	HauntedKit.put(upper, HauntedKit.once("mouse_cloak", _cloak), mat)

func _put_baton(hand: Node3D, mat: Material, _ice: Material) -> MeshInstance3D:
	return HauntedKit.put(hand, HauntedKit.once("mouse_sword", _sword), mat, Vector3(0, -0.72, 0.1))

## A round cheese instead of a music box, with brass rims.
func _cheese_box() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(1.02, 1.0, 0.36, CHEESE, Vector3(0, 0.22, 0)).ring(1.02, 0.06, FrozenKit.GOLD.darkened(0.15), Vector3(0, 0.06, 0)).ring(1.0, 0.06, Color("fff0a8"), Vector3(0, 0.41, 0))
	kit.tube(0.98, 0.96, 0.06, Color("fff0a8"), Vector3(0, 0.44, 0))
	for i in 11:
		var a := i * 2.4
		var size := 0.09 + 0.05 * (i % 3)
		kit.ball(size, Color("d98f1f"), Vector3(sin(a) * 1.0, 0.16 + 0.12 * (i % 2), cos(a) * 1.0), Vector3(1, 1, 0.3), Vector3(0, a, 0))
	return kit.mesh()

func _coat() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(0.7, 0.42, 0.95, COAT_RED, Vector3(0, 0.5, 0)).ball(0.5, COAT_RED, Vector3(0, 1.02, 0), Vector3(1.15, 0.6, 0.95)).ring(0.7, 0.07, CREAM, Vector3(0, 0.06, 0))
	kit.tube(0.6, 0.58, 0.14, CREAM, Vector3(0, 0.44, 0)).box(Vector3(0.22, 0.2, 0.1), FrozenKit.GOLD, Vector3(0, 0.44, 0.58))
	# Gold loops across the chest.
	for i in 3:
		var y := 0.68 + i * 0.15
		kit.box(Vector3(0.5 - i * 0.03, 0.045, 0.05), FrozenKit.GOLD, Vector3(0, y, 0.55 - i * 0.045), Vector3(-0.25, 0, 0))
		for side: float in [-1.0, 1.0]:
			kit.ball(0.055, FrozenKit.GOLD, Vector3(side * 0.24, y, 0.54 - i * 0.045))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.25, FrozenKit.GOLD, Vector3(side * 0.56, 1.2, 0.08), Vector3(1.1, 0.42, 1.1))
		for i in 5:
			kit.tube(0.03, 0.03, 0.15, FrozenKit.GOLD.lightened(0.15), Vector3(side * 0.74, 1.09, -0.12 + i * 0.1))
		kit.ball(0.2, PINK, Vector3(side * 0.32, 0.05, 0.72), Vector3(0.9, 0.5, 1.6), Vector3(0, side * 0.25, 0))
	# The tail curls around him, over the rim of the cheese.
	for i in 26:
		var t := i / 25.0
		var a := PI - 0.2 - t * 3.6
		var far := 0.6 + 0.65 * smoothstep(0.0, 0.4, t)
		kit.ball(lerpf(0.13, 0.055, t), PINK if i % 2 else PINK.darkened(0.1), Vector3(sin(a) * far, 0.12 + 0.75 * smoothstep(0.62, 1.0, t), cos(a) * far))
	return kit.mesh()

## Ermine: purple outside, white with black dots at the edge.
func _cloak() -> Mesh:
	var kit := FrozenKit.new()
	for flip: float in [0.0, 1.0]:
		kit.sheet(func(u: float, v: float) -> Vector3:
			var t := (1.0 - u if flip > 0.0 else u) - 0.5
			var a := PI + t * lerpf(3.4, 3.9, v)
			var wide := lerpf(0.5, 1.18, pow(v, 0.8)) - flip * 0.05 + sin(t * 26.0) * 0.05 * v
			return Vector3(-sin(a) * wide, 1.32 - v * 1.3, cos(a) * wide),
			func(u: float, v: float) -> Color:
				if v > 0.86 or absf(u - 0.5) > 0.46:
					return HauntedKit.INK if (int(u * 42.0) + int(v * 22.0)) % 5 == 0 else CREAM
				return ROYAL.darkened(flip * 0.25), 42, 14)
	kit.ring(0.5, 0.13, CREAM, Vector3(0, 1.27, 0.02), Vector3(0.1, 0, 0))
	return kit.mesh()

## [place, tilt, size] of the three heads.
const PLACES := [[Vector3(0, 0.3, 0.05), 0.0, 1.0], [Vector3(-0.68, 0.0, 0.12), 0.38, 0.78], [Vector3(0.68, 0.0, 0.12), -0.38, 0.78]]

func _each(build: Callable) -> Mesh:
	var kit := FrozenKit.new()
	for place in PLACES:
		build.call(kit, func(at: Vector3) -> Vector3: return place[0] + Basis(Vector3.BACK, place[1]) * at * place[2], place[2], place[1])
	return kit.mesh()

func _heads() -> Mesh:
	return _each(func(kit: FrozenKit, at: Callable, size: float, tilt: float):
		var lean := Vector3(0, 0, tilt)
		kit.tube(0.2 * size, 0.2 * size, 0.5, GREY.darkened(0.12), at.call(Vector3(0, -0.12, -0.05)), lean)
		kit.ball(0.42 * size, GREY, at.call(Vector3(0, 0.28, 0)), Vector3(1.0, 0.92, 0.95), lean)
		kit.tube(0.27 * size, 0.09 * size, 0.42 * size, GREY.lightened(0.18), at.call(Vector3(0, 0.18, 0.45)), Vector3(PI / 2, 0, 0))
		kit.ball(0.1 * size, Color("ff5f7a"), at.call(Vector3(0, 0.19, 0.68)))
		kit.box(Vector3(0.13, 0.16, 0.05) * size, Color.WHITE, at.call(Vector3(0, 0.0, 0.52)), lean)
		for side: float in [-1.0, 1.0]:
			kit.ball(0.3 * size, GREY, at.call(Vector3(side * 0.42, 0.56, -0.08)), Vector3(1, 1, 0.35), lean).ball(0.22 * size, PINK, at.call(Vector3(side * 0.42, 0.55, 0.0)), Vector3(1, 1, 0.3), lean)
			for i in 2:
				kit.tube(0.014, 0.008, 0.36 * size, CREAM, at.call(Vector3(side * 0.32, 0.16 - i * 0.07, 0.5)), Vector3(0, side * -0.3, side * (-1.4 - i * 0.2)))
		# A crown each, or they would quarrel.
		kit.tube(0.22 * size, 0.27 * size, 0.18 * size, FrozenKit.GOLD, at.call(Vector3(0, 0.7, -0.02)), lean)
		for i in 5:
			var a := TAU * i / 5.0
			kit.tube(0.075 * size, 0.0, 0.22 * size, FrozenKit.GOLD, at.call(Vector3(sin(a) * 0.23, 0.87, cos(a) * 0.23 - 0.02)), lean)
			kit.ball(0.05 * size, [FrozenKit.RED, FrozenKit.DEEP][i % 2], at.call(Vector3(sin(a) * 0.23, 1.0, cos(a) * 0.23 - 0.02))))

func _looks() -> Mesh:
	return _each(func(kit: FrozenKit, at: Callable, size: float, tilt: float):
		for side: float in [-1.0, 1.0]:
			kit.ball(0.1 * size, Color("fff3c4"), at.call(Vector3(side * 0.17, 0.39, 0.33)), Vector3(1, 1.2, 0.6), Vector3(0, side * 0.4, tilt)).ball(0.055 * size, HauntedKit.INK, at.call(Vector3(side * 0.16, 0.38, 0.385)), Vector3(0.9, 1.3, 0.5)))

func _naps() -> Mesh:
	return _each(func(kit: FrozenKit, at: Callable, size: float, tilt: float):
		for side: float in [-1.0, 1.0]:
			kit.ball(0.115 * size, GREY.lightened(0.1), at.call(Vector3(side * 0.17, 0.39, 0.335)), Vector3(1, 1.2, 0.75), Vector3(0, side * 0.4, tilt)).box(Vector3(0.16, 0.026, 0.03) * size, HauntedKit.INK, at.call(Vector3(side * 0.17, 0.35, 0.42)), Vector3(0, side * 0.4, tilt)))

func _sleeve() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.19, COAT_RED).tube(0.17, 0.19, 0.46, COAT_RED, Vector3(0, -0.24, 0)).tube(0.23, 0.21, 0.14, CREAM, Vector3(0, -0.5, 0)).ball(0.18, PINK, Vector3(0, -0.67, 0))
	for i in 3:
		kit.ball(0.07, PINK.lightened(0.1), Vector3((i - 1) * 0.11, -0.83, 0.03), Vector3(0.8, 1.4, 0.8))
	return kit.mesh()

func _sword() -> Mesh:
	var kit := FrozenKit.new()
	var lie := Vector3(PI / 2 + 0.35, 0, 0)
	var out := Basis.from_euler(lie)
	kit.tube(0.06, 0.06, 0.3, ROYAL, out * Vector3(0, -0.05, 0), lie).ball(0.16, FrozenKit.GOLD, out * Vector3(0, 0.12, 0), Vector3(1.3, 0.35, 1.3), lie)
	kit.tube(0.055, 0.03, 1.15, Color("dfe8f8"), out * Vector3(0, 0.7, 0), lie)
	kit.box(Vector3(0.34, 0.3, 0.22), CHEESE, out * Vector3(0, 1.22, 0), lie + Vector3(0, 0, 0.3)).ball(0.06, Color("d98f1f"), out * Vector3(0.08, 1.26, -0.1)).ball(0.045, Color("d98f1f"), out * Vector3(-0.07, 1.16, -0.11))
	return kit.mesh()
