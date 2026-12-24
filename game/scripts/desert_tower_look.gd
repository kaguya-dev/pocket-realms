class_name DesertTowerLook
## One bucketful of damp sand with a flag, two window eyes and a slingshot on top.

var toy := Node3D.new()
var _ball: MeshInstance3D
var _tween: Tween

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	var mat := HauntedKit.paint(visual)
	HauntedKit.put(toy, HauntedKit.once("d_tower", _build), mat)
	_ball = HauntedKit.put(toy, DesertTowerLook.ball(), mat, Vector3(0, 1.32, 0.1))
	_ball.scale = Vector3.ONE * 0.05
	HauntedKit.move_key(visual, toy, Vector3(0, 0.55, -0.72), Vector3.ZERO, 0.9)

func move(age: float, _speed: float, _delta: float, dizzy: bool) -> void:
	toy.rotation.z = sin(age * (9.0 if dizzy else 2.0)) * (0.08 if dizzy else 0.02)

func load_up(seconds: float) -> void:
	if _tween:
		_tween.kill()
	_tween = toy.create_tween()
	_tween.tween_property(_ball, "scale", Vector3.ONE * 0.8, seconds * 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(toy, "scale", Vector3(1.1, 0.86, 1.1), seconds * 0.9)
	_tween.tween_property(toy, "scale", Vector3(0.9, 1.16, 0.9), 0.07)
	_tween.tween_property(_ball, "scale", Vector3.ONE * 0.05, 0.03)
	_tween.tween_property(toy, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func rest() -> void: pass

func fall() -> void:
	if _tween:
		_tween.kill()
	_ball.visible = false
	var tw := toy.create_tween()
	tw.tween_property(toy, "scale", Vector3(1.7, 0.12, 1.7), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _build() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.85, DesertKit.SAND, Vector3(0, -0.02, 0), Vector3(1, 0.2, 1))
	DesertKit.tower(kit, 0.66, 0.5, 1.15, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.1, DesertKit.INK, Vector3(side * 0.2, 0.74, 0.53), Vector3(0.85, 1.5, 0.4))
		kit.ball(0.035, Color.WHITE, Vector3(side * 0.2 + 0.03, 0.81, 0.57))
		kit.box(Vector3(0.2, 0.05, 0.08), DesertKit.SHADE, Vector3(side * 0.21, 0.95, 0.53), Vector3(0, 0, -side * 0.35))
	kit.ball(0.12, DesertKit.INK, Vector3(0, 0.45, 0.58), Vector3(1.3, 0.55, 0.4))
	DesertKit.flag(kit, 0.75, DesertKit.CORAL, Vector3(-0.3, 1.2, -0.3), 1.0)
	return kit.mesh()

static func ball() -> Mesh:
	return HauntedKit.once("d_sandball", func():
		var kit := HauntedKit.new().ball(0.42, DesertKit.PACKED)
		for i in 7:
			var a := i * 2.4
			kit.ball(0.12, DesertKit.SAND.lightened(0.1), Vector3(sin(a) * 0.34, (i - 3) * 0.1, cos(a) * 0.34))
		return kit.mesh())
