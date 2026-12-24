class_name HudArcherArt
extends HudPathArt
## Drawings for the Elastic Archer and the rubber band ball. Same tools and coordinates as HudIconArt.

const GREEN := Color("5fd08a")
const DEEP := Color("2f9a66")

# --- Pieces ---------------------------------------------------------------------------

## A bow that shoots to the right, with its band pulled back to `pull`.
func _a_bow(t: Transform2D, color: Color, pull := -0.1) -> void:
	_stroke([t * Vector2(0.06, -0.88), t * Vector2(pull, 0), t * Vector2(0.06, 0.88)], 0.07, CREAM, 0.05)
	var limb := []
	for i in 13:
		var a := lerpf(-1.25, 1.25, i / 12.0)
		limb.append(t * Vector2(-0.28 + cos(a) * 0.94, sin(a) * 0.94))
	_stroke(limb, 0.19, color)
	_stroke([t * Vector2(0.64, -0.18), t * Vector2(0.64, 0.18)], 0.24, DARK, 0.05)

## A suction dart from tail to cup.
func _a_dart(from: Vector2, to: Vector2, s := 1.0, color := CORAL) -> void:
	var t := Transform2D((to - from).angle(), Vector2.ONE * s, 0.0, to)
	_stroke([from, to - (to - from).normalized() * 0.14 * s], 0.11 * s, Color("e8b06c"), 0.07)
	_solid(t * _soft([Vector2(-0.34, -0.09), Vector2(-0.06, -0.3), Vector2(0.06, -0.3), Vector2(0.0, 0.0), Vector2(0.06, 0.3), Vector2(-0.06, 0.3), Vector2(-0.34, 0.09)]), color, 0.08, 0.0)

func _a_target(x: float, y: float, r: float) -> void:
	_solid(_oval(x, y, r), GREEN)
	_flat(_oval(x, y, r * 0.72), CREAM)
	_flat(_oval(x, y, r * 0.46), DEEP)
	_flat(_oval(x, y, r * 0.2), BRASS)

func _a_peg(x: float, y: float, s := 1.0) -> void:
	_solid(_box(x - 0.07 * s, y, 0.14 * s, 0.5 * s, 0.03), WOOD, 0.07, 0.0)
	_solid(_oval(x, y, 0.17 * s, 0.13 * s), GREEN, 0.07, 0.04)

# --- Class and ultimates --------------------------------------------------------------

func _draw_class_archer() -> void:
	_a_bow(Transform2D(-0.6, Vector2(0.06, -0.04)), DEEP, -0.5)
	_a_dart(Vector2(-0.52, 0.4), Vector2(0.82, -0.56))

func _draw_ultimate_archer() -> void:
	for i in 3:
		_stroke([Vector2(-0.95 + i * 0.12, -0.1 + i * 0.42), Vector2(-0.6 + i * 0.12, -0.28 + i * 0.42)], 0.09, CREAM, 0.05)
	_stroke([Vector2(-0.66, 0.6), Vector2(0.16, -0.16)], 0.2, Color("e8b06c"))
	var t := Transform2D(-0.75, Vector2(0.4, -0.38))
	_solid(t * _soft([Vector2(-0.46, -0.14), Vector2(-0.2, -0.32), Vector2(0.16, -0.7), Vector2(0.4, -0.72), Vector2(0.4, 0.72), Vector2(0.16, 0.7), Vector2(-0.2, 0.32), Vector2(-0.46, 0.14)]), CORAL)
	_solid(t * _oval(0.42, 0, 0.15, 0.7), CORAL.darkened(0.45), 0.07, 0.0)

func _draw_ultimate_archer_target() -> void:
	_a_target(-0.06, 0.08, 0.82)
	_a_dart(Vector2(0.94, -0.92), Vector2(0.0, 0.02), 0.8)

func _draw_ultimate_archer_pegs() -> void:
	var spots := []
	for i in 5:
		spots.append(Vector2.from_angle(TAU * i / 5.0 - PI / 2.0) * Vector2(0.78, 0.66) + Vector2(0, -0.08))
	for i in 5:
		_stroke([spots[i], spots[(i + 2) % 5]], 0.09, CREAM if i % 2 else BRASS, 0.05)
	for i in 5:
		_stroke([spots[i], spots[(i + 1) % 5]], 0.11, GREEN, 0.05)
	for i in [0, 1, 4, 2, 3]:
		_a_peg(spots[i].x, spots[i].y)

# --- Perks ----------------------------------------------------------------------------

