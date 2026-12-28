class_name HudEngineerArt
extends HudArcherArt
## Drawings for the Engineer: class, ultimates, perks, paths and the three things to build. Same tools and coordinates as HudIconArt.

const TEAL := Color("2fc3c9")
const DEEPER := Color("1f8f9c")
const CORK := Color("dba268")

# --- Pieces ---------------------------------------------------------------------------

## A wrench that points up before it is turned.
func _e_wrench(t: Transform2D, color := STEEL) -> void:
	_solid(t * PackedVector2Array([Vector2(-0.14, 0.95), Vector2(-0.14, -0.2), Vector2(-0.42, -0.4), Vector2(-0.42, -0.84), Vector2(-0.17, -0.96), Vector2(-0.17, -0.56), Vector2(0.17, -0.56),
		Vector2(0.17, -0.96), Vector2(0.42, -0.84), Vector2(0.42, -0.4), Vector2(0.14, -0.2), Vector2(0.14, 0.95)]), color)

func _e_cog(x: float, y: float, r: float, color := BRASS, teeth := 8) -> void:
	var cog := PackedVector2Array()
	for i in teeth:
		for k in [[-0.27, 0.74], [-0.17, 1.0], [0.17, 1.0], [0.27, 0.74]]:
			cog.append(Vector2(x, y) + Vector2.from_angle(TAU * i / teeth + k[0] * 8.0 / teeth) * k[1] * r)
	_solid(cog, color)
	_flat(_oval(x, y, r * 0.3), INK)

func _e_cork(x: float, y: float, s: float, turn := 0.0) -> void:
	var t := Transform2D(turn, Vector2.ONE * s, 0.0, Vector2(x, y))
	_solid(t * PackedVector2Array([Vector2(-0.3, 0.42), Vector2(-0.42, -0.42), Vector2(0.42, -0.42), Vector2(0.3, 0.42)]), CORK, 0.08, 0.05)
	_flat(t * _oval(-0.1, -0.05, 0.06), WOOD)
	_flat(t * _oval(0.14, 0.14, 0.05), WOOD)

## A round little turret that looks to the right.
func _e_turret(x: float, y: float, s: float, legs := true) -> void:
	var t := Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2(x, y))
	if legs:
		for side: float in [-1.0, 0.0, 1.0]:
			_stroke([t * Vector2(0, 0.4), t * Vector2(side * 0.5, 0.9)], 0.15 * s, WOOD, 0.07)
	_solid(t * _box(0.2, -0.32, 0.62, 0.34, 0.06), DEEPER, 0.08, 0.05)
	_solid(t * _box(0.72, -0.42, 0.2, 0.54, 0.06), BRASS, 0.08, 0.0)
	_solid(t * _oval(-0.08, -0.06, 0.58, 0.52), TEAL)
	_solid(t * _soft([Vector2(-0.56, -0.36), Vector2(-0.1, -0.74), Vector2(0.38, -0.36)]), CREAM, 0.07, 0.04)
	_solid(t * _oval(0.12, -0.08, 0.2), CREAM, 0.06, 0.0)
	_flat(t * _oval(0.18, -0.08, 0.1), INK)

func _e_wall(y := 0.0) -> void:
	for i in 3:
		_coil(-0.52 + i * 0.52, y - 0.16, 3, 0.15)
	_solid(_box(-0.88, y - 0.62, 1.76, 0.34, 0.1), Color("7fd65a"))
	_solid(_box(-0.88, y + 0.52, 1.76, 0.26, 0.08), WOOD)
	for i in 4:
		_flat(_oval(-0.6 + i * 0.4, y - 0.46, 0.07), CREAM)

func _e_can(x: float, y: float, s: float) -> void:
	var t := Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2(x, y))
	_stroke([t * Vector2(0.18, -0.16), t * Vector2(0.86, -0.74)], 0.13 * s, STEEL, 0.07)
	_stroke([t * Vector2(-0.4, -0.02), t * Vector2(-0.86, 0.12), t * Vector2(-0.8, 0.56), t * Vector2(-0.4, 0.6)], 0.12 * s, WOOD, 0.07)
	_solid(t * PackedVector2Array([Vector2(-0.5, 0.78), Vector2(-0.46, 0.0), Vector2(-0.14, -0.4), Vector2(0.14, -0.4), Vector2(0.46, 0.0), Vector2(0.5, 0.78)]), TEAL)
	_flat(t * _box(-0.48, 0.16, 0.96, 0.16, 0.02), BRASS)

