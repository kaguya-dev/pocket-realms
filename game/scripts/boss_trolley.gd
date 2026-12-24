class_name BossTrolley
extends Node3D
## A book cart that waits at the start of its lane, rattling, and then shoots along it, toward +Z. Only
## a picture; the host decides who gets hurt. Unless it is the `last` one, the next cart takes over from
## where this one stops.

const TIME := 0.38

var _length := 1.0
var _wait := 1.0
var _last := false

func _init(length: float, wait: float, last: bool) -> void:
	_length = length
	_wait = maxf(wait, 0.3)
	_last = last

func _ready() -> void:
	var cart := HauntedKit.put(self, HauntedKit.once("lb_cart", _build), BossPaper.clay())
	cart.scale = Vector3.ONE * 0.05
	var tw := create_tween()
	tw.tween_property(cart, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 6:
		tw.tween_property(cart, "rotation:z", 0.06 * (1.0 if i % 2 else -1.0), (_wait - 0.35) / 6.0)
	tw.tween_property(cart, "position:z", -0.7, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cart, "position:z", _length, TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func(): Fx.dust(get_parent(), cart.global_position, BossPaper.PAPER, 10, 0.6))
	tw.tween_property(cart, "rotation:x", 0.3, 0.07)
	tw.tween_property(cart, "rotation:x", 0.0, 0.12)
	if _last:
		tw.tween_interval(0.25)
	tw.tween_property(cart, "scale", Vector3.ONE * 0.05, 0.15)
	tw.tween_callback(queue_free)

static func _build() -> Mesh:
	var kit := HauntedKit.new()
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.9, 0.9]:
			kit.tube(0.32, 0.32, 0.2, HauntedKit.INK, Vector3(x, 0.32, z), Vector3(0, 0, PI / 2.0)).tube(0.16, 0.16, 0.24, BossPaper.BRASS, Vector3(x, 0.32, z), Vector3(0, 0, PI / 2.0))
	for z: float in [-1.25, 1.25]:
		kit.box(Vector3(1.9, 1.9, 0.14), BossPaper.WALNUT, Vector3(0, 1.4, z)).tube(0.95, 0.95, 0.14, BossPaper.WALNUT, Vector3(0, 2.35, z), Vector3(PI / 2.0, 0, 0), Vector3(1, 1, 0.5))
	for y: float in [0.55, 1.45]:
		kit.box(Vector3(1.8, 0.12, 2.5), BossPaper.WALNUT.lightened(0.16), Vector3(0, y, 0))
		for side: float in [-1.0, 1.0]:
			for i in 7:
				var tall := 0.62 + 0.14 * absf(sin(i * 2.3 + y))
				kit.box(Vector3(0.62, tall, 0.26), BossPaper.COVERS[(i + int(y * 2.0)) % 4].lightened(0.06 * (i % 2)), Vector3(side * 0.42, y + 0.06 + tall * 0.5, -0.98 + i * 0.325)).box(Vector3(0.66, 0.06, 0.27), BossPaper.BRASS, Vector3(side * 0.42, y + 0.2, -0.98 + i * 0.325))
	return kit.mesh()

func clear() -> void:
	queue_free()
