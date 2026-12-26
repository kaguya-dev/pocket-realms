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

## Cuts a line into short pieces, for stitches and dashes along it.
static func dashes(line: PackedVector2Array, dash: float, gap: float) -> Array:
	var out := []
	var left := dash
	var on := true
	var part := PackedVector2Array([line[0]])
	for i in line.size() - 1:
		var from := line[i]
		var far := from.distance_to(line[i + 1])
		var way := (line[i + 1] - from) / maxf(far, 0.001)
		var gone := 0.0
		while far - gone > left:
			gone += left
			if on:
				part.append(from + way * gone)
				out.append(part)
				part = PackedVector2Array()
			else:
				part = PackedVector2Array([from + way * gone])
			on = not on
			left = dash if on else gap
		left -= far - gone
		if on:
			part.append(line[i + 1])
	if on and part.size() > 1:
		out.append(part)
	return out

## Part of a ring, or nearly all of one.
static func arc(at: Vector2, radius: float, width: float, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	to = minf(to, from + TAU - 0.0005)
	var steps := maxi(3, ceili((to - from) * 6.0))
	for i in steps + 1:
		out.append(at + Vector2.from_angle(lerpf(from, to, i / float(steps))) * (radius + width / 2.0))
	for i in range(steps, -1, -1):
		out.append(at + Vector2.from_angle(lerpf(from, to, i / float(steps))) * (radius - width / 2.0))
	return out

# --- One picture, one draw call ---------------------------------------------------------
# A badge is some twenty shapes, and each one alone costs the graphics chip a trip. Between begin() and
# end() the shapes of one canvas item are collected and handed over together, in the same order.

static var _ci := RID()
static var _points := PackedVector2Array()
static var _colors := PackedColorArray()
static var _corners := PackedInt32Array()

static func begin(ci: RID) -> void:
	flush()
	_ci = ci

static func end() -> void:
	flush()
	_ci = RID()

## Before anything that isn't a fill(), such as letters or a photo, so it lands on top of what came first.
static func flush() -> void:
	if _corners:
		if _points.size() > 9000: print("DEBUG many ", _points.size(), " ", _points[0], " bad ", Array(_points).filter(func(p): return not p.is_finite()).size())
		RenderingServer.canvas_item_add_triangle_array(_ci, _corners, _points, _colors)
		_points = PackedVector2Array()
		_colors = PackedColorArray()
		_corners = PackedInt32Array()

# --- Brushes --------------------------------------------------------------------------

## Shapes with no area, such as a clock that has just run out, are skipped.
static func fill(ci: RID, points: PackedVector2Array, color: Color) -> void:
	var corners := Geometry2D.triangulate_polygon(points)
	if corners.is_empty():
		return
	if ci != _ci:
		RenderingServer.canvas_item_add_triangle_array(ci, corners, points, PackedColorArray([color]))
		return
	var from := _points.size()
	if from > 0:
		for i in corners.size():
			corners[i] += from
	_corners.append_array(corners)
	_points.append_array(points)
	var tint := PackedColorArray()
	tint.resize(points.size())
	tint.fill(color)
	_colors.append_array(tint)

## A line with round corners and ends, as a shape.
static func stroke(ci: RID, line: PackedVector2Array, width: float, color: Color) -> void:
	for part in Geometry2D.offset_polyline(moved(line, Vector2.ZERO, 100.0), width * 50.0, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		if not Geometry2D.is_polygon_clockwise(part):
			fill(ci, moved(part, Vector2.ZERO, 0.01), color)

## Short straight bars: stitches, dashes, planks. Cheap, for many of them.
static func bar(ci: RID, from: Vector2, to: Vector2, width: float, color: Color) -> void:
	var side := (to - from).normalized().orthogonal() * width / 2.0
	fill(ci, PackedVector2Array([from + side, to + side, to - side, from - side]), color)

static func stitches(ci: RID, line: PackedVector2Array, dash: float, gap: float, width: float, color: Color) -> void:
	for part: PackedVector2Array in dashes(line, dash, gap):
		for i in part.size() - 1:
			if part[i].distance_squared_to(part[i + 1]) > 0.01:
				bar(ci, part[i], part[i + 1], width, color)

static func closed(shape: PackedVector2Array) -> PackedVector2Array:
	var out := shape.duplicate()
	out.append(shape[0])
	return out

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
	flush()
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
