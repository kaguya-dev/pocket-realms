class_name FrozenSnowmanLook
## A snowman who wears a sousaphone: the tube goes round his belly, the bell shines over his head.

const SCARF := Color("22a6a0")
const COAL := Color("4a4266")

var toy := Node3D.new()
var _bell: MeshInstance3D
var _belly: MeshInstance3D
var _tween: Tween

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	var mat := HauntedKit.paint(visual)
	_belly = HauntedKit.put(toy, HauntedKit.once("frozen_snowman", _body), mat)
	_bell = HauntedKit.put(toy, HauntedKit.once("frozen_snowman_bell", _horn), mat, Vector3(-0.42, 1.62, -0.12))
	HauntedKit.move_key(visual, toy, Vector3(0, 0.75, -0.78), Vector3.ZERO, 0.95)

## Sucks in air: the belly swells, the bell leans back.
func breathe(seconds: float) -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(_belly, "scale", Vector3(1.14, 1.05, 1.14), seconds).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bell, "scale", Vector3.ONE * 0.86, seconds)
	tw.tween_property(_bell, "rotation:x", -0.3, seconds)

func toot() -> void:
	var tw := _new_tween()
	tw.tween_property(_bell, "scale", Vector3.ONE * 1.3, 0.07)
	tw.parallel().tween_property(_bell, "rotation:x", 0.2, 0.07)
	tw.parallel().tween_property(_belly, "scale", Vector3(0.92, 1.0, 0.92), 0.1)
	tw.tween_property(_bell, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_bell, "rotation:x", 0.0, 0.3)
	tw.parallel().tween_property(_belly, "scale", Vector3.ONE, 0.3)

func rest() -> void:
	var tw := _new_tween().set_parallel()
	for part: MeshInstance3D in [_bell, _belly]:
		tw.tween_property(part, "scale", Vector3.ONE, 0.2)
		tw.tween_property(part, "rotation:x", 0.0, 0.2)

## A heap of snow with a horn lying in it.
func melt() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(_belly, "scale", Vector3(1.4, 0.16, 1.4), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_bell, "position", Vector3(-0.3, 0.42, 0.3), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bell, "rotation", Vector3(-0.7, 0.3, 0.6), 0.45)

func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = toy.create_tween()
	return _tween

func _body() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.6, FrozenKit.SNOW, Vector3(0, 0.52, 0), Vector3(1.0, 0.92, 1.0))
	kit.ball(0.7, FrozenKit.SHADE, Vector3(0, 0.1, 0), Vector3(1.0, 0.2, 1.0))
	kit.ball(0.44, FrozenKit.SNOW, Vector3(0, 1.32, 0.04), Vector3(1.05, 0.96, 1.0))
	# Coal eyes, a carrot, puffed cheeks around the mouthpiece.
	for side: float in [-1.0, 1.0]:
		kit.ball(0.068, HauntedKit.INK, Vector3(side * 0.17, 1.44, 0.43), Vector3(0.9, 1.25, 0.5))
		kit.ball(0.022, Color.WHITE, Vector3(side * 0.17 + 0.02, 1.475, 0.465))
		kit.ball(0.13, Color("ffc4d2"), Vector3(side * 0.24, 1.23, 0.36), Vector3(1, 0.85, 0.7))
		kit.ball(0.1, COAL, Vector3(side * 0.2, 1.6, 0.36), Vector3(1.0, 0.28, 0.4), Vector3(0, 0, side * 0.35))
	kit.tube(0.09, 0.0, 0.4, Color("ff8a3a"), Vector3(0, 1.36, 0.62), Vector3(PI / 2 + 0.08, 0, 0))
	# Scarf with a loose end, two buttons.
	kit.ring(0.34, 0.1, SCARF, Vector3(0, 1.0, 0.02), Vector3(0.08, 0, 0), Vector3(1, 1.1, 1))
	kit.box(Vector3(0.19, 0.42, 0.07), SCARF.lightened(0.08), Vector3(0.24, 0.8, 0.5), Vector3(-0.25, 0.4, 0.12))
	kit.box(Vector3(0.2, 0.07, 0.08), FrozenKit.GOLD, Vector3(0.255, 0.62, 0.55), Vector3(-0.25, 0.4, 0.12))
	for y: float in [0.62, 0.4]:
		kit.ball(0.06, COAL, Vector3(-0.08, y, 0.59), Vector3(1, 1, 0.5))
	# A small bowler hat.
	kit.tube(0.42, 0.42, 0.06, COAL, Vector3(0.12, 1.68, 0.0), Vector3(0, 0, -0.18))
	kit.ball(0.29, COAL, Vector3(0.14, 1.75, 0.0), Vector3(1, 0.95, 1), Vector3(0, 0, -0.18))
	kit.ring(0.285, 0.04, SCARF, Vector3(0.13, 1.74, 0), Vector3(0, 0, -0.18))
	# The tube of the horn: round his belly from one shoulder to the other hip, and up to his lips.
	kit.ring(0.68, 0.1, FrozenKit.GOLD, Vector3(0, 0.72, 0), Vector3(0.12, 0, 0.62), Vector3(1.0, 1.0, 1.02))
	kit.ring(0.66, 0.035, FrozenKit.BRASS, Vector3(0.05, 0.63, 0), Vector3(0.12, 0, 0.62), Vector3(1.05, 1.0, 1.08))
	kit.tube(0.05, 0.055, 0.86, FrozenKit.GOLD, Vector3(-0.24, 0.83, 0.61), Vector3(-0.08, 0, -0.52))
	kit.tube(0.05, 0.09, 0.1, FrozenKit.BRASS, Vector3(-0.01, 1.22, 0.5), Vector3(-1.2, 0, 0))
	for i in 3:
		kit.tube(0.05, 0.05, 0.2, FrozenKit.BRASS, Vector3(0.24 - i * 0.13, 0.74 - i * 0.09, 0.72), Vector3(0, 0, 0.62))
		kit.ball(0.05, FrozenKit.SNOW, Vector3(0.17 - i * 0.13, 0.85 - i * 0.09, 0.73))
	return kit.mesh()

## The bell, seen from its stem: it opens forward and a little up.
func _horn() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(0.09, 0.11, 1.32, FrozenKit.GOLD, Vector3(-0.09, -0.5, -0.05), Vector3(0, 0, -0.1))
	kit.ball(0.15, FrozenKit.GOLD, Vector3(-0.02, 0.16, -0.04))
	var way := Vector3(PI / 2 - 0.25, 0, 0)
	var ahead := Basis.from_euler(way) * Vector3.UP
	var at := Vector3(0, 0.2, 0.02)
	kit.tube(0.14, 0.24, 0.26, FrozenKit.GOLD, at + ahead * 0.13, way)
	kit.tube(0.24, 0.46, 0.18, FrozenKit.GOLD, at + ahead * 0.35, way)
	kit.tube(0.46, 0.64, 0.08, FrozenKit.GOLD.lightened(0.15), at + ahead * 0.48, way)
	kit.ring(0.62, 0.05, FrozenKit.BRASS, at + ahead * 0.52, way)
	kit.ball(0.5, Color("8a5a34"), at + ahead * 0.5, Vector3(1, 0.08, 1), way)
	kit.ball(0.24, Color("5e3a30"), at + ahead * 0.53, Vector3(1, 0.1, 1), way)
	return kit.mesh()
