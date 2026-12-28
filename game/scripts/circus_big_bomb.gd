class_name CircusBigBomb
extends Node3D
## The bomb he was saving: falls into the middle, swells with every tick, and looks sorry. Only a picture.

var _wait := 2.6
var _age := 0.0
var _body: MeshInstance3D

func _init(wait: float) -> void: _wait = wait

func _ready() -> void: _body = HauntedKit.put(self, CircusToss.shape("bomb"), DesertKit.clay(0.06), Vector3.UP * 20.0)

func _process(delta: float) -> void:
	_age += delta
	var t := _age / _wait
	if t >= 1.0:
		if Net.world:
			Fx.star(Net.world, Net.world.bent(global_position) + Vector3.UP * 2.0, 13.0, Color("ffb13d"))
			Fx.dust(Net.world, global_position, Color("fff0d2"), 36, 1.1)
			Sound.play("explode", global_position)
		queue_free()
		return
	var beat := absf(sin(_age * (4.0 + 9.0 * t)))
	_body.position.y = 1.6 + maxf(0.45 - _age, 0.0) * 40.0
	_body.scale = Vector3.ONE * (2.6 + 0.9 * t + 0.25 * beat)
	_body.rotation = Vector3(0, GameCamera.YAW, sin(_age * 21.0) * 0.06 * t)

func clear() -> void: queue_free()
