class_name PointerArt
extends Node2D
## Draws the mouse pointer. The point it points with is always at (0, 0).

const LINE := 2.8
const GLOVE_TURN := -0.3

var kind := ""
var tint := Color.WHITE
var squash := Vector2.ONE

func show_kind(what: String, color: Color) -> void:
	if what != kind or color != tint:
		kind = what
		tint = color
		queue_redraw()

func _draw() -> void:
	match kind:
		"arrow": _arrow()
		"hand": _pointing()
		"palm": _palm()
		"fist": _fist()
		"aim": _ring(14.0, true)
		"calm": _ring(15.0, false)

# --- Menus ---------------------------------------------------------------------------

## An arrow head with a wind-up key for a tail.
func _arrow() -> void:
	var along := Vector2.from_angle(deg_to_rad(67.5))
	var side := along.orthogonal()
	var head := PackedVector2Array([Vector2(1.6, 3.8), Vector2(1.6, 28.5), along * 22.0, Vector2(21.4, 20.6)])
	var key := [_capsule(along * 18.0, along * 36.0, 2.6)]
	for s: float in [-1.0, 1.0]:
		key.append(HudArt.moved(HudArt.ellipse(Vector2.ZERO, 6.2, 4.9, 24), along * 38.0 + side * s * 6.2, 1.0, side.angle()))
	_solid(key, UiKit.GOLD)
	for s: float in [-1.0, 1.0]:
		HudArt.disc(get_canvas_item(), along * 38.0 + side * s * 6.8, 2.1, UiKit.INK)
	head = HudArt.grown(head, 1.2)
	_solid([head], UiKit.CREAM)
	# The shaded half makes it a solid piece of wood.
	HudArt.fill_inside(get_canvas_item(), head, PackedVector2Array([Vector2.ZERO, along * 44.0, Vector2(44, 22), Vector2(30, 0)]), UiKit.CORAL)

func _pointing() -> void:
	draw_set_transform(Vector2.ZERO, GLOVE_TURN)
	_cuff(Vector2(8, 34), 9.5)
	_solid([_capsule(Vector2(0.5, 5), Vector2(0.5, 22), 4.4), _capsule(Vector2(8.5, 15.5), Vector2(8.5, 22), 4.2), _capsule(Vector2(15.5, 17.5), Vector2(15, 23), 4.0),
		_capsule(Vector2(-6.5, 19.5), Vector2(1, 27), 3.8), HudArt.rounded(Rect2(-3.6, 18, 22.8, 13.5), 6.0)], UiKit.CREAM)
	for x: float in [4.7, 12.0]:
		draw_line(Vector2(x, 17), Vector2(x, 23), UiKit.INK, 1.7, true)

func _palm() -> void:
	_cuff(Vector2(0, 17), 9.0)
	_solid([_capsule(Vector2(-7.5, -10), Vector2(-5.5, 2), 3.7), _capsule(Vector2(0, -13.5), Vector2(0, 2), 3.9), _capsule(Vector2(7.5, -10), Vector2(5.5, 2), 3.7),
		_capsule(Vector2(-14, -0.5), Vector2(-5, 7), 3.7), HudArt.rounded(Rect2(-9.4, -3, 18.8, 17), 7.0)], UiKit.CREAM)
	HudArt.disc(get_canvas_item(), Vector2(0, 5), 3.4, UiKit.CORAL)

func _fist() -> void:
	_cuff(Vector2(0, 15), 9.0)
	_solid([_capsule(Vector2(-7.5, -4), Vector2(-7, 3), 4.2), _capsule(Vector2(0, -5.5), Vector2(0, 3), 4.4), _capsule(Vector2(7.5, -4), Vector2(7, 3), 4.2),
		HudArt.rounded(Rect2(-11.2, -3, 22.4, 15), 6.5)], UiKit.CREAM)
	for x: float in [-3.8, 3.8]:
		draw_line(Vector2(x, -4), Vector2(x, 2.5), UiKit.INK, 1.7, true)
	_solid([_capsule(Vector2(-8.5, 6.5), Vector2(2.5, 6.5), 2.7)], UiKit.CREAM, 1.7, 0.0)

func _cuff(at: Vector2, wide: float) -> void:
	_solid([HudArt.rounded(Rect2(at - Vector2(wide, 4), Vector2(wide * 2.0, 8)), 3.5)], UiKit.CORAL)

# --- Aiming --------------------------------------------------------------------------

## Cream between two ink lines, so it shows on snow and in the dark. Four darts in your colour
## when your weapon shoots at it.
func _ring(radius: float, darts: bool) -> void:
	var ci := get_canvas_item()
	if darts:
		for i in 4:
			var out := Vector2.from_angle(TAU * i / 4.0)
			var wide := out.orthogonal() * 5.0
			_solid([PackedVector2Array([out * (radius + 1.5), out * (radius + 10.0) + wide, out * (radius + 10.0) - wide])], tint, 2.4, 0.0)
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, UiKit.INK, 9.0, true)
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, UiKit.CREAM, 4.4, true)
	if not darts:
		for i in 4:
			var middle := TAU * i / 4.0
			draw_arc(Vector2.ZERO, radius, middle - 0.2, middle + 0.2, 8, tint, 4.4, true)
	HudArt.disc(ci, Vector2.ZERO, 5.8, UiKit.INK)
	HudArt.disc(ci, Vector2.ZERO, 3.6, UiKit.CORAL)

# --- Brushes -------------------------------------------------------------------------

func _capsule(from: Vector2, to: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var turn := (to - from).angle()
	for i in 12:
		out.append(to + Vector2.from_angle(turn - PI / 2.0 + PI * i / 11.0) * r)
	for i in 12:
		out.append(from + Vector2.from_angle(turn + PI / 2.0 + PI * i / 11.0) * r)
	return out

## Several shapes glued into one piece with a single ink outline, thicker below.
func _solid(parts: Array, color: Color, line := LINE, depth := 1.6) -> void:
	var ci := get_canvas_item()
	for part: PackedVector2Array in parts:
		var edge := HudArt.grown(part, line)
		HudArt.fill(ci, HudArt.moved(edge, Vector2(0, depth)), UiKit.INK)
		HudArt.fill(ci, edge, UiKit.INK)
	for part: PackedVector2Array in parts:
		HudArt.fill(ci, part, color)
