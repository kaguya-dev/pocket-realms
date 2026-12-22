class_name HeartRow
extends Control
## Health as hearts. Each heart is worth 20 health and drains from right to left.

const PER_HEART := 20.0
var value := 100.0
var heart := 34.0
var _shown := 100.0
var _pulse := 0.0
var _shape: PackedVector2Array

func _init(heart_size := 34.0) -> void:
	heart = heart_size
	custom_minimum_size = Vector2(heart * 1.12 * 5, heart * 1.15)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 40:
		var t := TAU * i / 40.0
		_shape.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) / 34.0)

func _process(delta: float) -> void:
	if value < _shown - 1.0:
		_pulse = 1.0
	_pulse = move_toward(_pulse, 0.0, delta * 2.5)
	_shown = move_toward(_shown, value, delta * 60.0)
	queue_redraw()

func _draw() -> void:
	for i in 5:
		var fill := clampf(_shown / PER_HEART - i, 0.0, 1.0)
		var center := Vector2((i + 0.5) * heart * 1.12, heart * 0.56)
		center.y += sin(_pulse * 18.0 + i) * _pulse * heart * 0.15
		var low := _shown <= 40.0 and fill > 0.0
		var s := heart * (1.0 + _pulse * 0.15 + (sin(Time.get_ticks_msec() * 0.012) * 0.06 if low else 0.0))
		draw_colored_polygon(_at(center + Vector2(0, heart * 0.05), s * 1.24), UiKit.INK)
		draw_colored_polygon(_at(center, s * 0.94), Color("8a5a78"))
		if fill > 0.02:
			var cut := PackedVector2Array([Vector2(-1, -1), Vector2(fill - 0.5, -1), Vector2(fill - 0.5, 1), Vector2(-1, 1)])
			for part in Geometry2D.intersect_polygons(_shape, cut):
				for p in part.size():
					part[p] = part[p] * s * 0.94 + center
				if part.size() > 2:
					draw_colored_polygon(part, Color("ff4d5e"))
		if fill > 0.3:
			draw_circle(center + Vector2(-0.22, -0.17) * s, s * 0.09, Color("ffd3d0"))

func _at(center: Vector2, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in _shape:
		out.append(p * s + center)
	return out
