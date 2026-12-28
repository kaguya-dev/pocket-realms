class_name StickerDrawings
extends HudIconArt
## The drawing on every sticker, by the ids of data/eggs.json. From -1 to 1, like all icons.

const SKIN := Color("ffd2a1")
const TEAL := Color("2bb8ae")
const PLUM := Color("8a3f74")
const PINK := Color("ff7eb0")
const SKY := Color("6fc3ff")
const CARD := Color("d9a866")
const GREEN := Color("7fc65a")
const DARK := Color("8a5a3c")

static var _drawn := {}

static func of(id: String) -> Array:
	if not _drawn.has(id):
		var art := StickerDrawings.new()
		art.call("_draw_" + id if art.has_method("_draw_" + id) else "_draw_unknown")
		_drawn[id] = art._parts
	return _drawn[id]

func _eyes(x: float, y: float, gap: float, r := 0.07) -> void:
	for side: float in [-1.0, 1.0]:
		_flat(_oval(x + side * gap, y, r, r * 1.35), INK)

func _smile(x: float, y: float, w: float, thick := 0.06) -> void:
	_stroke([Vector2(x - w, y), Vector2(x - w * 0.5, y + w * 0.5), Vector2(x + w * 0.5, y + w * 0.5), Vector2(x + w, y)], thick, INK, 0.0)

func _turned(points: PackedVector2Array, turn: float, at: Vector2) -> PackedVector2Array: return Transform2D(turn, at) * points

func _star(x: float, y: float, r: float, color := BRASS) -> void:
	_solid(HudArt.wavy(Vector2(x, y), r, 5, 0.46, true), color, 0.06, 0.0)

# --- Forest ---

func _draw_f_poster() -> void:
	for x: float in [-0.62, 0.62]:
		_solid(_box(x - 0.08, -0.5, 0.16, 1.4, 0.03), DARK, 0.07, 0.05)
	_solid(_box(-0.86, -0.66, 1.72, 1.16, 0.06), WOOD)
	_solid(_box(-0.7, -0.54, 1.4, 0.92, 0.03), CREAM, 0.05, 0.0)
	for side: float in [-1.0, 1.0]:
		var c := TEAL if side < 0 else CORAL
		_solid(_oval(side * 0.3, -0.05, 0.22), SKIN, 0.05, 0.04)
		_flat(_box(side * 0.3 - 0.22, -0.2, 0.44, 0.09, 0.02), c)
		_flat(_oval(side * 0.22, -0.02, 0.035, 0.05), INK)
	_star(0, -0.06, 0.15)
	_flat(_box(-0.5, -0.45, 1.0, 0.1, 0.02), PLUM)
	_flat(_box(-0.36, 0.24, 0.72, 0.07, 0.02), PLUM)

func _draw_f_box() -> void:
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.3, 0.55), Vector2(side * 0.32, 0.78)], 0.13, Color("5b6fae"), 0.06)
		_solid(_oval(side * 0.36, 0.84, 0.17, 0.09), CORAL, 0.06, 0.0)
		_solid(PackedVector2Array([Vector2(side * 0.7, -0.42), Vector2(side * 0.98, -0.62), Vector2(side * 0.62, -0.7), Vector2(side * 0.3, -0.48)]), CARD.lightened(0.2), 0.07, 0.0)
	_solid(_box(-0.72, -0.46, 1.44, 1.06, 0.04), CARD)
	_flat(_box(-0.13, -0.46, 0.26, 0.3, 0.01), Color("f3dcae"))
	_flat(_box(-0.4, -0.04, 0.8, 0.26, 0.05), INK)
	for side: float in [-1.0, 1.0]:
		_flat(_oval(side * 0.17, 0.09, 0.085, 0.1), Color.WHITE)
		_flat(_oval(side * 0.17 + 0.03, 0.09, 0.04, 0.055), INK)

func _draw_f_spoon() -> void:
	_solid(_soft([Vector2(-0.5, 0.36), Vector2(0.5, 0.36), Vector2(0.62, 0.8), Vector2(0.8, 0.92), Vector2(-0.8, 0.92), Vector2(-0.62, 0.8)]), DARK)
	_solid(_oval(0, 0.38, 0.52, 0.16), CREAM, 0.06, 0.0)
	_flat(_oval(0, 0.38, 0.3, 0.09), Color("e8b47a"))
	_stroke([Vector2(0, 0.36), Vector2(0, -0.2)], 0.13, STEEL)
	_solid(_oval(0, -0.52, 0.28, 0.38), STEEL)
	_flat(_oval(0.02, -0.5, 0.17, 0.26), Color("9fb2c6"))
	_shine(-0.1, -0.68, 0.09)
	for a: float in [-2.4, -1.57, -0.74]:
		_stroke([Vector2(0, -0.5) + Vector2.from_angle(a) * 0.52, Vector2(0, -0.5) + Vector2.from_angle(a) * 0.4], 0.07, BRASS, 0.04)

# --- Haunted ---

