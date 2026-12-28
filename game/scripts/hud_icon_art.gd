class_name HudIconArt
## Little cartoon drawings for everything that has no 3D model. Coordinates run from -1 to 1.
## Each drawing is worked out once and kept as a list of [polygon, colour].

const INK := UiKit.INK
const STEEL := Color("c9d6e2")
const BRASS := Color("ffc53d")
const CREAM := Color("fff3d9")
const CORAL := Color("ff6b52")
const RUBY := Color("ff3d5c")
const WOOD := Color("a5643f")
const FINE := 100.0      # the clipper rounds small numbers, so shapes are blown up for it

static var _done := {}
var _parts: Array = []

static func parts(id: String) -> Array:
	if not _done.has(id):
		var art := HudEngineerArt.new()      # knows all the drawings
		art.call("_draw_" + id if art.has_method("_draw_" + id) else "_draw_unknown")
		_done[id] = art._parts
	return _done[id]

# --- Tools ----------------------------------------------------------------------------

func _flat(points: PackedVector2Array, color: Color) -> void:
	_parts.append([points, color])

## A solid piece: ink edge, colour, and a shaded lower right.
func _solid(points: PackedVector2Array, color: Color, line := 0.09, depth := 0.13) -> void:
	_flat(HudArt.grown(points, line), INK)
	_flat(points, color)
	if depth > 0.0:
		var big := HudArt.moved(points, Vector2.ZERO, FINE)
		var lit := HudArt.moved(big, Vector2(-depth, -depth * 1.1) * FINE)
		for part in Geometry2D.clip_polygons(big, lit):
			_flat(HudArt.moved(part, Vector2.ZERO, 1.0 / FINE), color.darkened(0.2).lerp(Color("7a3f8a"), 0.12))

## Only the part of `points` inside `area`, for patterns.
func _on(points: PackedVector2Array, area: PackedVector2Array, color: Color) -> void:
	for part in Geometry2D.intersect_polygons(HudArt.moved(points, Vector2.ZERO, FINE), HudArt.moved(area, Vector2.ZERO, FINE)):
		_flat(HudArt.moved(part, Vector2.ZERO, 1.0 / FINE), color)

