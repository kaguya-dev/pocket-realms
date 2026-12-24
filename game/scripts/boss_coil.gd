class_name BossCoil
extends Node3D
## One of the Doctor's coils. Grows out of the floor, hums, and sinks again. Lightning jumps
## between them, see BossZap.

static var _mesh: Mesh

var _stay := 5.0
var _body: MeshInstance3D

func _init(seconds: float) -> void:
	_stay = seconds

static func coil() -> Mesh:
	var dark := Color("5a3a5e")
	var kit := HauntedKit.new().tube(0.62, 0.45, 0.3, dark, Vector3(0, 0.15, 0)).tube(0.13, 0.11, 2.2, Color("8a7aa6"), Vector3(0, 1.3, 0))
	for i in 6:
		kit.ring(0.36 - i * 0.03, 0.075, Color("e08a4a"), Vector3(0, 0.5 + i * 0.25, 0))
	return kit.ball(0.42, Color("8ff7ff"), Vector3(0, 2.5, 0)).ring(0.42, 0.06, dark, Vector3(0, 2.5, 0)).mesh()

func _ready() -> void:
	if _mesh == null:
		_mesh = coil()
	_body = HauntedKit.put(self, _mesh, BossBits.clay())
	_body.scale = Vector3(1.0, 0.04, 1.0)
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(_stay - 0.65, 0.01))
	tw.tween_callback(clear)

func clear() -> void:
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector3(0.7, 0.03, 0.7), 0.22)
	tw.tween_callback(queue_free)