func _e_drop(x: float, y: float, s: float, color := Color("8fdcf0")) -> void:
	_solid(HudArt.moved(_soft([Vector2(0, -0.95), Vector2(0.5, 0.1), Vector2(0.34, 0.66), Vector2(-0.34, 0.66), Vector2(-0.5, 0.1)]), Vector2(x, y), s), color, 0.07, 0.05)

func _e_hat(x: float, y: float, s: float) -> void:
	var t := Transform2D(0.0, Vector2.ONE * s, 0.0, Vector2(x, y))
	_solid(t * _soft([Vector2(-0.7, 0.26), Vector2(-0.6, -0.32), Vector2(0, -0.7), Vector2(0.6, -0.32), Vector2(0.7, 0.26)]), BRASS)
	_solid(t * _box(-0.13, -0.8, 0.26, 0.96, 0.1), Color("ffdf8a"), 0.06, 0.0)
	_solid(t * _box(-0.94, 0.2, 1.88, 0.26, 0.12), BRASS, 0.09, 0.05)

# --- What it builds -------------------------------------------------------------------

func _draw_turret() -> void:
	_e_turret(-0.04, 0.0, 1.0)

func _draw_spring_wall() -> void:
	_e_wall()

func _draw_oil_post() -> void:
	_e_can(-0.14, 0.12, 0.94)
	_e_drop(0.76, -0.1, 0.3)
	_e_drop(0.62, 0.5, 0.22)

func _draw_mini_turret() -> void: _e_turret(0.0, 0.0, 1.0)

func _draw_mini_cork() -> void: _e_cork(0.0, 0.0, 1.6, PI / 2.0)

func _draw_mini_wall() -> void:
	for i in 3:
		_stroke([Vector2(-0.3, -0.5 + i * 0.5), Vector2(0.3, -0.3 + i * 0.5)], 0.15, STEEL)
	for side: float in [-1.0, 1.0]:
		_solid(_box(side * 0.42 - 0.15, -0.95, 0.3, 1.9, 0.08), Color("7fd65a"))
		for i in 3:
			_flat(_oval(side * 0.42, -0.6 + i * 0.6, 0.07), CREAM)

func _draw_mini_post() -> void:
	_solid(_box(-0.1, 0.1, 0.2, 0.8, 0.02), WOOD)
	_solid(_box(-0.42, 0.82, 0.84, 0.16, 0.05), BRASS, 0.08, 0.0)
	_e_can(0.0, -0.26, 0.62)

func _draw_mini_drop() -> void: _e_drop(0.0, 0.0, 1.0)

# --- Class and ultimates --------------------------------------------------------------

func _draw_class_engineer() -> void:
	_e_cog(0.26, 0.3, 0.6)
	_e_wrench(Transform2D(-0.7, Vector2(-0.12, -0.02)))

func _draw_ultimate_engineer() -> void:      # a tub on two legs
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.4, 0.0), Vector2(side * 0.56, 0.36), Vector2(side * 0.44, 0.72)], 0.17, STEEL)
		_solid(_box(side * 0.46 - 0.3, 0.68, 0.6, 0.24, 0.08), DEEPER, 0.08, 0.0)
	_solid(_oval(0, -0.52, 0.32), Color("ffd9b0"))
	_solid(_soft([Vector2(-0.36, -0.52), Vector2(-0.2, -0.9), Vector2(0.24, -0.88), Vector2(0.36, -0.5), Vector2(0, -0.66)]), WOOD, 0.07, 0.0)
	_solid(_soft([Vector2(-0.8, -0.34), Vector2(0.8, -0.34), Vector2(0.62, 0.18), Vector2(0, 0.36), Vector2(-0.62, 0.18)]), TEAL)
	_solid(_box(-0.88, -0.42, 1.76, 0.2, 0.08), BRASS, 0.08, 0.0)
	for side: float in [-1.0, 1.0]:
		_solid(_oval(side * 0.26, 0.0, 0.14), CREAM, 0.06, 0.0)
		_flat(_oval(side * 0.24, 0.02, 0.07), INK)

func _draw_ultimate_engineer_line() -> void:
	_solid(_box(-0.94, 0.4, 1.88, 0.34, 0.16), DARK)
	for i in 4:
		_solid(_oval(-0.66 + i * 0.44, 0.57, 0.12), BRASS, 0.06, 0.0)
	for i in 3:
		_e_turret(-0.62 + i * 0.58, 0.06 - (0.24 if i == 1 else 0.0), 0.5, false)

