class_name TableFlyer
extends Node3D
## A big playing card that skims along a marked lane (starts here, runs toward +Z), spinning. Only a
## picture; the host decides who gets hurt.

const TIME := 0.42

var _length := 1.0
var _look := 0

func _init(length: float, look := 0) -> void:
	_length = length
	_look = look % 2

func _ready() -> void:
	var card := HauntedKit.put(self, HauntedKit.once("t_flyer%d" % _look, _card), DesertKit.clay(0.05), Vector3.UP * 0.7)
	var tw := create_tween()
	tw.tween_property(card, "position:z", _length, TIME)
	tw.parallel().tween_property(card, "rotation:y", TAU * 1.5, TIME)
	tw.tween_property(card, "scale", Vector3.ONE * 0.05, 0.15)
	tw.tween_callback(queue_free)

func _card() -> Mesh:
	return TableKit.pour(TableKit.card(LevelKit.new(), 1.5, Vector3.ZERO, Basis(Vector3.RIGHT, -PI / 2.0), _look + 1, [TableKit.PLUM, HauntedKit.INK][_look]), HauntedKit.new()).mesh()

func clear() -> void:
	queue_free()
