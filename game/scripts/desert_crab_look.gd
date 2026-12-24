class_name DesertCrabLook
## A coral crab that lives in somebody's lost sand bucket.

const SHELL := DesertKit.CORAL

var toy := Node3D.new()
var _shell: MeshInstance3D
var _legs: MeshInstance3D
var _claws: Array[MeshInstance3D] = []
var _open := 0.0                 ## how high the claws are
var _tween: Tween

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	var mat := HauntedKit.paint(visual)
	HauntedKit.put(toy, HauntedKit.once("d_crab", _body), mat)
	_legs = HauntedKit.put(toy, HauntedKit.once("d_crab_legs", _feet), mat, Vector3(0, 0.3, 0))
	_shell = HauntedKit.put(toy, HauntedKit.once("d_crab_pail", _bucket), mat, Vector3(0, 0.62, -0.14))
	_shell.rotation.x = -0.24
	for side: float in [-1.0, 1.0]:
		var claw := HauntedKit.put(toy, HauntedKit.once("d_crab_claw%d" % side, _claw.bind(side)), mat, Vector3(side * 0.56, 0.42, 0.26))
		_claws.append(claw)
	HauntedKit.move_key(visual, _shell, Vector3(0, 0.42, -0.62), Vector3.ZERO, 0.95)

func move(age: float, speed: float, delta: float, _dizzy: bool) -> void:
	var fast := clampf(speed / 3.0, 0.0, 1.3)
	_legs.rotation.z = sin(age * 24.0) * 0.16 * fast
	_legs.rotation.y = cos(age * 24.0) * 0.14 * fast
	toy.rotation.z = lerpf(toy.rotation.z, sin(age * 12.0) * 0.1 * fast, minf(delta * 14.0, 1.0))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_claws[i].rotation = Vector3(-_open * 0.9, side * (0.1 + _open * 0.5), side * (_open * 0.7 + sin(age * 3.0 + i) * 0.08))

func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = toy.create_tween()
	return _tween

## Claws up: this is going to pinch.
func raise(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(self, "_open", 1.25, seconds * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "position:z", -0.22, seconds * 0.8)

func rest() -> void:
	if _open > 0.0:
		var tw := _new_tween()
		tw.tween_property(self, "_open", 0.0, 0.2)
		tw.parallel().tween_property(toy, "position:z", 0.0, 0.2)

func snap() -> void:
	var tw := _new_tween()
	tw.tween_property(self, "_open", -0.35, 0.07)
	tw.parallel().tween_property(toy, "position:z", 0.42, 0.07)
	tw.tween_property(self, "_open", 0.0, 0.3)
	tw.parallel().tween_property(toy, "position:z", 0.0, 0.3)

## The bucket drops over everything but the feet.
func hide(seconds: float) -> void:
	_open = -0.2
	toy.position.z = 0.0
	var tw := _new_tween()
	_shell.rotation.x = -0.24
	tw.tween_property(_shell, "position", Vector3(0, 0.1, 0.0), 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_shell, "rotation:x", 0.0, 0.14)
	tw.parallel().tween_property(_shell, "scale", Vector3(1.22, 0.96, 1.22), 0.14)
	tw.tween_interval(maxf(seconds - 0.4, 0.05))
	tw.tween_property(_shell, "position", Vector3(0, 0.62, -0.14), 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_shell, "rotation:x", -0.24, 0.26)
	tw.parallel().tween_property(_shell, "scale", Vector3.ONE, 0.26)

## Rolls over; the bucket comes off and lies beside it.
func fall() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(toy, "rotation:x", -2.7, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position", Vector3(0, 0.75, 0), 0.4)
	tw.tween_property(_shell, "position", Vector3(0.75, 0.9, 0.5), 0.45)
	tw.tween_property(_shell, "rotation", Vector3(1.2, 0.4, 1.0), 0.45)

## A small copy without a rig, waving a white flag: whoever sat in the knight's castle.
static func driver() -> Node3D:
	var root := Node3D.new()
	var mat := DesertKit.clay(0.03)
	HauntedKit.put(root, HauntedKit.once("d_crab", _body), mat)
	HauntedKit.put(root, HauntedKit.once("d_crab_legs", _feet), mat, Vector3(0, 0.3, 0)).name = "Legs"
	HauntedKit.put(root, HauntedKit.once("d_crab_claw-1", _claw.bind(-1.0)), mat, Vector3(-0.56, 0.42, 0.26))
	var arm := HauntedKit.put(root, HauntedKit.once("d_crab_claw1", _claw.bind(1.0)), mat, Vector3(0.56, 0.5, 0.26))
	arm.name = "Arm"
	HauntedKit.put(arm, HauntedKit.once("d_white_flag", func(): return DesertKit.flag(HauntedKit.new(), 1.1, Color.WHITE, Vector3.ZERO, 1.7).mesh()), mat, Vector3(0.16, 0.5, 0.3))
	return root

static func _body() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.48, SHELL, Vector3(0, 0.42, 0.04), Vector3(1.12, 0.62, 0.95))
	kit.ball(0.4, SHELL.lightened(0.22), Vector3(0, 0.33, 0.16), Vector3(1.0, 0.55, 0.85))
	# Eyes on stalks look out from under the rim.
	for side: float in [-1.0, 1.0]:
		kit.tube(0.05, 0.045, 0.3, SHELL.lightened(0.1), Vector3(side * 0.18, 0.66, 0.46), Vector3(0.25, 0, -side * 0.15))
	DesertKit.eyes(kit, 0.2, 0.15, Vector3(0, 0.86, 0.52), SHELL.darkened(0.08))
	kit.ball(0.09, DesertKit.INK, Vector3(0, 0.42, 0.52), Vector3(1.5, 0.6, 0.4))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.07, Color("ff9e8a"), Vector3(side * 0.27, 0.45, 0.45), Vector3(1, 0.65, 0.4), Vector3(0, side * 0.5, 0))
	return kit.mesh()

