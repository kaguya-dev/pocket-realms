class_name LibraryKeeperLook
extends DesertKnightLook
## Keeper Shushworth: a banker's lamp with a quill moustache on a chest of index drawers, on three books
## with castors. He carries his bell on a pole, and his ladder on his back.

const VELVET := BossPaper.NAVY
const BRASS := BossPaper.BRASS
const PAPER := BossPaper.PAPER
const WOOD := BossPaper.WALNUT
## Turns a lying book so that it stands and shows its spine to the front.
static var STANDING := Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)).get_euler()

const UPRIGHT := -0.3

var _drawers: MeshInstance3D

func _init(visual: CharacterVisual) -> void:
	super(visual)
	var chest: Node3D = towers[0].get_parent()
	for part: Node3D in chest.get_children():      # the skeleton leans forward; furniture stands straight
		part.transform = Transform3D(Basis(Vector3.RIGHT, UPRIGHT), Vector3.ZERO) * part.transform
	var out := _shape("open")
	if out:
		_drawers = HauntedKit.put(chest, out, spade.material_override)
		_drawers.rotation.x = UPRIGHT
		_drawers.visible = false

func _lift() -> float: return 0.95
func _tilt() -> float: return -0.5

## Only the pieces that a variant has; null for "nothing extra".
func _shape(part: String) -> Mesh:
	return HauntedKit.once("keeper_" + part, {"keep": _books, "chest": _cabinet, "tower1": _bookend.bind(0), "tower-1": _bookend.bind(1), "helmet": _lamp, "eyes": _glasses,
		"arm": _sleeve, "fist": _glove, "spade": _bell, "shield": _ledger, "open": _pulled_out}[part])

## How bright his lamp burns.
func light(glow: float) -> void: _eyes.set_shader_parameter("glow", glow)

## All his drawers at once, when he has lost his place.
func open(on: bool) -> void:
	if _drawers:
		_drawers.visible = on

# --- Shapes ----------------------------------------------------------------------------------

## The spring between the lower and the upper half, or he would come apart whenever he stretches.
static func spring(kit: HauntedKit, from: float, to: float, wide := 0.26) -> HauntedKit:
	kit.tube(wide * 0.6, wide * 0.6, to - from, BossPaper.DARK, Vector3(0, (from + to) * 0.5, 0))
	var many := roundi((to - from) / 0.11)
	for i in many:
		kit.ring(wide, 0.045, BRASS if i % 2 else BRASS.lightened(0.18), Vector3(0, lerpf(from, to, (i + 0.5) / many), 0))
	return kit

func _books() -> Mesh:
	var kit := spring(HauntedKit.new(), 1.0, 1.85)
	for i in 4:
		var a := PI / 4.0 + i * PI / 2.0
		kit.tube(0.13, 0.13, 0.1, HauntedKit.INK, Vector3(sin(a) * 0.72, 0.13, cos(a) * 0.62), Vector3(0, 0, PI / 2.0)).ball(0.09, BRASS, Vector3(sin(a) * 0.72, 0.26, cos(a) * 0.62))
	BossPaper.book(kit, Vector3(1.86, 0.3, 1.4), BossPaper.WINE, Vector3(0, 0.42, 0), Vector3(0, 0.12, 0))
	BossPaper.book(kit, Vector3(1.6, 0.27, 1.24), BossPaper.PINE, Vector3(0, 0.7, 0), Vector3(0, PI - 0.16, 0))
	BossPaper.book(kit, Vector3(1.36, 0.22, 1.08), BossPaper.OCHRE, Vector3(0, 0.94, 0), Vector3(0, 0.2, 0))
	# A ribbon hangs out where he stopped reading.
	kit.box(Vector3(0.16, 0.5, 0.03), BRASS, Vector3(0.42, 0.62, 0.68), Vector3(-0.1, 0.1, 0.05)).box(Vector3(0.16, 0.03, 0.2), BRASS, Vector3(0.4, 0.86, 0.6), Vector3(0, 0.1, 0))
	return kit.mesh()

## Six drawers for index cards, a bow tie, and the ladder.
func _cabinet() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(1.12, 1.0, 0.72), WOOD, Vector3(0, -0.04, 0)).box(Vector3(1.24, 0.1, 0.84), WOOD.lightened(0.14), Vector3(0, 0.46, 0)).box(Vector3(1.22, 0.12, 0.82), WOOD.darkened(0.12), Vector3(0, -0.54, 0))
	for x: float in [-0.265, 0.265]:
		for y in 3:
			_front(kit, Vector3(x, 0.24 - y * 0.29, 0.37))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.17, 0.05, 0.27, BossPaper.WINE, Vector3(side * 0.16, 0.49, 0.38), Vector3(0, 0, side * PI / 2.0), Vector3(1, 1, 0.55))
		kit.box(Vector3(0.07, 2.2, 0.07), BossPaper.OCHRE, Vector3(side * 0.24 + 0.34, 0.5, -0.5), Vector3(0.05, 0, -0.16))
	kit.ball(0.09, BossPaper.WINE.lightened(0.15), Vector3(0, 0.49, 0.42))
	for i in 5:
		kit.box(Vector3(0.48, 0.06, 0.06), BossPaper.OCHRE.lightened(0.12), Vector3(0.34 + (i * 0.42 - 0.9) * 0.16, -0.32 + i * 0.42, -0.5 + (i * 0.42 - 0.9) * 0.05), Vector3(0, 0, -0.16))
	return kit.mesh()