func _draw_h_tea() -> void:
	for f in [[-0.7, 0.9, CORAL], [0.7, 1.05, CORAL], [-0.42, 1.2, BRASS], [0.4, 1.15, BRASS]]:
		_solid(_soft([Vector2(f[0] - 0.26, 0.7), Vector2(f[0] - 0.2, 0.2), Vector2(f[0] + 0.02, 0.75 - f[1] * 1.25), Vector2(f[0] + 0.2, 0.1), Vector2(f[0] + 0.26, 0.7)]), f[2], 0.07, 0.0)
	_solid(_soft([Vector2(-0.36, -0.1), Vector2(0.36, -0.1), Vector2(0.56, 0.4), Vector2(0.34, 0.8), Vector2(-0.34, 0.8), Vector2(-0.56, 0.4)]), CREAM)
	_stroke([Vector2(-0.5, 0.42), Vector2(-0.72, 0.24), Vector2(-0.8, 0.02)], 0.15, CREAM, 0.08)
	_solid(_oval(0, -0.12, 0.32, 0.12), PINK, 0.07, 0.0)
	_solid(_oval(0, -0.28, 0.09), BRASS, 0.06, 0.0)
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.18 - 0.08, 0.26), Vector2(side * 0.18, 0.31), Vector2(side * 0.18 + 0.08, 0.26)], 0.06, INK, 0.0)
		_flat(_oval(side * 0.32, 0.42, 0.08, 0.05), PINK)
	_smile(0, 0.42, 0.1)

func _draw_h_biter() -> void:
	var red := Color("a9603a")
	_solid(_box(-0.8, 0.16, 1.6, 0.66, 0.06), red)
	_solid(_soft([Vector2(-0.8, -0.24), Vector2(-0.74, -0.66), Vector2(-0.4, -0.84), Vector2(0.4, -0.84), Vector2(0.74, -0.66), Vector2(0.8, -0.24)]), Color("c1703f"))
	_flat(_box(-0.72, -0.24, 1.44, 0.42, 0.02), Color("5a1a38"))
	for i in 5:
		var x := -0.6 + i * 0.3
		_flat(PackedVector2Array([Vector2(x - 0.12, -0.25), Vector2(x + 0.12, -0.25), Vector2(x, -0.03)]), CREAM)
		_flat(PackedVector2Array([Vector2(x - 0.12, 0.2), Vector2(x + 0.12, 0.2), Vector2(x, 0.0)]), CREAM)
	_solid(_soft([Vector2(0.05, 0.1), Vector2(0.42, 0.1), Vector2(0.5, 0.5), Vector2(0.28, 0.72), Vector2(0.06, 0.5)]), PINK, 0.06, 0.0)
	for side: float in [-1.0, 1.0]:
		_flat(_box(side * 0.56 - 0.08, 0.2, 0.16, 0.6, 0.02), BRASS)
		_solid(_oval(side * 0.26, -0.66, 0.18), Color.WHITE, 0.06, 0.0)
		_flat(_oval(side * 0.22, -0.62, 0.075, 0.1), INK)

func _draw_h_tv() -> void:
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(0, -0.5), Vector2(side * 0.42, -0.9)], 0.06, STEEL, 0.05)
	_solid(_box(-0.86, -0.52, 1.72, 1.26, 0.18), Color("d9764a"))
	_solid(_box(-0.7, -0.38, 1.16, 0.96, 0.14), Color("8fe8dc"), 0.06, 0.0)
	for y: float in [-0.2, 0.1]:
		_solid(_oval(0.65, y, 0.1), CREAM, 0.05, 0.0)
	var b := Color("fff6df")
	_stroke([Vector2(-0.12, 0.0), Vector2(-0.12, 0.24)], 0.09, b, 0.05)
	for p in [[Vector2(-0.12, 0.04), Vector2(-0.42, -0.1), Vector2(-0.44, -0.28)], [Vector2(-0.12, 0.04), Vector2(0.16, 0.12), Vector2(0.24, 0.3)], [Vector2(-0.12, 0.26), Vector2(-0.34, 0.34), Vector2(-0.3, 0.5)], [Vector2(-0.12, 0.26), Vector2(0.04, 0.5)]]:
		_stroke(p, 0.08, b, 0.05)
	_solid(_oval(-0.12, -0.16, 0.17, 0.16), b, 0.05, 0.0)
	_eyes(-0.12, -0.16, 0.06, 0.035)

# --- Neon ---

func _draw_n_parking() -> void:
	_solid(_box(-0.86, -0.86, 1.72, 1.72, 0.2), Color("4f6d9e"))
	_flat(_box(-0.72, -0.72, 1.44, 0.1, 0.02), BRASS)
	_flat(_box(-0.72, -0.72, 0.1, 1.44, 0.02), BRASS)
	_flat(_box(0.62, -0.72, 0.1, 1.44, 0.02), BRASS)
	_solid(_box(-0.32, 0.06, 0.64, 0.56, 0.08), CREAM, 0.06, 0.0)
	for x: float in [-0.3, 0.0, 0.3]:
		_solid(_box(x - 0.12, -0.5, 0.24, 0.52, 0.07), CREAM, 0.06, 0.0)
	for y: float in [0.2, 0.36]:
		_flat(_box(-0.22, y, 0.44, 0.06, 0.02), Color("a9b8d8"))

