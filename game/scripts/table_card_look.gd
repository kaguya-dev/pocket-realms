class_name TableCardLook
extends TableLook
## A playing card that thinks it is a shark. Seen from the front it is wide; when it charges it turns
## its edge to you, and only the fin and the teeth are left.

const FACE := TableKit.IVORY
const BACK := TableKit.NAVY

var _turned := 0.0               ## 1 = edge-on, like a shark
var _legs: MeshInstance3D

func _build(visual: CharacterVisual) -> void:
	_part("card", _body, Vector3(0, 0.98, 0))
	_legs = _part("card_legs", _feet, Vector3(0, 0.24, 0))
	HauntedKit.move_key(visual, toy, Vector3(-0.2, 0.7, -0.14), Vector3.ZERO, 0.85)

func move(age: float, speed: float, delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 4.0, 0.0, 1.2)
	_legs.rotation.x = sin(age * 18.0) * 0.4 * fast
	toy.rotation.y = lerpf(toy.rotation.y, _turned * PI / 2.0, 1.0 - exp(-14.0 * delta))
	toy.rotation.z = lerpf(toy.rotation.z, sin(age * 6.0) * 0.2 if dizzy else sin(age * 3.0) * 0.06, 1.0 - exp(-10.0 * delta))
	toy.position.y = absf(sin(age * 9.0)) * 0.1 * fast

func aim(seconds: float) -> void:
	_turned = 1.0
	var tw := _new_tween()
	tw.tween_property(toy, "position:z", -0.5, seconds * 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position:z", 0.0, 0.08)

func rest() -> void:
	_turned = 0.0
	_new_tween().tween_property(toy, "position:z", 0.0, 0.15)

## Flat on its face, as cards do.
func fall() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(toy, "rotation", Vector3(-PI / 2.0, 0, 0), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(toy, "position", Vector3(0, 0.12, 0.5), 0.5)

## The card's plane is x/y. Its shark side runs along x, so that it leads when the card is turned.
static func _body() -> Mesh:
	var kit := HauntedKit.new()
	var card := LevelKit.new()
	card.box(Vector3(1.02, 1.42, 0.1), Vector3.ZERO, FACE, 0.045).box(Vector3(0.84, 1.24, 0.03), Vector3(0, 0, -0.045), BACK, 0.01)
	for corner: float in [-1.0, 1.0]:
		TableKit.sign_(card, 1, 0.11, Vector3(corner * 0.37, -corner * 0.54, 0.056), Basis(Vector3.BACK, PI if corner > 0.0 else 0.0), TableKit.PLUM)
	TableKit.sign_(card, 1, 0.3, Vector3(0, 0, -0.065), Basis(Vector3.UP, PI), TableKit.BRASS)
	TableKit.pour(card, kit)
	# A fin on top and a tail behind, both flat like the card.
	kit.tube(0.32, 0.02, 0.5, BACK.lightened(0.1), Vector3(0.06, 0.92, 0), Vector3(0, 0, 0.3), Vector3(1, 1, 0.2))
	kit.tube(0.26, 0.02, 0.42, BACK.lightened(0.1), Vector3(0.66, 0.0, 0), Vector3(0, 0, -PI / 2 + 0.3), Vector3(1, 1, 0.2))
	# The grin goes around the leading edge, so it shows from both sides.
	DesertKit.eyes(kit, 0.2, 0.13, Vector3(-0.05, 0.28, 0.07), Color(0, 0, 0, 0))
	TableLook.brows(kit, 0.2, 0.12, Vector3(-0.05, 0.28, 0.07))
	kit.ball(0.3, HauntedKit.INK, Vector3(-0.05, -0.14, 0.05), Vector3(1.15, 0.52, 0.16))
	for i in 5:
		var x := -0.05 + (i - 2) * 0.12
		kit.tube(0.055, 0.0, 0.13, Color.WHITE, Vector3(x, -0.06, 0.1), Vector3(PI, 0, 0), Vector3(1, 1, 0.5))
		if i in [1, 2, 3]:
			kit.tube(0.05, 0.0, 0.11, Color.WHITE, Vector3(x + 0.03, -0.22, 0.1), Vector3.ZERO, Vector3(1, 1, 0.5))
	for i in 3:
		kit.tube(0.07, 0.0, 0.17, Color.WHITE, Vector3(-0.56, -0.02 - i * 0.14, 0), Vector3(0, 0, PI / 2))
	return kit.mesh()

static func _feet() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.tube(0.05, 0.06, 0.22, BACK, Vector3(side * 0.2, -0.05, 0)).ball(0.12, HauntedKit.INK, Vector3(side * 0.2, -0.17, 0.05), Vector3(1, 0.6, 1.4))
	return kit.mesh()
