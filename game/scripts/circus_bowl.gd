class_name CircusBowl
extends Node3D
## A cannonball that rolls down its lane (starts here, runs toward +Z). Only a picture.

const TIME := 0.5

var _length := 10.0

func _init(length: float) -> void: _length = length

func _ready() -> void:
	var ball := HauntedKit.put(self, HauntedKit.once("c_iron", func(): return HauntedKit.new().ball(0.5, Color("4a3f63")).ring(0.5, 0.05, CircusKit.GOLD).ball(0.13, Color("8f82b4"), Vector3(0.2, 0.34, 0.26)).mesh()), DesertKit.clay(0.05), Vector3.UP * 1.0)
	ball.scale = Vector3.ONE * 2.1
	var tw := create_tween()
	tw.tween_property(ball, "position:z", _length, TIME)
	tw.parallel().tween_property(ball, "rotation:x", _length, TIME)
	tw.tween_property(ball, "scale", Vector3.ONE * 0.05, 0.15)
	tw.tween_callback(queue_free)

func clear() -> void: queue_free()
