class_name HauntedJackLook
## A pumpkin on a spring in a toy box. The key is the crank on its side.

const BOX := Color("7b4fd0")
const TRIM := Color("ffc53d")
const PUMPKIN := Color("ff8a2b")
const LIT := Color("ffe35a")

var toy := Node3D.new()          ## hops as a whole
var head := Node3D.new()         ## bounces on the spring
var _spring: MeshInstance3D
var _lid := Node3D.new()

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	var mat := HauntedKit.paint(visual)
	HauntedKit.put(toy, HauntedKit.once("jack_box", _box), mat)
	_spring = HauntedKit.put(toy, HauntedKit.once("jack_spring", _coil), mat, Vector3(0, 0.78, 0))
	_lid.position = Vector3(0, 0.84, -0.46)
	toy.add_child(_lid)
	HauntedKit.put(_lid, HauntedKit.once("jack_lid", _cover), mat)
	_lid.rotation.x = -1.95
	toy.add_child(head)
	HauntedKit.put(head, HauntedKit.once("jack_head", _pumpkin), mat)
	HauntedKit.put(head, HauntedKit.once("jack_face", _face), HauntedKit.paint(visual, 0.0, 0.9), Vector3.ZERO, false)
	HauntedKit.move_key(visual, toy, Vector3(-0.72, 0.45, 0), Vector3(0, PI / 2.0, 0), 0.85)
	stretch(0.0)

## 0 = at rest, 1 = shot far out, -1 = squeezed into the box.
func stretch(amount: float) -> void:
	head.position.y = 1.72 + amount * 0.55
	_spring.scale.y = maxf(head.position.y - 0.42 - 0.78, 0.05) / 0.5

func _box() -> Mesh:
	var kit := HauntedKit.new()
	kit.box(Vector3(0.92, 0.78, 0.92), BOX, Vector3(0, 0.45, 0))
	for y: float in [0.1, 0.81]:
		kit.box(Vector3(1.02, 0.12, 1.02), TRIM, Vector3(0, y, 0))
	kit.box(Vector3(0.8, 0.04, 0.8), HauntedKit.INK, Vector3(0, 0.86, 0))
	# A crescent moon on every side.
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI / 2.0)
		kit.ball(0.2, Color("fff0d2"), turn * Vector3(0, 0.45, 0.46), Vector3(1, 1, 0.12), Vector3(0, i * PI / 2.0, 0))
		kit.ball(0.16, BOX, turn * Vector3(0.09, 0.5, 0.475), Vector3(1, 1, 0.14), Vector3(0, i * PI / 2.0, 0))
	return kit.mesh()

func _cover() -> Mesh:
	return HauntedKit.new().box(Vector3(0.98, 0.1, 0.94), TRIM, Vector3(0, 0, 0.47)).box(Vector3(0.7, 0.12, 0.66), BOX, Vector3(0, 0.02, 0.47)).mesh()

## Half a metre of spring; stretch() scales it.
func _coil() -> Mesh:
	var kit := HauntedKit.new()
	for i in 5:
		kit.ring(0.24, 0.045, Color("9fe8e0") if i % 2 else Color("fff0d2"), Vector3(0, 0.05 + i * 0.1, 0), Vector3(0.12, 0, 0.1))
	return kit.mesh()

func _pumpkin() -> Mesh:
	var kit := HauntedKit.new()
	for i in 8:
		var a := i * TAU / 8
		kit.ball(0.36, PUMPKIN if i % 2 else PUMPKIN.lightened(0.08), Vector3(sin(a) * 0.27, 0, cos(a) * 0.27), Vector3(0.95, 1.12, 0.95))
	kit.tube(0.1, 0.06, 0.26, Color("5fae4a"), Vector3(0.02, 0.48, 0), Vector3(0, 0, -0.25))
	kit.ball(0.16, Color("7fcf55"), Vector3(0.19, 0.41, 0.05), Vector3(1.2, 0.35, 0.75), Vector3(0, 0.3, -0.35))
	# A jester's ruff where the head meets the spring.
	for i in 8:
		var a := (i + 0.5) * TAU / 8
		kit.ball(0.14, Color("ff5f9e") if i % 2 else Color("fff0d2"), Vector3(sin(a) * 0.3, -0.4, cos(a) * 0.3), Vector3(1, 0.6, 1))
	_carve(kit, HauntedKit.INK, 1.3, -0.03)
	return kit.mesh()

func _face() -> Mesh:
	var kit := HauntedKit.new()
	_carve(kit, LIT, 1.0, 0.0)
	return kit.mesh()

## The cut-out face: once large and dark, and once in light on top of it.
func _carve(kit: HauntedKit, color: Color, size: float, out: float) -> void:
	for side: float in [-1.0, 1.0]:
		kit.tube(0.15 * size, 0.0, 0.2 * size, color, Vector3(side * 0.2, 0.09, 0.6 + out), Vector3(0, side * 0.3, side * -0.28), Vector3(1, 1, 0.35))
	kit.tube(0.06 * size, 0.0, 0.09 * size, color, Vector3(0, -0.02, 0.65 + out), Vector3.ZERO, Vector3(1, 1, 0.4))
	# A zigzag grin.
	for i in 7:
		var x := (i - 3) * 0.095
		kit.ball(0.07 * size, color, Vector3(x, -0.19 + x * x * 0.8 + (0.025 if i % 2 else -0.02), 0.62 + out - x * x * 0.7), Vector3(1, 0.85, 0.35), Vector3(0, x * 1.4, 0))