func _draw_perk_steady_hand() -> void:
	_solid(_soft([Vector2(-0.8, 0.5), Vector2(-0.6, -0.02), Vector2(-0.2, -0.2), Vector2(0.24, -0.1), Vector2(0.28, 0.5), Vector2(0.0, 0.84), Vector2(-0.6, 0.86)]), Color("ffd9b0"))
	_stroke([Vector2(0.02, 0.06), Vector2(0.72, -0.5)], 0.26, Color("ffd9b0"))
	for i in 2:
		_stroke([Vector2(-0.1 - i * 0.24, 0.1 - i * 0.04), Vector2(-0.02 - i * 0.24, 0.44)], 0.06, INK, 0.0)
	_solid(HudArt.wavy(Vector2(0.7, -0.6), 0.32, 4, 0.4, true), BRASS, 0.07, 0.0)

func _draw_perk_fresh_rubber() -> void:
	for band in [[Vector2(-0.24, 0.16), 0.62, CORAL, 0.3], [Vector2(0.26, -0.18), 0.6, GREEN, -0.4]]:
		for half in 2:
			var arc := []
			for i in 13:
				arc.append(band[0] + (Vector2.from_angle(PI * half + PI * i / 12.0) * Vector2(band[1], band[1] * 0.68)).rotated(band[3]))
			_stroke(arc, 0.17, band[2])
	_shine(-0.62, -0.06, 0.07)

func _draw_perk_long_shot() -> void:
	_a_target(0.62, -0.6, 0.32)
	for i in 4:
		_flat(_oval(-0.78 + i * 0.3, 0.68 - i * 0.28, 0.075), CREAM)
	_a_dart(Vector2(-0.44, 0.92), Vector2(0.4, 0.06), 0.85)

func _draw_perk_in_rhythm() -> void:
	for i in 3:
		_solid(_oval(-0.62 + i * 0.6, 0.62, 0.2), [BRASS, BRASS, GREEN][i], 0.07, 0.04)
	_a_dart(Vector2(-0.8, -0.02), Vector2(0.24, -0.02), 0.8)
	_tune(0.56, -0.4, 0.66)

func _draw_perk_skewer() -> void:
	_a_dart(Vector2(-0.94, 0.0), Vector2(0.96, 0.0), 0.8, BRASS)
	for x: float in [-0.42, 0.24]:
		_solid(_soft([Vector2(x - 0.24, -0.1), Vector2(x, -0.62), Vector2(x + 0.24, -0.1), Vector2(x + 0.18, 0.5), Vector2(x - 0.18, 0.5)]), Color("a8a0c4"))
		_flat(_oval(x + 0.08, -0.14, 0.06), INK)

func _draw_perk_sticky_cups() -> void:
	_stroke([Vector2(0, -0.92), Vector2(0, -0.1)], 0.15, Color("e8b06c"))
	_solid(_soft([Vector2(-0.14, -0.3), Vector2(-0.34, 0.0), Vector2(-0.74, 0.42), Vector2(-0.7, 0.56), Vector2(0.7, 0.56), Vector2(0.74, 0.42), Vector2(0.34, 0.0), Vector2(0.14, -0.3)]), CORAL)
	_solid(_box(-0.94, 0.62, 1.88, 0.24, 0.05), WOOD, 0.08, 0.05)
	_shine(-0.3, 0.16, 0.09)

# --- Class paths ----------------------------------------------------------------------

func _draw_path_marksman() -> void:
	_a_target(0, 0, 0.86)
	for a in 4:
		_stroke([Vector2.from_angle(a * PI / 2.0) * 0.98, Vector2.from_angle(a * PI / 2.0) * 0.5], 0.1, CREAM, 0.06)

func _draw_path_trapper() -> void:
	for y: float in [0.0, 0.3]:
		_stroke([Vector2(-0.7, y), Vector2(-0.1, y - 0.24), Vector2(0.7, y)], 0.1, CORAL if y == 0.0 else CREAM, 0.06)
	_a_peg(-0.72, -0.1, 1.7)
	_a_peg(0.72, -0.1, 1.7)
	_solid(HudArt.wavy(Vector2(-0.08, -0.5), 0.34, 7, 0.55, true), BRASS, 0.07, 0.0)

func _draw_path_far_sight() -> void:
	var t := Transform2D(-0.45, Vector2(-0.04, 0.0))
	_solid(t * _box(-0.92, -0.18, 0.62, 0.36, 0.04), BRASS)
	_solid(t * _box(-0.42, -0.26, 0.64, 0.52, 0.04), DEEP)
	_solid(t * _box(0.12, -0.36, 0.66, 0.72, 0.05), GREEN)
	_solid(t * _oval(0.8, 0, 0.13, 0.38), Color("bff6ff"), 0.08, 0.0)
	_solid(HudArt.wavy(Vector2(0.6, 0.62), 0.28, 4, 0.4, true), PALE, 0.07, 0.0)

