class_name LobbySketch
## Draws the icon art freely turned and stretched, many times a frame. The triangles are worked out once.

static var _meshes := {}

## `art` as in HudIconArt. It is 2 units wide, so `size` is half its width on screen.
static func put(on: CanvasItem, art: String, at: Vector2, size: float, turn := 0.0, stretch := Vector2.ONE, tint := Color.WHITE) -> void:
	if absf(stretch.x) < 0.03 or absf(stretch.y) < 0.03:
		return
	var mesh := _mesh(art)
	on.draw_set_transform_matrix(Transform2D(turn, stretch * size, 0.0, at))
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), mesh[0], mesh[1], mesh[2] if tint == Color.WHITE else _tinted(mesh[2], tint))
	on.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _tinted(colors: PackedColorArray, tint: Color) -> PackedColorArray:
	var out := colors.duplicate()
	for i in out.size():
		out[i] *= tint
	return out

static func _mesh(art: String) -> Array:
	if not _meshes.has(art):
		var corners := PackedInt32Array()
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for part in HudIconArt.parts(art):
			for corner in Geometry2D.triangulate_polygon(part[0]):
				corners.append(corner + points.size())
			points.append_array(part[0])
			for i in part[0].size():
				colors.append(part[1])
		_meshes[art] = [corners, points, colors]
	return _meshes[art]

## A dashed line along a path, like thread on felt.
static func thread(on: CanvasItem, path: PackedVector2Array, color: Color, width := 4.0, stitch := 11.0, gap := 7.0) -> void:
	var left := stitch
	var sewing := true
	for i in path.size() - 1:
		var from := path[i]
		var to := path[i + 1]
		var far := from.distance_to(to)
		while far > 0.01:
			var step := minf(left, far)
			var next := from.move_toward(to, step)
			if sewing:
				on.draw_line(from, next, color, width, true)
			from = next
			far -= step
			left -= step
			if left <= 0.01:
				sewing = not sewing
				left = stitch if sewing else gap

## The point `part` of the way along a path.
static func along(path: PackedVector2Array, part: float) -> Vector2:
	var whole := 0.0
	for i in path.size() - 1:
		whole += path[i].distance_to(path[i + 1])
	var left := whole * clampf(part, 0.0, 1.0)
	for i in path.size() - 1:
		var far := path[i].distance_to(path[i + 1])
		if left <= far and far > 0.0:
			return path[i].lerp(path[i + 1], left / far)
		left -= far
	return path[-1]
