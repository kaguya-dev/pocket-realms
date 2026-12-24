class_name FrozenDancerLook
## A porcelain dancer on one brass foot, in a skirt of rose-coloured ice.

const SKIN := Color("fff0e8")
const ROSE := Color("ff9cc8")
const HAIR := Color("5b3f7a")

var toy := Node3D.new()          ## leans and falls
var _spin := Node3D.new()        ## everything that turns
var _tilt := 0.0
var _busy := false

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	toy.add_child(_spin)
	var mat := HauntedKit.paint(visual)
	HauntedKit.put(toy, HauntedKit.once("frozen_dancer_foot", _foot), mat)
	HauntedKit.put(_spin, HauntedKit.once("frozen_dancer", _doll), mat)
	FrozenKit.piece("frozen_dancer_skirt", _spin, _skirt, FrozenKit.ice(visual, 0.3), Vector3(0, 0.98, 0), 0.02)
	HauntedKit.move_key(visual, _spin, Vector3(0, 1.2, -0.32), Vector3.ZERO, 0.75)

func whirl(turn: float, speed: float) -> void:
	_spin.rotation.y = fmod(_spin.rotation.y + turn, TAU)
	_tilt += turn * 0.35
	if not _busy:
		toy.rotation.x = sin(_tilt) * 0.012 * speed
		toy.rotation.z = cos(_tilt) * 0.012 * speed

## A deep bow, facing whoever she missed.
func curtsy() -> void:
	_busy = true
	var tw := toy.create_tween().set_parallel()
	tw.tween_property(_spin, "rotation:y", 0.0, 0.25)
	tw.tween_property(toy, "rotation", Vector3(0.55, 0, 0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func rest() -> void:
	_busy = false
	toy.create_tween().tween_property(toy, "rotation", Vector3.ZERO, 0.25)

func shatter() -> void:
	_busy = true
	var tw := toy.create_tween()
	tw.tween_property(toy, "rotation:z", 1.5, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "position:y", 0.3, 0.4)

## The brass foot she glides on, with the spring that holds her up.
func _foot() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(0.42, 0.38, 0.1, FrozenKit.GOLD, Vector3(0, 0.06, 0))
	kit.ring(0.4, 0.035, FrozenKit.BRASS, Vector3(0, 0.03, 0))
	kit.tube(0.16, 0.1, 0.1, FrozenKit.BRASS, Vector3(0, 0.15, 0))
	for i in 4:
		kit.ring(0.1, 0.026, FrozenKit.GOLD.lightened(0.2), Vector3(0, 0.22 + i * 0.065, 0), Vector3(0.12, 0, 0.1))
	return kit.mesh()

func _doll() -> Mesh:
	var kit := FrozenKit.new()
	# One leg down to a point, the other foot tucked against its knee.
	kit.tube(0.055, 0.1, 0.56, SKIN, Vector3(0, 0.72, 0))
	kit.tube(0.02, 0.062, 0.2, ROSE, Vector3(0, 0.5, 0))
	kit.tube(0.09, 0.07, 0.36, SKIN, Vector3(0.17, 0.82, 0.08), Vector3(0.25, 0, 0.95))
	kit.tube(0.05, 0.075, 0.34, SKIN, Vector3(0.18, 0.66, 0.12), Vector3(0.1, 0, -0.8))
	kit.ball(0.07, ROSE, Vector3(0.05, 0.57, 0.13), Vector3(1.3, 0.8, 0.9), Vector3(0, 0, -0.8))
	# Bodice with a brass sash.
	kit.tube(0.15, 0.2, 0.34, ROSE.darkened(0.06), Vector3(0, 1.18, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	kit.ring(0.16, 0.035, FrozenKit.GOLD, Vector3(0, 1.03, 0), Vector3.ZERO, Vector3(1, 1, 0.85))
	kit.ball(0.17, SKIN, Vector3(0, 1.36, 0), Vector3(1.1, 0.5, 0.8))
	kit.tube(0.065, 0.06, 0.14, SKIN, Vector3(0, 1.44, 0))
	# Arms in a ring over her head.
	for side: float in [-1.0, 1.0]:
		kit.tube(0.06, 0.05, 0.42, SKIN, Vector3(side * 0.36, 1.52, 0.02), Vector3(0, 0, -side * 0.75))
		kit.ball(0.055, SKIN, Vector3(side * 0.5, 1.69, 0.03))
		kit.tube(0.05, 0.04, 0.46, SKIN, Vector3(side * 0.4, 1.9, 0.05), Vector3(0, 0, side * 0.45))
		kit.ball(0.06, SKIN, Vector3(side * 0.27, 2.11, 0.06), Vector3(1.2, 0.8, 0.8))
		kit.ring(0.058, 0.02, FrozenKit.GOLD, Vector3(side * 0.31, 2.06, 0.06), Vector3(0, 0, side * 0.45))
	kit.ball(0.31, SKIN, Vector3(0, 1.72, 0.02), Vector3(1.0, 0.98, 0.96))
	kit.ball(0.33, HAIR, Vector3(0, 1.78, -0.05), Vector3(1.0, 0.94, 0.94))
	kit.ball(0.15, HAIR, Vector3(0, 2.1, -0.1))
	kit.ring(0.13, 0.03, FrozenKit.GOLD, Vector3(0, 2.0, -0.08), Vector3(0.25, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.15, HAIR, Vector3(side * 0.15, 1.92, 0.19), Vector3(1.1, 0.55, 0.6), Vector3(0, 0, -side * 0.45))
		kit.ball(0.05, HauntedKit.INK, Vector3(side * 0.12, 1.71, 0.3), Vector3(0.9, 1.35, 0.5))
		kit.ball(0.017, Color.WHITE, Vector3(side * 0.12 + 0.015, 1.74, 0.325))
		kit.box(Vector3(0.07, 0.018, 0.02), HauntedKit.INK, Vector3(side * 0.165, 1.77, 0.285), Vector3(0, side * 0.4, side * 0.5))
		kit.ball(0.055, Color("ff8fa8"), Vector3(side * 0.2, 1.62, 0.25), Vector3(1.0, 0.7, 0.4), Vector3(0, side * 0.6, 0))
	kit.ball(0.035, FrozenKit.RED, Vector3(0, 1.585, 0.31), Vector3(1.2, 0.7, 0.5))
	return kit.mesh()

## Three layers of pointed ice petals.
func _skirt(kit: FrozenKit) -> void:
	for layer in [[0.66, 0.0, 12, ROSE], [0.52, 0.07, 10, ROSE.lightened(0.35)], [0.36, 0.13, 8, Color("ffe3f2")]]:
		for i in layer[2]:
			var a: float = TAU * (i + 0.5 * (layer[2] % 4)) / layer[2]
			kit.gem([[0.0, 0.0], [0.15 * layer[0] / 0.6, layer[0] * 0.62], [0.0, layer[0]]], 4, layer[3],
				Vector3(0, layer[1], 0), Vector3(PI / 2 + 0.12, a, 0), Vector3(1, 1, 0.32))
