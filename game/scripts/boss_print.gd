class_name BossPrint
extends Node3D
## Ink on the floor, for as long as it takes to dry. It never hurts: it shows where something has just
## come down. `strokes` are shapes as in FoeMark: [shape, where, yaw, a, b].

const DRY := 0.9

var _strokes: Array = []
var _wait := 0.0
var _paint := Toy.flat(Color.WHITE)

func _init(strokes: Array, wait: float) -> void:
	_strokes = strokes
	_wait = wait

func _ready() -> void:
	visible = _wait <= 0.0
	for s in _strokes:
		var node := HauntedKit.put(self, HauntedKit.once("lb_dot", _dot) if s[0] == "circle" else HauntedKit.once("lb_dash", _dash), _paint, s[1] * Vector3(1, 0, 1) + Vector3.UP * 0.065, false)
		node.rotation.y = s[2] if s[0] == "lane" else randf() * TAU
		node.scale = Vector3(s[3], 1, s[3]) if s[0] == "circle" else Vector3(s[4], 1, s[3])
	var tw := create_tween()
	if _wait > 0.0:
		tw.tween_interval(_wait)
		tw.tween_callback(set_visible.bind(true))
	tw.tween_interval(DRY * 0.5)
	tw.tween_method(func(a: float): _paint.set_shader_parameter("tint", Color(1, 1, 1, a)), 1.0, 0.0, DRY * 0.5)
	tw.tween_callback(queue_free)

## A splash with uneven edges, 1 m in radius.
static func _dot() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := func(i: int) -> Vector3: return BossBits.toward(TAU * i / 30.0) * (0.86 + 0.1 * sin(i * 2.1) + 0.06 * sin(i * 5.3))
	for i in 30:
		FoeMark.quad(st, Vector3.ZERO, rim.call(i) * 0.5, rim.call(i + 1) * 0.5, rim.call(i + 1) * 0.5, Color(BossPaper.DRYING, 0.85))
		FoeMark.quad(st, rim.call(i) * 0.5, rim.call(i), rim.call(i + 1) * 0.5, rim.call(i + 1), Color(BossPaper.DRYING, 0.85))
	for i in 5:
		var a := BossBits.toward(i * 1.31) * (1.0 + 0.08 * (i % 2))
		for k in 8:
			FoeMark.quad(st, a, a + BossBits.toward(k * TAU / 8.0) * 0.08, a + BossBits.toward((k + 1) * TAU / 8.0) * 0.08, a, Color(BossPaper.DRYING, 0.85))
	return st.commit()

## A brush stroke from 0 to 1 along +Z, 1 m wide.
static func _dash() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var x := (k - 3.5) / 7.0
		var from := 0.02 + 0.02 * absf(sin(k * 2.3))
		var to := 0.97 - 0.05 * absf(sin(k * 3.7))
		for i in 12:
			FoeMark.quad(st, Vector3(x, 0, lerpf(from, to, i / 12.0)), Vector3(x + 0.145, 0, lerpf(from, to, i / 12.0)), Vector3(x, 0, lerpf(from, to, (i + 1) / 12.0)), Vector3(x + 0.145, 0, lerpf(from, to, (i + 1) / 12.0)), Color(BossPaper.DRYING.lightened(0.1 * (k % 2)), 0.85))
	return st.commit()

func clear() -> void:
	queue_free()
