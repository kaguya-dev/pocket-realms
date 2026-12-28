class_name CircusHoop
extends Node3D
## A burning hoop on a stand, square to the way (+Z) that somebody is about to jump. Only a picture.

var _wait := 1.0
var _fire: MeshInstance3D
var _age := 0.0

func _init(wait: float) -> void: _wait = wait

static func hoop() -> Mesh:
	return HauntedKit.once("c_hoop", func():
		var kit := HauntedKit.new().tube(0.7, 0.55, 0.16, CircusKit.WINE, Vector3(0, 0.08, 0)).tube(0.09, 0.09, 0.9, CircusKit.GOLD, Vector3(0, 0.5, 0))
		return kit.ring(1.75, 0.12, CircusKit.GOLD, Vector3(0, 2.7, 0), Vector3(PI / 2.0, 0, 0)).mesh())

static func flames() -> Mesh:
	return Fx._once(["c_flames"], func():
		var kit := LevelKit.new()
		for i in 18:
			var a := TAU * i / 18.0
			var out := Vector3(sin(a), cos(a), 0)
			kit.at(Vector3(0, 2.7, 0) + out * 1.72, Basis(Vector3.BACK, -a * 0.55)).lathe([[0.0, -0.1, Color("ff7a2e")], [0.2, 0.08, Color("ff9a3d")], [0.12, 0.34, Color("ffd45a")], [0.0, 0.62 + 0.16 * (i % 3), Color("fff0a0")]], 5)
		return kit.at(Vector3.ZERO).mesh())

func _ready() -> void:
	HauntedKit.put(self, hoop(), DesertKit.clay(0.05), Vector3.ZERO, false)
	_fire = HauntedKit.put(self, flames(), LevelKit.tinted(false, 0.0, 1.2), Vector3.ZERO, false)
	scale = Vector3.ONE * 0.05
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(_wait)
	tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.2)
	tw.tween_callback(queue_free)

func _process(delta: float) -> void:
	_age += delta
	_fire.scale = Vector3(1.0 + 0.03 * sin(_age * 23.0), 1.0 + 0.04 * sin(_age * 31.0), 1.0)

func clear() -> void: queue_free()
