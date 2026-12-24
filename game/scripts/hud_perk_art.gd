class_name HudPerkArt
extends HudIconArt
## Drawings for classes, ultimates and perks; class paths are in HudPathArt. Same tools and coordinates as HudIconArt.

const TIN := Color("8fb4d8")
const DARK := Color("5a4a7c")
const PINK := Color("ff7eb0")
const LEAF := Color("7fd65a")
const SMOKE := Color("e6def2")

# --- Shapes used more than once -------------------------------------------------------

func _shield(x: float, y: float, s: float, color: Color, turn := 0.0) -> void:
	var t := Transform2D(turn, Vector2.ONE * s, 0.0, Vector2(x, y))
	var body := t * _soft([Vector2(-0.7, -0.72), Vector2(0, -0.86), Vector2(0.7, -0.72), Vector2(0.7, 0.05), Vector2(0.42, 0.6), Vector2(0, 0.94), Vector2(-0.42, 0.6), Vector2(-0.7, 0.05)])
	_solid(body, color)
	_on(t * _box(-0.17, -1.0, 0.34, 2.0, 0.01), body, CREAM)
	_on(t * _box(-1.0, -0.3, 2.0, 0.3, 0.01), body, CREAM)

func _love(x: float, y: float, s: float, color := RUBY) -> PackedVector2Array:
	var shape := HudArt.moved(HudArt.heart(), Vector2(x, y), s)
	_solid(shape, color)
	_shine(x - s * 0.24, y - s * 0.2, s * 0.08)
	return shape

func _tune(x: float, y: float, s: float, color := CREAM) -> void:
	var t := Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2(x, y))
	_stroke([t * Vector2(0.18, 0.45), t * Vector2(0.18, -0.8), t * Vector2(0.62, -0.5), t * Vector2(0.6, -0.12)], 0.17 * s, color)
	_solid(t * _oval(-0.08, 0.5, 0.33, 0.26), color, 0.09, 0.06)

func _bolt(x: float, y: float, s: float, color := BRASS) -> void:
	_solid(Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2(x, y)) * PackedVector2Array([Vector2(0.12, -0.95), Vector2(-0.5, 0.12), Vector2(-0.08, 0.12),
		Vector2(-0.22, 0.95), Vector2(0.52, -0.2), Vector2(0.1, -0.2), Vector2(0.4, -0.95)]), color)

func _burst(x: float, y: float, r: float, color := BRASS) -> void:
	_solid(HudArt.wavy(Vector2(x, y), r, 8, 0.55, true), color, 0.08, 0.05)

func _arrow_up(x: float, y: float, s: float, color := CREAM) -> void:
	_solid(Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2(x, y)) * PackedVector2Array([Vector2(0, -0.8), Vector2(0.62, -0.1), Vector2(0.24, -0.1), Vector2(0.24, 0.7),
		Vector2(-0.24, 0.7), Vector2(-0.24, -0.1), Vector2(-0.62, -0.1)]), color)

func _coil(x: float, top: float, turns: int, wide: float) -> void:
	for i in turns:
		_stroke([Vector2(x - wide, top + i * 0.27), Vector2(x + wide, top + 0.12 + i * 0.27)], 0.14, STEEL)

func _mask(x: float, y: float, s: float, color: Color) -> void:
	var t := Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2(x, y))
	_solid(t * _soft([Vector2(-0.62, -0.5), Vector2(0, -0.62), Vector2(0.62, -0.5), Vector2(0.58, 0.2), Vector2(0, 0.86), Vector2(-0.58, 0.2)]), color)
	for side: float in [-1.0, 1.0]:
		_flat(t * PackedVector2Array([Vector2(side * 0.12, -0.02), Vector2(side * 0.46, -0.26), Vector2(side * 0.42, 0.06)]), CREAM)
	_stroke([t * Vector2(-0.18, 0.38), t * Vector2(0, 0.46), t * Vector2(0.2, 0.34)], 0.09 * s, CREAM, 0.0)

## Round arrow, open at the lower right.
func _loop_arrow(r: float, color: Color) -> void:
	var path := []
	for i in 13:
		path.append(Vector2.from_angle(0.9 + i * 0.36) * r)
	_stroke(path, 0.2, color)
	_solid(Transform2D(5.3, Vector2.from_angle(5.3) * r) * PackedVector2Array([Vector2(-0.36, -0.1), Vector2(0.36, -0.1), Vector2(0, 0.42)]), color, 0.08, 0.0)

# --- Classes --------------------------------------------------------------------------

func _draw_class_guard() -> void:
	_shield(0, 0, 1.0, Color("3f8fd8"))
	_solid(_oval(0, -0.16, 0.2), BRASS, 0.07, 0.05)

func _draw_class_brawler() -> void:
	_coil(0.0, 0.42, 2, 0.26)
	var glove := _soft([Vector2(-0.58, 0.12), Vector2(-0.68, -0.42), Vector2(-0.3, -0.86), Vector2(0.34, -0.86), Vector2(0.74, -0.42), Vector2(0.62, 0.02), Vector2(0.36, 0.26), Vector2(-0.36, 0.28)])
	_solid(glove, Color("e8433f"))
	_solid(_soft([Vector2(-0.62, -0.2), Vector2(-0.34, -0.42), Vector2(0.02, -0.24), Vector2(-0.06, 0.02), Vector2(-0.4, 0.12)]), Color("ff6b5e"), 0.07, 0.06)
	_solid(_box(-0.42, 0.18, 0.86, 0.22), CREAM, 0.08, 0.05)
	_shine(0.24, -0.6, 0.14)