func _stroke(points: Array, width: float, color: Color, line := 0.09) -> void:
	var path := HudArt.moved(PackedVector2Array(points), Vector2.ZERO, FINE)
	for pass_ in ([[line, INK], [0.0, color]] if line > 0.0 else [[0.0, color]]):
		for part in Geometry2D.offset_polyline(path, (width / 2.0 + pass_[0]) * FINE, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
			_flat(HudArt.moved(part, Vector2.ZERO, 1.0 / FINE), pass_[1])

func _oval(x: float, y: float, rx: float, ry := -1.0) -> PackedVector2Array:
	return HudArt.ellipse(Vector2(x, y), rx, rx if ry < 0 else ry)

func _box(x: float, y: float, w: float, h: float, r := 0.08) -> PackedVector2Array:
	return HudArt.rounded(Rect2(x, y, w, h), r)

func _shine(x: float, y: float, r := 0.1) -> void:
	_flat(_oval(x, y, r, r * 0.7), Color(1, 1, 1, 0.75))

## A soft closed curve through the given points.
func _soft(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	for i in n:
		for k in 6:
			var a: Vector2 = points[i]
			out.append(a.cubic_interpolate(points[(i + 1) % n], points[(i - 1 + n) % n], points[(i + 2) % n], k / 6.0))
	return out

func _button(x: float, y: float, r: float, color: Color) -> void:
	_solid(_oval(x, y, r), color, 0.05, 0.05)
	for side: float in [-1.0, 1.0]:
		_flat(_oval(x + side * r * 0.35, y, r * 0.2), INK)

func _stitches(from: Vector2, to: Vector2, count := 4) -> void:
	for i in count:
		_stroke([from.lerp(to, (i + 0.2) / count), from.lerp(to, (i + 0.75) / count)], 0.05, CREAM, 0.0)

## Butterfly handle and shaft. `at` is the middle of the handle.
func _wind_key(at: Vector2, size: float, turn: float, color: Color) -> void:
	var t := Transform2D(turn, Vector2.ONE * size, 0.0, at)
	_solid(t * _box(0.02, 0.62, 0.36, 0.22, 0.05), color)
	_solid(t * _box(-0.13, 0.0, 0.26, 1.0), color)
	for side: float in [-1.0, 1.0]:
		_solid(t * _oval(side * 0.42, -0.14, 0.42, 0.36), color)
		_flat(t * _oval(side * 0.45, -0.14, 0.17, 0.14), INK)
	_solid(t * _oval(0, -0.08, 0.17), color.lightened(0.3), 0.06, 0.06)

func _spark(at: Vector2, r: float) -> void:
	_solid(HudArt.wavy(at, r, 7, 0.5, true), Color("ff8a3d"), 0.06, 0.0)
	_flat(HudArt.wavy(at, r * 0.62, 7, 0.5, true), Color("fff0a0"))

# --- Armour ---------------------------------------------------------------------------

func _draw_felt_vest() -> void:
	var green := Color("5fbf6a")
	_solid(_box(-0.42, -0.62, 0.84, 0.6), green.darkened(0.45))
	for side: float in [-1.0, 1.0]:
		var half := PackedVector2Array()
		for p: Vector2 in [Vector2(0.04, 0.82), Vector2(0.04, -0.05), Vector2(0.24, -0.78), Vector2(0.62, -0.68), Vector2(0.52, -0.3), Vector2(0.68, 0.0), Vector2(0.68, 0.76), Vector2(0.3, 0.86)]:
			half.append(p * Vector2(side, 1))
		_solid(half, green)
		_stitches(Vector2(side * 0.18, 0.0), Vector2(side * 0.18, 0.72))
		_solid(_box(side * 0.45 - 0.14, 0.3, 0.28, 0.26, 0.05), Color("ff8a65"), 0.05, 0.05)
	_button(0.0, 0.16, 0.12, BRASS)
	_button(0.0, 0.54, 0.12, BRASS)

func _draw_button_mail() -> void:
	_solid(PackedVector2Array([Vector2(-0.26, -0.76), Vector2(0, -0.6), Vector2(0.26, -0.76), Vector2(0.62, -0.62), Vector2(0.92, -0.16), Vector2(0.62, 0.04),
		Vector2(0.54, -0.06), Vector2(0.56, 0.78), Vector2(-0.56, 0.78), Vector2(-0.54, -0.06), Vector2(-0.62, 0.04), Vector2(-0.92, -0.16), Vector2(-0.62, -0.62)]), Color("6f8fc4"))
	var colors := [CORAL, CREAM, BRASS, Color("7fe0b8")]
	for y in 4:
		for x in 3:
			_button((x - 1) * 0.35, -0.36 + y * 0.32, 0.13, colors[(x + y * 3) % 4])
	for side: float in [-1.0, 1.0]:
		_button(side * 0.68, -0.24, 0.11, BRASS)

func _draw_acorn_plate() -> void:
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.6, -0.3), Vector2(side * 0.8, 0.1), Vector2(side * 0.5, 0.5)], 0.14, Color("8a4b3c"))
	_solid(_soft([Vector2(-0.6, -0.25), Vector2(0, -0.35), Vector2(0.6, -0.25), Vector2(0.55, 0.3), Vector2(0.22, 0.7), Vector2(0, 0.92), Vector2(-0.22, 0.7), Vector2(-0.55, 0.3)]), Color("e8a04c"))
	_flat(_oval(-0.3, 0.2, 0.09, 0.22), Color(1, 1, 1, 0.55))
	_stroke([Vector2(0.04, -0.68), Vector2(0.12, -0.92)], 0.14, Color("8a4b3c"))
	var cap := _soft([Vector2(-0.82, -0.12), Vector2(-0.7, -0.5), Vector2(0, -0.76), Vector2(0.7, -0.5), Vector2(0.82, -0.12), Vector2(0, -0.02)])
	_solid(cap, WOOD)
	for i in 5:
		for lean: float in [-0.3, 0.3]:
			var x := -0.7 + i * 0.35
			_on(PackedVector2Array([Vector2(x, -0.9), Vector2(x + 0.08, -0.9), Vector2(x + 0.08 + lean, 0.1), Vector2(x + lean, 0.1)]), cap, Color("7a4334"))

