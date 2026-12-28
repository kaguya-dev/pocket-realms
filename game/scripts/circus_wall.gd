class_name CircusWall
extends Node3D
## The wall that isn't there: a faint pane that shows only at its edges while it is being built, and rushes along its lane (starts
## here, runs toward +Z). Only a picture.

const RUN := 0.3

var _length := 6.0
var _wide := 3.4
var _wait := 1.2
var _pane: MeshInstance3D

func _init(length: float, wide: float, wait: float) -> void:
	_length = length
	_wide = wide
	_wait = wait

static func _shape() -> Mesh:
	return Fx._once(["c_wall"], func():
		var kit := LevelKit.new()
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.05, 2.0, 0.07), Vector3(side * 0.5, 1.05, 0), Color.WHITE, 0.01)
		for y: float in [0.06, 2.04]: kit.box(Vector3(1.0, 0.07, 0.07), Vector3(0, y, 0), Color.WHITE, 0.01)
		for i in 3: kit.at(Vector3(-0.26 + i * 0.12, 1.45 - i * 0.12, 0), Basis(Vector3.BACK, -0.7)).box(Vector3(0.025, 0.7 - i * 0.18, 0.03), Vector3.ZERO, Color.WHITE, 0.005)
		return kit.at(Vector3.ZERO).mesh())

func _ready() -> void:
	_pane = HauntedKit.put(self, _shape(), Toy.shared_flat(Color("e6fbff", 0.75)), Vector3.ZERO, false)
	_pane.scale = Vector3(_wide, 0.05, 1)
	var tw := create_tween()
	tw.tween_property(_pane, "scale:y", 1.0, _wait * 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pane, "position:z", -0.35, maxf(_wait * 0.45 - 0.05, 0.02))
	tw.tween_property(_pane, "position:z", _length, RUN)
	tw.tween_property(_pane, "scale", Vector3(_wide * 1.15, 0.02, 1), 0.16)
	tw.tween_callback(queue_free)

func clear() -> void: queue_free()