func _draw_class_tinker() -> void:
	_stroke([Vector2(-0.62, 0.78), Vector2(0.14, -0.06)], 0.22, WOOD)
	_solid(HudArt.wavy(Vector2(0.3, -0.28), 0.62, 5, 0.48, true), BRASS)
	_shine(0.18, -0.4, 0.1)
	_solid(_oval(-0.6, -0.5, 0.13), CREAM, 0.07, 0.0)
	_solid(_oval(0.68, 0.58, 0.13), CREAM, 0.07, 0.0)

func _draw_class_puppet() -> void:
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.5, -0.8), Vector2(side * 0.42, -0.2)], 0.05, CREAM, 0.05)
	_stroke([Vector2(-0.72, -0.82), Vector2(0.72, -0.82)], 0.16, WOOD)
	_mask(0, 0.16, 0.9, DARK)

func _draw_class_maker() -> void:
	_stroke([Vector2(-0.34, 0.46), Vector2(-0.34, -0.58), Vector2(0.58, -0.78), Vector2(0.58, 0.26)], 0.17, CREAM)
	_stroke([Vector2(-0.34, -0.36), Vector2(0.58, -0.56)], 0.15, CREAM, 0.0)
	for spot in [Vector2(-0.54, 0.5), Vector2(0.38, 0.3)]:
		_solid(HudArt.moved(HudArt.heart(), spot, 0.66), RUBY)

# --- Ultimates ------------------------------------------------------------------------

func _draw_ultimate_guard() -> void:
	var colors := [CORAL, BRASS, LEAF]
	for i in 3:
		_solid(_box(-0.84 + i * 0.57, 0.34, 0.53, 0.48, 0.05), colors[i], 0.08, 0.08)
	for i in 2:
		_solid(_box(-0.56 + i * 0.57, -0.18, 0.53, 0.48, 0.05), [TIN, PINK][i], 0.08, 0.08)
	_solid(PackedVector2Array([Vector2(-0.42, -0.24), Vector2(-0.42, -0.62), Vector2(-0.2, -0.62), Vector2(-0.2, -0.46), Vector2(0.18, -0.46), Vector2(0.18, -0.62), Vector2(0.4, -0.62), Vector2(0.4, -0.24)]), CREAM, 0.08, 0.06)
	_stroke([Vector2(0, -0.5), Vector2(0, -0.94)], 0.06, WOOD, 0.05)
	_solid(PackedVector2Array([Vector2(0.05, -0.96), Vector2(0.46, -0.82), Vector2(0.05, -0.68)]), CORAL, 0.06, 0.0)

func _draw_ultimate_brawler() -> void:
	var path := []
	for i in 9:
		path.append(Vector2(-0.86 + i * 0.085, 0.62 - sin(i / 8.0 * PI) * 0.72))
	_stroke(path, 0.09, CREAM)
	path = []
	for i in 9:
		path.append(Vector2(-0.18 + i * 0.09, 0.62 - sin(i / 16.0 * PI) * 1.05))
	_stroke(path, 0.11, CREAM)
	_burst(-0.2, 0.68, 0.24)
	_burst(-0.84, 0.68, 0.18)
	_solid(_oval(0.5, -0.32, 0.4), Color("e8433f"))
	_shine(0.36, -0.46, 0.1)
	_solid(_box(0.36, 0.16, 0.36, 0.16), CREAM, 0.07, 0.0)
	_coil(0.54, 0.44, 2, 0.17)

func _draw_ultimate_tinker() -> void:
	var t := Transform2D(0.7, Vector2(0.08, -0.06))
	_solid(t * _soft([Vector2(-0.16, 0.5), Vector2(0.16, 0.5), Vector2(0.1, 0.76), Vector2(0.0, 1.06), Vector2(-0.1, 0.76)]), Color("ff8a3d"), 0.08, 0.0)
	for side: float in [-1.0, 1.0]:
		_solid(t * PackedVector2Array([Vector2(side * 0.26, 0.08), Vector2(side * 0.58, 0.42), Vector2(side * 0.5, 0.62), Vector2(side * 0.24, 0.46)]), CORAL)
	var body := t * _soft([Vector2(0, -0.98), Vector2(0.3, -0.5), Vector2(0.32, 0.1), Vector2(0.24, 0.52), Vector2(-0.24, 0.52), Vector2(-0.32, 0.1), Vector2(-0.3, -0.5)])
	_solid(body, CREAM)
	_on(t * _box(-1, -1.2, 2, 0.66, 0.01), body, CORAL)
	_solid(t * _oval(0, -0.16, 0.15), Color("37b8e8"), 0.06, 0.0)
	_burst(-0.66, -0.6, 0.24)
	_burst(0.7, 0.66, 0.2, PINK)

func _draw_ultimate_puppet() -> void:
	_mask(-0.5, -0.12, 0.56, Color("8a6fc0"))
	_mask(0.5, -0.12, 0.56, Color("8a6fc0"))
	_mask(0, 0.2, 0.78, DARK)

