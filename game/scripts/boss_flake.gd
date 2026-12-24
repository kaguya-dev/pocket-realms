class_name BossFlake
extends Node3D
## A giant snowflake that sails down onto its mark, lies there, and then shoots ice out of its six
## arms. Only a picture; the host decides who gets hurt.

const FALL := 0.7

var _arm := 6.6
var _wait := 1.3
var _then := 1.3
var _body: MeshInstance3D

func _init(arm: float, wait: float, then: float) -> void:
	_arm = arm
	_wait = wait
	_then = then

## Lies flat, with one arm toward +Z.
static func flake() -> Mesh:
	return FrozenKit.new().flake(2.0, Color("c8f0ff"), Vector3.ZERO, Vector3(PI / 2, 0, 0), 0.3).mesh()

func _ready() -> void:
	_body = HauntedKit.put(self, HauntedKit.once("boss_flake", flake), BossBits.clay(0.06))
	_body.position.y = 14.0
	_body.visible = false
	var tw := create_tween()
	tw.tween_interval(maxf(_wait - FALL, 0.01))
	tw.tween_callback(_body.show)
	tw.tween_property(_body, "position:y", 0.3, FALL).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_body, "rotation:y", 0.0, FALL).from(-PI)
	tw.tween_callback(_land)
	tw.tween_property(_body, "scale", Vector3(1.15, 1.0, 1.15), maxf(_then - 0.1, 0.01)).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_open)
	tw.tween_property(_body, "scale", Vector3.ONE * 0.05, 0.4).set_delay(0.3)
	tw.tween_callback(queue_free)

func _land() -> void:
	Sound.play("frost_pipe", global_position)
	Fx.dust(Net.world, global_position, FrozenKit.SNOW, 10, 0.5)

func _open() -> void:
	var spots := []
	for k in 6:
		for i in 5:
			spots.append([BossBits.toward(k * PI / 3.0) * _arm * (i + 1.2) / 6.0, 1.45 - 0.12 * i, k + i * 1.7])
	var ice := FrozenRise.new("crystal", spots, 0.1, 0.3)
	add_child(ice)

func clear() -> void:
	queue_free()
