class_name CircusPresent
extends Node3D
## A present from the audience: flies in, bounces, and waits with a dashed gold ring around it that shrinks. Only a picture; the
## twist decides who opens it and what is inside.

var _fly := 1.5
var _lies := 9.0
var _age := 0.0
var _body: MeshInstance3D
var _ring: MeshInstance3D
var _from := Vector3.INF

func _init(fly: float, lies: float) -> void:
	_fly = fly
	_lies = lies

func fly_from(where: Vector3) -> void: _from = where - global_position

func _ready() -> void:
	_body = HauntedKit.put(self, CircusToss.shape("present"), DesertKit.clay(0.05), Vector3.UP * 0.5)
	_body.scale = Vector3.ONE * 1.35
	_ring = HauntedKit.put(self, Fx._once(["t_ring"], TableDie._build_ring), Toy.shared_flat(Color("ffd45a", 0.9)), Vector3.UP * 0.1, false)
	_ring.visible = false

func _process(delta: float) -> void:
	_age += delta
	if _age < _fly:
		var t := _age / _fly
		var from := _from if _from.is_finite() else Vector3(0, 12, 0)
		_body.position = from.lerp(Vector3.UP * 0.5, t) + Vector3.UP * sin(t * PI) * 4.0
		_body.rotation = Vector3(t * TAU, t * 5.0, 0)
		return
	if not _ring.visible:
		_ring.visible = true
		if Net.world: Fx.dust(Net.world, global_position, CircusKit.CREAM, 10, 0.4)
	var on := _age - _fly
	_body.position = Vector3.UP * (0.5 + absf(sin(on * 4.0)) * maxf(0.7 - on * 0.5, 0.12))
	_body.rotation = Vector3(0, GameCamera.YAW + 0.4 + sin(on * 2.0) * 0.12, sin(on * 9.0) * 0.06)
	_ring.scale = Vector3.ONE * lerpf(2.2, 1.0, clampf(on / _lies, 0.0, 1.0))

func open(gift: String) -> void:
	set_process(false)
	_ring.visible = false
	var tw := create_tween()
	if gift != "": tw.tween_property(_body, "scale", Vector3(1.8, 0.9, 1.8), 0.1)
	tw.tween_property(_body, "scale", Vector3.ONE * 0.03, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

func clear() -> void: pass
