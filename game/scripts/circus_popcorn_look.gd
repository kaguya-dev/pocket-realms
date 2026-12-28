class_name CircusPopcornLook
extends CircusLook
## A striped box, far too full, with a face that says: no refunds.

var _corn: MeshInstance3D
var _legs: MeshInstance3D

func _build(visual: CharacterVisual) -> void:
	_part("popcorn", _box, Vector3(0, 0.3, 0))
	_corn = _part("popcorn_top", _heap, Vector3(0, 1.2, 0))
	_legs = _part("popcorn_legs", legs.bind(CircusKit.RED, 0.2, 0.15))
	HauntedKit.move_key(visual, toy, Vector3(0, 0.8, -0.5), Vector3.ZERO, 0.95)

func move(age: float, speed: float, delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 2.8, 0.0, 1.2)
	_legs.rotation.x = sin(age * 13.0) * 0.4 * fast
	if not _free(): return
	toy.rotation.z = sin(age * 9.0) * 0.12 * fast + swing(delta) * 0.5 + (sin(age * 6.0) * 0.16 if dizzy else 0.0)
	toy.position.y = absf(sin(age * 9.0)) * 0.1 * fast
	_corn.position.y = 1.2 + sin(age * 4.0) * 0.02

func rattle(seconds: float) -> void:
	var tw := _new_tween()
	var many := int(seconds / 0.07)
	for i in many: tw.tween_property(toy, "rotation:z", 0.13 * (1.0 if i % 2 else -1.0) * (0.4 + float(i) / many), 0.07)
	tw.tween_property(toy, "rotation:z", 0.0, 0.1)

func spit() -> void:
	var tw := _corn.create_tween()
	tw.tween_property(_corn, "scale", Vector3(0.85, 1.6, 0.85), 0.07)
	tw.tween_property(_corn, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Looks into itself. Nothing there. Shakes until there is.
func empty(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(_corn, "scale", Vector3(0.8, 0.12, 0.8), 0.15)
	tw.tween_property(toy, "rotation:x", 0.5, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(seconds - 0.8, 0.1))
	tw.tween_property(toy, "rotation:x", 0.0, 0.2)
	tw.parallel().tween_property(_corn, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func rest() -> void:
	_corn.scale = Vector3.ONE
	super()

static func _box() -> Mesh:
	var from := LevelKit.new()
	# Four flat sides that lean out, in stripes, and a zigzag rim.
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		from.at(Vector3.ZERO, turn)
		for i in 5:
			var a := (i - 2.5) / 5.0
			var b := (i - 1.5) / 5.0
			var color: Color = CircusKit.RED if i % 2 == 0 else CircusKit.CREAM
			from.quad(Vector3(a * 0.66, 0, 0.33), Vector3(b * 0.66, 0, 0.33), Vector3(b * 1.0, 0.9, 0.5), Vector3(a * 1.0, 0.9, 0.5), color, Vector3.BACK)
			from.tri(Vector3(a, 0.9, 0.5), Vector3(b, 0.9, 0.5), Vector3((a + b) * 0.5, 1.04, 0.525), color, Vector3.BACK)
	from.at(Vector3.ZERO).box(Vector3(0.62, 0.06, 0.62), Vector3(0, 0.0, 0), CircusKit.WINE, 0.01).box(Vector3(0.94, 0.04, 0.94), Vector3(0, 0.86, 0), CircusKit.CREAM, 0.01)
	var kit := TableKit.pour(from, HauntedKit.new())
	# A round label for a face.
	kit.ball(0.37, CircusKit.CREAM, Vector3(0, 0.5, 0.36), Vector3(1.05, 0.9, 0.26), Vector3(0.18, 0, 0)).ring(0.36, 0.035, CircusKit.GOLD, Vector3(0, 0.5, 0.43), Vector3(PI / 2.0 + 0.18, 0, 0), Vector3(1.05, 1, 0.9))
	eyes(kit, 0.15, 0.062, Vector3(0, 0.57, 0.475), 0.1)
	brow(kit, 0.15, 0.17, Vector3(0, 0.69, 0.47), 0.4)
	kit.ball(0.1, HauntedKit.INK, Vector3(0, 0.38, 0.44), Vector3(1.3, 0.55, 0.4)).ball(0.05, CircusKit.CREAM, Vector3(0.03, 0.4, 0.475), Vector3(1.3, 0.6, 0.5))
	for side: float in [-1.0, 1.0]: kit.ball(0.12, CircusKit.CREAM, Vector3(side * 0.6, 0.5, 0.06)).tube(0.045, 0.045, 0.2, CircusKit.RED, Vector3(side * 0.5, 0.54, 0.03), Vector3(0, 0, side * 1.2))
	return kit.mesh()

static func _heap() -> Mesh:
	var from := LevelKit.new()
	for i in 13:
		var out := 0.036 * i
		CircusKit.corn(from, 0.17, Vector3(sin(i * 2.4) * out, 0.24 - 0.018 * i + 0.03 * (i % 2), cos(i * 2.4) * out))
	return CircusKit.toy(from)
