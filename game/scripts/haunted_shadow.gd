class_name HauntedShadow
extends Node3D
## A shadow of the Count: rises at the start of a lane, waits for its mark, then rushes along it.
## Only a picture; the host decides who gets hurt.

const DARK := Color(0.50, 0.36, 0.95, 0.9)

var _length := 1.0
var _wait := 1.0
var _rush := 0.3
var _body := Node3D.new()

func _init(length: float, wait: float, rush: float) -> void:
	_length = length
	_wait = wait
	_rush = rush

func _ready() -> void:
	add_child(_body)
	var dark := Toy.shared_flat(DARK)
	for part in [["count_cape", HauntedCountLook.cape_mesh, 1.25], ["count_body", HauntedCountLook.body_mesh, 0.97], ["count_head", HauntedCountLook.head_mesh, 1.24]]:
		HauntedKit.put(_body, HauntedKit.once(part[0], part[1]), dark, Vector3.UP * part[2], false)
	HauntedKit.put(_body, HauntedKit.once("count_eyes", HauntedCountLook.eyes_mesh), Toy.shared_flat(Color.WHITE), Vector3.UP * 1.24, false)
	_body.scale = Vector3(2.8, 0.1, 2.8)
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector3.ONE * 2.05, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_body, "position:z", -0.7, maxf(_wait - 0.35, 0.05)).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_body, "position:z", _length, _rush)
	tw.parallel().tween_property(_body, "rotation:x", 0.35, _rush * 0.3)
	tw.tween_property(_body, "scale", Vector3(3.0, 0.06, 3.0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

func clear() -> void:
	queue_free()