func _draw_n_orla() -> void:
	_solid(_soft([Vector2(-0.24, 0.2), Vector2(0.24, 0.2), Vector2(0.66, 0.86), Vector2(-0.66, 0.86)]), Color("ff8a6b"))
	for i in 3:
		_stroke([Vector2(-0.28 - i * 0.12, 0.42 + i * 0.17), Vector2(0.28 + i * 0.12, 0.42 + i * 0.17)], 0.08, CREAM, 0.0)
	var hair := _soft([Vector2(0, -0.72), Vector2(0.46, -0.52), Vector2(0.58, 0.0), Vector2(0.68, 0.3), Vector2(0.0, 0.26), Vector2(-0.68, 0.3), Vector2(-0.58, 0.0), Vector2(-0.46, -0.52)])
	_solid(hair, PLUM)
	_solid(_oval(0, -0.08, 0.38, 0.36), Color("ffdcb8"), 0.05, 0.0)
	_flat(_soft([Vector2(-0.4, -0.2), Vector2(-0.3, -0.5), Vector2(0.3, -0.5), Vector2(0.4, -0.2), Vector2(0.0, -0.24)]), PLUM)
	_eyes(0, -0.06, 0.16, 0.05)
	_flat(_oval(0, 0.12, 0.08, 0.09), Color("b03a52"))
	for side: float in [-1.0, 1.0]:
		_flat(_oval(side * 0.26, 0.08, 0.07, 0.04), Color("ff9e8a"))
	_solid(PackedVector2Array([Vector2(0.18, -0.56), Vector2(0.32, -0.5), Vector2(0.86, -0.72), Vector2(0.5, -0.98)]), BRASS, 0.07, 0.04)
	_stroke([Vector2(-0.8, -0.2), Vector2(-0.8, -0.62), Vector2(-0.6, -0.68)], 0.07, INK, 0.0)
	_flat(_oval(-0.87, -0.18, 0.11, 0.08), INK)

func _draw_n_screen() -> void:
	_solid(_box(-0.3, 0.5, 0.6, 0.3, 0.04), STEEL)
	_solid(_box(-0.56, 0.74, 1.12, 0.16, 0.05), STEEL)
	_solid(_box(-0.88, -0.78, 1.76, 1.34, 0.14), CREAM)
	_flat(_box(-0.74, -0.64, 1.48, 1.04, 0.08), Color("38406b"))
	for x: float in [-0.34, 0.04]:
		_flat(_oval(x, -0.33, 0.13), Color("46e8f0"))
		_stroke([Vector2(x + 0.1, -0.3), Vector2(x - 0.02, -0.06)], 0.08, Color("46e8f0"), 0.0)
		_flat(_oval(x, -0.33, 0.055), Color("38406b"))
	_stroke([Vector2(0.34, -0.1), Vector2(0.54, -0.44)], 0.07, Color("46e8f0"), 0.0)
	_flat(_oval(0.34, -0.38, 0.06), Color("46e8f0"))
	_flat(_oval(0.54, -0.14, 0.06), Color("46e8f0"))
	_flat(_box(-0.6, 0.08, 1.2, 0.18, 0.04), INK)
	_flat(_box(-0.57, 0.11, 1.08, 0.12, 0.03), Color("46e8f0"))

# --- Frozen ---

func _draw_i_noodles() -> void:
	for x: float in [-0.3, 0.05, 0.4]:
		_stroke([Vector2(x, -0.44), Vector2(x + 0.1, -0.6), Vector2(x - 0.04, -0.74), Vector2(x + 0.06, -0.9)], 0.07, Color.WHITE, 0.05)
	_stroke([Vector2(0.1, 0.0), Vector2(0.86, -0.62)], 0.07, WOOD, 0.05)
	_stroke([Vector2(0.24, 0.02), Vector2(0.94, -0.46)], 0.07, WOOD, 0.05)
	_solid(_soft([Vector2(-0.86, -0.06), Vector2(0.86, -0.06), Vector2(0.62, 0.6), Vector2(0.3, 0.82), Vector2(-0.3, 0.82), Vector2(-0.62, 0.6)]), TEAL)
	_solid(_oval(0, -0.06, 0.84, 0.24), Color("f2b45c"), 0.07, 0.0)
	for i in 3:
		_stroke([Vector2(-0.6 + i * 0.16, -0.08), Vector2(-0.4 + i * 0.16, 0.05), Vector2(-0.2 + i * 0.16, -0.08)], 0.05, CREAM, 0.0)
	_solid(_oval(0.34, -0.12, 0.2, 0.12), Color.WHITE, 0.04, 0.0)
	_flat(_oval(0.34, -0.12, 0.09, 0.06), BRASS)
	_flat(_box(-0.44, 0.34, 0.88, 0.1, 0.03), CREAM)

func _draw_i_mint() -> void:
	_solid(_box(-0.62, -0.86, 1.24, 1.72, 0.06), Color("6a5acd"))
	_solid(_box(-0.44, -0.66, 0.88, 0.98, 0.1), Color("cfeaff"), 0.05, 0.0)
	_solid(_box(-0.18, -0.12, 0.36, 0.34, 0.08), CORAL, 0.05, 0.0)
	_solid(_oval(0, -0.3, 0.2), SKIN, 0.05, 0.0)
	_eyes(0, -0.28, 0.07, 0.03)
	_flat(_box(-0.62, 0.46, 1.24, 0.24, 0.01), BRASS)
	for t: float in [0.75, -0.65]:
		_solid(_turned(_box(-1.0, -0.09, 2.0, 0.18, 0.01), t, Vector2(0, 0.0)), Color("f3dcae"), 0.04, 0.0)

