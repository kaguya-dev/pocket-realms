class_name CircusBouncer
extends Node3D
## A giant ball that bounces from spot to spot. The first is where it stands, and it comes down there after `wait`. Only a picture.

var _spots: Array = []
var _wait := 1.3
var _each := 0.34
var _age := 0.0
var _ball: MeshInstance3D
var _last := -1

func _init(spots: Array, wait: float, each: float) -> void:
	_spots = spots
	_wait = wait
	_each = each

func _ready() -> void:
	_ball = HauntedKit.put(self, CircusKit.ball_of(CircusKit.GOLD), DesertKit.clay(0.05), Vector3.UP * 20.0)
	_ball.scale = Vector3.ONE * 2.6

func _process(delta: float) -> void:
	_age += delta
	var t := (_age - _wait) / _each
	if t < 0.0:
		_ball.global_position = _spots[0] + Vector3.UP * (1.3 + (_wait - _age) * 17.0)
		return
	var k := int(t)
	if k != _last:
		_last = k
		if Net.world and k < _spots.size(): Fx.dust(Net.world, _spots[k], CircusKit.CREAM, 10, 0.5)
	if k >= _spots.size():
		queue_free()
		return
	var next: Vector3 = _spots[k + 1] if k + 1 < _spots.size() else _spots[k] * 2.0 - _spots[maxi(k - 1, 0)]
	_ball.global_position = _spots[k].lerp(next, t - k) + Vector3.UP * (1.3 + sin((t - k) * PI) * 2.6)
	_ball.rotate_x(delta * 9.0)

func clear() -> void: queue_free()
