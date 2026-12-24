class_name FrozenPenguinLook
## A tin penguin in tails, with red earmuffs against the cold.

const COAT := Color("44589f")
const BEAK := Color("ffa53d")

var toy := Node3D.new()
var _wings: Array[Node3D] = []
var _tween: Tween

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	var mat := HauntedKit.paint(visual)
	HauntedKit.put(toy, HauntedKit.once("frozen_penguin", _body), mat)
	for side: float in [-1.0, 1.0]:
		var wing := HauntedKit.put(toy, HauntedKit.once("frozen_penguin_wing", _wing), mat, Vector3(side * 0.42, 0.98, 0.0))
		wing.rotation.z = side * 0.35
		_wings.append(wing)
	HauntedKit.move_key(visual, toy, Vector3(0, 0.78, -0.62), Vector3.ZERO, 0.9)

func flap(amount: float) -> void:
	for i in 2:
		_wings[i].rotation.z = [-1.0, 1.0][i] * (0.4 + amount)

## Rears up, falls on its belly and slides.
func flop(wait: float, slide: float) -> void:
	var tw := _new_tween()
	tw.tween_property(toy, "rotation:x", -0.32, wait * 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "position:y", 0.12, wait * 0.7)
	tw.tween_property(toy, "rotation:x", 1.42, wait * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(toy, "position", Vector3(0, 0.42, -0.55), wait * 0.3)
	tw.tween_interval(slide)
	for i in 3:
		tw.tween_property(toy, "rotation:z", [0.2, -0.2, 0.0][i], 0.2)

func rest() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(toy, "rotation", Vector3.ZERO, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position", Vector3.ZERO, 0.3)

## On its back, feet in the air.
func fall() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(toy, "rotation:x", -1.5, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position", Vector3(0, 0.48, 0.4), 0.4)

func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = toy.create_tween()
	return _tween

func _body() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.5, COAT, Vector3(0, 0.62, 0), Vector3(1.0, 1.12, 0.92))
	kit.ball(0.42, FrozenKit.SNOW, Vector3(0, 0.57, 0.13), Vector3(0.9, 1.08, 0.88))
	kit.ball(0.4, COAT, Vector3(0, 1.28, 0.0), Vector3(1.04, 0.96, 0.98))
	for side: float in [-1.0, 1.0]:
		# A white mask around each eye, round cheeks, the points of the tailcoat, big flat feet.
		kit.ball(0.2, FrozenKit.SNOW, Vector3(side * 0.15, 1.28, 0.235), Vector3(0.95, 1.1, 0.75))
		kit.ball(0.062, HauntedKit.INK, Vector3(side * 0.15, 1.32, 0.385), Vector3(0.85, 1.3, 0.5))
		kit.ball(0.021, Color.WHITE, Vector3(side * 0.15 + 0.02, 1.355, 0.42))
		kit.ball(0.065, Color("ff9ab0"), Vector3(side * 0.27, 1.2, 0.32), Vector3(1, 0.65, 0.4), Vector3(0, side * 0.6, 0))
		kit.ball(0.17, COAT, Vector3(side * 0.13, 0.28, -0.44), Vector3(0.7, 1.7, 0.4), Vector3(0.5, 0, 0))
		kit.ball(0.17, BEAK, Vector3(side * 0.2, 0.07, 0.24), Vector3(1.0, 0.42, 1.35), Vector3(0, side * 0.25, 0))
		kit.ball(0.15, FrozenKit.RED, Vector3(side * 0.42, 1.3, 0.0), Vector3(0.6, 1.1, 1.1))
	kit.tube(0.11, 0.0, 0.24, BEAK, Vector3(0, 1.2, 0.47), Vector3(PI / 2 + 0.1, 0, 0), Vector3(1.15, 1, 0.75))
	# The band of the earmuffs, a bow tie and two brass buttons.
	kit.ring(0.41, 0.035, FrozenKit.GOLD, Vector3(0, 1.32, 0), Vector3(PI / 2, 0, 0), Vector3(1.03, 1, 1.03))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.1, 0.03, 0.16, FrozenKit.RED, Vector3(side * 0.09, 0.94, 0.42), Vector3(0, 0, side * PI / 2), Vector3(1, 1, 0.6))
	kit.ball(0.05, FrozenKit.GOLD, Vector3(0, 0.94, 0.46))
	for y: float in [0.72, 0.52]:
		kit.ball(0.045, FrozenKit.GOLD, Vector3(0, y, 0.5))
	return kit.mesh()

func _wing() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.28, COAT.lightened(0.06), Vector3(0, -0.24, 0), Vector3(0.36, 1.15, 0.75))
	return kit.mesh()