func _draw_i_fishing() -> void:
	_solid(_soft([Vector2(-0.94, 0.62), Vector2(-0.5, 0.36), Vector2(0.5, 0.36), Vector2(0.94, 0.62), Vector2(0.5, 0.92), Vector2(-0.5, 0.92)]), Color("e8f6ff"))
	_solid(_oval(0, 0.62, 0.56, 0.18), Color("2f5f9e"), 0.06, 0.0)
	_stroke([Vector2(-0.86, 0.4), Vector2(0.02, -0.86)], 0.09, WOOD, 0.06)
	_stroke([Vector2(0.02, -0.86), Vector2(0.1, -0.3)], 0.03, INK, 0.0)
	var boot := _soft([Vector2(-0.12, -0.34), Vector2(0.32, -0.34), Vector2(0.34, 0.06), Vector2(0.72, 0.14), Vector2(0.76, 0.4), Vector2(-0.12, 0.42)])
	_solid(boot, Color("a07a45"))
	_flat(_box(-0.12, 0.32, 0.86, 0.11, 0.03), INK)
	_solid(_box(-0.17, -0.42, 0.54, 0.16, 0.05), CREAM, 0.05, 0.0)

# --- Desert ---

func _draw_d_beach() -> void:
	_solid(_oval(0, 0.74, 0.92, 0.2), Color("f0cf90"), 0.08, 0.04)
	_stroke([Vector2(-0.14, 0.7), Vector2(0.06, -0.6)], 0.09, CREAM, 0.06)
	var roof := _soft([Vector2(-0.9, -0.14), Vector2(-0.6, -0.68), Vector2(0.1, -0.94), Vector2(0.74, -0.5), Vector2(0.9, 0.12), Vector2(0.0, -0.18)])
	_solid(roof, CORAL)
	_on(PackedVector2Array([Vector2(0.08, -1), Vector2(-0.62, -0.2), Vector2(-0.24, -0.1)]), roof, CREAM)
	_on(PackedVector2Array([Vector2(0.1, -1), Vector2(0.16, -0.1), Vector2(0.56, 0.1)]), roof, CREAM)
	var melon := _oval(0.44, 0.56, 0.3, 0.27)
	_solid(melon, Color("3fa35a"))
	for x: float in [0.28, 0.44, 0.6]:
		_on(_oval(x, 0.56, 0.045, 0.3), melon, Color("23713f"))
	_stroke([Vector2(-0.76, 0.76), Vector2(-0.2, 0.62)], 0.08, WOOD, 0.05)

func _draw_d_phone() -> void:
	for p in [[Vector2(-0.4, 0.76), Vector2(-0.66, 0.7), Vector2(-0.94, 0.86)], [Vector2(0.4, 0.76), Vector2(0.7, 0.88), Vector2(0.94, 0.72)]]:
		_stroke(p, 0.08, Color("6b4630"), 0.0)
	_stroke([Vector2(0.28, -0.6), Vector2(0.28, -0.92)], 0.14, Color("4a5a78"))
	_solid(_box(-0.46, -0.7, 0.92, 1.56, 0.16), Color("6d80a3"))
	_solid(_box(-0.32, -0.54, 0.64, 0.46, 0.05), Color("b9d38a"), 0.05, 0.0)
	for i in 9:
		_flat(_box(-0.3 + (i % 3) * 0.22, 0.08 + floorf(i / 3.0) * 0.2, 0.15, 0.12, 0.03), CREAM)
	_eyes(0, -0.32, 0.12, 0.045)
	_smile(0, -0.22, 0.08, 0.045)

func _draw_d_bottle() -> void:
	var t := Transform2D(0.7, Vector2(0.02, -0.04))
	_solid(t * _soft([Vector2(-0.32, 0.8), Vector2(-0.34, -0.1), Vector2(-0.13, -0.4), Vector2(-0.12, -0.7), Vector2(0.12, -0.7), Vector2(0.13, -0.4), Vector2(0.34, -0.1), Vector2(0.32, 0.8)]), Color("8fdcbc"))
	_solid(t * _box(-0.2, 0.0, 0.4, 0.56, 0.05), CREAM, 0.05, 0.0)
	for y: float in [0.14, 0.28, 0.42]:
		_flat(t * _box(-0.12, y, 0.24, 0.045, 0.01), INK)
	_solid(t * _box(-0.12, -0.94, 0.24, 0.26, 0.04), WOOD, 0.06, 0.0)
	_solid(_soft([Vector2(-0.96, 0.9), Vector2(-0.7, 0.52), Vector2(-0.1, 0.62), Vector2(0.4, 0.9)]), Color("f0cf90"), 0.07, 0.0)

# --- Tabletop ---

func _draw_t_rules() -> void:
	for i in 3:
		var y := 0.42 - i * 0.5
		var c: Color = [SKY, CORAL, GREEN][i]
		var x: float = [0.0, 0.08, -0.05][i]
		_solid(_box(x - 0.78, y - 0.02, 1.56, 0.46, 0.07), c)
		_flat(_box(x - 0.56, y + 0.09, 1.34, 0.24, 0.02), CREAM)
		_flat(_box(x - 0.56, y + 0.2, 1.34, 0.03, 0.01), Color("d8c39a"))
	_solid(PackedVector2Array([Vector2(0.3, -0.54), Vector2(0.52, -0.54), Vector2(0.52, -0.06), Vector2(0.41, -0.18), Vector2(0.3, -0.06)]), PINK, 0.05, 0.0)