func _front(kit: HauntedKit, at: Vector3) -> void:
	kit.box(Vector3(0.48, 0.25, 0.06), WOOD.lightened(0.22), at).box(Vector3(0.27, 0.11, 0.03), PAPER, at + Vector3(0, 0.035, 0.035)).ball(0.04, BRASS, at + Vector3(0, -0.075, 0.05))

func _pulled_out() -> Mesh:
	var kit := HauntedKit.new()
	for i in 4:
		var x := -0.265 if i % 2 else 0.265
		var out: float = [0.55, 0.34, 0.2, 0.62][i]
		var y := 0.24 - (i * 0.29 if i < 3 else 0.29)
		kit.box(Vector3(0.44, 0.2, out), WOOD.lightened(0.08), Vector3(x, y, 0.36 + out * 0.5))
		_front(kit, Vector3(x, y, 0.38 + out))
		for k in 4:
			kit.box(Vector3(0.36, 0.2, 0.025), PAPER if k % 2 else BossPaper.PAGE, Vector3(x + sin(k * 3.0) * 0.03, y + 0.12 + 0.05 * (k % 2), 0.42 + out * k / 4.0), Vector3(0.2 - k * 0.1, 0, sin(k * 5.0) * 0.12))
	return kit.mesh()

## Four small books between two brass ends. One pile goes with every phase.
func _bookend(first: int) -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.62, 0.07, 0.4), BRASS, Vector3(0, 0.08, 0)).ball(0.2, VELVET, Vector3(0, -0.02, 0), Vector3(1.2, 0.7, 1.1))
	for i in 4:
		var tall: float = [0.5, 0.42, 0.54, 0.46][(i + first) % 4]
		BossPaper.book(kit, Vector3(0.36, 0.13, tall), BossPaper.COVERS[(i + first) % 4], Vector3(-0.22 + i * 0.145, 0.12 + tall * 0.5, 0), STANDING)
	return kit.mesh()

## A brass neck, a wooden face, and the green shade over everything like a hat.
func _lamp() -> Mesh:
	var kit := HauntedKit.new().tube(0.3, 0.2, 0.12, BRASS, Vector3(0, -0.06, 0))
	for i in 3:
		kit.ring(0.13, 0.05, BRASS.lightened(0.1 * (i % 2)), Vector3(0, 0.03 + i * 0.07, 0))
	kit.ball(0.46, Color("ffd9a0"), Vector3(0, 0.5, 0), Vector3(1.05, 0.95, 0.9)).ball(0.11, Color("f2a878"), Vector3(0, 0.44, 0.44), Vector3(1, 1.25, 1.1))
	# The moustache: two quills.
	for side: float in [-1.0, 1.0]:
		BossPaper.feather(kit, 0.62, Color("fffaf0"), Vector3(side * 0.04, 0.27, 0.42), Vector3(0, side * 0.32, -side * 1.68))
		kit.ball(0.11, PAPER, Vector3(side * 0.23, 0.76, 0.38), Vector3(1.5, 0.5, 0.6), Vector3(0, side * 0.4, side * 0.3))
	kit.ball(0.07, HauntedKit.INK, Vector3(0, 0.21, 0.4), Vector3(1.2, 0.7, 0.5))
	# The shade, pleated, with brass at both ends, a knob, and a chain to pull. Pushed back like a hat, or
	# nobody would see his face from above.
	var back := Basis(Vector3.RIGHT, -0.3)
	var top := Vector3(0, 1.14, -0.1)
	var lean := back.get_euler()
	kit.tube(0.86, 0.38, 0.62, BossPaper.GREEN, top, lean).ring(0.86, 0.05, BRASS, top + back * Vector3(0, -0.31, 0), lean).ring(0.38, 0.045, BRASS, top + back * Vector3(0, 0.31, 0), lean)
	for i in 14:
		var a := TAU * i / 14.0
		kit.tube(0.045, 0.022, 0.76, BossPaper.GREEN.lightened(0.2), top + back * Vector3(sin(a) * 0.63, 0, cos(a) * 0.63), (back * Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.66)).get_euler())
	kit.tube(0.1, 0.07, 0.16, BRASS, top + back * Vector3(0, 0.38, 0), lean).ball(0.1, BRASS, top + back * Vector3(0, 0.5, 0))
	for i in 6:
		kit.ball(0.032, BRASS, Vector3(0.72, 0.76 - i * 0.075, 0.2))
	kit.ball(0.075, BRASS.lightened(0.2), Vector3(0.72, 0.29, 0.2), Vector3(1, 1.4, 1))
	return kit.mesh()

