class_name TablePawnLook
extends TableLook
## A wooden pawn with a bad temper and two fists.

const RED := TableKit.PLUM

var _fists: Array[MeshInstance3D] = []

func _build(visual: CharacterVisual) -> void:
	_part("pawn", _body)
	for side: float in [-1.0, 1.0]:
		_fists.append(_part("pawn_fist", _fist, Vector3(side * 0.5, 0.62, 0.12)))
	HauntedKit.move_key(visual, toy, Vector3(0, 0.62, -0.36), Vector3.ZERO, 0.9)

func move(age: float, speed: float, _delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 3.0, 0.0, 1.2)
	var beat := absf(sin(age * 9.0))
	if not (_tween and _tween.is_running()):
		toy.position.y = beat * 0.24 * fast
		toy.scale = Vector3.ONE + Vector3(0.1, -0.12, 0.1) * (1.0 - beat) * fast
		toy.rotation.z = sin(age * 6.0) * 0.16 if dizzy else sin(age * 9.0) * 0.08 * fast
	for i in 2:
		_fists[i].position.y = 0.62 + sin(age * 7.0 + i * PI) * 0.07

## Makes itself small, then flies.
func hop(wait: float, fly: float) -> void:
	var tw := _new_tween()
	tw.tween_property(toy, "scale", Vector3(1.25, 0.62, 1.25), wait).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "scale", Vector3(0.86, 1.22, 0.86), 0.08)
	tw.parallel().tween_property(toy, "position:y", 1.9, fly * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position:y", 0.0, fly * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(toy, "scale", Vector3(1.3, 0.66, 1.3), 0.06)
	tw.tween_property(toy, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Without a rig: whoever climbs out of the Baron. Its white flag is the child "Arm".
static func little(color := RED) -> Mesh:
	return HauntedKit.once("t_little" + color.to_html(), func(): return _shape(color).mesh())

static func _shape(color: Color) -> HauntedKit:
	var kit := TableKit.toy_pawn(HauntedKit.new(), 1.5, color)
	kit.ring(0.385, 0.03, TableKit.BRASS, Vector3(0, 0.15, 0))
	DesertKit.eyes(kit, 0.12, 0.1, Vector3(0, 1.26, 0.25))
	return kit

static func _body() -> Mesh:
	var kit := _shape(RED)
	brows(kit, 0.12, 0.1, Vector3(0, 1.26, 0.27))
	return kit.ball(0.07, HauntedKit.INK, Vector3(0, 1.09, 0.26), Vector3(1.4, 0.45, 0.4)).mesh()

static func _fist() -> Mesh:
	return HauntedKit.new().ball(0.16, RED.lightened(0.12)).ring(0.13, 0.03, TableKit.BRASS, Vector3(0, 0.08, 0)).mesh()