func _draw_ultimate_maker() -> void:
	_solid(_oval(-0.56, 0.26, 0.3), BRASS)
	_stroke([Vector2(-0.8, 0.26), Vector2(-0.3, 0.02)], 0.15, BRASS)
	_solid(PackedVector2Array([Vector2(-0.44, 0.0), Vector2(0.2, -0.62), Vector2(0.58, 0.12), Vector2(-0.34, 0.2)]), BRASS)
	_solid(Transform2D(0.48, Vector2(0.38, -0.26)) * _oval(0, 0, 0.18, 0.46), Color("fff0a0"), 0.09, 0.0)
	_stroke([Vector2(0.72, -0.56), Vector2(0.9, -0.7)], 0.09, CREAM, 0.06)
	_stroke([Vector2(0.84, -0.26), Vector2(1.0, -0.26)], 0.09, CREAM, 0.06)
	_tune(-0.36, -0.56, 0.42)
	_solid(HudArt.moved(HudArt.heart(), Vector2(0.48, 0.62), 0.5), RUBY)

# The two that are learned in the tree. Every one has an outline of its own, so they tell apart when small.

func _soldier(x: float, y: float, s: float, coat: Color) -> void:
	var t := Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2(x, y))
	_solid(t * _box(-0.24, 0.5, 0.48, 0.4, 0.05), DARK, 0.07, 0.0)
	_solid(t * _box(-0.34, -0.1, 0.68, 0.72, 0.12), coat, 0.07, 0.07)
	_flat(t * PackedVector2Array([Vector2(-0.3, 0.02), Vector2(-0.18, 0.0), Vector2(0.3, 0.46), Vector2(0.18, 0.52)]), CREAM)
	_solid(t * _oval(0, -0.26, 0.24), Color("ffd9b0"), 0.07, 0.0)
	_solid(t * _box(-0.27, -0.98, 0.54, 0.62, 0.14), DARK, 0.07, 0.05)
	_flat(t * _box(-0.27, -0.5, 0.54, 0.11, 0.02), BRASS)

func _draw_ultimate_guard_parade() -> void:
	_soldier(-0.6, -0.1, 0.78, Color("e8433f"))
	_soldier(0.6, -0.1, 0.78, Color("e8433f"))
	_soldier(0, 0.08, 0.96, CORAL)

func _draw_ultimate_guard_magnet() -> void:
	var t := Transform2D(0.0, Vector2(0, -0.18))
	var path := [t * Vector2(-0.52, 0.52)]
	for i in 11:
		path.append(t * (Vector2.from_angle(PI + PI * i / 10.0) * 0.52))
	path.append(t * Vector2(0.52, 0.52))
	_stroke(path, 0.38, Color("e8433f"))
	for side: float in [-1.0, 1.0]:
		_solid(_box(side * 0.52 - 0.21, 0.2, 0.42, 0.26, 0.03), STEEL, 0.07, 0.05)
		_stroke([Vector2(side * 0.52, 0.64), Vector2(side * 0.52, 0.86)], 0.1, CREAM, 0.06)
	_burst(0, 0.6, 0.3)
	_shine(-0.4, -0.5, 0.1)

func _draw_ultimate_brawler_top() -> void:
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.96, -0.3), Vector2(side * 0.98, 0.0), Vector2(side * 0.74, 0.28)], 0.1, CREAM, 0.06)
	_stroke([Vector2(0, -0.86), Vector2(0, -0.4)], 0.18, BRASS)
	var body := _soft([Vector2(-0.72, -0.24), Vector2(-0.36, -0.5), Vector2(0.36, -0.5), Vector2(0.72, -0.24), Vector2(0.42, 0.34), Vector2(0.06, 0.8), Vector2(-0.06, 0.8), Vector2(-0.42, 0.34)])
	_solid(body, Color("37b8e8"))
	_on(_box(-1, -0.24, 2, 0.2, 0.01), body, CREAM)
	_on(_box(-1, 0.1, 2, 0.2, 0.01), body, BRASS)
	_stroke([Vector2(-0.5, 0.9), Vector2(0.5, 0.9)], 0.09, CREAM, 0.05)

func _draw_ultimate_brawler_punch() -> void:
	_solid(_box(-0.94, 0.12, 0.74, 0.74, 0.06), Color("7f6bd6"))
	_flat(_box(-0.67, 0.12, 0.2, 0.74, 0.01), BRASS)
	for i in 3:
		_stroke([Vector2(-0.44 + i * 0.2, 0.2 - i * 0.18), Vector2(-0.16 + i * 0.2, 0.36 - i * 0.18)], 0.12, STEEL, 0.07)
	var t := Transform2D(0.75, Vector2.ONE * 0.78, 0.0, Vector2(0.36, -0.36))
	_solid(t * _box(-0.36, 0.42, 0.72, 0.24), CREAM, 0.08, 0.0)
	_solid(t * _soft([Vector2(-0.58, 0.3), Vector2(-0.72, -0.3), Vector2(-0.3, -0.78), Vector2(0.34, -0.78), Vector2(0.72, -0.34), Vector2(0.58, 0.34), Vector2(0, 0.46)]), Color("e8433f"))
	_solid(t * _soft([Vector2(-0.66, 0.0), Vector2(-0.36, -0.24), Vector2(0.0, -0.06), Vector2(-0.1, 0.22), Vector2(-0.46, 0.26)]), Color("ff6b5e"), 0.06, 0.0)

