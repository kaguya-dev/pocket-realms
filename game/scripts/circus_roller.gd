class_name CircusRoller
extends Node3D
## A barbell that rolls along its lane (starts here, runs toward +Z), hops at the end and is gone. Only a picture.

var _length := 6.0
var _time := 0.5
var _size := 1.0

func _init(length: float, seconds: float, size := 1.0) -> void:
	_length = length
	_time = seconds
	_size = size

func _ready() -> void:
	var bar := HauntedKit.put(self, HauntedKit.once("c_barbell", CircusStrongLook.barbell), DesertKit.clay(0.05), Vector3.UP * 0.5 * _size)
	bar.scale = Vector3.ONE * _size * 1.2
	var tw := create_tween()
	tw.tween_property(bar, "position:z", _length, _time).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(bar, "rotation:x", _length / (0.5 * _size), _time)
	tw.tween_property(bar, "position:y", 1.4 * _size, 0.12)
	tw.tween_property(bar, "scale", Vector3.ONE * 0.03, 0.2)
	tw.tween_callback(queue_free)

func clear() -> void: queue_free()