func _draw_ribbon_cloak() -> void:
	var cape := _soft([Vector2(-0.24, -0.5), Vector2(0.24, -0.5), Vector2(0.5, 0.1), Vector2(0.84, 0.78), Vector2(0.42, 0.7), Vector2(0.1, 0.9), Vector2(-0.28, 0.7), Vector2(-0.82, 0.84), Vector2(-0.5, 0.1)])
	_solid(cape, Color("e0559a"))
	for x: float in [-0.3, 0.06, 0.36]:
		_on(PackedVector2Array([Vector2(x * 0.3, -0.4), Vector2(x * 0.3 + 0.03, -0.4), Vector2(x * 1.4 + 0.1, 1.0), Vector2(x * 1.4 - 0.04, 1.0)]), cape, Color("a83478"))
	var ribbon := Color("6fc3ff")
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.08, -0.45), Vector2(side * 0.24, 0.02)], 0.13, ribbon)
		_solid(PackedVector2Array([Vector2(0, -0.52), Vector2(side * 0.55, -0.86), Vector2(side * 0.62, -0.55), Vector2(side * 0.52, -0.26)]), ribbon, 0.1)
	_solid(_oval(0, -0.53, 0.15), ribbon.lightened(0.4), 0.07, 0.06)

func _draw_patchwork_robe() -> void:
	var robe := PackedVector2Array([Vector2(-0.22, -0.84), Vector2(0.22, -0.84), Vector2(0.5, -0.64), Vector2(0.96, 0.22), Vector2(0.6, 0.42), Vector2(0.42, 0.06),
		Vector2(0.66, 0.88), Vector2(-0.66, 0.88), Vector2(-0.42, 0.06), Vector2(-0.6, 0.42), Vector2(-0.96, 0.22), Vector2(-0.5, -0.64)])
	_solid(robe, Color("8f6fd8"))
	for p in [[-0.42, -0.4, "ffc53d"], [0.04, -0.12, "ff7eb0"], [-0.34, 0.2, "4fc3b0"], [0.12, 0.44, "ff8a65"], [-0.62, 0.56, "aed581"], [0.62, -0.02, "6fc3ff"]]:
		_on(_box(p[0], p[1], 0.34, 0.32, 0.03), robe, INK)
		_on(_box(p[0] + 0.05, p[1] + 0.05, 0.24, 0.22, 0.02), robe, Color(p[2]))
	_solid(PackedVector2Array([Vector2(-0.24, -0.86), Vector2(0.24, -0.86), Vector2(0, -0.44)]), Color("5a3f9a"), 0.07, 0.0)

# --- Hats -----------------------------------------------------------------------------

func _draw_star_hat() -> void:
	var cone := _soft([Vector2(-0.52, 0.42), Vector2(-0.24, -0.3), Vector2(0.06, -0.84), Vector2(0.42, -0.72), Vector2(0.26, -0.4), Vector2(0.52, 0.42)])
	_solid(_oval(0, 0.5, 0.96, 0.28), Color("5a4bb0"))
	_solid(cone, Color("6f5fd0"))
	_on(_box(-1, 0.2, 2, 0.24, 0.01), cone, BRASS)
	_flat(HudArt.wavy(Vector2(0.02, -0.2), 0.2, 5, 0.48, true), Color("ffe9a0"))

func _draw_bear_hood() -> void:
	for side: float in [-1.0, 1.0]:
		_solid(_oval(side * 0.54, -0.58, 0.28), Color("9a6a42"))
		_flat(_oval(side * 0.54, -0.56, 0.14), Color("e8b48a"))
	_solid(_soft([Vector2(-0.84, 0.72), Vector2(-0.8, -0.2), Vector2(0, -0.76), Vector2(0.8, -0.2), Vector2(0.84, 0.72), Vector2(0, 0.86)]), Color("9a6a42"))
	_solid(_oval(0, 0.36, 0.5, 0.44), INK, 0.05, 0.0)
	_solid(_oval(0, -0.3, 0.13, 0.1), INK, 0.04, 0.0)
	for side: float in [-1.0, 1.0]:
		_flat(_oval(side * 0.34, -0.36, 0.08), INK)

func _draw_tin_helmet() -> void:
	var dome := _soft([Vector2(-0.76, 0.8), Vector2(-0.8, -0.1), Vector2(0, -0.74), Vector2(0.8, -0.1), Vector2(0.76, 0.8), Vector2(0, 0.88)])
	_stroke([Vector2(0, -0.7), Vector2(-0.3, -0.92)], 0.22, CORAL)
	_solid(dome, STEEL)
	_on(_box(-0.1, -1, 0.2, 2, 0.01), dome, BRASS)
	_solid(_box(-0.6, -0.02, 1.2, 0.22, 0.08), INK, 0.05, 0.0)
	_shine(-0.4, -0.36, 0.12)

