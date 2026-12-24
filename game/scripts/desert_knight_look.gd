class_name DesertKnightLook
## Sir Sandalot: a sandcastle that thinks it is a knight. A bucket for a helmet, a spade for a lance,
## a sand mould for a shield and a little tower on each shoulder.

const DAMP := DesertKit.PACKED
const DRY := DesertKit.SAND

var helmet: MeshInstance3D
var spade: MeshInstance3D
var towers: Array[MeshInstance3D] = []       ## lost one by one, a phase each
var _visual: CharacterVisual
var _eyes: ShaderMaterial

func _init(visual: CharacterVisual) -> void:
	_visual = visual
	visual._body.get_child(0).position.y += _lift()
	HauntedKit.bare(visual)
	var mat := HauntedKit.paint(visual, 0.045, 0.06)
	var chest := FoeLook.on_bone(visual, "chest")
	var head := FoeLook.on_bone(visual, "head")
	HauntedKit.put(visual._body, _shape("keep"), mat)
	HauntedKit.put(chest, _shape("chest"), mat)
	for side: float in [1.0, -1.0]:
		var tower := HauntedKit.put(chest, _shape("tower%d" % side), mat, Vector3(side * 0.63, 0.13, -0.04))
		tower.rotation.z = -side * 0.2
		towers.append(tower)
	helmet = HauntedKit.put(head, _shape("helmet"), mat, Vector3(0, 0.13, 0.02))
	helmet.scale = Vector3.ONE * 0.92
	helmet.rotation.x = _tilt()
	_eyes = HauntedKit.paint(visual, 0.0, 0.6)
	HauntedKit.put(helmet, _shape("eyes"), _eyes, Vector3.ZERO, false)
	for side in ["l", "r"]:
		HauntedKit.put(FoeLook.on_bone(visual, "upperarm." + side), _shape("arm"), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "lowerarm." + side), _shape("fist"), mat)
	spade = HauntedKit.put(FoeLook.on_bone(visual, "handslot.r"), _shape("spade"), mat)
	HauntedKit.put(FoeLook.on_bone(visual, "lowerarm.l"), _shape("shield"), mat, Vector3(0.3, 0.3, 0.0))
	visual.key.scale = Vector3.ONE * 1.35
	visual.key.position = Vector3(0, 0.0, -0.98)

## How far the upper half stands above the lower one.
func _lift() -> float: return 0.0

## How far he looks up.
func _tilt() -> float: return 0.0

## Every part of him; the variants of this boss bring their own.
func _shape(part: String) -> Mesh:
	return HauntedKit.once("d_knight_" + part, {"keep": _keep, "chest": _chest, "tower1": _shoulder.bind(1.0), "tower-1": _shoulder.bind(-1.0), "helmet": _helmet,
		"eyes": _slit_eyes, "arm": _arm, "fist": _fist, "spade": spade_mesh, "shield": _shield}[part])

## 0 is whole. Every phase costs him a tower, and his eyes get brighter.
func set_phase(number: int) -> void:
	_eyes.set_shader_parameter("glow", 0.6 + number * 0.6)
	for i in mini(number, towers.size()):
		if is_instance_valid(towers[i]):
			towers[i].visible = false
	helmet.rotation.z = [0.0, 0.08, -0.14][clampi(number, 0, 2)]

## While he stands between you and the camera he turns into a see-through toy.
func set_ghost(on: bool) -> void:
	for mat in _visual._materials:
		mat.set_shader_parameter("see_through", on)
		if on and mat.next_pass:
			mat.set_meta("line", mat.next_pass)
			mat.next_pass = null
		elif not on and mat.has_meta("line"):
			mat.next_pass = mat.get_meta("line")
			mat.remove_meta("line")

# --- Shapes ----------------------------------------------------------------------------------