func _draw_ultimate_tinker_train() -> void:
	for puff in [[-0.42, -0.8, 0.2], [-0.12, -0.92, 0.14]]:
		_solid(_oval(puff[0], puff[1], puff[2]), CREAM, 0.07, 0.0)
	_solid(_box(-0.6, -0.56, 0.26, 0.5, 0.04), DARK)
	_solid(_box(0.08, -0.6, 0.72, 0.98, 0.06), Color("37b8e8"))
	_solid(_box(-0.02, -0.74, 0.92, 0.2, 0.05), CORAL, 0.08, 0.04)
	_flat(_box(0.24, -0.38, 0.4, 0.34, 0.05), CREAM)
	_solid(_box(-0.82, -0.18, 1.04, 0.56, 0.18), CORAL)
	_solid(PackedVector2Array([Vector2(-0.8, 0.34), Vector2(-0.8, 0.8), Vector2(-1.04, 0.8)]), STEEL, 0.06, 0.0)
	for wheel in [[-0.5, 0.6, 0.24], [0.02, 0.6, 0.24], [0.56, 0.52, 0.34]]:
		_solid(_oval(wheel[0], wheel[1], wheel[2]), BRASS, 0.08, 0.05)
		_flat(_oval(wheel[0], wheel[1], wheel[2] * 0.34), INK)

func _draw_ultimate_tinker_coil() -> void:
	_solid(PackedVector2Array([Vector2(-0.34, 0.14), Vector2(0.34, 0.14), Vector2(0.6, 0.86), Vector2(-0.6, 0.86)]), WOOD)
	for i in 3:
		_solid(_box(-0.32 - i * 0.05, -0.18 + i * 0.2, 0.64 + i * 0.1, 0.14, 0.06), [BRASS, Color("ff9d2e"), BRASS][i], 0.07, 0.0)
	_solid(_oval(0, -0.46, 0.34), Color("6fc3ff"))
	_shine(-0.12, -0.58, 0.09)
	for side: float in [-1.0, 1.0]:
		_solid(PackedVector2Array([Vector2(side * 0.42, -0.78), Vector2(side * 0.74, -0.44), Vector2(side * 0.58, -0.4), Vector2(side * 0.94, 0.12), Vector2(side * 0.5, -0.26), Vector2(side * 0.64, -0.32)]), Color("fff0a0"), 0.07, 0.0)

func _draw_ultimate_puppet_curtain() -> void:
	_solid(_box(-0.8, -0.66, 1.6, 1.46, 0.04), INK, 0.04, 0.0)
	_burst(0, 0.22, 0.42)
	for side: float in [-1.0, 1.0]:
		var cloth := _soft([Vector2(side * 0.86, -0.7), Vector2(side * 0.02, -0.7), Vector2(side * 0.16, -0.16), Vector2(side * 0.52, 0.22), Vector2(side * 0.42, 0.82), Vector2(side * 0.9, 0.84)])
		_solid(cloth, Color("d8344a"))
		for x: float in [0.34, 0.62]:
			_on(PackedVector2Array([Vector2(side * x, -0.7), Vector2(side * (x + 0.1), -0.7), Vector2(side * (x + 0.2), 0.9), Vector2(side * (x + 0.12), 0.9)]), cloth, Color("9c1f3c"))
		_solid(_box(side * 0.7 - 0.24, 0.14, 0.48, 0.15, 0.05), BRASS, 0.06, 0.0)
	_solid(_box(-0.96, -0.92, 1.92, 0.3, 0.1), BRASS)

func _draw_ultimate_puppet_strings() -> void:
	for x: float in [-0.5, 0.0, 0.5]:
		_stroke([Vector2(x, -0.8), Vector2(x * 0.8, 0.0)], 0.06, CREAM, 0.05)
	_stroke([Vector2(-0.8, -0.72), Vector2(0.8, -0.88)], 0.18, WOOD)
	var foe := _soft([Vector2(-0.62, 0.2), Vector2(0, -0.32), Vector2(0.62, 0.2), Vector2(0.52, 0.8), Vector2(-0.52, 0.8)])
	_solid(foe, LEAF)
	for side: float in [-1.0, 1.0]:
		_flat(_oval(side * 0.2, 0.08, 0.1, 0.13), INK)
	for i in 3:
		_on(Transform2D(-0.3 + i * 0.3, Vector2(0, 0.36 + i * 0.13)) * _box(-1, -0.05, 2, 0.1, 0.01), foe, CREAM)

func _draw_ultimate_maker_march() -> void:
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.9, -0.84), Vector2(side * 0.24, -0.26)], 0.1, WOOD, 0.07)
		_solid(_oval(side * 0.22, -0.24, 0.13), CREAM, 0.07, 0.0)
	var drum := _box(-0.72, -0.06, 1.44, 0.86, 0.14)
	_solid(drum, Color("e8433f"))
	for i in 4:
		_on(PackedVector2Array([Vector2(-0.72 + i * 0.36, 0.1), Vector2(-0.66 + i * 0.36, 0.1), Vector2(-0.48 + i * 0.36, 0.7), Vector2(-0.3 + i * 0.36, 0.1), Vector2(-0.36 + i * 0.36, 0.1), Vector2(-0.51 + i * 0.36, 0.56)]), drum, CREAM)
	_solid(_box(-0.78, 0.64, 1.56, 0.2, 0.08), BRASS, 0.07, 0.0)
	_solid(_oval(0, -0.04, 0.78, 0.2), CREAM, 0.08, 0.0)

