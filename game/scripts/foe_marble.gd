class_name FoeMarble
extends Node3D
## A giant marble that drops onto a marked circle. The host's copy hurts whoever is under it.

const COLORS := [Color("5fd0e8"), Color("ff7eb0"), Color("9be15d"), Color("ffb02e")]
const FALL := 0.45

var _radius := 1.7
var _wait := 1.2
var _damage := 0.0
var _delay := 0.0
var _age := 0.0
var _mark: FoeMark
var _ball := MeshInstance3D.new()

func _init(radius: float, seconds: float, damage: float, delay: float) -> void:
	_radius = radius
	_wait = seconds
	_damage = damage
	_delay = delay

func _ready() -> void:
	_ball.mesh = Fx.ball(_radius * 0.5, FoeFx.bolt_ball(COLORS.pick_random(), 0.06))
	_ball.visible = false
	add_child(_ball)

func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _delay:
		return
	if not _mark:
		_mark = FoeMark.new("circle", _radius, 0.0, _wait)
		add_child(_mark)
	var left := _delay + _wait - _age
	_ball.visible = left < FALL
	_ball.position.y = _radius * 0.5 + 16.0 * maxf(left, 0.0) / FALL
	if left <= 0.0:
		_land()

func _land() -> void:
	var world := Net.world
	if Net.is_host():
		world.host_hurt_area(global_position, _radius, _damage, 7.0)
	Fx.ring(world, global_position, _radius * 1.15, Color("fff0d2"))
	Fx.dust(world, global_position, Color("fff0d2"), 10, 0.45)
	Sound.play("explode", global_position, 0.6)
	world.camera.shake(0.07)
	# Bounces away, too tired to hurt anyone.
	remove_child(_ball)
	world.add_child(_ball)
	_ball.global_position = global_position + Vector3.UP * _radius * 0.5
	var side := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var tw := _ball.create_tween().set_parallel()
	tw.tween_property(_ball, "scale", Vector3.ONE * 0.05, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_ball, "global_position", _ball.global_position + side * 1.4 + Vector3.UP * 0.9, 0.5).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(_ball.queue_free)
	queue_free()

func clear() -> void:
	queue_free()
