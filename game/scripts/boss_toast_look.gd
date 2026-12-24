extends "res://scripts/future_boss_look.gd"
## General Toasty: a toaster, low and very wide, with two slices on duty, a general's cap and oven mitts.

const STEEL := Color("c9d6e8")
const RED := Color("e8434f")
const CRUST := Color("b8743f")
const CRUMB := Color("ffdf9e")

func _build_box() -> void:
	phases = [Color("ff9a3d"), Color("ffd23f"), Color("ff4f4f")]
	piece("cabinet", root, Vector3.ZERO, func(plastic: LevelKit, light: LevelKit):
		plastic.box(Vector3(3.7, 0.5, 2.3), Vector3(0, 0.95, 0), DARK, 0.14)
		plastic.box(Vector3(3.9, 2.2, 2.3), Vector3(0, 2.2, 0), STEEL, 0.5)
		for side: float in [-1.0, 1.0]:
			plastic.box(Vector3(0.5, 1.9, 2.45), Vector3(side * 1.85, 2.15, 0), RED, 0.22)
			plastic.box(Vector3(0.24, 0.5, 0.7), Vector3(side * 2.15, 2.75, 0.45), DARK, 0.08)
			# Slots on top that glow, with a frame.
			plastic.box(Vector3(2.9, 0.16, 0.7), Vector3(0, 3.3, side * 0.52), DARK, 0.06)
			light.box(Vector3(2.6, 0.08, 0.42), Vector3(0, 3.38, side * 0.52), Color.WHITE, 0.03)
		light.box(Vector3(3.3, 0.12, 0.08), Vector3(0, 1.32, 1.16), Color.WHITE, 0.03)
		plastic.box(Vector3(2.35, 1.35, 0.14), Vector3(0, 2.3, 1.15), DARK, 0.05)
		# His medals.
		for i in 3:
			plastic.box(Vector3(0.18, 0.24, 0.06), Vector3(1.32 + (i % 2) * 0.24 - 0.03, 2.85 - i * 0.36, 1.18), [HOT, CYAN, YELLOW][i], 0.02)
			plastic.ball(0.12, Vector3(1.32 + (i % 2) * 0.24 - 0.03, 2.68 - i * 0.36, 1.2), YELLOW, 10, Vector3(1, 1, 0.5)))
	for i in 2:
		piece("slice", root, Vector3(0.2 - i * 0.4, 3.3, 0.52 - i * 1.04), slice_shape.bind(1.0))
	piece("cap", root, Vector3(0, 3.35, 0.0), func(plastic: LevelKit, light: LevelKit):
		plastic.at(Vector3(0, 0.55, 0.62), Basis(Vector3.RIGHT, 0.12))
		plastic.lathe([[0.62, 0.0, DARK], [0.64, 0.3, DARK], [1.12, 0.56, RED], [1.1, 0.7, RED], [0.0, 0.92, RED]], 22)
		plastic.box(Vector3(1.1, 0.09, 0.55), Vector3(0, 0.02, 0.66), DARK, 0.04)
		plastic.lathe([[0.65, 0.22, YELLOW], [0.68, 0.26, YELLOW], [0.68, 0.32, YELLOW], [0.65, 0.34, YELLOW]], 22)
		light.at(Vector3(0, 0.98, 1.52), Basis(Vector3.RIGHT, 0.6)).ball(0.18, Vector3.ZERO, Color.WHITE, 10, Vector3(1, 1, 0.5))
		light.at(Vector3.ZERO)
		plastic.at(Vector3.ZERO))
	_stick = piece("lever", root, Vector3(2.2, 2.0, 0.45), func(plastic: LevelKit, _light: LevelKit):
		plastic.box(Vector3(0.5, 0.18, 0.62), Vector3(0.1, 0, 0), YELLOW, 0.07))

## Toast, standing on its edge. Also used by BossToast.
static func slice_shape(plastic: LevelKit, _light: LevelKit, size: float) -> void:
	var line := []
	for p: Vector2 in [Vector2(-0.95, 0), Vector2(0.95, 0), Vector2(0.98, 1.15), Vector2(1.18, 1.4), Vector2(1.12, 1.78), Vector2(0.75, 1.98), Vector2(-0.75, 1.98), Vector2(-1.12, 1.78), Vector2(-1.18, 1.4), Vector2(-0.98, 1.15)]:
		line.append(p * size)
	plastic.at(Vector3.ZERO, Basis(Vector3.UP, -PI / 2))
	slab(plastic, line, -0.17 * size, 0.17 * size, CRUST, CRUST)
	var middle := Vector2(0, 1.0) * size
	slab(plastic, line.map(func(p): return middle + (p - middle) * 0.84), -0.2 * size, 0.2 * size, CRUMB, CRUMB)
	plastic.at(Vector3.ZERO)

func _build_screens() -> void:
	_add_screens(Vector2(2.15, 1.15), Vector3(0, 2.3, 1.235), 0.0, Vector2(1.5, 0.4), Vector3(0, 1.32, 1.24), 0.0)

func _boot(plastic: LevelKit, _light: LevelKit) -> void:
	plastic.box(Vector3(1.0, 0.75, 1.5), Vector3(0, 0.42, 0.1), Color("5b3a4e"), 0.16)
	plastic.box(Vector3(1.1, 0.2, 1.7), Vector3(0, 0.1, 0.14), DARK, 0.06)
	plastic.box(Vector3(1.08, 0.16, 1.58), Vector3(0, 0.74, 0.08), YELLOW, 0.05)

## An oven mitt.
func _fist(plastic: LevelKit, _light: LevelKit, side: float) -> void:
	plastic.box(Vector3(1.3, 0.95, 1.5), Vector3(0, 0, 0.15), RED, 0.4)
	plastic.box(Vector3(0.5, 0.55, 0.95), Vector3(-side * 0.78, 0.05, 0.1), RED, 0.22)
	plastic.box(Vector3(1.42, 1.08, 0.42), Vector3(0, 0, -0.68), CREAM, 0.14)
	for x: float in [-0.32, 0.32]:
		for z: float in [-0.15, 0.4]:
			plastic.ball(0.12, Vector3(x, 0.47, z), CREAM, 8, Vector3(1, 0.5, 1))
