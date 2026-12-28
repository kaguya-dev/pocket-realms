class_name CircusStrongLook
extends CircusLook
## All chest, hardly any legs, a leopard suit and a moustache that he lifts weights with.

const SKIN := Color("e8b083")
const SUIT := Color("f2b84a")

var _arms: MeshInstance3D
var _bar: MeshInstance3D
var _legs: MeshInstance3D

func _build(visual: CharacterVisual) -> void:
	_part("strong", _body)
	_arms = _part("strong_arms", _both_arms, Vector3(0, 1.12, 0))
	_bar = _part("barbell", barbell, Vector3(0, 0.0, 0.62), _arms)
	_legs = _part("strong_legs", _feet, Vector3(0, 0.36, 0))
	HauntedKit.move_key(visual, toy, Vector3(0, 1.05, -0.62), Vector3.ZERO, 1.25)
	_arms.rotation.x = 0.35

func move(age: float, speed: float, delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 2.5, 0.0, 1.2)
	_legs.rotation.x = sin(age * 8.0) * 0.4 * fast
	if not _free(): return
	toy.rotation.z = sin(age * 8.0) * 0.1 * fast + swing(delta) * 0.25 + (sin(age * 4.0) * 0.1 if dizzy else 0.0)
	toy.position.y = absf(sin(age * 8.0)) * 0.08 * fast
	_arms.rotation.x = 0.35 + sin(age * 2.0) * 0.05 + (0.5 if dizzy else 0.0)

func lift(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(_arms, "rotation:x", -1.5, seconds * 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "rotation:x", -0.18, seconds * 0.65)
	tw.tween_interval(maxf(seconds * 0.35 - 0.1, 0.01))
	tw.tween_property(_arms, "rotation:x", 0.85, 0.1)
	tw.parallel().tween_property(toy, "rotation:x", 0.25, 0.1)
	tw.tween_property(toy, "rotation:x", 0.0, 0.4)

func let_go() -> void: _bar.visible = false

func pick_up() -> void:
	_bar.visible = true
	_bar.scale = Vector3.ONE * 0.05
	_bar.create_tween().tween_property(_bar, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func rest() -> void:
	_bar.visible = true
	_bar.scale = Vector3.ONE
	_arms.rotation.x = 0.35
	super()

static func barbell() -> Mesh:
	var kit := HauntedKit.new().tube(0.06, 0.06, 1.5, CircusKit.GOLD, Vector3.ZERO, Vector3(0, 0, PI / 2.0))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.36, Color("4a3f63"), Vector3(side * 0.82, 0, 0)).ring(0.2, 0.05, CircusKit.GOLD, Vector3(side * 0.56, 0, 0), Vector3(0, 0, PI / 2.0)).ball(0.09, Color("8f82b4"), Vector3(side * 0.74, 0.2, 0.22), Vector3(1.3, 0.8, 0.7))
	return kit.mesh()

static func _body() -> Mesh:
	var kit := HauntedKit.new().ball(0.44, SUIT, Vector3(0, 0.6, 0), Vector3(1, 0.85, 0.9)).ball(0.68, SKIN, Vector3(0, 1.18, 0), Vector3(1.06, 0.82, 0.8)).ball(0.6, SUIT, Vector3(0.1, 0.98, 0.03), Vector3(1.06, 0.85, 0.86), Vector3(0, 0, 0.3))
	kit.tube(0.1, 0.12, 0.7, SUIT, Vector3(0.36, 1.45, 0.24), Vector3(-0.35, 0, 0.35))
	for spot in [[-0.2, 0.72, 0.42], [0.18, 0.62, 0.42], [0.3, 0.95, 0.5], [-0.02, 1.0, 0.56], [0.5, 1.12, 0.36], [-0.32, 0.55, 0.3], [0.0, 0.42, 0.34]]:
		kit.ball(0.065, CircusKit.DARK, Vector3(spot[0], spot[1], spot[2]), Vector3(1.2, 0.9, 0.5))
	kit.tube(0.47, 0.47, 0.13, CircusKit.RED, Vector3(0, 0.78, 0), Vector3.ZERO, Vector3(1, 1, 0.92)).box(Vector3(0.26, 0.2, 0.1), CircusKit.GOLD, Vector3(0, 0.78, 0.45))
	# A small head on a lot of neck.
	kit.tube(0.24, 0.2, 0.2, SKIN, Vector3(0, 1.72, 0.06)).ball(0.32, SKIN.lightened(0.06), Vector3(0, 1.98, 0.08), Vector3(1, 1.0, 0.95)).ball(0.09, SKIN.lightened(0.18), Vector3(0, 1.94, 0.4))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.12, HauntedKit.INK, Vector3(side * 0.13, 1.83, 0.36), Vector3(1.4, 0.7, 0.6), Vector3(0, side * 0.3, side * 0.25)).ball(0.08, HauntedKit.INK, Vector3(side * 0.31, 1.91, 0.3), Vector3(1.2, 0.75, 0.6), Vector3(0, side * 0.6, side * 0.9)).ball(0.045, HauntedKit.INK, Vector3(side * 0.37, 2.0, 0.26))
		kit.ball(0.08, SKIN, Vector3(side * 0.32, 1.98, 0.02))
	eyes(kit, 0.12, 0.045, Vector3(0, 2.06, 0.35))
	brow(kit, 0.13, 0.15, Vector3(0, 2.16, 0.33), 0.35)
	return kit.ball(0.1, HauntedKit.INK, Vector3(0.04, 2.29, 0.14), Vector3(1.7, 0.6, 1.2), Vector3(0, 0, -0.2)).mesh()

static func _both_arms() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.26, SKIN, Vector3(side * 0.7, 0.1, 0.02)).ball(0.21, SKIN, Vector3(side * 0.74, 0.02, 0.28), Vector3(1, 1, 1.4)).tube(0.17, 0.19, 0.12, CircusKit.RED, Vector3(side * 0.66, 0.0, 0.48), Vector3(PI / 2.0, 0, 0)).ball(0.18, SKIN.lightened(0.08), Vector3(side * 0.56, 0.0, 0.62))
	return kit.mesh()

static func _feet() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]: kit.tube(0.13, 0.17, 0.26, SKIN, Vector3(side * 0.22, -0.1, 0)).tube(0.15, 0.15, 0.1, CircusKit.RED, Vector3(side * 0.22, -0.18, 0)).ball(0.19, CircusKit.DARK, Vector3(side * 0.22, -0.27, 0.09), Vector3(1, 0.55, 1.45))
	return kit.mesh()