func _draw_royal_crown() -> void:
	_solid(PackedVector2Array([Vector2(-0.84, 0.62), Vector2(-0.92, -0.42), Vector2(-0.42, 0.02), Vector2(0, -0.76), Vector2(0.42, 0.02), Vector2(0.92, -0.42), Vector2(0.84, 0.62)]), BRASS)
	for spot in [Vector2(-0.92, -0.48), Vector2(0, -0.82), Vector2(0.92, -0.48)]:
		_solid(_oval(spot.x, spot.y, 0.13), CORAL, 0.07, 0.0)
	for x: float in [-0.5, 0.0, 0.5]:
		_solid(_oval(x, 0.34, 0.12), RUBY if x == 0.0 else Color("37b8e8"), 0.05, 0.0)

func _draw_propeller_cap() -> void:
	_stroke([Vector2(0, -0.34), Vector2(0, -0.66)], 0.12, STEEL)
	for side: float in [-1.0, 1.0]:
		_solid(_oval(side * 0.38, -0.7, 0.36, 0.13), BRASS, 0.08, 0.05)
	var cap := _soft([Vector2(-0.72, 0.5), Vector2(-0.66, -0.04), Vector2(0, -0.44), Vector2(0.66, -0.04), Vector2(0.72, 0.5), Vector2(0, 0.6)])
	_solid(_soft([Vector2(0.2, 0.3), Vector2(1.0, 0.5), Vector2(0.96, 0.72), Vector2(0.1, 0.7)]), Color("37b8e8"))
	_solid(cap, CORAL)
	_on(_box(-0.22, -1, 0.44, 2, 0.01), cap, CREAM)

func _draw_magician_hat() -> void:
	var tube := _box(-0.52, -0.8, 1.04, 1.3, 0.1)
	_solid(_oval(0, 0.52, 0.96, 0.26), Color("4a3f5c"))
	_solid(tube, Color("5c4f74"))
	_on(_box(-1, 0.1, 2, 0.28, 0.01), tube, RUBY)
	_shine(-0.28, -0.52, 0.1)

func _draw_cozy_beanie() -> void:
	_solid(_oval(0, -0.68, 0.24), CREAM)
	var dome := _soft([Vector2(-0.7, 0.44), Vector2(-0.68, -0.1), Vector2(0, -0.58), Vector2(0.68, -0.1), Vector2(0.7, 0.44), Vector2(0, 0.5)])
	_solid(dome, Color("5f9fd8"))
	_on(_box(-1, -0.16, 2, 0.16, 0.01), dome, CREAM)
	_solid(_box(-0.8, 0.28, 1.6, 0.42, 0.16), CORAL)
	for i in 5:
		_stroke([Vector2(-0.56 + i * 0.28, 0.38), Vector2(-0.56 + i * 0.28, 0.6)], 0.05, CORAL.darkened(0.25), 0.0)

func _draw_sun_hat() -> void:
	_solid(_oval(0, 0.36, 0.98, 0.36), Color("e8c060"))
	var dome := _soft([Vector2(-0.52, 0.3), Vector2(-0.46, -0.3), Vector2(0, -0.6), Vector2(0.46, -0.3), Vector2(0.52, 0.3), Vector2(0, 0.42)])
	_solid(dome, Color("f3d27a"))
	_on(_box(-1, 0.0, 2, 0.24, 0.01), dome, CORAL)

func _draw_chef_hat() -> void:
	for spot in [Vector2(-0.46, -0.34), Vector2(0.46, -0.34), Vector2(0, -0.52)]:
		_solid(_oval(spot.x, spot.y, 0.42), CREAM)
	_flat(_oval(0, -0.2, 0.5, 0.36), CREAM)
	_solid(_box(-0.54, 0.02, 1.08, 0.7, 0.08), CREAM)
	_stroke([Vector2(-0.4, 0.5), Vector2(0.4, 0.5)], 0.06, CORAL, 0.0)

# --- Charms ---------------------------------------------------------------------------

func _coin() -> void:
	_solid(_oval(0.09, 0.07, 0.8), BRASS.darkened(0.3))
	_solid(_oval(-0.05, -0.05, 0.8), BRASS, 0.08, 0.0)
	_flat(_oval(-0.05, -0.05, 0.62), BRASS.darkened(0.2))
	_flat(_oval(-0.02, -0.02, 0.59), BRASS.lightened(0.25))