func _draw_t_pawn() -> void:
	var ivory := Color("ffe9c4")
	_solid(_soft([Vector2(-0.18, -0.1), Vector2(0.18, -0.1), Vector2(0.24, 0.4), Vector2(0.56, 0.7), Vector2(0.56, 0.9), Vector2(-0.56, 0.9), Vector2(-0.56, 0.7), Vector2(-0.24, 0.4)]), ivory)
	_solid(_oval(0, -0.02, 0.34, 0.1), ivory, 0.06, 0.0)
	_solid(_oval(0, -0.3, 0.34), ivory)
	_eyes(0, -0.22, 0.12, 0.05)
	_smile(0, -0.1, 0.08)
	_solid(_turned(PackedVector2Array([Vector2(-0.48, 0.0), Vector2(-0.56, -0.5), Vector2(-0.26, -0.24), Vector2(0, -0.58), Vector2(0.26, -0.24), Vector2(0.56, -0.5), Vector2(0.48, 0.0)]), 0.16, Vector2(0.02, -0.42)), BRASS)

func _draw_t_piece() -> void:
	var piece := _box(-0.56, -0.5, 1.06, 1.06, 0.04)
	for knob in [Vector2(0.6, 0.02), Vector2(0.0, -0.62)]:
		piece = Geometry2D.merge_polygons(HudArt.moved(piece, Vector2.ZERO, FINE), HudArt.moved(_oval(knob.x, knob.y, 0.2), Vector2.ZERO, FINE))[0]
		piece = HudArt.moved(piece, Vector2.ZERO, 1.0 / FINE)
	_solid(piece, SKY)
	_flat(_oval(-0.46, 0.04, 0.18), INK)
	_flat(_oval(-0.49, 0.04, 0.12), CREAM)
	_on(_soft([Vector2(-0.6, 0.3), Vector2(-0.1, 0.16), Vector2(0.3, 0.34), Vector2(0.6, 0.24), Vector2(0.6, 0.6), Vector2(-0.6, 0.6)]), piece, GREEN)
	_flat(_oval(0.2, -0.2, 0.17), BRASS)

# --- Everywhere ---

func _draw_r_die() -> void:
	var out := PackedVector2Array()
	for i in 6:
		out.append(Vector2.from_angle(TAU * i / 6.0 - PI / 2) * 0.88)
	_solid(out, PLUM, 0.09, 0.0)
	var inner := PackedVector2Array([Vector2(0, -0.52), Vector2(0.46, 0.28), Vector2(-0.46, 0.28)])
	_flat(PackedVector2Array([out[0], out[1], inner[0]]), Color("b565a0"))
	_flat(PackedVector2Array([out[0], out[5], inner[0]]), Color("a04c8a"))
	_flat(PackedVector2Array([out[3], inner[1], inner[2]]), Color("6b2d5a"))
	_flat(inner, Color("c77ab4"))
	for i in 3:
		_stroke([inner[i], inner[(i + 1) % 3]], 0.05, INK, 0.0)
	for pair in [[0, 0], [1, 0], [2, 1], [1, 1], [3, 1], [3, 2], [4, 2], [5, 2], [5, 0]]:
		_stroke([out[pair[0]], inner[pair[1]]], 0.05, INK, 0.0)
	_stroke([Vector2(-0.24, -0.1), Vector2(-0.14, -0.18), Vector2(-0.06, -0.08), Vector2(-0.24, 0.16), Vector2(-0.04, 0.16)], 0.07, CREAM, 0.0)
	_flat(_oval(0.13, 0.0, 0.11, 0.2), CREAM)
	_flat(_oval(0.13, 0.0, 0.04, 0.12), Color("c77ab4"))

func _draw_r_walk() -> void:
	_solid(HudArt.wavy(Vector2(0.02, -0.02), 0.94, 11, 0.7, true), CORAL, 0.07, 0.0)
	_flat(HudArt.wavy(Vector2(0.02, -0.02), 0.72, 11, 0.7, true), BRASS)
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.1, 0.42), Vector2(side * 0.2, 0.82)], 0.16, Color("5b6fae"), 0.07)
	_solid(_soft([Vector2(-0.26, 0.04), Vector2(0.26, 0.04), Vector2(0.32, 0.52), Vector2(-0.32, 0.52)]), TEAL, 0.07, 0.05)
	_solid(_oval(0, -0.22, 0.36, 0.34), SKIN, 0.07, 0.05)
	_flat(_soft([Vector2(-0.37, -0.24), Vector2(-0.24, -0.56), Vector2(0.24, -0.56), Vector2(0.37, -0.24), Vector2(0.0, -0.4)]), DARK)
	for side: float in [-1.0, 1.0]:
		_flat(_box(side * 0.17 - 0.14, -0.3, 0.28, 0.18, 0.05), INK)
	_flat(_box(-0.2, -0.28, 0.4, 0.05, 0.01), INK)
	_stroke([Vector2(-0.08, -0.02), Vector2(0.1, -0.02)], 0.05, INK, 0.0)

func _draw_r_power() -> void:
	for i in 7:
		var a := -PI * (0.08 + 0.14 * i)
		_stroke([Vector2(0, 0.1) + Vector2.from_angle(a) * 0.74, Vector2(0, 0.1) + Vector2.from_angle(a) * 0.96], 0.08, BRASS, 0.05)
	_solid(_soft([Vector2(-0.42, 0.1), Vector2(-0.56, -0.5), Vector2(-0.24, -0.3), Vector2(-0.02, -0.82), Vector2(0.18, -0.34), Vector2(0.52, -0.6), Vector2(0.42, 0.1)]), Color("b0623a"))
	_solid(_oval(0, 0.16, 0.42, 0.4), SKIN)
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.28, 0.02), Vector2(side * 0.08, 0.1)], 0.07, INK, 0.0)
	_eyes(0, 0.2, 0.17, 0.05)
	_flat(_box(-0.14, 0.34, 0.28, 0.1, 0.03), CREAM)
	for p in [Vector2(-0.74, 0.56), Vector2(0.76, 0.5), Vector2(-0.5, 0.86), Vector2(0.46, 0.84)]:
		_solid(_oval(p.x, p.y, 0.13, 0.1), STEEL, 0.05, 0.04)

