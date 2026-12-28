class_name CircusPoodleLook
extends CircusLook
## Six pompoms and a lot of self-confidence.

const WOOL := Color("f6a3c4")
const SKIN := Color("fbd9dd")

var _legs: Array[MeshInstance3D] = []
var _head: MeshInstance3D
var _tail: MeshInstance3D

func _build(visual: CharacterVisual) -> void:
	_part("poodle", _body, Vector3(0, 0.72, 0))
	_head = _part("poodle_head", _face, Vector3(0, 1.02, 0.42))
	_tail = _part("poodle_tail", _pompom, Vector3(0, 0.86, -0.46))
	for i in 2: _legs.append(_part("poodle_legs%d" % i, _feet.bind(1.0 if i else -1.0), Vector3(0, 0.55, 0)))
	HauntedKit.move_key(visual, toy, Vector3(0, 1.12, -0.12), Vector3(PI / 2.0, 0, 0), 0.8)

func move(age: float, speed: float, delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 4.0, 0.0, 1.2)
	_tail.rotation.z = sin(age * 11.0) * 0.5
	if not _free(): return
	_legs[0].rotation.x = sin(age * 14.0) * 0.65 * fast
	_legs[1].rotation.x = -sin(age * 14.0) * 0.65 * fast
	toy.position.y = absf(sin(age * 14.0)) * 0.12 * fast
	toy.rotation.z = swing(delta) * 0.6
	_head.rotation.x = -0.1 + sin(age * 3.0) * 0.06
	if dizzy: _head.rotation.z = sin(age * 5.0) * 0.12

func leap(crouch: float, fly: float) -> void:
	var tw := _new_tween()
	tw.tween_property(toy, "scale", Vector3(1.14, 0.7, 1.14), crouch * 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_tail, "scale", Vector3.ONE * 1.3, crouch * 0.9)
	tw.tween_property(toy, "scale", Vector3(0.88, 1.12, 1.2), crouch * 0.1)
	tw.tween_property(toy, "position:y", 2.0, fly * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "rotation:x", -0.5, fly * 0.4)
	tw.tween_property(toy, "position:y", 0.0, fly * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(toy, "rotation:x", 0.25, fly * 0.5)
	tw.tween_property(toy, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "rotation:x", 0.0, 0.15)
	tw.parallel().tween_property(_tail, "scale", Vector3.ONE, 0.2)

## On her hind legs, for the audience.
func bow(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(toy, "rotation:x", -0.85, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "position", Vector3(0, 0.2, -0.2), 0.25)
	tw.tween_interval(maxf(seconds - 0.5, 0.1))
	tw.tween_property(toy, "rotation:x", 0.0, 0.25)
	tw.parallel().tween_property(toy, "position", Vector3.ZERO, 0.25)

func rest() -> void:
	if _free(): super()

static func _wool(kit: HauntedKit, r: float, pos: Vector3) -> void:
	puff(kit, r * 0.82, WOOL, pos)
	for i in 8:
		var y := 1.0 - i / 4.0
		var a := i * 2.4
		puff(kit, r * 0.42, WOOL.lightened(0.05 + 0.1 * maxf(y, 0.0)), pos + Vector3(sin(a) * sqrt(1.0 - y * y), y, cos(a) * sqrt(1.0 - y * y)) * r * 0.66)

static func _body() -> Mesh:
	var kit := HauntedKit.new()
	_wool(kit, 0.42, Vector3(0, 0.12, 0.16))
	kit.ball(0.27, SKIN, Vector3(0, 0.04, -0.2), Vector3(0.9, 0.9, 1.3)).tube(0.13, 0.12, 0.3, SKIN, Vector3(0, 0.3, 0.32), Vector3(0.5, 0, 0))
	return kit.tube(0.3, 0.27, 0.13, CircusKit.TEAL, Vector3(0, 0.05, -0.24), Vector3(PI / 2.0, 0, 0)).mesh()

static func _face() -> Mesh:
	var kit := HauntedKit.new()
	_wool(kit, 0.3, Vector3(0, 0.36, -0.04))
	kit.ball(0.24, SKIN, Vector3(0, 0.12, 0.08), Vector3(1, 0.95, 1)).ball(0.14, SKIN.lightened(0.15), Vector3(0, 0.06, 0.3), Vector3(0.85, 0.75, 1.5)).ball(0.065, HauntedKit.INK, Vector3(0, 0.12, 0.48), Vector3(1.2, 0.9, 0.8))
	for side: float in [-1.0, 1.0]: _wool(kit, 0.17, Vector3(side * 0.29, 0.02, 0.0))
	eyes(kit, 0.12, 0.048, Vector3(0, 0.2, 0.28))
	brow(kit, 0.12, 0.1, Vector3(0, 0.285, 0.28), -0.25)
	# A golden cone with a feather: she is the star here.
	kit.tube(0.11, 0.0, 0.3, CircusKit.GOLD, Vector3(0, 0.76, -0.04)).ball(0.05, CircusKit.RED, Vector3(0, 0.92, -0.04))
	ruff(kit, 0.2, Vector3(0, -0.1, -0.03), CircusKit.CREAM, CircusKit.GOLD, 10)
	return kit.mesh()

static func _pompom() -> Mesh:
	var kit := HauntedKit.new().tube(0.045, 0.04, 0.3, SKIN, Vector3(0, 0.14, -0.05), Vector3(-0.3, 0, 0))
	_wool(kit, 0.2, Vector3(0, 0.38, -0.1))
	return kit.mesh()

## One front leg and the hind leg across from it.
static func _feet(side: float) -> Mesh:
	var kit := HauntedKit.new()
	for at in [Vector3(side * 0.17, -0.22, 0.26), Vector3(-side * 0.17, -0.22, -0.32)]:
		kit.tube(0.05, 0.055, 0.44, SKIN, at)
		_wool(kit, 0.13, at + Vector3(0, -0.16, 0))
		kit.ball(0.075, HauntedKit.INK, at + Vector3(0, -0.28, 0.05), Vector3(1, 0.6, 1.3))
	return kit.mesh()