## The castle he stands in instead of legs: wall, gate, windows, shells and a foot of loose sand.
func _keep() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(1.0, DRY, Vector3(0, 0.0, 0), Vector3(1.0, 0.16, 1.0))
	for i in 9:
		var a := i * TAU / 9.0 + 0.2
		kit.ball(0.22, DRY.lightened(0.1) if i % 2 else DRY.darkened(0.05), Vector3(sin(a) * 0.86, 0.02, cos(a) * 0.86), Vector3(1.2, 0.55, 1.2))
	DesertKit.tower(kit, 0.82, 0.66, 0.5, Vector3.ZERO, DAMP, 10)
	for y: float in [0.16, 0.33]:
		kit.tube(0.825 - y * 0.32, 0.82 - y * 0.32, 0.025, DesertKit.SHADE, Vector3(0, y, 0))
	# A gate with a shell above it, and a window on both sides.
	kit.box(Vector3(0.3, 0.24, 0.1), DesertKit.WOOD, Vector3(0, 0.16, 0.76), Vector3(-0.2, 0, 0))
	kit.tube(0.15, 0.15, 0.1, DesertKit.WOOD, Vector3(0, 0.28, 0.73), Vector3(PI / 2 - 0.2, 0, 0))
	for x: float in [-0.08, 0.0, 0.08]:
		kit.box(Vector3(0.022, 0.32, 0.03), DesertKit.INK, Vector3(x, 0.19, 0.805), Vector3(-0.2, 0, 0))
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var a := side * (0.62 + i * 0.75)
			kit.box(Vector3(0.12, 0.16, 0.08), DesertKit.INK, Vector3(sin(a) * 0.73, 0.26, cos(a) * 0.73), Vector3(0, a, 0))
		kit.ball(0.1, Color("ffb6a0"), Vector3(sin(side * 0.36) * 0.82, 0.12, cos(side * 0.36) * 0.82), Vector3(1.2, 1, 0.6), Vector3(0, side * 0.36, 0))
	return kit.mesh()

func _chest() -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.42, 0.5, 0.56, DAMP, Vector3(0, -0.06, 0))
	kit.ball(0.5, DAMP.lightened(0.07), Vector3(0, 0.2, 0), Vector3(1.04, 0.42, 1.0))
	kit.tube(0.445, 0.445, 0.1, DesertKit.CORAL, Vector3(0, -0.3, 0))
	kit.box(Vector3(0.18, 0.15, 0.08), DesertKit.SUN, Vector3(0, -0.3, 0.44))
	# A towel for a tabard, with his star on it.
	kit.box(Vector3(0.52, 0.66, 0.07), DesertKit.TEAL, Vector3(0, -0.14, 0.45), Vector3(-0.07, 0, 0))
	for x: float in [-0.21, 0.21]:
		kit.box(Vector3(0.06, 0.67, 0.075), DesertKit.CREAM, Vector3(x, -0.14, 0.452), Vector3(-0.07, 0, 0))
	DesertKit.star(kit, 0.2, DesertKit.SUN, Vector3(0, 0.0, 0.5), Vector3(-0.07, 0, 0))
	return kit.mesh()

func _shoulder(side: float) -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.27, DAMP, Vector3.ZERO, Vector3(1.1, 0.7, 1.1))
	DesertKit.tower(kit, 0.25, 0.2, 0.42, Vector3(0, 0.06, 0), DRY, 5)
	kit.box(Vector3(0.09, 0.14, 0.05), DesertKit.INK, Vector3(0, 0.26, 0.225))
	DesertKit.flag(kit, 0.52, DesertKit.CORAL if side > 0.0 else DesertKit.TEAL, Vector3(0, 0.44, 0), 0.85)
	return kit.mesh()

## A bucket upside down, with the handle for a chin strap and a feather off a beach gull.
func _helmet() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.4, DAMP, Vector3(0, 0.1, 0), Vector3(1, 0.8, 1))
	DesertKit.pail(kit, 0.54, 0.4, 0.84, DesertKit.CORAL, DesertKit.CREAM, Vector3(0, 0.08, 0))
	kit.ring(0.55, 0.035, DesertKit.CREAM, Vector3(0, 0.02, 0.02), Vector3(0.42, 0, 0), Vector3(1.02, 1, 0.98))
	# The slit he looks through, under a lifted rim, and a moustache of seaweed.
	kit.box(Vector3(0.66, 0.2, 0.2), DesertKit.INK, Vector3(0, 0.38, 0.42), Vector3(-0.13, 0, 0))
	for y: float in [0.26, 0.51]:
		kit.box(Vector3(0.76, 0.06, 0.24), DesertKit.SUN, Vector3(0, y, 0.44 - (y - 0.26) * 0.14), Vector3(-0.13, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.06, 0.3, 0.2), DesertKit.SUN, Vector3(side * 0.37, 0.385, 0.38), Vector3(-0.13, side * 0.4, 0))
		kit.ball(0.12, Color("3f8f5a"), Vector3(side * 0.13, 0.1, 0.56), Vector3(1.5, 0.72, 0.6), Vector3(0, 0, -side * 0.25))
		kit.ball(0.08, Color("4fa568"), Vector3(side * 0.33, 0.13, 0.5), Vector3(1.4, 0.7, 0.6), Vector3(0, 0, side * 0.55))
	for i in 7:
		kit.ball(0.15 - i * 0.012, DesertKit.TEAL.lightened(0.1 * (i % 2)), Vector3(0, 0.98 + i * 0.075 - i * i * 0.003, -0.02 - i * i * 0.014), Vector3(0.45, 1.0, 1.25), Vector3(-0.17 * i, 0, 0))
	return kit.mesh()