func _draw_r_ribbon() -> void:
	_solid(_oval(0, 0.0, 0.34), Color("fff6df"), 0.06, 0.0)
	_star(0, 0, 0.27)
	for k in 2:
		var path := []
		for i in 15:
			var t := i / 14.0
			path.append(Vector2.from_angle(k * PI + t * 4.2) * (0.42 + 0.5 * t))
		_stroke(path, 0.17, PINK if k == 0 else SKY)
	for p in [Vector2(-0.66, -0.62), Vector2(0.62, 0.66)]:
		_flat(HudArt.wavy(p, 0.13, 4, 0.36, true), Color.WHITE)

func _draw_r_toast() -> void:
	for y: float in [-0.4, 0.0, 0.4]:
		_stroke([Vector2(-0.96, y), Vector2(-0.66 - absf(y) * 0.3, y)], 0.07, SKY, 0.0)
	_solid(_oval(-0.04, -0.12, 0.6, 0.58), SKIN)
	_flat(_soft([Vector2(-0.66, -0.14), Vector2(-0.5, -0.74), Vector2(0.1, -0.84), Vector2(0.56, -0.3), Vector2(-0.1, -0.44)]), PLUM)
	_eyes(0.12, -0.14, 0.2, 0.06)
	_flat(_oval(-0.24, 0.06, 0.1, 0.06), PINK)
	_solid(_turned(_soft([Vector2(-0.34, -0.3), Vector2(0.0, -0.36), Vector2(0.34, -0.3), Vector2(0.3, 0.34), Vector2(-0.3, 0.34)]), 0.2, Vector2(0.38, 0.4)), Color("c98a4e"))
	_flat(_turned(_soft([Vector2(-0.24, -0.2), Vector2(0.0, -0.24), Vector2(0.24, -0.2), Vector2(0.2, 0.24), Vector2(-0.2, 0.24)]), 0.2, Vector2(0.38, 0.4)), Color("ffe0a0"))

func _draw_r_title() -> void:
	_wind_key(Vector2(0, -0.3), 0.92, 0.0, BRASS)
	for k in 2:
		var path := []
		for i in 12:
			path.append(Vector2.from_angle(k * PI + 0.3 + i * 0.19) * 0.86)
		_stroke(path, 0.1, TEAL, 0.06)
		var tip: Vector2 = path[-1]
		var way := tip.normalized().rotated(PI / 2)
		_solid(PackedVector2Array([tip + way * 0.26, tip + tip.normalized() * 0.18, tip - tip.normalized() * 0.18]), TEAL, 0.06, 0.0)

func _draw_r_cat() -> void:
	_solid(_box(-0.94, 0.5, 1.5, 0.2, 0.04), WOOD)
	_stroke([Vector2(-0.66, 0.36), Vector2(-0.9, 0.1), Vector2(-0.8, -0.2)], 0.15, Color("f2a65a"), 0.07)
	_solid(_soft([Vector2(-0.6, 0.5), Vector2(-0.56, 0.0), Vector2(-0.1, -0.1), Vector2(0.12, 0.5)]), Color("f2a65a"))
	for side: float in [-1.0, 1.0]:
		_solid(PackedVector2Array([Vector2(-0.16 + side * 0.4, -0.34), Vector2(-0.16 + side * 0.36, -0.8), Vector2(-0.16 + side * 0.08, -0.58)]), Color("f2a65a"), 0.07, 0.0)
	_solid(_oval(-0.16, -0.28, 0.44, 0.36), Color("f2a65a"))
	_flat(_oval(-0.3, -0.42, 0.18, 0.14), SKY)
	_eyes(-0.12, -0.28, 0.16, 0.055)
	_flat(_oval(-0.12, -0.16, 0.05, 0.035), PINK)
	_stroke([Vector2(0.0, 0.16), Vector2(0.42, 0.26)], 0.17, Color("f2a65a"), 0.07)
	_solid(_turned(_box(-0.15, -0.2, 0.3, 0.4, 0.06), 0.6, Vector2(0.74, 0.36)), TEAL, 0.07, 0.04)

func _draw_r_duck() -> void:
	var yellow := Color("ffd23f")
	_solid(_soft([Vector2(-0.86, 0.02), Vector2(-0.5, 0.18), Vector2(0.3, 0.1), Vector2(0.72, 0.34), Vector2(0.4, 0.78), Vector2(-0.5, 0.78), Vector2(-0.82, 0.44)]), yellow)
	_solid(_oval(0.24, -0.26, 0.44, 0.42), yellow)
	_flat(_oval(0.1, 0.1, 0.32, 0.12), yellow)
	_solid(_soft([Vector2(0.56, -0.28), Vector2(0.94, -0.24), Vector2(0.9, -0.06), Vector2(0.56, -0.04)]), CORAL, 0.07, 0.04)
	_flat(_oval(0.34, -0.36, 0.08, 0.11), INK)
	_flat(_oval(0.36, -0.4, 0.03), Color.WHITE)
	_solid(_soft([Vector2(-0.52, 0.32), Vector2(0.1, 0.3), Vector2(0.0, 0.6), Vector2(-0.4, 0.6)]), Color("ffe37a"), 0.05, 0.0)