static func _feet() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var z := 0.22 - i * 0.24
			kit.tube(0.07, 0.085, 0.36, SHELL.darkened(0.06), Vector3(side * 0.56, 0.05, z), Vector3(0, 0, side * 1.15))
			kit.tube(0.02, 0.075, 0.34, SHELL.darkened(0.16), Vector3(side * 0.76, -0.12, z), Vector3(0, 0, -side * 0.25))
	return kit.mesh()

func _bucket() -> Mesh:
	var kit := HauntedKit.new()
	DesertKit.pail(kit, 0.52, 0.38, 0.78, DesertKit.TEAL, DesertKit.SUN)
	# The handle hangs down in front of the rim, and a little sand still sticks to the top.
	kit.ring(0.53, 0.03, DesertKit.CREAM, Vector3(0, 0.02, 0), Vector3(-0.75, 0, 0), Vector3(1.02, 1, 0.98))
	kit.ball(0.3, DesertKit.SAND, Vector3(0.03, 0.78, 0), Vector3(1, 0.32, 1))
	kit.ball(0.11, DesertKit.SAND.lightened(0.12), Vector3(-0.1, 0.87, 0.05), Vector3(1, 0.7, 1))
	return kit.mesh()

static func _claw(side: float) -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.1, 0.13, 0.3, SHELL.darkened(0.06), Vector3(side * 0.08, 0.08, 0.1), Vector3(0.9, 0, -side * 0.4))
	kit.ball(0.25, SHELL, Vector3(side * 0.16, 0.26, 0.28), Vector3(0.8, 1.05, 0.9))
	# Two fat fingers with a gap in between.
	kit.tube(0.15, 0.03, 0.38, SHELL, Vector3(side * 0.27, 0.52, 0.34), Vector3(0.15, 0, -side * 0.12), Vector3(0.8, 1, 0.9))
	kit.tube(0.1, 0.02, 0.3, SHELL.lightened(0.2), Vector3(side * 0.03, 0.48, 0.36), Vector3(0.2, 0, side * 0.3), Vector3(0.9, 1, 0.9))
	return kit.mesh()