func _draw_ultimate_engineer_crane() -> void:
	_stroke([Vector2(-0.74, 0.86), Vector2(-0.74, -0.7), Vector2(0.62, -0.7)], 0.19, BRASS)
	_stroke([Vector2(-0.7, -0.14), Vector2(-0.2, -0.66)], 0.12, BRASS, 0.07)
	_stroke([Vector2(0.44, -0.62), Vector2(0.44, -0.24)], 0.07, CREAM, 0.05)
	_solid(_soft([Vector2(-0.04, 0.02), Vector2(0.14, -0.26), Vector2(0.74, -0.26), Vector2(0.92, 0.02), Vector2(0.44, 0.1)]), TEAL)
	for spot in [[0.1, 0.5, 0.2], [0.5, 0.42, 0.24], [0.82, 0.62, 0.18]]:
		_solid(_oval(spot[0], spot[1], spot[2]), Color("7a68c8"), 0.07, 0.05)
		_flat(_oval(spot[0] + 0.05, spot[1] - 0.03, 0.06), CREAM)

# --- Perks ----------------------------------------------------------------------------

func _draw_perk_fine_tuning() -> void:      # a screw being turned
	_stroke([Vector2(-0.8, -0.8), Vector2(-0.06, -0.06)], 0.32, CORAL)
	_stroke([Vector2(-0.1, -0.1), Vector2(0.3, 0.3)], 0.14, STEEL)
	_e_cog(0.46, 0.46, 0.44)

func _draw_perk_hard_hat() -> void:
	_e_hat(0, 0.12, 0.98)

func _draw_perk_built_to_last() -> void:      # an hourglass
	for y: float in [-0.92, 0.74]:
		_solid(_box(-0.62, y, 1.24, 0.2, 0.06), WOOD)
	_solid(PackedVector2Array([Vector2(-0.46, -0.7), Vector2(0.46, -0.7), Vector2(0.08, 0.0), Vector2(0.46, 0.72), Vector2(-0.46, 0.72), Vector2(-0.08, 0.0)]), Color("c4f4f0"))
	_flat(PackedVector2Array([Vector2(-0.24, -0.36), Vector2(0.24, -0.36), Vector2(0.03, 0.0), Vector2(-0.03, 0.0)]), BRASS)
	_flat(PackedVector2Array([Vector2(-0.4, 0.7), Vector2(0.0, 0.3), Vector2(0.4, 0.7)]), BRASS)

func _draw_perk_elbow_grease() -> void:
	_e_wrench(Transform2D(0.6, Vector2.ONE * 0.92, 0.0, Vector2(0.1, 0.02)))
	_burst(0.66, -0.62, 0.3)
	_e_drop(-0.6, 0.46, 0.34)

func _draw_perk_quick_hands() -> void:
	_wind_key(Vector2(0.2, -0.3), 0.8, 0.0, BRASS)
	for i in 3:
		_stroke([Vector2(-0.9 + absf(i - 1) * 0.14, 0.0 + i * 0.3), Vector2(-0.28, 0.0 + i * 0.3)], 0.09, CREAM, 0.06)

func _draw_perk_spare_parts() -> void:
	_burst(0, 0, 0.84, Color("ff9d2e"))
	_e_cog(-0.34, -0.26, 0.36, STEEL, 7)
	_e_cog(0.4, 0.02, 0.3, BRASS, 6)
	_e_cork(-0.1, 0.5, 0.5, 0.5)

## What the other classes got from an old friend.
func _draw_perk_helping_hands() -> void:
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.86, 0.7), Vector2(side * 0.46, 0.16)], 0.3, [TIN, CORAL][int(side > 0)])
	_wind_key(Vector2(0, -0.36), 0.62, 0.0, BRASS)
	for side: float in [-1.0, 1.0]:
		_solid(_oval(side * 0.34, 0.1, 0.24), Color("ffd9b0"), 0.08, 0.05)

func _draw_perk_side_by_side() -> void:
	for side: float in [-1.0, 1.0]:
		_solid(_soft([Vector2(side * 0.42, -0.14), Vector2(side * 0.8, 0.14), Vector2(side * 0.82, 0.8), Vector2(side * 0.06, 0.8), Vector2(side * 0.08, 0.14)]), [CORAL, Color("37b8e8")][int(side > 0)])
		_solid(_oval(side * 0.44, -0.4, 0.29), Color("ffd9b0"))
	_burst(0, 0.34, 0.32)

func _draw_perk_spare_sparks() -> void:
	_shield(-0.12, 0.12, 0.78, Color("3f8fd8"))
	_spark(Vector2(0.56, -0.54), 0.36)
	_spark(Vector2(-0.7, -0.66), 0.22)