func _draw_r_leek() -> void: _draw_market_leek()

func _draw_r_towel() -> void: _draw_trusty_towel()

# --- The library ---

func _draw_l_leaving() -> void:
	_solid(_box(-0.26, -0.72, 1.16, 0.86, 0.08), CREAM)
	_flat(_box(-0.14, -0.6, 0.92, 0.62, 0.05), INK)
	for row in 3:
		_flat(_box(-0.04, -0.5 + row * 0.15, [0.6, 0.42, 0.24][row], 0.06, 0.01), Color("7fe0b0"))
	_flat(_box(0.26, -0.22, 0.09, 0.11, 0.01), CREAM)
	_solid(_box(-0.9, 0.5, 1.8, 0.16, 0.04), WOOD, 0.07, 0.0)
	_solid(_box(0.2, 0.14, 0.26, 0.36, 0.02), CREAM, 0.07, 0.0)
	_solid(_soft([Vector2(-0.7, -0.02), Vector2(-0.26, -0.02), Vector2(-0.26, 0.5), Vector2(-0.44, 0.94), Vector2(-0.66, 0.5)]), Color("e6e8ee"), 0.07, 0.05)
	_solid(_oval(-0.48, -0.16, 0.32, 0.3), SKIN, 0.08, 0.05)
	_flat(_soft([Vector2(-0.82, -0.14), Vector2(-0.68, -0.48), Vector2(-0.3, -0.48), Vector2(-0.15, -0.2), Vector2(-0.5, -0.3)]), Color("cfd3dd"))
	_eyes(-0.42, -0.14, 0.12, 0.04)
	_flat(_oval(-0.42, 0.04, 0.07, 0.03), INK)

func _draw_l_shelf() -> void:
	for y: float in [-0.68, 0.42]:
		_solid(_box(-0.92, y, 1.84, 0.14, 0.03), WOOD, 0.07, 0.0)
	for i in 5:
		_solid(_box(-0.82 + i * 0.22, -0.48, 0.18, 0.88, 0.03), TEAL if i % 2 == 0 else Color("35568c"), 0.05, 0.0)
		_flat(_box(-0.82 + i * 0.22, -0.32, 0.18, 0.08, 0.0), BRASS)
	_stroke([Vector2(0.86, -0.5), Vector2(0.5, -0.2)], 0.025, Color("dfe6f0"), 0.0)
	_stroke([Vector2(0.86, -0.5), Vector2(0.7, -0.08)], 0.025, Color("dfe6f0"), 0.0)
	_solid(_turned(_box(-0.32, -0.36, 0.64, 0.72, 0.02), 0.16, Vector2(0.52, 0.5)), CREAM, 0.08, 0.0)
	for box: Array in [[-0.24, -0.28, 0.21, 0.24], [0.03, -0.28, 0.21, 0.24], [-0.24, 0.04, 0.48, 0.24]]:
		_flat(_turned(_box(box[0], box[1], box[2], box[3], 0.01), 0.16, Vector2(0.52, 0.5)), INK)
		_flat(_turned(_box(box[0] + 0.03, box[1] + 0.03, box[2] - 0.06, box[3] - 0.06, 0.01), 0.16, Vector2(0.52, 0.5)), Color.WHITE)

func _draw_l_shortcut() -> void:
	_solid(_box(-0.88, -0.86, 1.76, 1.72, 0.05), WOOD)
	for row in 2:
		for i in 6:
			_flat(_box(-0.76 + i * 0.26, -0.74 + row * 0.8, 0.22, 0.68, 0.02), [TEAL, Color("35568c"), BRASS, Color("2f7a62")][(i + row) % 4])
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.15, 0.04), Vector2(side * 0.34, 0.36 - side * 0.12)], 0.22, Color("5b6fae"), 0.08)
		_solid(_turned(_box(-0.13, -0.22, 0.26, 0.4, 0.1), side * -0.5, Vector2(side * 0.46, 0.52 - side * 0.14)), CORAL, 0.07, 0.05)
	_solid(_oval(0, -0.04, 0.34, 0.26), Color("5b6fae"), 0.08, 0.05)
	for y: float in [-0.52, -0.3]:
		_stroke([Vector2(-0.5, y), Vector2(-0.2, y + 0.06)], 0.06, CREAM, 0.0)
		_stroke([Vector2(0.5, y), Vector2(0.2, y + 0.06)], 0.06, CREAM, 0.0)

