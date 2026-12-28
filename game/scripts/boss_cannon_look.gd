class_name BossCannonLook
extends DesertKnightLook
## Barnaby Boom: a man from the belt up and a cannon from the belt down. Round helmet with a star, goggles that have seen
## everything, a moustache that has been on fire twice.

const IRON := Color("52477a")
const SUIT := CircusKit.RED
const SKIN := Color("edb98c")
const HAIR := Color("8a4a34")

func _init(visual: CharacterVisual) -> void:
	super(visual)
	visual.key.scale = Vector3.ONE * 1.1
	visual.key.position = Vector3(0, 0.05, -0.78)

func _shape(part: String) -> Mesh:
	return HauntedKit.once("cannon_" + part, {"keep": _barrel, "chest": _jacket, "tower1": _rocket, "tower-1": _rocket, "helmet": _head,
		"eyes": _looks, "arm": _sleeve, "fist": _glove, "spade": _ram, "shield": _shot}[part])

func _lift() -> float: return 0.42
func _tilt() -> float: return -0.36

## A short fat mortar on two wheels, fuse at the back, muzzle around his belt.
func _barrel() -> Mesh:
	var kit := HauntedKit.new().ball(0.76, IRON, Vector3(0, 0.66, 0), Vector3(1, 0.8, 1)).tube(0.74, 0.86, 0.6, IRON.lightened(0.05), Vector3(0, 0.96, 0))
	kit.tube(0.95, 0.95, 0.2, CircusKit.GOLD, Vector3(0, 1.28, 0)).tube(0.76, 0.76, 0.03, HauntedKit.INK, Vector3(0, 1.385, 0)).ring(0.79, 0.055, CircusKit.GOLD, Vector3(0, 0.78, 0))
	DesertKit.star(kit, 0.3, CircusKit.GOLD, Vector3(0, 0.86, 0.8), Vector3(0.1, 0, 0))
	kit.box(Vector3(1.3, 0.2, 0.9), CircusKit.WOOD, Vector3(0, 0.3, 0)).tube(0.05, 0.05, 0.34, CircusKit.CREAM, Vector3(0, 0.66, -0.86), Vector3(-0.9, 0, 0))
	DesertKit.star(kit, 0.13, Color("ffb13d"), Vector3(0, 0.79, -1.02))
	for side: float in [-1.0, 1.0]:
		var flat := Vector3(0, 0, PI / 2.0)
		kit.tube(0.58, 0.58, 0.16, SUIT, Vector3(side * 0.92, 0.56, 0), flat).ring(0.56, 0.075, CircusKit.GOLD, Vector3(side * 0.92, 0.56, 0), flat).tube(0.44, 0.44, 0.18, CircusKit.CREAM, Vector3(side * 0.92, 0.56, 0), flat)
		for i in 3: kit.box(Vector3(0.2, 0.13, 0.96), SUIT, Vector3(side * 0.93, 0.56, 0), Vector3(PI * i / 3.0, 0, 0))
		kit.ball(0.16, CircusKit.GOLD, Vector3(side * 1.02, 0.56, 0))
	return kit.mesh()

func _jacket() -> Mesh:
	var kit := HauntedKit.new().tube(0.44, 0.5, 0.6, SUIT, Vector3(0, -0.06, 0)).ball(0.5, SUIT.lightened(0.06), Vector3(0, 0.2, 0), Vector3(1.06, 0.5, 0.98))
	kit.box(Vector3(0.44, 0.62, 0.08), CircusKit.CREAM, Vector3(0, -0.06, 0.44), Vector3(-0.1, 0, 0))
	for side: float in [-1.0, 1.0]:
		for i in 3: kit.ball(0.05, CircusKit.GOLD, Vector3(side * 0.15, 0.14 - i * 0.18, 0.5 - i * 0.02))
		kit.box(Vector3(0.12, 0.7, 0.1), CircusKit.GOLD, Vector3(side * 0.3, -0.04, 0.4), Vector3(-0.1, side * 0.3, side * 0.1))
	# A white scarf that has been blown about.
	kit.ring(0.33, 0.12, CircusKit.CREAM, Vector3(0, 0.36, 0.02), Vector3(0.12, 0, 0))
	return kit.tube(0.14, 0.09, 0.56, CircusKit.CREAM, Vector3(-0.32, 0.36, -0.46), Vector3(-1.25, 0.4, 0), Vector3(1, 1, 0.4)).mesh()

## Something to help him along. One burns out with every phase.
func _rocket() -> Mesh:
	var kit := HauntedKit.new().tube(0.15, 0.15, 0.42, CircusKit.TEAL, Vector3(0, 0.2, 0)).tube(0.18, 0.0, 0.24, CircusKit.GOLD, Vector3(0, 0.52, 0)).ring(0.15, 0.03, CircusKit.CREAM, Vector3(0, 0.1, 0)).ring(0.15, 0.03, CircusKit.CREAM, Vector3(0, 0.3, 0))
	for i in 3: kit.box(Vector3(0.03, 0.22, 0.2), CircusKit.RED, LevelPlan.toward(i * TAU / 3.0) * 0.18 + Vector3.UP * 0.05, Vector3(0, i * TAU / 3.0, 0))
	return kit.mesh()

