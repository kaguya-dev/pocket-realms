extends "res://scripts/future_boss_look.gd"
## Clawdia: a claw machine full of plush. A tall glass case, a big bow, a claw that swings above
## her head and two more for hands.

const PINK := Color("ff86b8")
const MINT := Color("7fe0c4")
const STEEL := Color("d8e2f0")

func _build_box() -> void:
	phases = [Color("ff9ad0"), Color("ffe14d"), Color("ff5f5f")]
	piece("cabinet", root, Vector3.ZERO, func(plastic: LevelKit, light: LevelKit):
		plastic.box(Vector3(2.9, 1.5, 2.1), Vector3(0, 1.45, 0), PINK, 0.16)
		plastic.box(Vector3(2.98, 0.2, 2.18), Vector3(0, 2.25, 0), CREAM, 0.06)
		plastic.box(Vector3(2.6, 2.2, 0.16), Vector3(0, 3.35, -0.85), Color("a78cf0"), 0.04)
		# The prizes.
		for i in 11:
			var at := Vector3(-1.05 + (i * 0.71 - floorf(i * 0.71 / 2.1) * 2.1), 2.55 + 0.24 * (i % 2), -0.45 + (i % 3) * 0.55)
			var color: Color = [YELLOW, CYAN, HOT, Color("9be15d"), Color("ffa04d")][i % 5]
			plastic.ball(0.33, at, color, 12)
			for ear: float in [-1.0, 1.0]:
				plastic.ball(0.12, at + Vector3(ear * 0.2, 0.27, 0), color.lightened(0.2), 8)
				plastic.ball(0.04, at + Vector3(ear * 0.1, 0.06, 0.31), DARK, 6)
		for x: float in [-1.36, 1.36]:
			for z: float in [-0.95, 0.95]:
				plastic.box(Vector3(0.2, 2.2, 0.2), Vector3(x, 3.4, z), CREAM, 0.05)
				light.box(Vector3(0.08, 1.9, 0.08), Vector3(x * 1.07, 3.4, z * 1.1), Color.WHITE, 0.02)
		plastic.box(Vector3(3.0, 0.7, 2.2), Vector3(0, 4.72, 0), PINK, 0.16)
		light.box(Vector3(2.8, 0.1, 0.1), Vector3(0, 4.38, 1.12), Color.WHITE, 0.03)
		plastic.box(Vector3(0.95, 0.5, 0.12), Vector3(-0.72, 0.98, 1.05), DARK, 0.05)
		for i in 2:
			plastic.ball(0.13, Vector3(0.5 + i * 0.45, 0.98, 1.06), [YELLOW, CYAN][i], 10))
	piece("bow", root, Vector3(-0.75, 5.2, 0.35), func(plastic: LevelKit, _light: LevelKit):
		plastic.at(Vector3.ZERO, Basis(Vector3.BACK, 0.25))
		for side: float in [-1.0, 1.0]:
			plastic.ball(0.62, Vector3(side * 0.62, 0.1, 0), Color("e8434f"), 14, Vector3(1.0, 0.78, 0.5))
			plastic.ball(0.3, Vector3(side * 0.66, 0.1, 0.22), Color("b52a48"), 10, Vector3(1.0, 0.6, 0.5))
		plastic.ball(0.3, Vector3(0, 0.1, 0.1), Color("ff7a80"), 12)
		plastic.at(Vector3.ZERO))
	piece("crane", root, Vector3(0.55, 5.0, -0.3), func(plastic: LevelKit, light: LevelKit):
		plastic.box(Vector3(0.42, 1.1, 0.42), Vector3(0, 0.5, 0), MINT, 0.1)
		plastic.box(Vector3(0.36, 0.34, 2.2), Vector3(0, 1.1, 0.85), MINT, 0.1)
		light.box(Vector3(0.1, 0.1, 1.9), Vector3(0, 1.3, 0.85), Color.WHITE, 0.03))
	_stick = piece("claw", root, Vector3(0.55, 6.0, 1.45), func(plastic: LevelKit, _light: LevelKit): claw_shape(plastic, 0.75, 0.5))

## Three fingers around a knob, hanging down from the origin on a rope. Also used by BossClaw.
static func claw_shape(plastic: LevelKit, size: float, rope: float) -> void:
	plastic.box(Vector3(0.12, rope, 0.12), Vector3(0, -rope / 2.0, 0), DARK, 0.03)
	plastic.ball(0.36 * size, Vector3(0, -rope - 0.2 * size, 0), HOT, 14)
	plastic.lathe([[0.0, -0.1, STEEL], [0.42 * size, -0.1, STEEL], [0.36 * size, 0.1, STEEL], [0.0, 0.12, STEEL]], 16, Vector3(0, -rope - 0.1 * size, 0))
	for i in 3:
		var turn := Basis(Vector3.UP, i * TAU / 3)
		var knee := Vector3(0, -rope - 0.62 * size, 0.78 * size)
		for bone in [[Vector3(0, -rope - 0.25 * size, 0.25 * size), knee], [knee, Vector3(0, -rope - 1.35 * size, 0.3 * size)]]:
			var way: Vector3 = bone[1] - bone[0]
			plastic.at(turn * ((bone[0] + bone[1]) / 2.0), turn * Basis(Vector3.RIGHT, atan2(-way.y, way.z))).box(Vector3(0.24, 0.17, way.length() / size + 0.14) * size, Vector3.ZERO, STEEL, 0.05 * size)
	plastic.at(Vector3.ZERO)

## Her face is on the front, below the glass. The hearts hang on the roof.
func _build_screens() -> void:
	_add_screens(Vector2(2.1, 0.98), Vector3(0, 1.75, 1.065), 0.0, Vector2(2.3, 0.58), Vector3(0, 4.74, 1.115), 0.0)

func _boot(plastic: LevelKit, light: LevelKit) -> void:
	plastic.box(Vector3(1.0, 0.5, 1.5), Vector3(0, 0.3, 0.2), Color("e8434f"), 0.18)
	plastic.box(Vector3(0.5, 0.6, 0.5), Vector3(0, 0.65, -0.1), CREAM, 0.1)
	light.box(Vector3(0.7, 0.1, 0.1), Vector3(0, 0.4, 0.96), Color.WHITE, 0.03)

## The claw points forward, so it comes down open when she slams it on the floor.
func _fist(plastic: LevelKit, light: LevelKit, _side: float) -> void:
	var kit := LevelKit.new()
	claw_shape(kit, 1.0, 0.1)
	var forward := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0, -0.2))
	for i in kit._verts.size():
		plastic._verts.append(forward * kit._verts[i])
		plastic._normals.append(forward.basis * kit._normals[i])
		plastic._colors.append(kit._colors[i])
	_cuff(plastic, light, PINK)
