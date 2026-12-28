class_name LobbyGlyph
extends Control
## Small hand-drawn signs (arrows, lock, cog...). Our fonts don't have these characters.

var kind := "":
	set(value): kind = value; queue_redraw()
var color := UiKit.INK:
	set(value): color = value; queue_redraw()

func _init(what: String, size_px := 24.0, tint := UiKit.INK) -> void:
	kind = what
	color = tint
	custom_minimum_size = Vector2.ONE * size_px
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var side := minf(size.x, size.y)
	paint(self, kind, Rect2((size - Vector2.ONE * side) / 2.0, Vector2.ONE * side), color)

## Draws on any canvas item, so buttons can put a sign next to their own text.
static func paint(on: CanvasItem, what: String, box: Rect2, tint: Color) -> void:
	var at := func(x: float, y: float) -> Vector2: return box.position + Vector2(x, y) * box.size / 24.0
	var unit := box.size.x / 24.0
	var line := func(points: Array, width := 4.0) -> void:
		var out := PackedVector2Array()
		for p in points:
			out.append(at.call(p[0], p[1]))
		on.draw_polyline(out, tint, width * unit, true)
		for p in out:
			on.draw_circle(p, width * unit / 2.0, tint, true, -1, true)
	var shape := func(points: Array, fill := tint) -> void:
		var out := PackedVector2Array()
		for p in points:
			out.append(at.call(p[0], p[1]))
		on.draw_colored_polygon(out, fill)
		out.append(out[0])
		on.draw_polyline(out, fill, 1.5 * unit, true)
	var dot := func(x: float, y: float, r: float, fill := tint) -> void:
		on.draw_circle(at.call(x, y), r * unit, fill, true, -1, true)
	match what:
		"check": line.call([[4, 13], [10, 19], [20, 6]], 5.0)
		"cross": line.call([[6, 6], [18, 18]], 5.0); line.call([[18, 6], [6, 18]], 5.0)
		"plus": line.call([[12, 5], [12, 19]], 5.0); line.call([[5, 12], [19, 12]], 5.0)
		"minus": line.call([[5, 12], [19, 12]], 5.0)
		"left": shape.call([[5, 12], [17, 4], [17, 20]])
		"right": shape.call([[19, 12], [7, 4], [7, 20]])
		"up": shape.call([[12, 4], [21, 18], [3, 18]])
		"down": shape.call([[12, 20], [21, 6], [3, 6]])
		"play": shape.call([[6, 3], [21, 12], [6, 21]])
		"shield": shape.call([[3, 4], [12, 2], [21, 4], [20, 13], [12, 22], [4, 13]])
		"star":
			var points := []
			for i in 10:
				var r := 11.0 if i % 2 == 0 else 5.2
				points.append([12.0 + sin(TAU * i / 10.0) * r, 12.5 - cos(TAU * i / 10.0) * r])
			shape.call(points)
		"crown": shape.call([[2, 6], [7.5, 11], [12, 3], [16.5, 11], [22, 6], [20, 20], [4, 20]])
		"book":
			shape.call([[2, 5], [10.6, 7], [10.6, 21], [2, 19]])
			shape.call([[22, 5], [13.4, 7], [13.4, 21], [22, 19]])
		"hat":
			shape.call([[7, 4], [17, 4], [18, 16], [6, 16]])
			line.call([[3, 18], [21, 18]], 4.5)
		"bag":
			on.draw_arc(at.call(12, 8), 4.5 * unit, PI, TAU, 16, tint, 2.6 * unit, true)
			shape.call([[4, 8], [20, 8], [22, 21], [2, 21]])
		"cup":
			shape.call([[6, 2.5], [18, 2.5], [17, 10], [13.5, 14], [10.5, 14], [7, 10]])
			for side in [-1.0, 1.0]:
				on.draw_arc(at.call(12 + side * 6.5, 7), 3.4 * unit, 0, TAU, 16, tint, 2.0 * unit, true)
			line.call([[12, 13], [12, 18]], 3.0)
			shape.call([[7, 18], [17, 18], [18, 21.5], [6, 21.5]])
		"sticker":
			shape.call([[3, 4], [21, 4], [21, 14], [14, 21], [3, 21]])
			shape.call([[14.5, 14.5], [20, 14.5], [14.5, 20]], UiKit.SAND if tint.v < 0.7 else UiKit.INK)
		"map":
			shape.call([[2, 5], [8, 3], [8, 19], [2, 21]])
			shape.call([[9.5, 3], [14.5, 5], [14.5, 21], [9.5, 19]])
			shape.call([[16, 5], [22, 3], [22, 19], [16, 21]])
		"lock":
			on.draw_arc(at.call(12, 9), 5.0 * unit, PI, TAU, 16, tint, 3.2 * unit, true)
			shape.call([[4, 10], [20, 10], [20, 21], [4, 21]])
		"cog":
			for i in 4:
				var d := Vector2.from_angle(PI * i / 4.0) * 10.5
				line.call([[12 - d.x, 12 - d.y], [12 + d.x, 12 + d.y]], 4.0)
			dot.call(12, 12, 7.8)
			dot.call(12, 12, 3.2, UiKit.SAND if tint.v < 0.5 else UiKit.INK)
		"door":
			shape.call([[4, 2], [14, 2], [14, 22], [4, 22]])
			line.call([[16, 12], [22, 12]], 3.2)
			line.call([[19, 8.5], [22.4, 12], [19, 15.5]], 3.0)
			dot.call(11, 12, 1.6, UiKit.SAND)
		"pencil":
			shape.call([[3, 21], [5, 14], [16, 3], [21, 8], [10, 19]])
		"dice":
			shape.call([[4, 3], [20, 3], [21, 4], [21, 20], [20, 21], [4, 21], [3, 20], [3, 4]])
			for p in [[8, 8], [16, 16], [12, 12], [16, 8], [8, 16]]:
				dot.call(p[0], p[1], 1.9, Color.WHITE if tint.v < 0.5 else UiKit.INK)
		"wrench":
			line.call([[4.5, 20], [14, 10.5]], 4.6)
			on.draw_arc(at.call(16.4, 7.8), 4.7 * unit, 0.0, PI * 1.5, 18, tint, 3.8 * unit, true)
		"spring":
			line.call([[5, 21], [19, 17], [5, 13], [19, 9], [5, 5], [19, 2.5]], 3.6)
		"bolt": shape.call([[14, 1], [4, 13.5], [11, 13.5], [9, 23], [20, 9.5], [13, 9.5]])
		"mask":
			shape.call([[2, 5], [8, 4], [12, 6], [16, 4], [22, 5], [21, 14], [16, 18], [12, 14.5], [8, 18], [3, 14]])
			for x in [7.5, 16.5]:
				dot.call(x, 10, 2.3, UiKit.SAND if tint.v < 0.5 else UiKit.INK)
		"note":
			dot.call(6.5, 18.5, 4.0)
			dot.call(17.5, 16.5, 4.0)
			line.call([[9.3, 18], [9.3, 5], [20.3, 3], [20.3, 16]], 2.8)
		"bow":
			on.draw_arc(at.call(5, 12), 12.0 * unit, -1.15, 1.15, 24, tint, 3.2 * unit, true)
			line.call([[9.9, 1.2], [9.9, 22.8]], 1.8)
			line.call([[3, 12], [20, 12]], 2.6)
			shape.call([[23.5, 12], [17.5, 7.5], [17.5, 16.5]])
		"heart":
			dot.call(7, 8.5, 5.4)
			dot.call(17, 8.5, 5.4)
			shape.call([[2.4, 11.4], [12, 8], [21.6, 11.4], [12, 22]])
		"skull":
			dot.call(12, 9.6, 8.6)
			shape.call([[6.6, 14], [17.4, 14], [16.6, 21.6], [7.4, 21.6]])
			var hollow := UiKit.SAND if tint.v < 0.5 else UiKit.INK
			dot.call(8.5, 10.4, 2.5, hollow)
			dot.call(15.5, 10.4, 2.5, hollow)
			for x in [10.2, 13.8]:
				on.draw_line(at.call(x, 18.4), at.call(x, 21.8), hollow, 1.3 * unit, true)
		"eye", "eye_off":
			var lid := []
			for i in 12:
				var a := TAU * i / 12.0
				lid.append([12 + cos(a) * 11, 12 + sin(a) * absf(sin(a)) * 7.5])
			shape.call(lid)
			dot.call(12, 12, 4.2, UiKit.SAND if tint.v < 0.5 else UiKit.INK)
			dot.call(12, 12, 2.0)
			if what == "eye_off":
				line.call([[4, 20], [20, 4]], 3.2)
		"camera":
			shape.call([[2, 7.5], [7.5, 7.5], [9, 4], [15, 4], [16.5, 7.5], [22, 7.5], [22, 20], [2, 20]])
			dot.call(12, 13.3, 5.0, UiKit.SAND if tint.v < 0.5 else UiKit.INK)
			dot.call(12, 13.3, 2.8)
		"turn":
			on.draw_arc(at.call(12, 12), 8.0 * unit, -0.3, PI * 1.35, 28, tint, 3.8 * unit, true)
			shape.call([[2, 9], [8, 1.5], [12, 9.5]])
		"back": line.call([[14, 4], [6, 12], [14, 20]], 4.6)
		"swap":
			line.call([[4, 8], [15, 8]], 3.6)
			shape.call([[14, 3], [21.5, 8], [14, 13]])
			line.call([[20, 16], [9, 16]], 3.6)
			shape.call([[10, 11], [2.5, 16], [10, 21]])
		"hammer":
			line.call([[5, 21], [13, 10]], 4.0)
			shape.call([[8, 5], [13, 1.5], [21.5, 8.5], [17, 13.5]])
		"album":
			shape.call([[3, 3], [21, 3], [21, 21], [3, 21]])
			var hole: Color = UiKit.SAND if tint.v < 0.5 else UiKit.INK
			var points := []
			for i in 10:
				var r := 6.6 if i % 2 == 0 else 3.0
				points.append([13.0 + sin(TAU * i / 10.0) * r, 12.4 - cos(TAU * i / 10.0) * r])
			shape.call(points, hole)
			line.call([[6, 5], [6, 19]], 1.6)
		"lens":
			on.draw_arc(at.call(10, 10), 6.4 * unit, 0, TAU, 28, tint, 3.2 * unit, true)
			line.call([[15, 15], [21, 21]], 4.4)
			dot.call(8.2, 8.4, 1.4)
		"info":
			dot.call(12, 12, 11.0)
			var inside := UiKit.SAND if tint.v < 0.5 else UiKit.INK
			dot.call(12, 6.8, 2.1, inside)
			on.draw_line(at.call(12, 11), at.call(12, 18), inside, 3.6 * unit, true)
		"key":
			on.draw_arc(at.call(6.5, 8), 4.2 * unit, 0, TAU, 24, tint, 3.4 * unit, true)
			on.draw_arc(at.call(17.5, 8), 4.2 * unit, 0, TAU, 24, tint, 3.4 * unit, true)
			line.call([[12, 8], [12, 21]], 4.0)
