class_name CircusClownLook
extends CircusLook
## An egg that somebody painted a clown on: heavy below, a ruff, two tufts of hair and a hat that is far too small.

const COAT := CircusKit.TEAL
const HAIR := Color("f08a3c")

func _build(visual: CharacterVisual) -> void:
	_part("clown", _body)
	HauntedKit.move_key(visual, toy, Vector3(0, 0.62, -0.56), Vector3.ZERO, 0.95)

func move(age: float, speed: float, delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 3.5, 0.0, 1.2)
	var lean := swing(delta)
	if _free():
		toy.rotation.z = sin(age * 7.5) * (0.06 + 0.3 * fast + (0.35 if dizzy else 0.0))
		toy.rotation.x = -lean * 0.8 + sin(age * 5.3) * (0.25 if dizzy else 0.03)
		toy.position.x = -sin(age * 7.5) * 0.16 * fast

## As far back as it goes, and over three times.
func lean(seconds: float, dash: float) -> void:
	var tw := _new_tween()
	tw.tween_property(toy, "rotation:x", -0.95, seconds * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "rotation:x", -1.1, seconds * 0.2)
	tw.tween_property(toy, "rotation:x", TAU, dash)
	tw.parallel().tween_property(toy, "position:y", 0.35, dash * 0.5)
	tw.tween_property(toy, "position:y", 0.0, 0.12)
	tw.tween_callback(func(): toy.rotation.x = 0.0)

func rest() -> void:
	toy.rotation.x = fposmod(toy.rotation.x + PI, TAU) - PI
	if _free(): super()

static func little() -> Mesh: return HauntedKit.once("c_clown", _body)

static func _body() -> Mesh:
	var kit := HauntedKit.new().ball(0.56, COAT, Vector3(0, 0.52, 0), Vector3(1, 0.94, 1)).ball(0.44, COAT.lightened(0.08), Vector3(0, 0.82, 0), Vector3(1, 0.7, 1))
	# Weighted foot, a belt of diamonds, two buttons.
	kit.tube(0.36, 0.5, 0.2, CircusKit.RED, Vector3(0, 0.13, 0))
	for i in 8:
		var a := TAU * i / 8.0
		kit.box(Vector3(0.2, 0.2, 0.06), CircusKit.GOLD if i % 2 else CircusKit.CREAM, Vector3(sin(a) * 0.55, 0.42, cos(a) * 0.55), (Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI / 4.0)).get_euler())
	for y: float in [0.72, 0.9]: kit.ball(0.075, CircusKit.RED, Vector3(0, y, 0.5 - (y - 0.72) * 0.7), Vector3(1, 1, 0.6))
	ruff(kit, 0.36, Vector3(0, 1.04, 0), CircusKit.CREAM, CircusKit.PINK)
	kit.ball(0.4, CircusKit.CREAM, Vector3(0, 1.32, 0), Vector3(1, 0.96, 0.96))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.19, HAIR, Vector3(side * 0.42, 1.42, -0.02)).ball(0.15, HAIR.lightened(0.1), Vector3(side * 0.5, 1.28, 0.0)).ball(0.13, HAIR, Vector3(side * 0.36, 1.58, -0.04))
		kit.ball(0.12, CircusKit.CREAM, Vector3(side * 0.62, 0.86, 0.12)).tube(0.1, 0.12, 0.09, CircusKit.GOLD, Vector3(side * 0.55, 0.86, 0.08), Vector3(0, 0, side * 1.4))
	# The face: a nose, a crooked grin, and one brow that means it.
	kit.ball(0.12, CircusKit.RED, Vector3(0, 1.29, 0.4)).ball(0.2, CircusKit.RED, Vector3(0, 1.13, 0.3), Vector3(1.15, 0.36, 0.4)).ball(0.15, HauntedKit.INK, Vector3(0, 1.135, 0.345), Vector3(1.1, 0.25, 0.4))
	eyes(kit, 0.17, 0.065, Vector3(0, 1.42, 0.35))
	brow(kit, 0.18, 0.17, Vector3(0, 1.54, 0.33), -0.4)
	kit.tube(0.2, 0.2, 0.04, CircusKit.NAVY, Vector3(0.1, 1.68, 0), Vector3(0, 0, -0.25)).tube(0.13, 0.11, 0.2, CircusKit.NAVY, Vector3(0.13, 1.78, 0), Vector3(0, 0, -0.25)).tube(0.137, 0.13, 0.06, CircusKit.GOLD, Vector3(0.115, 1.72, 0), Vector3(0, 0, -0.25))
	return kit.mesh()