func _slit_eyes() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.085, Color("fff2b0"), Vector3(side * 0.16, 0.385, 0.525), Vector3(1.1, 0.95, 0.35), Vector3(0, 0, side * 0.2))
		kit.ball(0.036, DesertKit.INK, Vector3(side * 0.145, 0.38, 0.553), Vector3(0.8, 1.3, 0.4))
	return kit.mesh()

func _arm() -> Mesh:
	return HauntedKit.new().ball(0.16, DAMP).tube(0.13, 0.15, 0.24, DAMP.lightened(0.07), Vector3(0, 0.12, 0)).mesh()

func _fist() -> Mesh:
	var kit := HauntedKit.new().ball(0.13, DAMP).tube(0.14, 0.18, 0.22, DAMP.lightened(0.07), Vector3(0, 0.13, 0))
	kit.tube(0.2, 0.2, 0.07, DesertKit.CORAL, Vector3(0, 0.24, 0)).ball(0.19, DRY, Vector3(0, 0.38, 0), Vector3(1.05, 1.0, 1.05))
	for i in 3:
		kit.ball(0.07, DRY.lightened(0.12), Vector3((i - 1) * 0.11, 0.47, 0.11))
	return kit.mesh()

static func spade_mesh() -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.055, 0.055, 1.35, DesertKit.CREAM, Vector3(0, 0.35, 0))
	kit.tube(0.05, 0.05, 0.36, DesertKit.TEAL, Vector3(0, -0.36, 0), Vector3(0, 0, PI / 2))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.045, 0.045, 0.26, DesertKit.TEAL, Vector3(side * 0.12, -0.25, 0), Vector3(0, 0, side * 0.75))
	# A broad blade with a raised rib and a sandy tip.
	kit.tube(0.1, 0.13, 0.22, DesertKit.TEAL, Vector3(0, 1.0, 0))
	kit.box(Vector3(0.66, 0.6, 0.09), DesertKit.TEAL, Vector3(0, 1.36, 0))
	kit.ball(0.33, DesertKit.TEAL, Vector3(0, 1.66, 0), Vector3(1.0, 0.95, 0.15))
	kit.box(Vector3(0.09, 0.66, 0.15), DesertKit.TEAL.lightened(0.2), Vector3(0, 1.36, 0))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.07, 0.58, 0.17), DesertKit.TEAL.lightened(0.14), Vector3(side * 0.31, 1.36, 0))
	kit.ball(0.22, DRY, Vector3(0.03, 1.86, 0), Vector3(1.1, 0.5, 0.45))
	return kit.mesh()

## A sand mould: a round scalloped dish with a star pressed into it. Faces +X, away from his arm.
func _shield() -> Mesh:
	var kit := HauntedKit.new()
	var out := Vector3(0, PI / 2, 0)
	var flat := Vector3(0, 0, -PI / 2)
	kit.tube(0.46, 0.4, 0.1, DesertKit.SUN, Vector3.ZERO, flat)
	for i in 10:
		var a := TAU * i / 10.0
		kit.ball(0.14, DesertKit.SUN.lightened(0.12), Vector3(0, sin(a) * 0.45, cos(a) * 0.45), Vector3(0.6, 1, 1))
	DesertKit.star(kit, 0.29, DesertKit.CORAL, Vector3(0.08, 0, 0), out)
	return kit.mesh()
