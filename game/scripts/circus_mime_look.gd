class_name CircusMimeLook
extends CircusLook
## Thin as a clothes peg, white face, striped shirt, and gloves that are bigger than his head.

const SHIRT := Color("f7f2ea")
const DARK := Color("3f3560")

var _hands: MeshInstance3D
var _legs: MeshInstance3D

func _build(visual: CharacterVisual) -> void:
	_part("mime", _body, Vector3(0, 0.5, 0))
	_hands = _part("mime_hands", _gloves, Vector3(0, 0.98, 0))
	_legs = _part("mime_legs", _trousers)
	HauntedKit.move_key(visual, toy, Vector3(0, 0.95, -0.36), Vector3.ZERO, 0.85)

func move(age: float, speed: float, delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 3.2, 0.0, 1.2)
	_legs.rotation.x = sin(age * 11.0) * 0.45 * fast
	if not _free(): return
	toy.rotation.z = swing(delta) * 0.6 + sin(age * 5.0) * (0.14 if dizzy else 0.03)
	toy.position.y = absf(sin(age * 11.0)) * 0.08 * fast
	# Feels his way along something.
	_hands.position = Vector3(sin(age * 1.7) * 0.08, 0.98 + sin(age * 2.6) * 0.07, 0.05 * sin(age * 3.1))

func feel_it(seconds: float) -> void:
	var tw := _new_tween()
	for i in 4: tw.tween_property(_hands, "position", Vector3([-0.2, 0.2, 0.18, -0.05][i], [1.25, 1.3, 0.8, 1.05][i], 0.16), seconds * 0.16).set_trans(Tween.TRANS_SINE)
	tw.tween_property(toy, "rotation:x", -0.3, maxf(seconds * 0.36 - 0.06, 0.02))
	tw.tween_property(toy, "rotation:x", 0.4, 0.06)
	tw.parallel().tween_property(_hands, "position:z", 0.7, 0.06)
	tw.tween_interval(0.25)
	tw.tween_property(_hands, "position", Vector3(0, 0.98, 0), 0.2)
	tw.parallel().tween_property(toy, "rotation:x", 0.0, 0.2)

## Leans on his wall. It has gone.
func slip(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(toy, "rotation:z", 0.3, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.15)
	tw.tween_property(toy, "rotation:z", 1.35, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "position:y", 0.2, 0.25)
	tw.tween_interval(maxf(seconds - 1.0, 0.1))
	tw.tween_property(toy, "rotation:z", 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "position:y", 0.0, 0.25)

func rest() -> void:
	_hands.position = Vector3(0, 0.98, 0)
	super()

static func _body() -> Mesh:
	var kit := HauntedKit.new()
	for i in 6: kit.tube(0.27 - i * 0.012, 0.262 - i * 0.012, 0.115, SHIRT if i % 2 else DARK, Vector3(0, 0.08 + i * 0.11, 0))
	kit.tube(0.1, 0.1, 0.1, CircusKit.CREAM, Vector3(0, 0.77, 0)).tube(0.24, 0.12, 0.09, CircusKit.RED, Vector3(0, 0.75, 0)).ball(0.09, CircusKit.RED, Vector3(0.17, 0.72, 0.15), Vector3(1.3, 0.7, 0.8))
	kit.ball(0.37, Color("fffaf2"), Vector3(0, 1.08, 0), Vector3(0.94, 1.08, 0.94))
	# A tear under one eye, a very small mouth, brows that ask a question.
	eyes(kit, 0.14, 0.06, Vector3(0, 1.13, 0.32))
	brow(kit, 0.14, 0.15, Vector3(0, 1.27, 0.3), -0.5)
	kit.ball(0.035, CircusKit.NAVY.lightened(0.25), Vector3(-0.15, 1.0, 0.33), Vector3(0.8, 1.5, 0.5)).ball(0.06, CircusKit.RED, Vector3(0, 0.95, 0.34), Vector3(1.0, 0.7, 0.5))
	for side: float in [-1.0, 1.0]: kit.ball(0.075, CircusKit.PINK, Vector3(side * 0.24, 1.02, 0.26), Vector3(1, 0.8, 0.4), Vector3(0, side * 0.7, 0))
	# The beret.
	return kit.ball(0.36, CircusKit.RED, Vector3(0.07, 1.42, -0.03), Vector3(1.12, 0.36, 1.08), Vector3(0, 0, -0.22)).tube(0.02, 0.02, 0.12, CircusKit.RED, Vector3(0.11, 1.57, -0.03)).mesh()

static func _gloves() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.4, 0, 0.36)
		var from := Vector3(side * 0.25, 0.05, 0.02)
		kit.tube(0.055, 0.06, 0.38, DARK, (from + at) * 0.5, Basis(Quaternion(Vector3.UP, (at - from).normalized())).get_euler())
		kit.ball(0.17, Color.WHITE, at, Vector3(1, 1.05, 0.5)).tube(0.1, 0.12, 0.07, CircusKit.GOLD, at - Vector3(side * 0.05, 0.03, 0.1), Vector3(PI / 2.0, 0, 0))
		for i in 4: kit.ball(0.055, Color.WHITE, at + Vector3((i - 1.5) * 0.085, 0.19 - 0.02 * absf(i - 1.5), 0), Vector3(1, 1.8, 0.8), Vector3(0, 0, -(i - 1.5) * 0.16))
		kit.ball(0.055, Color.WHITE, at + Vector3(-side * 0.18, 0.04, 0), Vector3(1.6, 1, 0.8))
	return kit.mesh()

static func _trousers() -> Mesh:
	var kit := HauntedKit.new().tube(0.26, 0.27, 0.16, DARK, Vector3(0, 0.5, 0))
	for side: float in [-1.0, 1.0]: kit.tube(0.085, 0.1, 0.42, DARK, Vector3(side * 0.13, 0.26, 0)).ball(0.13, HauntedKit.INK, Vector3(side * 0.14, 0.07, 0.07), Vector3(0.95, 0.6, 1.5))
	return kit.mesh()
