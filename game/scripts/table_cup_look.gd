class_name TableCupLook
extends TableLook
## A leather dice cup on two feet. The dice in it are its teeth, its hair and what it throws.

const LEATHER := Color("b0714a")

var _dice: MeshInstance3D
var _shake := 0.0

func _build(visual: CharacterVisual) -> void:
	_part("cup", _body)
	_dice = _part("cup_dice", _heap, Vector3(0, 1.12, 0))
	HauntedKit.move_key(visual, toy, Vector3(0, 0.6, -0.56), Vector3.ZERO, 0.95)

func move(age: float, speed: float, _delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 2.5, 0.0, 1.2)
	toy.rotation.z = sin(age * 10.0) * 0.13 * fast + sin(age * 38.0) * 0.1 * _shake + (sin(age * 5.0) * 0.18 if dizzy else 0.0)
	toy.position.y = absf(sin(age * 10.0)) * 0.12 * fast
	_dice.position.y = 1.12 + absf(sin(age * 31.0)) * 0.2 * _shake
	_dice.rotation.y = sin(age * 23.0) * 0.4 * _shake

## Rattles, leans back, and tips forward when the dice go out.
func rattle(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(self, "_shake", 1.0, 0.1)
	tw.parallel().tween_property(toy, "rotation:x", -0.35, seconds * 0.8)
	tw.tween_interval(seconds * 0.12)
	tw.tween_property(toy, "rotation:x", 0.6, 0.07)
	tw.parallel().tween_property(self, "_shake", 0.0, 0.05)
	tw.parallel().tween_property(_dice, "scale", Vector3.ONE * 0.1, 0.06)
	tw.tween_property(toy, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_dice, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func rest() -> void:
	super()
	_shake = 0.0
	_dice.scale = Vector3.ONE

static func _body() -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.4, 0.44, 0.12, TableKit.DARK, Vector3(0, 0.22, 0)).tube(0.43, 0.53, 0.8, LEATHER, Vector3(0, 0.66, 0))
	kit.tube(0.56, 0.58, 0.14, TableKit.DARK, Vector3(0, 1.08, 0)).tube(0.5, 0.5, 0.02, HauntedKit.INK, Vector3(0, 1.155, 0))
	kit.ring(0.49, 0.03, TableKit.BRASS, Vector3(0, 0.4, 0)).ring(0.565, 0.035, TableKit.BRASS, Vector3(0, 0.98, 0))
	for i in 9:
		var a := TAU * i / 9.0 + PI
		kit.ball(0.04, TableKit.BRASS, Vector3(sin(a) * 0.45, 0.22, cos(a) * 0.45))
	DesertKit.eyes(kit, 0.17, 0.14, Vector3(0, 0.76, 0.47), LEATHER.darkened(0.15))
	# A mouth with two dice for teeth.
	kit.ball(0.2, HauntedKit.INK, Vector3(0, 0.5, 0.42), Vector3(1.15, 0.5, 0.4))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.11, 0.11, 0.08), TableKit.IVORY, Vector3(side * 0.075, 0.54, 0.485)).ball(0.02, HauntedKit.INK, Vector3(side * 0.075, 0.54, 0.525))
		kit.tube(0.07, 0.08, 0.2, TableKit.DARK, Vector3(side * 0.2, 0.12, 0)).ball(0.15, TableKit.DARK, Vector3(side * 0.2, 0.06, 0.07), Vector3(1, 0.6, 1.4))
	return kit.mesh()

static func _heap() -> Mesh:
	var kit := LevelKit.new()
	for i in 4:
		var color: Color = [TableKit.IVORY, TableKit.SKY, TableKit.IVORY, TableKit.BRASS][i]
		TableKit.die(kit, 0.32, Vector3([-0.18, 0.17, 0.02, 0.05][i], [0.06, 0.04, 0.24, 0.02][i], [0.1, 0.12, -0.02, -0.22][i]), Basis(Vector3(1, i, 0.5).normalized(), 0.6 + i), color, HauntedKit.INK, 6)
	return TableKit.pour(kit, HauntedKit.new()).mesh()