func _draw_path_roamer() -> void:
	_solid(_soft([Vector2(-0.52, -0.8), Vector2(0.02, -0.8), Vector2(0.06, 0.0), Vector2(0.66, 0.2), Vector2(0.8, 0.56), Vector2(-0.52, 0.56)]), Color("b9713f"))
	_solid(_box(-0.62, 0.52, 1.48, 0.24, 0.08), DARK, 0.08, 0.0)
	_solid(_box(-0.62, -0.92, 0.76, 0.28, 0.1), GREEN, 0.08, 0.05)
	for i in 2:
		_stroke([Vector2(-0.12, -0.3 + i * 0.26), Vector2(0.16, -0.36 + i * 0.26)], 0.08, CREAM, 0.0)
	for i in 3:
		_stroke([Vector2(-0.98, -0.3 + i * 0.32), Vector2(-0.72, -0.3 + i * 0.32)], 0.08, CREAM, 0.05)

func _draw_path_deadeye() -> void:
	_solid(_soft([Vector2(-0.94, 0.0), Vector2(-0.4, -0.52), Vector2(0.4, -0.52), Vector2(0.94, 0.0), Vector2(0.4, 0.52), Vector2(-0.4, 0.52)]), CREAM)
	_solid(_oval(0, 0, 0.42), DEEP, 0.06, 0.0)
	_flat(_oval(0, 0, 0.26), GREEN)
	_flat(_oval(0, 0, 0.12), INK)
	_shine(-0.16, -0.18, 0.1)
	for x: float in [-0.5, 0.0, 0.5]:
		_stroke([Vector2(x, -0.62 - 0.1 * float(x == 0.0)), Vector2(x * 1.25, -0.9)], 0.09, BRASS, 0.06)

func _draw_path_double_nock() -> void:
	_a_dart(Vector2(-0.86, 0.4), Vector2(0.4, -0.72), 0.9, CORAL)
	_a_dart(Vector2(-0.4, 0.82), Vector2(0.86, -0.3), 0.9, BRASS)

func _draw_path_snap_shot() -> void:
	for i in 3:
		_stroke([Vector2(-0.96, -0.36 + i * 0.36), Vector2(-0.5 - 0.1 * (i % 2), -0.36 + i * 0.36)], 0.1, CREAM, 0.05)
	_a_bow(Transform2D(0.0, Vector2(0.02, 0)), DEEP, -0.4)
	_a_dart(Vector2(-0.38, 0), Vector2(0.95, 0), 0.8, BRASS)

func _draw_path_bank_shot() -> void:
	_solid(_box(-0.94, 0.66, 1.88, 0.24, 0.05), WOOD, 0.08, 0.05)
	for i in 5:
		_flat(_oval(-0.9 + i * 0.17, -0.5 + i * 0.24, 0.07), CREAM)
	_a_dart(Vector2(-0.02, 0.5), Vector2(0.78, -0.66), 1.0, BRASS)
	_solid(HudArt.wavy(Vector2(-0.12, 0.56), 0.26, 6, 0.5, true), CORAL, 0.07, 0.0)

func _draw_path_finale() -> void:
	for i in 5:
		var way := Vector2.from_angle(-PI / 2.0 + (i - 2) * 0.48)
		_a_dart(Vector2(0, 0.86) + way * 0.4, Vector2(0, 0.86) + way * (1.66 if i == 2 else 1.5), 0.62, BRASS if i == 2 else GREEN)
	_solid(_oval(0, 0.8, 0.26, 0.17), CORAL, 0.07, 0.04)

func _draw_path_spring_gate() -> void:
	for y: float in [-0.16, 0.2]:
		_stroke([Vector2(-0.72, y), Vector2(0.72, y)], 0.1, GREEN if y < 0.0 else CREAM, 0.06)
	_a_peg(-0.74, -0.46, 2.0)
	_a_peg(0.74, -0.46, 2.0)
	_a_dart(Vector2(0, 0.92), Vector2(0, -0.8), 0.95, BRASS)

# --- Charm ----------------------------------------------------------------------------

func _draw_band_ball() -> void:
	var ball := _oval(0, 0, 0.84)
	_solid(ball, CORAL)
	var bands := [[Vector2(-0.1, 0.5), 0.3, BRASS], [Vector2(0.4, -0.1), 1.5, Color("4aa8e8")], [Vector2(-0.4, -0.2), 2.2, GREEN], [Vector2(0.05, -0.35), 0.1, PINK], [Vector2(0.0, 0.05), 0.8, CREAM]]
	for band: Array in bands:
		var side := Vector2.from_angle(band[1])
		var out := side.orthogonal() * 0.09
		var arc := []
		for edge: float in [1.0, -1.0]:
			for i in 9:
				var x := lerpf(-1.1, 1.1, i / 8.0) * edge
				arc.append(band[0] + side * x + side.orthogonal() * (x * x * 0.22) + out * edge)
		var strip := PackedVector2Array(arc)
		_on(HudArt.grown(strip, 0.045), ball, INK)
		_on(strip, ball, band[2])
	_shine(-0.4, -0.5, 0.12)