func _draw_ultimate_maker_lullaby() -> void:
	var moon := PackedVector2Array()
	for i in 17:
		moon.append(Vector2(-0.12, 0.08) + Vector2.from_angle(0.5 + i * 0.262) * 0.8)
	for i in range(12, -1, -1):
		moon.append(Vector2(0.16, -0.12) + Vector2.from_angle(0.75 + i * 0.29) * 0.58)
	_solid(moon, Color("ffe27a"))
	for z in [[0.24, 0.3, 0.2], [0.56, -0.16, 0.26], [0.86, -0.7, 0.32]]:
		var at := Vector2(z[0] - 0.14, z[1])
		var r: float = z[2]
		_stroke([at + Vector2(-r, -r) * 0.7, at + Vector2(r, -r) * 0.7, at + Vector2(-r, r) * 0.7, at + Vector2(r, r) * 0.7], 0.1, CREAM, 0.07)

# --- Perks: Tin Guard -----------------------------------------------------------------

func _draw_perk_thick_tin() -> void:
	for i in 3:
		_solid(_box(-0.7 + i * 0.16, -0.72 + i * 0.22, 1.06, 0.96, 0.12), [Color("6f8fb8"), TIN, Color("b8d4ec")][i])
	for spot in [Vector2(-0.24, -0.14), Vector2(0.54, -0.14), Vector2(-0.24, 0.54), Vector2(0.54, 0.54)]:
		_solid(_oval(spot.x, spot.y, 0.07), CREAM, 0.05, 0.0)

func _draw_perk_spiky_shell() -> void:
	_solid(HudArt.wavy(Vector2.ZERO, 0.96, 9, 0.62, true), CREAM)
	_solid(_oval(0, 0, 0.52), LEAF)
	_solid(_oval(0, 0, 0.2), Color("3f9a4c"), 0.07, 0.0)
	_shine(-0.24, -0.3, 0.1)

func _draw_perk_shield_bash() -> void:
	_burst(0.42, -0.14, 0.58)
	_shield(-0.24, 0.08, 0.76, Color("3f8fd8"), -0.25)

func _draw_perk_bodyguard() -> void:
	for side: float in [-1.0, 1.0]:
		_solid(_soft([Vector2(side * 0.52, -0.2), Vector2(side * 0.86, 0.1), Vector2(side * 0.88, 0.74), Vector2(side * 0.2, 0.74), Vector2(side * 0.22, 0.1)]), [PINK, LEAF][int(side > 0)])
		_solid(_oval(side * 0.52, -0.44, 0.27), CREAM)
	_shield(0, 0.2, 0.72, Color("3f8fd8"))

func _draw_perk_rooted() -> void:
	_stroke([Vector2(0, -0.5), Vector2(0, 0.76)], 0.2, STEEL)
	_stroke([Vector2(-0.36, -0.22), Vector2(0.36, -0.22)], 0.16, STEEL)
	_stroke([Vector2(-0.74, 0.18), Vector2(-0.6, 0.52), Vector2(-0.3, 0.74), Vector2(0, 0.8), Vector2(0.3, 0.74), Vector2(0.6, 0.52), Vector2(0.74, 0.18)], 0.18, STEEL)
	_solid(_oval(0, -0.68, 0.22), STEEL)
	_flat(_oval(0, -0.68, 0.09), INK)

func _draw_perk_last_stand() -> void:
	var heart := _love(0, 0, 1.7)
	_on(PackedVector2Array([Vector2(0.06, -0.8), Vector2(-0.16, -0.36), Vector2(0.1, -0.12), Vector2(-0.1, 0.24), Vector2(0.06, -0.08), Vector2(-0.28, -0.36), Vector2(-0.06, -0.8)]), heart, INK)
	var t := Transform2D(-0.5, Vector2(0.06, 0.28))
	_solid(t * _box(-0.6, -0.16, 1.2, 0.32, 0.14), Color("ffd9a8"), 0.08, 0.05)
	for i in 3:
		_flat(t * _oval(-0.12 + i * 0.12, 0, 0.035), WOOD)

# --- Perks: Spring Brawler ------------------------------------------------------------

func _draw_perk_heavy_hands() -> void:
	_stroke([Vector2(-0.6, 0.8), Vector2(0.1, -0.1)], 0.2, WOOD)
	var t := Transform2D(0.66, Vector2(0.24, -0.3))
	_solid(t * _box(-0.68, -0.34, 1.36, 0.68, 0.12), Color("e8433f"))
	for x: float in [-0.5, 0.34]:
		_flat(t * _box(x, -0.34, 0.16, 0.68, 0.02), CREAM)

func _draw_perk_momentum() -> void:
	for i in 3:
		var x := -0.66 + i * 0.5
		_solid(PackedVector2Array([Vector2(x - 0.22, -0.62), Vector2(x + 0.1, -0.62), Vector2(x + 0.5, 0), Vector2(x + 0.1, 0.62), Vector2(x - 0.22, 0.62), Vector2(x + 0.16, 0)]), [BRASS, Color("ff9d2e"), CORAL][i], 0.08, 0.06)