func _head() -> Mesh:
	var kit := HauntedKit.new().tube(0.24, 0.24, 0.16, SKIN, Vector3(0, -0.02, 0)).ball(0.5, SKIN, Vector3(0, 0.36, 0), Vector3(1.0, 0.98, 0.95)).ball(0.13, SKIN.lightened(0.2), Vector3(0, 0.3, 0.5), Vector3(1.1, 1, 1))
	kit.ball(0.565, CircusKit.CREAM, Vector3(0, 0.5, -0.05), Vector3(1, 0.98, 1)).box(Vector3(0.9, 0.3, 0.5), SKIN, Vector3(0, 0.36, 0.2))
	for i in 3: kit.box(Vector3(0.12, 0.1, 1.0), [CircusKit.RED, CircusKit.CREAM, CircusKit.RED][i], Vector3((i - 1) * 0.15, 1.0 - absf(i - 1) * 0.02, -0.08), Vector3(0.12, 0, 0))
	DesertKit.star(kit, 0.17, CircusKit.GOLD, Vector3(0, 0.86, 0.4), Vector3(-0.75, 0, 0))
	# Goggles pushed up, a strap, a moustache singed at one end, and soot.
	kit.ring(0.575, 0.05, HauntedKit.INK, Vector3(0, 0.62, -0.05), Vector3(0.1, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.16, 0.16, 0.1, CircusKit.GOLD, Vector3(side * 0.2, 0.67, 0.5), Vector3(PI / 2.0 - 0.3, 0, 0)).tube(0.125, 0.125, 0.11, Color("8fd8e8"), Vector3(side * 0.2, 0.675, 0.51), Vector3(PI / 2.0 - 0.3, 0, 0))
		kit.ball(0.15, HAIR, Vector3(side * 0.16, 0.19, 0.5), Vector3(1.45, 0.72, 0.6), Vector3(0, side * 0.25, side * 0.22)).ball(0.11, HAIR, Vector3(side * 0.38, 0.27, 0.42), Vector3(1.3, 0.75, 0.6), Vector3(0, side * 0.5, side * 0.75))
		kit.ball(0.11, HAIR.darkened(0.1), Vector3(side * 0.2, 0.5, 0.45), Vector3(1.2, 0.32, 0.5), Vector3(0, 0, side * 0.3)).box(Vector3(0.09, 0.34, 0.12), HauntedKit.INK, Vector3(side * 0.47, 0.18, 0.12))
	kit.ball(0.07, HauntedKit.INK, Vector3(0.49, 0.37, 0.36))
	return kit.ball(0.11, HauntedKit.INK, Vector3(0, 0.05, 0.42), Vector3(1.2, 0.5, 0.5)).mesh()

func _looks() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]: kit.ball(0.055, HauntedKit.INK, Vector3(side * 0.19, 0.4, 0.465), Vector3(0.9, 1.35, 0.5))
	return kit.mesh()

func _sleeve() -> Mesh: return HauntedKit.new().ball(0.19, SUIT).tube(0.14, 0.18, 0.26, SUIT.lightened(0.07), Vector3(0, 0.12, 0)).mesh()

func _glove() -> Mesh:
	var kit := HauntedKit.new().ball(0.14, SUIT).tube(0.14, 0.17, 0.22, SUIT.lightened(0.07), Vector3(0, 0.12, 0)).tube(0.17, 0.25, 0.18, CircusKit.CREAM, Vector3(0, 0.26, 0)).ball(0.2, CircusKit.CREAM, Vector3(0, 0.42, 0))
	for i in 3: kit.ball(0.08, CircusKit.CREAM, Vector3((i - 1) * 0.12, 0.52, 0.1))
	return kit.mesh()

## What he stuffs himself down with: a stick with a brush at one end and a match at the other.
func _ram() -> Mesh:
	var kit := HauntedKit.new().tube(0.06, 0.06, 1.9, CircusKit.WOOD, Vector3(0, 0.45, 0))
	for i in 3: kit.tube(0.075, 0.075, 0.08, CircusKit.GOLD, Vector3(0, 0.75 + i * 0.16, 0))
	kit.tube(0.25, 0.25, 0.4, IRON, Vector3(0, 1.52, 0))
	for i in 8: kit.ball(0.1, CircusKit.CREAM, LevelPlan.toward(i * TAU / 8.0) * 0.24 + Vector3.UP * (1.44 + 0.16 * (i % 2)))
	return kit.ball(0.22, CircusKit.CREAM, Vector3(0, 1.76, 0), Vector3(1, 0.7, 1)).mesh()

## The next shot, under his arm.
func _shot() -> Mesh: return HauntedKit.new().ball(0.36, IRON, Vector3(0.1, 0, 0)).ball(0.1, IRON.lightened(0.45), Vector3(0.28, 0.2, 0.16)).ring(0.36, 0.035, CircusKit.GOLD, Vector3(0.1, 0, 0), Vector3(0.4, 0, 0.5)).mesh()