func _draw_lucky_coin() -> void:
	_coin()
	_stroke([Vector2(-0.03, 0.05), Vector2(0.14, 0.42)], 0.09, Color("3f9a4c"), 0.05)
	for i in 4:
		var a := PI / 4 + i * PI / 2
		_solid(HudArt.moved(HudArt.heart(), Vector2(-0.05, -0.08) + Vector2.from_angle(a) * 0.24, 0.46, a + PI / 2), Color("5fbf4a"), 0.05, 0.0)
	_shine(-0.52, -0.46, 0.09)

func _draw_spare_spring() -> void:
	for i in 4:
		_stroke([Vector2(0.44, -0.44 + i * 0.32), Vector2(-0.44, -0.3 + i * 0.32)], 0.13, Color("7f93ad"))
	for i in 5:
		_stroke([Vector2(-0.46, -0.62 + i * 0.32), Vector2(0.46, -0.44 + i * 0.32)], 0.18, STEEL)
		_stroke([Vector2(-0.38, -0.65 + i * 0.32), Vector2(-0.02, -0.575 + i * 0.32)], 0.05, Color.WHITE, 0.0)
	_solid(_box(-0.56, -0.92, 1.12, 0.22), CORAL, 0.08, 0.06)
	_solid(_box(-0.56, 0.74, 1.12, 0.22), CORAL, 0.08, 0.06)

func _draw_ruby_gear() -> void:
	var cog := PackedVector2Array()
	for i in 8:
		for k in [[-0.27, 0.66], [-0.17, 0.92], [0.17, 0.92], [0.27, 0.66]]:
			cog.append(Vector2.from_angle(TAU * i / 8.0 + k[0]) * k[1])
	_solid(cog, Color("f0a63a"))
	_flat(_oval(0, 0, 0.55), Color("b8702c"))
	var gem := PackedVector2Array()
	for i in 6:
		gem.append(Vector2.from_angle(TAU * i / 6.0 - PI / 2) * 0.42)
	_solid(gem, RUBY, 0.07, 0.0)
	_flat(PackedVector2Array([gem[4], gem[5], gem[0], Vector2.ZERO]), Color("ff8a9a"))
	_flat(PackedVector2Array([gem[2], gem[3], Vector2.ZERO]), Color("c4214a"))
	_shine(-0.13, -0.18, 0.07)

func _draw_tiny_top() -> void:
	_stroke([Vector2(0, -0.86), Vector2(0, -0.4)], 0.16, Color("e8a04c"))
	_solid(_oval(0, -0.84, 0.17, 0.12), CORAL, 0.08, 0.05)
	var body := _soft([Vector2(-0.8, -0.22), Vector2(-0.4, -0.46), Vector2(0.4, -0.46), Vector2(0.8, -0.22), Vector2(0.46, 0.34), Vector2(0.06, 0.86), Vector2(-0.06, 0.86), Vector2(-0.46, 0.34)])
	_solid(body, Color("37b8e8"))
	_on(_box(-1, -0.2, 2, 0.18, 0.01), body, CREAM)
	_on(_box(-1, 0.1, 2, 0.18, 0.01), body, BRASS)
	_on(_box(-1, 0.44, 2, 0.6, 0.01), body, CORAL)
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.56, 0.68), Vector2(side * 0.8, 0.44)], 0.07, CREAM, 0.05)

func _draw_loaded_die() -> void:
	var top := PackedVector2Array([Vector2(0, -0.88), Vector2(0.78, -0.46), Vector2(0, -0.02), Vector2(-0.78, -0.46)])
	var left := PackedVector2Array([Vector2(-0.78, -0.46), Vector2(0, -0.02), Vector2(0, 0.9), Vector2(-0.78, 0.44)])
	var right := PackedVector2Array([Vector2(0, -0.02), Vector2(0.78, -0.46), Vector2(0.78, 0.44), Vector2(0, 0.9)])
	_flat(HudArt.grown(PackedVector2Array([top[0], top[1], right[2], right[3], left[3], top[3]]), 0.12), INK)
	_flat(HudArt.grown(top, -0.03), Color.WHITE)
	_flat(HudArt.grown(left, -0.03), Color("ffd9cf"))
	_flat(HudArt.grown(right, -0.03), Color("e8a8b4"))
	for i in 6:       # the six is on top, naturally
		var p := Vector2(-0.25 + (i % 3) * 0.25, -0.15 + floorf(i / 3.0) * 0.3)
		_flat(_oval((p.x - p.y) * 1.1, -0.45 + (p.x + p.y) * 0.6, 0.11, 0.07), RUBY)
	_flat(_oval(-0.39, 0.22, 0.12, 0.15), INK)
	for p in [Vector2(0.22, 0.52), Vector2(0.56, -0.06)]:
		_flat(_oval(p.x, p.y, 0.09, 0.12), INK)