func _draw_l_quiet() -> void:
	for side: float in [-1.0, 1.0]:
		_solid(PackedVector2Array([Vector2(0, 0.62), Vector2(side * 0.94, 0.46), Vector2(side * 0.94, 0.8), Vector2(0, 0.94)]), CREAM, 0.08, 0.0)
		_stroke([Vector2(side * 0.24, 0.72), Vector2(side * 0.76, 0.63)], 0.05, SKY, 0.0)
		_stroke([Vector2(side * 0.12, 0.16), Vector2(side * 0.5, -0.12)], 0.1, CREAM, 0.06)
	for i in 3:
		_solid(PackedVector2Array([Vector2(-0.42 + i * 0.08, 0.7 - i * 0.18), Vector2(0.42 - i * 0.08, 0.7 - i * 0.18), Vector2(0.36 - i * 0.08, 0.5 - i * 0.18), Vector2(-0.36 + i * 0.08, 0.5 - i * 0.18)]), CORAL if i % 2 == 0 else CREAM, 0.05, 0.0)
	_solid(_soft([Vector2(-0.38, 0.06), Vector2(-0.4, -0.4), Vector2(-0.16, -0.7), Vector2(0.16, -0.7), Vector2(0.4, -0.4), Vector2(0.38, 0.06)]), PLUM, 0.08, 0.05)
	_solid(PackedVector2Array([Vector2(0.08, -0.66), Vector2(0.2, -0.6), Vector2(0.5, -0.8), Vector2(0.24, -0.96)]), BRASS, 0.06, 0.0)
	_flat(_oval(0, -0.16, 0.27, 0.25), SKIN)
	_flat(_box(-0.26, -0.44, 0.52, 0.16, 0.05), PLUM.lightened(0.08))
	_eyes(0, -0.16, 0.11, 0.04)
	_flat(_oval(0, -0.02, 0.05, 0.035), Color("b03a52"))
	for side: float in [-1.0, 1.0]:
		_solid(_oval(side * 0.76 - 0.06, -0.3, 0.1, 0.08), TEAL, 0.05, 0.0)
		_stroke([Vector2(side * 0.76 + 0.03, -0.3), Vector2(side * 0.76 + 0.03, -0.62)], 0.05, TEAL, 0.03)

# --- The circus ---

func _draw_c_frontrow() -> void:
	_solid(_box(-0.5, -0.78, 1.0, 1.0, 0.16), PLUM, 0.08, 0.05)
	_star(0, -0.4, 0.24)
	_solid(_box(-0.66, -0.02, 0.24, 0.74, 0.08), DARK, 0.07, 0.03)
	_solid(_box(0.42, -0.02, 0.24, 0.74, 0.08), DARK, 0.07, 0.03)
	_solid(_box(-0.46, 0.14, 0.92, 0.3, 0.1), Color("a83a58"), 0.07, 0.03)
	for side: float in [-1.0, 1.0]:
		_solid(_box(side * 0.86 - 0.05, 0.1, 0.1, 0.8, 0.03), BRASS, 0.06, 0.0)
		_solid(_oval(side * 0.86, 0.06, 0.1, 0.1), BRASS, 0.06, 0.0)
	_stroke([Vector2(-0.84, 0.22), Vector2(-0.4, 0.62), Vector2(0.4, 0.62), Vector2(0.84, 0.22)], 0.1, CORAL, 0.05)
	_solid(_box(-0.36, 0.5, 0.72, 0.34, 0.03), CREAM, 0.06, 0.0)
	_flat(_box(-0.26, 0.62, 0.52, 0.11, 0.02), INK)

func _draw_c_vanisher() -> void:
	_solid(PackedVector2Array([Vector2(-0.6, 0.36), Vector2(0.6, 0.36), Vector2(0.74, 0.92), Vector2(-0.74, 0.92)]), Color("33458f"), 0.08, 0.05)
	_star(0, 0.64, 0.2)
	_solid(_box(-0.3, -0.16, 0.6, 0.5, 0.04), Color("4a3866"), 0.08, 0.0)
	_flat(_box(-0.3, 0.02, 0.6, 0.13, 0.0), CORAL)
	_solid(_oval(0, -0.18, 0.52, 0.11), Color("5d4a7a"), 0.07, 0.0)
	_solid(_oval(0, -0.62, 0.22, 0.17), Color.WHITE, 0.07, 0.03)
	for side: float in [-1.0, 1.0]:
		_solid(_soft([Vector2(side * 0.12, -0.6), Vector2(side * 0.4, -0.92), Vector2(side * 0.72, -0.82), Vector2(side * 0.42, -0.5)]), Color.WHITE, 0.07, 0.03)
	_eyes(0, -0.66, 0.08, 0.03)
	_flat(PackedVector2Array([Vector2(-0.05, -0.6), Vector2(0.05, -0.6), Vector2(0, -0.5)]), BRASS)

func _draw_c_tinycar() -> void:
	_solid(_soft([Vector2(-0.44, -0.02), Vector2(-0.34, -0.52), Vector2(0.3, -0.52), Vector2(0.44, -0.02)]), CREAM, 0.08, 0.05)
	_flat(_box(-0.3, -0.38, 0.58, 0.3, 0.06), INK)
	for i in 4:
		_flat(_oval(-0.2 + i * 0.13, -0.25 + 0.05 * (i % 2), 0.055, 0.065), Color.WHITE)
		_flat(_oval(-0.19 + i * 0.13, -0.24 + 0.05 * (i % 2), 0.025, 0.032), INK)
	_solid(_box(-0.84, -0.06, 1.68, 0.56, 0.2), CORAL, 0.08, 0.05)
	for x: float in [-0.46, 0.46]:
		_solid(_oval(x, 0.54, 0.25, 0.25), INK, 0.07, 0.0)
		_flat(_oval(x, 0.54, 0.11, 0.11), BRASS)
	_solid(_oval(0.8, 0.16, 0.1, 0.12), Color("ffe6a0"), 0.06, 0.0)
	_solid(_soft([Vector2(-0.1, 0.3), Vector2(0.24, 0.3), Vector2(0.36, 0.5), Vector2(-0.12, 0.5)]), BRASS, 0.06, 0.0)
