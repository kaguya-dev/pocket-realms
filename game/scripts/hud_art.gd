class_name HudArt
## Shapes and brush strokes shared by the in-mission interface. Everything draws straight to
## a canvas item, so controls and style boxes can use the same helpers.

const TIN := Color("356f8c")
const PLUM := Color("6b3f72")
const RED := Color("ff4d5e")

# --- Shapes ---------------------------------------------------------------------------

static func ellipse(center: Vector2, rx: float, ry: float, steps := 32) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps:
		out.append(center + Vector2.from_angle(TAU * i / steps) * Vector2(rx, ry))
	return out

static func rounded(rect: Rect2, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	radius = minf(radius, minf(rect.size.x, rect.size.y) * 0.499)
	var inner := rect.grow(-radius)
	var corners := [inner.end, Vector2(inner.position.x, inner.end.y), inner.position, Vector2(inner.end.x, inner.position.y)]
	for c in 4:
		for i in 7:
			out.append(corners[c] + Vector2.from_angle((c + i / 6.0) * PI / 2.0) * radius)
	return out

## A star (sharp) or flower (soft) edge: the radius swings between `inner` and 1.
static func wavy(center: Vector2, radius: float, points: int, inner: float, sharp: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var steps := points * (2 if sharp else 10)
	for i in steps:
		var swing := (1.0 if i % 2 == 0 else 0.0) if sharp else absf(cos(PI * i / 10.0))
		out.append(center + Vector2.from_angle(TAU * i / steps - PI / 2.0) * radius * lerpf(inner, 1.0, swing))
	return out

static func heart() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 40:
		var t := TAU * i / 40.0
		out.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) / 34.0)
	return out

static func moved(points: PackedVector2Array, at: Vector2, scale := 1.0, turn := 0.0) -> PackedVector2Array:
	return Transform2D(turn, Vector2.ONE * scale, 0.0, at) * points

static func grown(points: PackedVector2Array, by: float) -> PackedVector2Array:
	# The clipper rounds small numbers, so shapes are blown up while it works.
	var out := Geometry2D.offset_polygon(moved(points, Vector2.ZERO, 100.0), by * 100.0, Geometry2D.JOIN_ROUND)
	return moved(out[0], Vector2.ZERO, 0.01) if out else points

## A pie slice, starting at the top and running clockwise.
static func pie(center: Vector2, radius: float, part: float) -> PackedVector2Array:
	var out := PackedVector2Array([center])
	var steps := maxi(2, ceili(40 * part))
	for i in steps + 1:
		out.append(center + Vector2.from_angle(-PI / 2 + TAU * minf(part, 0.999) * i / steps) * radius)
	return out

# --- Brushes --------------------------------------------------------------------------

## Shapes with no area, such as a clock that has just run out, are skipped.
static func fill(ci: RID, points: PackedVector2Array, color: Color) -> void:
	var corners := Geometry2D.triangulate_polygon(points)
	if corners:
		RenderingServer.canvas_item_add_triangle_array(ci, corners, points, PackedColorArray([color]))

static func disc(ci: RID, at: Vector2, radius: float, color: Color) -> void:
	fill(ci, ellipse(at, radius, radius, 28), color)

## Only the part of `points` that lies inside `area`.
static func fill_inside(ci: RID, points: PackedVector2Array, area: PackedVector2Array, color: Color) -> void:
	for part in Geometry2D.intersect_polygons(points, area):
		fill(ci, part, color)

## An enamel badge: ink edge with a thick bottom, a light rim and a flat face.
static func enamel(ci: RID, points: PackedVector2Array, color: Color, line := 4.0, depth := 4.0) -> void:
	var edge := grown(points, line)
	fill(ci, moved(edge, Vector2(0, depth)), UiKit.INK)
	fill(ci, edge, UiKit.INK)
	fill(ci, points, color.lightened(0.38))
	fill(ci, grown(points, -line * 0.6), color)

static func rivet(ci: RID, at: Vector2, r := 3.5) -> void:
	disc(ci, at, r + 1.5, UiKit.INK)
	disc(ci, at, r, Color("d8e4ea"))
	disc(ci, at + Vector2(-r, -r) * 0.25, r * 0.4, Color.WHITE)

## Lettering with an ink outline, centred on `at`.
static func text(node: CanvasItem, words: String, at: Vector2, size: int, color := UiKit.CREAM, outline := true) -> void:
	var font := UiKit.title_font()
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := at + Vector2(-width / 2.0, (font.get_ascent(size) - font.get_descent(size)) / 2.0)
	if outline:
		node.draw_string_outline(font, pos, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.4), UiKit.INK)
	node.draw_string(font, pos, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

## A player's name. Never translated, even if somebody is called "Map".
static func name_sign(words: String, size: int, color: Color) -> Label:
	var label := UiKit.sign_text(words, size, color)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label

## A quick bounce around the control's middle.
static func bounce(node: Control, from := 1.3) -> void:
	node.pivot_offset = node.size / 2.0
	node.scale = Vector2.ONE * from
	node.create_tween().tween_property(node, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

static func panel(kind: HudPlate.Kind, color: Color, pad := Vector2(16, 8)) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", HudPlate.new(kind, color, pad))
	return p