func _draw_perk_quick_thread() -> void:
	_shield(0.1, 0.1, 0.8, Color("8a6fc0"))
	_stroke([Vector2(-0.9, 0.62), Vector2(-0.5, 0.1), Vector2(-0.1, 0.5), Vector2(0.3, -0.06), Vector2(0.62, -0.5)], 0.08, RUBY, 0.06)
	_stroke([Vector2(0.4, -0.2), Vector2(0.9, -0.86)], 0.11, STEEL, 0.07)

# --- Class paths ----------------------------------------------------------------------

func _draw_path_foreman() -> void:
	_e_hat(0, -0.16, 0.86)
	_e_wrench(Transform2D(PI / 2.0, Vector2.ONE * 0.8, 0.0, Vector2(0, 0.62)))

func _draw_path_mechanic() -> void:
	_e_wrench(Transform2D(-0.7, Vector2(0, 0)))
	_e_wrench(Transform2D(0.7, Vector2(0, 0)), BRASS)

func _draw_path_safety_first() -> void:
	_shield(0, 0.14, 0.92, TEAL)
	_e_hat(0, -0.44, 0.56)

func _draw_path_tool_belt() -> void:
	_e_wrench(Transform2D(0.0, Vector2.ONE * 0.6, 0.0, Vector2(-0.5, -0.3)))
	_stroke([Vector2(0.44, -0.84), Vector2(0.44, -0.3)], 0.22, CORAL)
	_stroke([Vector2(0.0, -0.7), Vector2(0.0, 0.0)], 0.16, WOOD)
	_solid(_box(-0.94, -0.02, 1.88, 0.32, 0.08), WOOD)
	for side: float in [-1.0, 1.0]:
		_solid(_box(side * 0.5 - 0.3, 0.1, 0.6, 0.62, 0.1), Color("8a4b3c"))
	_solid(_box(-0.16, -0.06, 0.32, 0.4, 0.06), BRASS, 0.08, 0.0)

func _draw_path_mainspring() -> void:
	var path := []
	for i in 26:
		path.append(Vector2.from_angle(i * 0.62) * (0.1 + i * 0.03))
	_stroke(path, 0.13, STEEL)
	_solid(_oval(0, 0, 0.15), BRASS, 0.07, 0.0)

func _draw_path_wrecking_crew() -> void:
	_stroke([Vector2(-0.8, -0.86), Vector2(0.16, 0.0)], 0.09, STEEL, 0.07)
	_burst(0.3, 0.2, 0.74, Color("ff9d2e"))
	_solid(_oval(0.24, 0.12, 0.46), DARK)
	_shine(0.1, -0.06, 0.12)

func _draw_path_shared_spring() -> void:
	for side: float in [-1.0, 1.0]:
		_wind_key(Vector2(side * 0.46, -0.3), 0.6, 0.0, [BRASS, STEEL][int(side > 0)])
	_stroke([Vector2(-0.46, 0.5), Vector2(-0.2, 0.86), Vector2(0.06, 0.5), Vector2(0.28, 0.86), Vector2(0.46, 0.5)], 0.11, CREAM, 0.07)

func _draw_path_scrap_plate() -> void:
	_shield(0, 0.06, 0.94, Color("a8b4c4"))
	for spot in [Vector2(-0.34, -0.3), Vector2(0.36, -0.3), Vector2(-0.24, 0.4), Vector2(0.26, 0.4)]:
		_solid(_oval(spot.x, spot.y, 0.09), BRASS, 0.05, 0.0)

func _draw_path_master_builder() -> void:
	for i in 3:
		_solid(_box(-0.86 + i * 0.58, 0.38, 0.54, 0.44, 0.05), [TEAL, BRASS, CORAL][i], 0.08, 0.06)
	for i in 2:
		_solid(_box(-0.57 + i * 0.58, -0.12, 0.54, 0.44, 0.05), [Color("7fd65a"), TEAL][i], 0.08, 0.06)
	_crown(0, -0.44, 0.52)

func _draw_path_full_steam() -> void:
	for puff in [[-0.5, -0.56, 0.3], [0.0, -0.7, 0.34], [0.5, -0.52, 0.28]]:
		_solid(_oval(puff[0], puff[1], puff[2]), CREAM, 0.07, 0.04)
	_solid(_box(-0.24, -0.34, 0.48, 0.44, 0.06), DARK)
	_solid(_box(-0.72, 0.0, 1.44, 0.8, 0.26), CORAL)
	_solid(_oval(0, 0.4, 0.28), CREAM, 0.08, 0.0)
	_stroke([Vector2(0, 0.42), Vector2(0.15, 0.26)], 0.08, INK, 0.0)