func _draw_marble_heart() -> void:
	var heart := HudArt.moved(HudArt.heart(), Vector2(0, -0.04), 1.75)
	_solid(heart, Color("8fd8e8"))
	_on(_soft([Vector2(-0.9, 0.1), Vector2(-0.2, -0.16), Vector2(0.3, 0.12), Vector2(0.9, -0.34), Vector2(0.9, -0.08), Vector2(0.3, 0.36), Vector2(-0.2, 0.08), Vector2(-0.9, 0.36)]), heart, Color("ff7eb0"))
	_on(_soft([Vector2(-0.6, 0.42), Vector2(0, 0.28), Vector2(0.6, 0.4), Vector2(0.1, 0.48)]), heart, CREAM)
	_shine(-0.44, -0.42, 0.16)

func _draw_trusty_towel() -> void:
	for i in 3:      # folded, with fringes
		_stroke([Vector2(-0.5 + i * 0.5, 0.62), Vector2(-0.5 + i * 0.5, 0.86)], 0.1, CREAM, 0.06)
	_solid(_box(-0.8, -0.66, 1.6, 1.34, 0.16), Color("5cc7d6"))
	for y: float in [0.2, 0.42]:
		_flat(_box(-0.8, y, 1.6, 0.11, 0.01), CREAM)
	_solid(_box(-0.8, -0.7, 1.6, 0.36, 0.17), Color("8fe0ea"), 0.07, 0.06)
	_shine(-0.52, -0.54, 0.1)

func _draw_market_leek() -> void:
	var t := Transform2D(0.62, Vector2.ZERO)
	for p in [[-0.36, -0.94, 0.0], [0.4, -0.9, 0.0], [0.02, -1.08, 0.06]]:
		_solid(t * _soft([Vector2(-0.12 + p[2], -0.1), Vector2(p[0] - 0.14, -0.66), Vector2(p[0], p[1]), Vector2(p[0] + 0.12, -0.6), Vector2(0.12, -0.1)]), Color("4fae5a") if p[2] == 0.0 else Color("6fc65f"), 0.07, 0.04)
	var stalk := t * _box(-0.17, -0.3, 0.34, 1.1, 0.1)
	_solid(stalk, Color("f4f8e4"))
	_on(t * _box(-0.3, -0.4, 0.6, 0.4, 0.01), stalk, Color("a9dc8a"))
	for x: float in [-0.12, 0.0, 0.12]:
		_stroke([t * Vector2(x, 0.82), t * Vector2(x * 1.6, 0.98)], 0.05, CREAM, 0.04)
	_solid(t * _box(-0.22, 0.24, 0.44, 0.13, 0.03), CORAL, 0.05, 0.0)

# --- Gadgets --------------------------------------------------------------------------

func _draw_whirl() -> void:
	for turn in 2:      # two arrows chasing each other
		var sweep := PackedVector2Array()
		for i in 15:
			sweep.append(Vector2.from_angle(i * 0.145) * 0.88)
		sweep.append(Vector2.from_angle(2.03) * 1.06)
		sweep.append(Vector2.from_angle(2.62) * 0.66)
		sweep.append(Vector2.from_angle(2.03) * 0.34)
		for i in range(14, 0, -1):
			sweep.append(Vector2.from_angle(i * 0.145) * (0.88 - 0.028 * i))
		_solid(Transform2D(turn * PI + 0.5, Vector2.ZERO) * sweep, CREAM, 0.08, 0.05)
	_solid(HudArt.wavy(Vector2.ZERO, 0.36, 5, 0.5, true), CORAL, 0.08, 0.0)

func _draw_leap() -> void:
	for i in 3:
		_stroke([Vector2(-0.36, 0.24 + i * 0.25), Vector2(0.36, 0.34 + i * 0.25)], 0.14, STEEL)
	_solid(PackedVector2Array([Vector2(0, -0.92), Vector2(0.66, -0.26), Vector2(0.27, -0.26), Vector2(0.27, 0.14), Vector2(-0.27, 0.14), Vector2(-0.27, -0.26), Vector2(-0.66, -0.26)]), CREAM)
	for side: float in [-1.0, 1.0]:
		_stroke([Vector2(side * 0.7, 0.2), Vector2(side * 0.7, 0.6)], 0.08, CREAM, 0.06)

