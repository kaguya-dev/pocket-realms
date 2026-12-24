class_name DesertCamelLook
## A wooden rocking camel from the nursery, with a woven blanket and tassels.

const WOOD := Color("e0a35c")
const LIGHT := Color("f6d6a0")
const MANE := Color("a8623a")

var toy := Node3D.new()          ## turns around the lowest point of the rockers
var _head: MeshInstance3D
var _tilt := 0.0
var _swing := 0.0                ## a tilt set by a move; walking adds its own
var _tween: Tween

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	var mat := HauntedKit.paint(visual, 0.034)
	HauntedKit.put(toy, HauntedKit.once("d_camel", _body), mat)
	_head = HauntedKit.put(toy, HauntedKit.once("d_camel_head", _neck), mat, Vector3(0, 0.95, 0.52))
	HauntedKit.move_key(visual, toy, Vector3(-0.5, 0.95, -0.05), Vector3(0, PI / 2, 0), 1.25)

func move(age: float, walks: bool, dizzy: bool, delta: float) -> void:
	var goal := sin(age * 6.5) * 0.17 if walks else sin(age * 3.0) * 0.05 if dizzy else sin(age * 1.6) * 0.025
	_tilt = lerpf(_tilt, goal, 1.0 - exp(-10.0 * delta))
	var turn := _tilt + _swing
	toy.rotation.x = turn
	# It rolls on its rockers: tilting forward also carries it a little forward.
	toy.position.z = turn * 0.55
	_head.rotation.x = -turn * 0.7 + (0.35 if dizzy else 0.0)
	_head.rotation.z = sin(age * 5.0) * 0.16 if dizzy else sin(age * 1.3) * 0.05

func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = toy.create_tween()
	return _tween

## Leans far back, then crashes down in front.
func rear(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(self, "_swing", 0.14, seconds * 0.2)
	tw.tween_property(self, "_swing", -0.72, seconds * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(seconds * 0.2 - 0.1, 0.01))
	tw.tween_property(self, "_swing", 0.34, 0.1)
	tw.tween_property(self, "_swing", 0.0, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func hop(wait: float, fly: float) -> void:
	var tw := _new_tween()
	tw.tween_property(self, "_swing", -0.42, wait).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_swing", 0.3, fly)
	tw.parallel().tween_property(toy, "position:y", 1.05, fly * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position:y", 0.0, fly * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func rest() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(self, "_swing", 0.0, 0.3)
	tw.tween_property(toy, "position:y", 0.0, 0.12)

func fall() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(toy, "rotation", Vector3(0, 0, 1.4), 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position", Vector3(0.3, 0.45, 0), 0.5)
	tw.tween_property(_head, "rotation", Vector3(0.3, 0, 0.2), 0.6)

func _body() -> Mesh:
	var kit := HauntedKit.new()
	# Two bent rockers with a rung in front and behind.
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var a := (i - 4) * 0.2
			kit.box(Vector3(0.13, 0.15, 0.36), DesertKit.TEAL, Vector3(side * 0.36, 1.62 - cos(a) * 1.53, sin(a) * 1.53), Vector3(-a, 0, 0))
		for z: float in [-0.36, 0.4]:
			kit.tube(0.1, 0.14, 0.62, WOOD, Vector3(side * 0.31, 0.46, z), Vector3(-signf(z) * 0.12, 0, side * 0.12))
			kit.ball(0.14, MANE, Vector3(side * 0.35, 0.21, z * 1.1), Vector3(1, 0.7, 1.2))
	for z: float in [-0.95, 0.95]:
		kit.tube(0.06, 0.06, 0.78, DesertKit.SUN, Vector3(0, 0.35, z), Vector3(0, 0, PI / 2))
	# Body, belly and two humps with a blanket between.
	kit.ball(0.5, WOOD, Vector3(0, 0.92, 0), Vector3(0.86, 0.72, 1.28))
	kit.ball(0.4, LIGHT, Vector3(0, 0.78, 0.02), Vector3(0.86, 0.6, 1.25))
	for z: float in [-0.32, 0.27]:
		kit.ball(0.3, WOOD, Vector3(0, 1.26, z), Vector3(0.85, 1.05, 0.8))
		kit.ball(0.17, MANE, Vector3(0, 1.5, z), Vector3(0.95, 0.65, 0.95))
	kit.box(Vector3(0.96, 0.06, 0.34), DesertKit.CORAL, Vector3(0, 1.2, -0.02))
	for side: float in [-1.0, 1.0]:
		for i in 4:
			kit.box(Vector3(0.05, 0.13, 0.42), [DesertKit.CORAL, DesertKit.CREAM, DesertKit.TEAL, DesertKit.SUN][i], Vector3(side * (0.455 + 0.012 * i), 1.14 - i * 0.125, -0.02), Vector3(0, 0, side * 0.06))
		for i in 4:
			kit.ball(0.05, DesertKit.CREAM, Vector3(side * 0.5, 0.67, -0.17 + i * 0.1), Vector3(0.8, 1.5, 0.8))
	# A yarn tail.
	kit.tube(0.05, 0.05, 0.4, WOOD, Vector3(0, 0.86, -0.72), Vector3(0.5, 0, 0))
	kit.ball(0.1, MANE, Vector3(0, 0.66, -0.84), Vector3(0.9, 1.6, 0.9))
	return kit.mesh()

func _neck() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.2, WOOD, Vector3(0, 0.02, 0.1), Vector3(1, 1, 1.2))
	kit.tube(0.2, 0.155, 0.5, WOOD, Vector3(0, 0.2, 0.32), Vector3(0.75, 0, 0))
	kit.tube(0.16, 0.15, 0.42, WOOD, Vector3(0, 0.54, 0.47), Vector3(0.05, 0, 0))
	kit.ball(0.27, WOOD, Vector3(0, 0.84, 0.54), Vector3(0.95, 0.92, 1.1))
	# A long soft nose, sleepy lids and very proud eyelashes.
	kit.ball(0.23, LIGHT, Vector3(0, 0.75, 0.82), Vector3(0.98, 0.78, 1.05))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.035, DesertKit.INK, Vector3(side * 0.09, 0.82, 1.03), Vector3(0.8, 1.2, 0.5))
		kit.ball(0.1, WOOD.lightened(0.08), Vector3(side * 0.25, 1.05, 0.42), Vector3(0.6, 1.2, 0.5), Vector3(0, 0, -side * 0.6))
		kit.ball(0.05, Color("ff9e8a"), Vector3(side * 0.22, 0.75, 0.78), Vector3(0.5, 0.7, 1))
	kit.box(Vector3(0.2, 0.025, 0.03), DesertKit.INK, Vector3(0, 0.67, 1.03))
	DesertKit.eyes(kit, 0.155, 0.11, Vector3(0, 0.95, 0.73), WOOD.darkened(0.16))
	for i in 3:
		kit.ball(0.12, MANE, Vector3((i - 1) * 0.1, 1.09, 0.52 - 0.02 * i), Vector3(0.9, 0.8, 0.9))
	# The halter, with a tassel and a bell.
	kit.ring(0.235, 0.03, DesertKit.CORAL, Vector3(0, 0.77, 0.73), Vector3(PI / 2 - 0.1, 0, 0), Vector3(1, 1, 0.86))
	kit.ring(0.17, 0.035, DesertKit.TEAL, Vector3(0, 0.45, 0.46), Vector3(0.1, 0, 0))
	kit.ball(0.075, DesertKit.SUN, Vector3(0, 0.36, 0.64))
	return kit.mesh()
