class_name DesertSurge
extends Node3D
## A low wall of sand that rolls along a full lane, starting here and running toward +Z.
## Only a picture; the host decides who gets hurt.

const TIME := 0.4

var _length := 1.0
var _wide := 3.0

func _init(length: float, wide: float) -> void:
	_length = length
	_wide = wide

func _ready() -> void:
	var wave := HauntedKit.put(self, HauntedKit.once("d_surge", _build), DesertKit.clay(0.06), Vector3.ZERO, false)
	wave.scale = Vector3(_wide, 0.2, 1.0)
	var tw := create_tween()
	tw.tween_property(wave, "position:z", _length - 0.6, TIME)
	tw.parallel().tween_property(wave, "scale:y", 1.0, TIME * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(wave, "scale", Vector3(_wide * 0.9, 0.05, 2.0), 0.18)
	tw.tween_callback(queue_free)

func clear() -> void:
	queue_free()

## A breaking wave, 1 m wide, that curls forward.
static func _build() -> Mesh:
	var kit := HauntedKit.new()
	for i in 5:
		var x := (i - 2) * 0.2
		var tall := 1.0 - absf(x) * 0.7
		kit.ball(0.5, DesertKit.PACKED, Vector3(x, 0.2 * tall, -0.3), Vector3(0.32, 1.1 * tall, 1.3))
		kit.ball(0.36, DesertKit.SAND, Vector3(x, 0.62 * tall, 0.1), Vector3(0.36, 0.9, 1.0), Vector3(0.5, 0, 0))
		kit.ball(0.2, DesertKit.SAND.lightened(0.3), Vector3(x, 0.8 * tall, 0.38), Vector3(0.5, 0.9, 1.0))
	return kit.mesh()
