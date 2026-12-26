class_name BossClaw
extends Node3D
## The big claw. Hangs over its mark, drops when that is full, snaps shut and goes up again. Only a
## picture; the host decides who gets hurt.

const HIGH := 11.0

static var _made: Array = []
static var _craft: Mesh

var _wait := 1.3
var _body := MeshInstance3D.new()

func _init(seconds: float) -> void:
	_wait = seconds

func _ready() -> void:
	if LookParts.crafted and CraftThings.has("toy_future_rope"):
		if _craft == null: _craft = _sculpted()
		_body.mesh = _craft
	else:
		_plastic()
	_body.extra_cull_margin = 3.0
	add_child(_body)
	# Its fingers touch the floor when the middle of the rope is this high.
	var down := 12.0 + 1.35 * 1.9
	_body.position.y = down + HIGH
	_body.rotation.y = randf() * TAU
	var tw := create_tween()
	tw.tween_property(_body, "position:y", down + 4.2, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_body, "rotation:y", _body.rotation.y + 1.5, _wait - 0.18)
	tw.tween_interval(0.001)
	tw.tween_property(_body, "position:y", down, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_body, "scale", Vector3(0.7, 1.0, 0.7), 0.12)
	tw.tween_interval(0.2)
	tw.tween_property(_body, "position:y", down + HIGH + 4.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

## The claw in her machine, at its size (it was made 0.75 big on half a metre of rope), on four lengths of cord.
static func _sculpted() -> Mesh:
	var big := 1.9 / 0.75
	var names := ["toy_boss_claw_claw"]
	var where := [Transform3D(Basis.from_scale(Vector3.ONE * big), Vector3(0, 0.5 * big - 12.0, 0))]
	for i in 4:
		names.append("toy_future_rope")
		where.append(Transform3D(Basis(), Vector3(0, -2.75 * i, 0)))
	return CraftThings.thrown(names, where)

func _plastic() -> void:
	if _made.is_empty():
		var kit := LevelKit.new()
		Toy.kept("res://scripts/boss_claw_look.gd").claw_shape(kit, 1.9, 12.0)
		_made = FutureToy._join(kit, LevelKit.new())
	_body.mesh = _made[0]
	_body.material_override = LevelKit.tinted(false, 0.0, 0.1, 0.9)
	var line := MeshInstance3D.new()
	line.mesh = _made[1]
	line.material_override = FutureToy._ink(0.06)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(line)

func clear() -> void:
	queue_free()