func _draw_bomb() -> void:
	_wind_key(Vector2(-0.6, 0.72), 0.5, deg_to_rad(-135), BRASS)
	_solid(_oval(0.02, 0.2, 0.62), Color("5a5f8c"))
	_solid(Transform2D(0.6, Vector2(0.36, -0.36)) * _box(-0.2, -0.13, 0.4, 0.24, 0.04), Color("8f96c4"), 0.08, 0.05)
	_stroke([Vector2(0.42, -0.46), Vector2(0.5, -0.66), Vector2(0.66, -0.68)], 0.08, CREAM, 0.06)
	_spark(Vector2(0.72, -0.7), 0.28)
	_shine(-0.24, -0.04, 0.14)

func _draw_music_box() -> void:
	_solid(_box(-0.72, 0.16, 1.3, 0.68), WOOD)
	_flat(_box(-0.6, 0.42, 1.06, 0.14, 0.03), BRASS)
	_solid(_box(-0.8, 0.04, 1.46, 0.2), Color("d98a55"), 0.08, 0.05)
	_stroke([Vector2(0.66, 0.52), Vector2(0.88, 0.52), Vector2(0.88, 0.24)], 0.09, STEEL, 0.06)
	_stroke([Vector2(-0.26, -0.18), Vector2(-0.26, -0.78), Vector2(0.36, -0.88), Vector2(0.36, -0.3)], 0.13, CREAM)
	_solid(_oval(-0.38, -0.18, 0.19, 0.15), CREAM, 0.08, 0.05)
	_solid(_oval(0.24, -0.28, 0.19, 0.15), CREAM, 0.08, 0.05)

func _draw_overwind() -> void:
	_wind_key(Vector2(-0.12, -0.3), 0.92, 0.0, CREAM)
	_solid(PackedVector2Array([Vector2(0.56, -0.12), Vector2(0.22, 0.44), Vector2(0.46, 0.44), Vector2(0.3, 0.94), Vector2(0.86, 0.28), Vector2(0.6, 0.28), Vector2(0.84, -0.12)]), BRASS, 0.08, 0.05)

func _draw_bubble() -> void:
	_solid(_oval(-0.08, 0.06, 0.72), Color("5cc7d6"), 0.08, 0.0)
	_flat(_oval(-0.03, 0.12, 0.6), Color("a8f0ee"))
	_flat(_oval(0.03, 0.16, 0.48), Color("d8fbf4"))
	_stroke([Vector2(-0.52, 0.0), Vector2(-0.4, -0.28), Vector2(-0.18, -0.42)], 0.12, Color.WHITE, 0.0)
	_solid(_oval(0.66, -0.58, 0.22), Color("d8fbf4"), 0.07, 0.06)
	_solid(_oval(0.76, 0.66, 0.14), Color("d8fbf4"), 0.07, 0.04)

# --- Consumables ----------------------------------------------------------------------

func _draw_oil_can() -> void:
	_stroke([Vector2(-0.5, 0.0), Vector2(-0.88, 0.1), Vector2(-0.84, 0.5), Vector2(-0.5, 0.6)], 0.11, STEEL)
	_stroke([Vector2(0.02, -0.3), Vector2(0.34, -0.56), Vector2(0.72, -0.62)], 0.13, STEEL)
	var can := PackedVector2Array([Vector2(-0.16, -0.46), Vector2(0.18, -0.46), Vector2(0.56, 0.3), Vector2(0.56, 0.8), Vector2(-0.56, 0.8), Vector2(-0.56, 0.3)])
	_solid(can, CORAL)
	_on(_box(-1, 0.3, 2, 0.16, 0.01), can, CREAM)
	_solid(_oval(0.01, -0.5, 0.22, 0.12), BRASS, 0.07, 0.04)
	_solid(_soft([Vector2(0.78, -0.42), Vector2(0.92, -0.08), Vector2(0.78, 0.04), Vector2(0.64, -0.08)]), BRASS, 0.07, 0.04)
	_flat(_oval(-0.22, 0.04, 0.07, 0.16), Color(1, 1, 1, 0.65))

func _draw_firecracker() -> void:
	var t := Transform2D(0.55, Vector2(-0.12, 0.14))
	_stroke([t * Vector2(0, -0.6), t * Vector2(0.02, -0.86), Vector2(0.6, -0.72)], 0.08, CREAM, 0.06)
	var stick := t * _box(-0.32, -0.62, 0.64, 1.36)
	_solid(stick, Color("f2473f"))
	_on(t * _box(-0.5, -0.3, 1.0, 0.5, 0.01), stick, BRASS)
	_flat(HudArt.wavy(t * Vector2(0, -0.05), 0.2, 5, 0.5, true), Color("f2473f"))
	_on(t * _box(-0.5, 0.45, 1.0, 0.1, 0.01), stick, CREAM)
	_spark(Vector2(0.62, -0.66), 0.32)