func _draw_perk_long_springs() -> void:
	for i in 5:
		_stroke([Vector2(-0.8 + i * 0.25, 0.3), Vector2(-0.66 + i * 0.25, -0.3)], 0.13, STEEL)
	_solid(PackedVector2Array([Vector2(0.38, -0.5), Vector2(0.96, 0), Vector2(0.38, 0.5)]), CORAL)

func _draw_perk_shock_absorber() -> void:
	_solid(_soft([Vector2(-0.84, -0.12), Vector2(-0.4, -0.02), Vector2(0, -0.0), Vector2(0.4, -0.02), Vector2(0.84, -0.12), Vector2(0.78, 0.4), Vector2(0.86, 0.8), Vector2(0, 0.7), Vector2(-0.86, 0.8), Vector2(-0.78, 0.4)]), Color("6fc3ff"))
	_button(0, 0.36, 0.13, CREAM)
	_solid(_oval(0, -0.52, 0.32), CORAL)
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.54, -0.34), Vector2(side * 0.72, -0.54)], 0.08, CREAM, 0.06)

func _draw_perk_bounce_back() -> void:
	var heart := HudArt.moved(HudArt.heart(), Vector2(-0.22, 0.14), 1.4)
	_solid(heart, Color("8a5a78"))
	_on(_box(-1.2, 0.2, 2.4, 1.2, 0.01), heart, RUBY)
	_arrow_up(0.5, -0.12, 0.8, BRASS)

func _draw_perk_rubble() -> void:
	_burst(0, -0.1, 0.8, Color("ff9d2e"))
	for rock in [[-0.56, 0.36, 0.34], [0.5, 0.42, 0.4], [0.0, 0.6, 0.3], [0.12, -0.3, 0.26]]:
		_solid(HudArt.moved(PackedVector2Array([Vector2(-0.9, 0.3), Vector2(-0.6, -0.6), Vector2(0.2, -0.9), Vector2(0.9, -0.2), Vector2(0.7, 0.7), Vector2(-0.4, 0.8)]), Vector2(rock[0], rock[1]), rock[2]), Color("a8a0c4"), 0.08, 0.08)

# --- Perks: Spark Tinker --------------------------------------------------------------

func _draw_perk_big_sparks() -> void:
	_solid(HudArt.wavy(Vector2(-0.08, 0.06), 0.88, 8, 0.52, true), Color("ff8a3d"))
	_flat(HudArt.wavy(Vector2(-0.08, 0.06), 0.56, 8, 0.52, true), Color("fff0a0"))
	_solid(HudArt.wavy(Vector2(0.72, -0.66), 0.26, 4, 0.4, true), CREAM, 0.07, 0.0)

func _draw_perk_batteries() -> void:
	_solid(_box(-0.18, -0.9, 0.36, 0.3, 0.05), STEEL)
	_solid(_box(-0.46, -0.68, 0.92, 1.54, 0.14), Color("4f9a5c"))
	_flat(_box(-0.46, -0.56, 0.92, 0.26, 0.01), BRASS)
	_bolt(0, 0.26, 0.5)

func _draw_perk_static() -> void:
	_stroke([Vector2(-0.6, 0.5), Vector2(-0.24, -0.1), Vector2(0.1, 0.22), Vector2(0.56, -0.5)], 0.16, BRASS)
	for spot in [Vector2(-0.6, 0.52), Vector2(0.58, -0.52)]:
		_solid(_oval(spot.x, spot.y, 0.28), Color("6fc3ff"))
		_shine(spot.x - 0.08, spot.y - 0.1, 0.07)

func _draw_perk_piercing() -> void:
	_solid(_oval(0.02, 0, 0.3, 0.74), CORAL)
	_flat(_oval(0.02, 0, 0.13, 0.46), INK)
	_stroke([Vector2(-0.86, 0), Vector2(0.5, 0)], 0.16, BRASS)
	_solid(PackedVector2Array([Vector2(0.42, -0.36), Vector2(0.98, 0), Vector2(0.42, 0.36)]), BRASS)

func _draw_perk_overclock() -> void:
	_solid(_box(-0.32, -0.92, 0.36, 0.22, 0.05), CORAL)
	_solid(_oval(-0.14, 0.06, 0.72), CORAL)
	_flat(_oval(-0.14, 0.06, 0.53), CREAM)
	_stroke([Vector2(-0.14, -0.28), Vector2(-0.14, 0.08), Vector2(-0.4, 0.22)], 0.1, INK, 0.0)
	_bolt(0.52, 0.36, 0.62)

func _draw_perk_goggles() -> void:
	_stroke([Vector2(-0.94, -0.12), Vector2(0.94, -0.12)], 0.3, WOOD)
	for side: float in [-1.0, 1.0]:
		_solid(_oval(side * 0.44, 0.02, 0.44), BRASS)
		_flat(_oval(side * 0.44, 0.02, 0.31), INK)
		_flat(_oval(side * 0.44, 0.02, 0.26), Color("8fe0f0"))
		_stroke([Vector2(side * 0.44 - 0.12, 0.08), Vector2(side * 0.44 + 0.06, -0.12)], 0.07, Color.WHITE, 0.0)

