class_name BossLetter
extends Node3D
## A big letter that falls out of the air, stands there for a moment and drops flat. Only a picture; the
## host decides who gets hurt.

const HIGH := 11.0
const FALL := 0.4
const STAY := 1.1

var _sign := "A"
var _look := 0
var _wait := 1.0

func _init(sign: String, look: int, wait: float) -> void:
	_sign = sign
	_look = look
	_wait = maxf(wait, FALL + 0.01)

func _ready() -> void:
	var letter := HauntedKit.put(self, BossPaper.letter(_sign), BossPaper.letter_paint(_look), Vector3.UP * HIGH)
	letter.rotation.z = 0.6 * (1.0 if _look % 2 else -1.0)
	letter.visible = false
	var tw := create_tween()
	tw.tween_interval(_wait - FALL)
	tw.tween_callback(letter.set_visible.bind(true))
	tw.tween_property(letter, "position:y", 1.15, FALL).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(letter, "rotation:z", 0.09 * (1.0 if _look % 2 else -1.0), FALL)
	tw.tween_property(letter, "scale", Vector3(1.25, 0.72, 1.25), 0.06)
	tw.tween_property(letter, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(STAY)
	tw.tween_property(letter, "rotation:x", -PI / 2.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(letter, "position:y", 0.15, 0.22)
	tw.tween_property(letter, "scale", Vector3.ONE * 0.03, 0.16)
	tw.tween_callback(queue_free)

func clear() -> void:
	queue_free()