func _draw_candy() -> void:
	for side: float in [-1.0, 1.0]:
		_solid(Transform2D(-0.35, Vector2.ZERO) * PackedVector2Array([Vector2(side * 0.36, 0.0), Vector2(side * 0.92, -0.42), Vector2(side * 0.8, -0.1),
			Vector2(side * 0.98, 0.06), Vector2(side * 0.78, 0.18), Vector2(side * 0.86, 0.44)]), Color("c8f08a"))
	var ball := _oval(0, 0, 0.54)
	_solid(ball, Color("6fd048"))
	for i in 3:
		_on(HudArt.moved(PackedVector2Array([Vector2(-0.07, -0.8), Vector2(0.12, -0.8), Vector2(0.02, 0), Vector2(0.12, 0.8), Vector2(-0.07, 0.8), Vector2(-0.17, 0)]), Vector2(-0.34 + i * 0.36, 0), 1.0, 0.3), ball, CREAM)
	_shine(-0.22, -0.26, 0.12)

func _draw_spare_key() -> void:
	_wind_key(Vector2(-0.22, -0.34), 0.98, -0.5, Color("4fb0f0"))

func _draw_gold() -> void:
	_coin()
	_solid(PackedVector2Array([Vector2(-0.42, 0.24), Vector2(-0.48, -0.3), Vector2(-0.24, -0.08), Vector2(-0.05, -0.42), Vector2(0.14, -0.08), Vector2(0.38, -0.3), Vector2(0.32, 0.24)]), Color("f08a2c"), 0.05, 0.05)
	_shine(-0.52, -0.46, 0.09)

## An Ultra Gem: a fat cut stone with a bright table.
func _draw_gem() -> void:
	var edge := PackedVector2Array([Vector2(-0.52, -0.62), Vector2(0.52, -0.62), Vector2(0.92, -0.14), Vector2(0, 0.88), Vector2(-0.92, -0.14)])
	_solid(edge, Color("2fd0c8"), 0.1, 0.0)
	_flat(PackedVector2Array([Vector2(-0.52, -0.62), Vector2(0, -0.62), Vector2(-0.34, -0.14), Vector2(-0.92, -0.14)]), Color("8ff5ea"))
	_flat(PackedVector2Array([Vector2(0, -0.62), Vector2(0.34, -0.14), Vector2(-0.34, -0.14)]), Color("d6fffa"))
	_flat(PackedVector2Array([Vector2(0.52, -0.62), Vector2(0.92, -0.14), Vector2(0.34, -0.14), Vector2(0, -0.62)]), Color("52e2d8"))
	_flat(PackedVector2Array([Vector2(-0.92, -0.14), Vector2(-0.34, -0.14), Vector2(0, 0.88)]), Color("45d6dc"))
	_flat(PackedVector2Array([Vector2(0.92, -0.14), Vector2(0, 0.88), Vector2(0.34, -0.14)]), Color("7a5fe0"))
	_flat(PackedVector2Array([Vector2(-0.34, -0.14), Vector2(0.34, -0.14), Vector2(0, 0.88)]), Color("3aa9ea"))
	_shine(-0.44, -0.4, 0.1)

func _draw_weapon() -> void:      # until its model has been photographed
	var t := Transform2D(PI / 4, Vector2(0.02, -0.02))
	_solid(t * PackedVector2Array([Vector2(-0.14, 0.34), Vector2(-0.14, -0.78), Vector2(0, -0.98), Vector2(0.14, -0.78), Vector2(0.14, 0.34)]), STEEL)
	_solid(t * _box(-0.09, 0.42, 0.18, 0.46), WOOD)
	_solid(t * _box(-0.36, 0.28, 0.72, 0.18), BRASS)

func _draw_unknown() -> void:
	_solid(_box(-0.6, -0.6, 1.2, 1.2, 0.2), Color("c9b79a"))
	_stroke([Vector2(-0.6, 0), Vector2(0.6, 0)], 0.16, CREAM)
	_stroke([Vector2(0, -0.6), Vector2(0, 0.6)], 0.16, CREAM)