# --- Perks: Shadow Puppet -------------------------------------------------------------

func _draw_perk_sharp_scissors() -> void:
	for side: float in [-1.0, 1.0]:
		_solid(PackedVector2Array([Vector2(side * 0.1, 0.22), Vector2(side * -0.14, 0.12), Vector2(side * -0.46, -0.92), Vector2(side * -0.2, -0.7)]), STEEL)
		_solid(_oval(side * 0.36, 0.56, 0.32), CORAL)
		_flat(_oval(side * 0.36, 0.56, 0.14), INK)
	_solid(_oval(0, 0.14, 0.1), BRASS, 0.06, 0.0)

func _draw_perk_deep_cuts() -> void:
	for i in 3:
		var x := -0.5 + i * 0.46
		_solid(_soft([Vector2(x + 0.3, -0.84 + absf(i - 1) * 0.16), Vector2(x + 0.2, 0.1), Vector2(x - 0.24, 0.86 - absf(i - 1) * 0.16), Vector2(x - 0.04, 0.0)]), [CREAM, RUBY, CREAM][i], 0.08, 0.05)

func _draw_perk_light_feet() -> void:
	var feather := _soft([Vector2(0.78, -0.86), Vector2(0.62, -0.1), Vector2(0.1, 0.44), Vector2(-0.42, 0.52), Vector2(-0.38, 0.0), Vector2(0.0, -0.52)])
	_solid(feather, Color("a8deff"))
	for i in 3:
		_on(HudArt.moved(PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0.02), Vector2(0.5, 0.1), Vector2(0, 0.07)]), Vector2(-0.02 + i * 0.18, 0.1 - i * 0.26)), feather, Color("4f8fc8"))
	_stroke([Vector2(-0.76, 0.84), Vector2(-0.3, 0.34), Vector2(0.56, -0.58)], 0.08, CREAM, 0.05)

func _draw_perk_smoke_step() -> void:
	for puff in [[-0.5, 0.42, 0.34], [0.46, 0.5, 0.3], [0.0, 0.58, 0.36], [-0.72, 0.0, 0.18]]:
		_solid(_oval(puff[0], puff[1], puff[2]), SMOKE)
	_solid(_soft([Vector2(-0.24, -0.84), Vector2(0.2, -0.84), Vector2(0.22, -0.22), Vector2(0.78, 0.02), Vector2(0.78, 0.26), Vector2(-0.26, 0.26)]), DARK)
	_flat(_box(-0.2, -0.66, 0.38, 0.14, 0.03), BRASS)

func _draw_perk_finisher() -> void:
	for ring in [[0.84, CORAL], [0.58, CREAM], [0.32, CORAL]]:
		_solid(_oval(-0.06, 0.08, ring[0]), ring[1], 0.07, 0.0)
	_stroke([Vector2(-0.04, 0.06), Vector2(0.6, -0.58)], 0.1, WOOD)
	_solid(PackedVector2Array([Vector2(0.5, -0.6), Vector2(0.62, -0.96), Vector2(0.72, -0.72), Vector2(0.96, -0.62), Vector2(0.62, -0.48)]), BRASS, 0.07, 0.0)

func _draw_perk_loose_strings() -> void:
	for line in [[-0.62, 0.7], [-0.02, 0.36], [0.6, 0.84]]:
		_stroke([Vector2(line[0], -0.4), Vector2(line[0] + 0.12, line[1] * 0.3), Vector2(line[0] - 0.12, line[1] * 0.6), Vector2(line[0] + 0.04, line[1])], 0.07, CREAM, 0.06)
	_stroke([Vector2(-0.78, -0.3), Vector2(0.78, -0.56)], 0.2, WOOD)
	_stroke([Vector2(-0.12, -0.86), Vector2(0.1, 0.0)], 0.2, WOOD)
	_solid(_oval(-0.01, -0.43, 0.12), BRASS, 0.06, 0.0)

# --- Perks: Music Maker ---------------------------------------------------------------

func _draw_perk_soothing() -> void:
	_love(-0.16, 0.14, 1.5)
	_tune(0.42, -0.24, 0.72)

func _draw_perk_duet() -> void:
	_tune(-0.46, 0.1, 0.92, Color("a8deff"))
	_tune(0.36, 0.0, 0.92, BRASS)

func _draw_perk_high_note() -> void:
	for i in 3:
		_stroke([Vector2(-0.84, 0.76 - i * 0.3), Vector2(0.84, 0.76 - i * 0.3)], 0.06, CREAM, 0.05)
	_tune(-0.18, -0.2, 0.86, BRASS)
	_burst(0.62, -0.62, 0.26)

func _draw_perk_encore() -> void:
	_loop_arrow(0.7, CREAM)
	_tune(-0.06, 0.02, 0.56, BRASS)

func _draw_perk_quick_tune() -> void:
	_wind_key(Vector2(0.24, -0.26), 0.84, 0.0, BRASS)
	for i in 3:
		_stroke([Vector2(-0.88 + absf(i - 1) * 0.14, 0.02 + i * 0.3), Vector2(-0.24, 0.02 + i * 0.3)], 0.09, CREAM, 0.06)