## What glows: the bulb under the shade shines through his glasses.
func _glasses() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.2, 0.56, 0.4)
		var turn := Vector3(PI / 2.0, 0, 0)
		kit.ball(0.16, Color("fff3b8"), at, Vector3(1, 1, 0.45)).ring(0.17, 0.032, BRASS, at + Vector3(0, 0, 0.05), turn)
		kit.ball(0.065, HauntedKit.INK, at + Vector3(-side * 0.03, -0.02, 0.075), Vector3(0.9, 1.2, 0.4))
	return kit.box(Vector3(0.1, 0.035, 0.035), BRASS, Vector3(0, 0.58, 0.47)).tube(0.78, 0.78, 0.05, Color("fff0a8"), Vector3(0, 1.14, -0.1) + Basis(Vector3.RIGHT, -0.3) * Vector3(0, -0.29, 0), Vector3(-0.3, 0, 0)).mesh()

func _sleeve() -> Mesh:
	return HauntedKit.new().ball(0.18, VELVET).tube(0.14, 0.17, 0.26, VELVET.lightened(0.08), Vector3(0, 0.12, 0)).ring(0.165, 0.03, BRASS, Vector3(0, 0.18, 0)).mesh()

func _glove() -> Mesh:
	var kit := HauntedKit.new().ball(0.13, VELVET).tube(0.14, 0.17, 0.22, VELVET.lightened(0.08), Vector3(0, 0.12, 0)).tube(0.2, 0.22, 0.1, PAPER, Vector3(0, 0.24, 0)).ball(0.19, Color("fffaf0"), Vector3(0, 0.39, 0))
	for i in 3:
		kit.ball(0.07, Color.WHITE, Vector3((i - 1) * 0.11, 0.48, 0.11))
	return kit.mesh()

## The bell from his desk, on a pole. For silence.
func _bell() -> Mesh:
	var kit := HauntedKit.new().tube(0.06, 0.06, 1.8, WOOD, Vector3(0, 0.45, 0)).ball(0.11, BRASS, Vector3(0, -0.48, 0))
	for y: float in [0.02, 0.2]:
		kit.ring(0.07, 0.03, BossPaper.WINE, Vector3(0, y, 0))
	kit.tube(0.5, 0.5, 0.12, BossPaper.DARK, Vector3(0, 1.38, 0)).ball(0.48, BRASS, Vector3(0, 1.48, 0), Vector3(1, 0.92, 1)).ring(0.48, 0.05, BRASS.lightened(0.25), Vector3(0, 1.48, 0))
	return kit.tube(0.05, 0.05, 0.16, BossPaper.DARK, Vector3(0, 1.97, 0)).ball(0.12, BossPaper.WINE, Vector3(0, 2.05, 0), Vector3(1, 0.6, 1)).mesh()

## Who has which book since when. Faces +X, away from his arm.
func _ledger() -> Mesh:
	var kit := HauntedKit.new()
	BossPaper.book(kit, Vector3(0.78, 0.2, 1.02), BossPaper.GREEN, Vector3.ZERO, Vector3(0, 0, -PI / 2.0))
	kit.box(Vector3(0.03, 0.3, 0.5), PAPER, Vector3(0.11, 0.08, 0)).box(Vector3(0.03, 0.05, 0.36), HauntedKit.INK, Vector3(0.12, 0.14, 0)).box(Vector3(0.03, 0.05, 0.28), HauntedKit.INK, Vector3(0.12, 0.02, 0))
	return kit.box(Vector3(0.05, 0.34, 0.12), BossPaper.WINE, Vector3(0, -0.5, 0.2)).mesh()

## Who really runs the library: 0.9 m of bookworm with a ribbon.
static func worm() -> Mesh:
	return HauntedKit.once("lb_worm", func():
		var kit := HauntedKit.new()
		var green := Color("9cc85a")
		for i in 5:
			kit.ball(0.27 - i * 0.025, green.lightened(0.16 * (i % 2)), Vector3(0, 0.26 + maxf(0.42 - i * 0.24, 0.0) - 0.01 * i, 0.1 - i * 0.3))
		kit.ball(0.36, green.lightened(0.1), Vector3(0, 1.0, 0.18))
		for side: float in [-1.0, 1.0]:
			kit.ball(0.13, Color.WHITE, Vector3(side * 0.15, 1.05, 0.45), Vector3(1, 1.1, 0.5)).ball(0.06, HauntedKit.INK, Vector3(side * 0.14, 1.04, 0.52), Vector3(1, 1.2, 0.5)).ring(0.15, 0.025, BossPaper.BRASS, Vector3(side * 0.15, 1.05, 0.48), Vector3(PI / 2.0, 0, 0))
			kit.tube(0.02, 0.02, 0.24, green.darkened(0.3), Vector3(side * 0.12, 1.4, 0.14), Vector3(0, 0, -side * 0.3)).ball(0.055, BossPaper.WINE, Vector3(side * 0.155, 1.52, 0.14))
		kit.ball(0.07, HauntedKit.INK, Vector3(0, 0.84, 0.49), Vector3(1.3, 0.6, 0.5))
		return BossPaper.book(kit, Vector3(0.4, 0.14, 0.5), BossPaper.WINE, Vector3(0.0, 0.52, 0.5), Vector3(-0.5, 0, 0)).mesh())
