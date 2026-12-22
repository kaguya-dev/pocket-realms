class_name LevelGate
extends Node3D
## A toy gate at the mouth of a bridge: two posts that always stand, and a striped barrier that
## springs up out of the ground when a fight starts.

const HIDDEN := -2.3
var closed := false
var _bars: Node3D
var _shape := CollisionShape3D.new()

func _init(info: Dictionary) -> void:
	position = info.pos
	rotation.y = info.angle
	var posts := LevelKit.new()
	for side: float in [-1.0, 1.0]:
		posts.lathe([[0.42, 0.0, Color("8a5a86")], [0.42, 0.25, Color("8a5a86")], [0.27, 0.32, Color("fff0d2")], [0.27, 0.8, Color("d9573f")], [0.27, 1.3, Color("fff0d2")],
			[0.27, 1.8, Color("d9573f")], [0.27, 2.25, Color("ffc53d")], [0.4, 2.3, Color("ffc53d")], [0.4, 2.42, Color("ffc53d")], [0.0, 2.42, Color("ffc53d")]], 10, Vector3(side * 1.95, 0, 0))
		posts.ball(0.3, Vector3(side * 1.95, 2.66, 0), Color("ff7eb0"), 10)
	posts.node(self, Vector3.ZERO, LevelKit.tinted(true))
	_bars = Node3D.new()
	_bars.position.y = HIDDEN
	_bars.visible = false
	add_child(_bars)
	var bars := LevelKit.new()
	for i in 6:
		var x := (i - 2.5) * 0.56
		var tall := 1.75 + 0.25 * cos((i - 2.5) * 0.9)
		var color := Color("d9573f") if i % 2 == 0 else Color("fff0d2")
		bars.box(Vector3(0.42, tall, 0.2), Vector3(x, tall / 2.0, 0), color, 0.05)
		bars.lathe([[0.21, tall, color], [0.0, tall + 0.28, color]], 4, Vector3(x, 0, 0), Vector3(1.2, 1, 0.6))
	for y: float in [0.45, 1.35]:
		bars.box(Vector3(3.5, 0.2, 0.34), Vector3(0, y, 0), Color("ffc53d"), 0.05)
	bars.node(_bars, Vector3.ZERO, LevelKit.tinted(true))
	var body := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.2, 5.0, 0.5)
	_shape.shape = box
	_shape.position.y = 2.5
	_shape.disabled = true
	body.add_child(_shape)
	add_child(body)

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
		tw.tween_property(_bars, "position:y", 0.25, 0.12)
		tw.tween_property(_bars, "position:y", HIDDEN, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(_bars.hide)
