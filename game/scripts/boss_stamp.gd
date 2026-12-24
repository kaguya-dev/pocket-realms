class_name BossStamp
extends Node3D
## A rubber stamp as big as a table. It shows up over its mark at the last moment, or it would hide the
## fight; it comes down and leaves a print that dries.
## Only a picture; the host decides who gets hurt.

const HIGH := 5.0
const SEEN := 0.55             ## seconds before it lands

var _wait := 1.0

func _init(wait: float) -> void:
	_wait = maxf(wait, SEEN + 0.01)

func _ready() -> void:
	var stamp := HauntedKit.put(self, HauntedKit.once("lb_stamp", _build), BossPaper.clay(), Vector3.UP * (HIGH + 3.0))
	var print_ := HauntedKit.put(self, HauntedKit.once("lb_stamped", _print), FoeMark.paint(), Vector3.UP * 0.06, false)
	stamp.scale = Vector3.ONE * 0.05
	print_.visible = false
	var tw := create_tween()
	stamp.visible = false
	tw.tween_interval(_wait - SEEN)
	tw.tween_callback(stamp.set_visible.bind(true))
	tw.tween_property(stamp, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(stamp, "position:y", HIGH, SEEN - 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(stamp, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(print_.set_visible.bind(true))
	tw.tween_property(stamp, "scale", Vector3(1.12, 0.8, 1.12), 0.06)
	tw.tween_property(stamp, "scale", Vector3.ONE, 0.12)
	tw.tween_property(stamp, "position:y", HIGH, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(stamp, "scale", Vector3.ONE * 0.05, 0.25)
	tw.tween_interval(0.5)
	tw.tween_property(print_, "scale", Vector3(0.02, 1, 0.02), 0.2)
	tw.tween_callback(queue_free)

static func _build() -> Mesh:
	var kit := HauntedKit.new().tube(2.3, 2.3, 0.22, BossPaper.WET, Vector3(0, 0.11, 0)).tube(2.45, 2.2, 0.6, BossPaper.WALNUT, Vector3(0, 0.5, 0)).tube(2.22, 2.22, 0.12, BossPaper.BRASS, Vector3(0, 0.84, 0))
	return kit.tube(0.95, 0.36, 0.9, BossPaper.WALNUT.lightened(0.12), Vector3(0, 1.3, 0)).tube(0.36, 0.42, 0.7, BossPaper.WALNUT.lightened(0.12), Vector3(0, 2.0, 0)).ball(0.75, BossPaper.WINE, Vector3(0, 2.7, 0), Vector3(1, 0.85, 1)).mesh()

## Two rings and a clock that has gone past twelve, in wet ink.
static func _print() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ink := Color(BossPaper.DRYING, 0.85)
	for ring in [[2.1, 2.35], [1.55, 1.65]]:
		for i in 36:
			var a := BossBits.toward(TAU * i / 36.0)
			var b := BossBits.toward(TAU * (i + 1) / 36.0)
			FoeMark.quad(st, a * ring[0], b * ring[0], a * ring[1], b * ring[1], ink)
	for i in 12:
		_dash(st, BossBits.toward(TAU * i / 12.0), 1.72, 2.0, 0.13, ink)
	_dash(st, BossBits.toward(PI), 0.0, 1.35, 0.2, ink)
	_dash(st, BossBits.toward(PI * 0.62), 0.0, 0.95, 0.24, ink)
	return st.commit()

static func _dash(st: SurfaceTool, dir: Vector3, from: float, to: float, wide: float, color: Color) -> void:
	var side := dir.cross(Vector3.UP) * wide * 0.5
	FoeMark.quad(st, dir * from - side, dir * from + side, dir * to - side, dir * to + side, color)

func clear() -> void:
	queue_free()