func _draw_perk_soft_landing() -> void:
	_solid(_oval(0, 0, 0.86), Color("7fd8e4"), 0.08, 0.0)
	_flat(_oval(0.04, 0.06, 0.72), Color("c4f4f0"))
	_love(0, 0.06, 1.0)
	_stroke([Vector2(-0.6, -0.16), Vector2(-0.46, -0.42), Vector2(-0.24, -0.58)], 0.1, Color.WHITE, 0.0)

# --- Perks everyone can take ----------------------------------------------------------

func _draw_perk_might() -> void:
	_draw_weapon()

func _draw_perk_vigor() -> void:
	_love(0, 0.02, 1.8)
	_flat(_box(-0.1, -0.36, 0.2, 0.66, 0.04), CREAM)
	_flat(_box(-0.33, -0.13, 0.66, 0.2, 0.04), CREAM)

func _draw_perk_tempo() -> void:
	_solid(PackedVector2Array([Vector2(-0.28, -0.86), Vector2(0.28, -0.86), Vector2(0.66, 0.84), Vector2(-0.66, 0.84)]), WOOD)
	_flat(PackedVector2Array([Vector2(-0.18, -0.62), Vector2(0.18, -0.62), Vector2(0.36, 0.36), Vector2(-0.36, 0.36)]), CREAM)
	_stroke([Vector2(0, 0.4), Vector2(0.5, -0.66)], 0.08, STEEL, 0.06)
	_solid(_oval(0.34, -0.32, 0.17), CORAL, 0.07, 0.0)

func _draw_perk_quick_roll() -> void:
	_loop_arrow(0.72, LEAF)
	_solid(_oval(0, 0, 0.3), CREAM)

func _draw_perk_warm_up() -> void:
	_solid(_soft([Vector2(0.06, -0.96), Vector2(0.3, -0.42), Vector2(0.56, -0.5), Vector2(0.68, 0.24), Vector2(0.36, 0.82), Vector2(-0.36, 0.82), Vector2(-0.68, 0.24), Vector2(-0.42, -0.22)]), Color("ff7a3d"))
	_flat(_soft([Vector2(0.04, -0.2), Vector2(0.36, 0.3), Vector2(0.2, 0.7), Vector2(-0.22, 0.7), Vector2(-0.34, 0.32)]), Color("ffe27a"))

func _draw_perk_handy() -> void:      # a spanner and a cog
	var cog := PackedVector2Array()
	for i in 8:
		for k in [[-0.27, 0.66], [-0.17, 0.92], [0.17, 0.92], [0.27, 0.66]]:
			cog.append(Vector2(0.28, 0.28) + Vector2.from_angle(TAU * i / 8.0 + k[0]) * k[1] * 0.66)
	_solid(cog, BRASS)
	_flat(_oval(0.28, 0.28, 0.2), INK)
	var t := Transform2D(-0.75, Vector2(-0.24, -0.2))
	_solid(t * PackedVector2Array([Vector2(-0.14, 0.9), Vector2(-0.14, -0.2), Vector2(-0.4, -0.42), Vector2(-0.4, -0.84), Vector2(-0.16, -0.94), Vector2(-0.16, -0.56), Vector2(0.16, -0.56),
		Vector2(0.16, -0.94), Vector2(0.4, -0.84), Vector2(0.4, -0.42), Vector2(0.14, -0.2), Vector2(0.14, 0.9)]), STEEL)

func _draw_perk_mending() -> void:
	_stroke([Vector2(-0.86, 0.34), Vector2(-0.5, 0.74), Vector2(-0.1, 0.36), Vector2(0.26, 0.72), Vector2(0.72, 0.3), Vector2(0.5, -0.36)], 0.09, RUBY, 0.06)
	_solid(PackedVector2Array([Vector2(-0.74, 0.12), Vector2(0.42, -0.86), Vector2(0.66, -0.78), Vector2(0.66, -0.56)]), STEEL)
	_flat(Transform2D(-0.7, Vector2(0.5, -0.66)) * _oval(0, 0, 0.13, 0.05), INK)

func _draw_perk_lucky_star() -> void:
	for i in 4:      # a four-leaf clover with a star in its heart
		var way := Vector2.from_angle(TAU * i / 4.0 + PI / 4.0)
		_solid(_oval(way.x * 0.42, way.y * 0.42 - 0.12, 0.4), Color("6cc24a"), 0.07)
	_stroke([Vector2(0.06, 0.2), Vector2(0.26, 0.9)], 0.13, Color("4c9a35"))
	var star := PackedVector2Array()
	for i in 10:
		star.append(Vector2(0, -0.12) + Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * (0.42 if i % 2 == 0 else 0.19))
	_solid(star, BRASS, 0.07)

func _draw_perk_treasure_nose() -> void:
	_stroke([Vector2(0.3, 0.34), Vector2(0.78, 0.82)], 0.22, WOOD)
	_solid(_oval(-0.16, -0.14, 0.7), STEEL)
	_flat(_oval(-0.16, -0.14, 0.54), Color("bfeaf4"))
	_solid(_oval(-0.16, -0.1, 0.34), BRASS, 0.07, 0.05)
	_stroke([Vector2(-0.5, -0.3), Vector2(-0.32, -0.52)], 0.08, Color.WHITE, 0.0)
