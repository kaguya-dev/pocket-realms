class_name LevelGate
extends Node3D
## A toy gate at the mouth of a bridge: two posts that always stand, and a striped barrier that
## springs up out of the ground when a fight starts. The way onward is also chained and padlocked
## until the room is beaten.

const HIDDEN := -2.3
var closed := false
var _bars: Node3D
var _lock: Node3D             ## chains and padlock, only on gates that lead onward
var _shape := CollisionShape3D.new()

## colors: the "gate" part of data/worlds/<id>.json.
func _init(info: Dictionary, colors: Dictionary) -> void:
	var foot := Color(colors.foot)
	var light := Color(colors.light)
	var stripe := Color(colors.stripe)
	var cap := Color(colors.cap)
	position = info.pos
	rotation.y = info.angle
	var posts := LevelKit.new()
	for side: float in [-1.0, 1.0]:
		posts.lathe([[0.42, 0.0, foot], [0.42, 0.25, foot], [0.27, 0.32, light], [0.27, 0.8, stripe], [0.27, 1.3, light],
			[0.27, 1.8, stripe], [0.27, 2.25, cap], [0.4, 2.3, cap], [0.4, 2.42, cap], [0.0, 2.42, cap]], 10, Vector3(side * 1.95, 0, 0))
		posts.ball(0.3, Vector3(side * 1.95, 2.66, 0), Color(colors.ball), 10)
	posts.node(self, Vector3.ZERO, LevelKit.tinted(true))
	_bars = Node3D.new()
	_bars.position.y = HIDDEN
	_bars.visible = false
	add_child(_bars)
	var bars := LevelKit.new()
	for i in 6:
		var x := (i - 2.5) * 0.56
		var tall := 1.75 + 0.25 * cos((i - 2.5) * 0.9)
		var color := stripe if i % 2 == 0 else light
		bars.box(Vector3(0.42, tall, 0.2), Vector3(x, tall / 2.0, 0), color, 0.05)
		bars.lathe([[0.21, tall, color], [0.0, tall + 0.28, color]], 4, Vector3(x, 0, 0), Vector3(1.2, 1, 0.6))
	for y: float in [0.45, 1.35]:
		bars.box(Vector3(3.5, 0.2, 0.34), Vector3(0, y, 0), cap, 0.05)
	bars.node(_bars, Vector3.ZERO, LevelKit.tinted(true))
	if info.onward:
		_build_lock()
	var body := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.2, 5.0, 0.5)
	_shape.shape = box
	_shape.position.y = 2.5
	_shape.disabled = true
	body.add_child(_shape)
	add_child(body)

## Two crossed chains and a big brass padlock on the side people come from.
func _build_lock() -> void:
	_lock = Node3D.new()
	_lock.position = Vector3(0, 1.05, -0.3)
	_lock.rotation.y = PI
	_bars.add_child(_lock)
	var steel := Color("8a86b8")
	var chain := LevelKit.new()
	for way: float in [-1.0, 1.0]:
		for i in 13:
			var t := i / 6.0 - 1.0
			var flat := Vector3(0.3, 0.17, 0.09) if i % 2 == 0 else Vector3(0.3, 0.08, 0.17)
			chain.at(Vector3(t * 1.75, t * way * 0.72, 0.02), Basis(Vector3.BACK, way * 0.39)).box(flat, Vector3.ZERO, steel.lightened(0.15 * (i % 2)), 0.03)
	chain.node(_lock, Vector3.ZERO, LevelKit.tinted(true))
	var brass := Color("ffc53d")
	var padlock := LevelKit.new().box(Vector3(0.95, 0.78, 0.3), Vector3(0, -0.12, 0.2), brass, 0.1).box(Vector3(0.78, 0.6, 0.34), Vector3(0, -0.12, 0.2), brass.darkened(0.1), 0.06)
	for i in 7:
		var a := PI * i / 6.0
		padlock.at(Vector3(cos(a) * 0.3, 0.32 + sin(a) * 0.3, 0.2), Basis(Vector3.BACK, a)).box(Vector3(0.14, 0.2, 0.14), Vector3.ZERO, steel, 0.03)
	padlock.at(Vector3.ZERO).ball(0.12, Vector3(0, -0.04, 0.36), Color("3b2140"), 8, Vector3(1, 1, 0.4)).box(Vector3(0.1, 0.24, 0.06), Vector3(0, -0.2, 0.37), Color("3b2140"), 0.02)
	padlock.node(_lock, Vector3.ZERO, LevelKit.tinted(true)).name = "Padlock"

func set_closed(on: bool, instant := false) -> void:
	if on == closed:
		return
	closed = on
	_shape.set_deferred("disabled", not on)
	_bars.visible = true
	if instant:
		_bars.position.y = 0.0 if on else HIDDEN
		_bars.visible = on
		return
	Sound.play("gate_close" if on else "gate_open", global_position)
	Fx.dust(get_parent(), global_position, Color("fff0d2"), 18, 0.5)
	var tw := create_tween()
	if on:
		tw.tween_property(_bars, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		if _lock:
			# The padlock jumps off first, then the chains let go.
			var padlock: Node3D = _lock.get_node("Padlock")
			tw.tween_property(padlock, "scale", Vector3.ONE * 1.35, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func(): Fx.star(get_parent(), global_position + Vector3.UP * 1.4, 2.6, Color("ffc53d")))
			tw.tween_property(padlock, "position", Vector3(0.4, 1.5, 1.6), 0.22).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(padlock, "rotation", Vector3(2.0, 1.0, 3.0), 0.45)
			tw.parallel().tween_property(padlock, "position:y", -1.0, 0.28).set_delay(0.2).set_ease(Tween.EASE_IN)
			tw.tween_property(_lock, "scale", Vector3(1.0, 0.05, 1.0), 0.12)
		tw.tween_property(_bars, "position:y", 0.25, 0.12)
		tw.tween_property(_bars, "position:y", HIDDEN, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(_bars.hide)
