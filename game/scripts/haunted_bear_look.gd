class_name HauntedBearLook
## A big stuffed bear, wrapped up like a mummy. One arm keeps the loose end of the bandage.

const FUR := Color("a9714b")
const LIGHT := Color("dba877")
const WRAP := Color("f6ecd2")
const WRAP_SHADE := Color("dccba6")

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	var mat := HauntedKit.paint(visual, 0.034)
	HauntedKit.put(FoeLook.on_bone(visual, "chest"), HauntedKit.once("bear_body", _body), mat)
	HauntedKit.put(FoeLook.on_bone(visual, "head"), HauntedKit.once("bear_head", _head), mat)
	for side in ["l", "r"]:
		HauntedKit.put(FoeLook.on_bone(visual, "upperarm." + side), HauntedKit.once("bear_arm", _arm), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "lowerarm." + side), HauntedKit.once("bear_paw", _paw), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "upperleg." + side), HauntedKit.once("bear_leg", _leg), mat)
	visual.key.position.z = -0.9
	visual.key.scale = Vector3.ONE * 1.3

## A bandage around something round: a slightly tilted band.
static func _band(kit: HauntedKit, radius: float, y: float, tilt: Vector3, wide := 0.13, stretch := Vector3.ONE) -> void:
	kit.tube(radius, radius, wide, WRAP, Vector3(0, y, 0), tilt, stretch)
	kit.tube(radius + 0.008, radius + 0.008, 0.02, WRAP_SHADE, Vector3(0, y - wide * 0.4, 0), tilt, stretch)

func _body() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.56, FUR, Vector3(0, -0.2, 0.02), Vector3(1.0, 1.02, 0.92))
	kit.ball(0.36, LIGHT, Vector3(0, -0.24, 0.3), Vector3(1.0, 1.1, 0.75))
	_band(kit, 0.5, 0.06, Vector3(0.1, 0, 0.2))
	_band(kit, 0.565, -0.12, Vector3(-0.12, 0, -0.16))
	_band(kit, 0.555, -0.34, Vector3(0.08, 0, 0.14), 0.15)
	# The end that came loose, and a stitched heart.
	kit.box(Vector3(0.13, 0.42, 0.03), WRAP, Vector3(0.3, -0.62, 0.42), Vector3(-0.2, 0.5, 0.15))
	kit.ball(0.07, Color("ff5f7e"), Vector3(0.17, -0.02, 0.51), Vector3(1, 1, 0.5))
	kit.ball(0.07, Color("ff5f7e"), Vector3(0.26, -0.02, 0.475), Vector3(1, 1, 0.5))
	kit.tube(0.0, 0.1, 0.13, Color("ff5f7e"), Vector3(0.215, -0.1, 0.5), Vector3(0, 0.4, 0), Vector3(1, 1, 0.4))
	return kit.mesh()

func _head() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.52, FUR, Vector3(0, 0.38, 0), Vector3(1.05, 0.95, 0.95))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.19, FUR, Vector3(side * 0.4, 0.78, -0.02), Vector3(1, 1, 0.7))
		kit.ball(0.12, Color("ff9e8a"), Vector3(side * 0.4, 0.78, 0.09), Vector3(1, 1, 0.5))
	kit.ball(0.24, LIGHT, Vector3(0, 0.23, 0.42), Vector3(1.15, 0.85, 0.8))
	kit.ball(0.09, HauntedKit.INK, Vector3(0, 0.33, 0.61), Vector3(1.2, 0.8, 0.7))
	# One big yellow button eye, and a stitched cross for the lost one.
	kit.tube(0.14, 0.14, 0.05, Color("ffd23f"), Vector3(0.21, 0.5, 0.46), Vector3(PI / 2 - 0.15, 0.35, 0))
	kit.ball(0.03, HauntedKit.INK, Vector3(0.19, 0.5, 0.5))
	kit.ball(0.03, HauntedKit.INK, Vector3(0.255, 0.5, 0.475))
	for turn: float in [0.75, -0.75]:
		kit.box(Vector3(0.05, 0.25, 0.05), HauntedKit.INK, Vector3(-0.21, 0.5, 0.475), Vector3(-0.1, -0.4, turn))
	_band(kit, 0.5, 0.66, Vector3(0.12, 0, -0.42), 0.15)
	_band(kit, 0.45, 0.7, Vector3(-0.2, 0, 0.25), 0.12)
	kit.box(Vector3(0.12, 0.36, 0.03), WRAP, Vector3(-0.5, 0.42, -0.16), Vector3(0, -1.1, 0.25))
	return kit.mesh()

func _arm() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.2, FUR, Vector3(0, 0.1, 0), Vector3(1, 1.4, 1))
	_band(kit, 0.195, 0.16, Vector3(0.2, 0, 0.2), 0.1)
	return kit.mesh()

func _paw() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.22, FUR, Vector3(0, 0.14, 0), Vector3(1, 1.5, 1))
	kit.ball(0.25, FUR.lightened(0.05), Vector3(0, 0.38, 0))
	_band(kit, 0.215, 0.1, Vector3(0.2, 0, -0.2), 0.12)
	_band(kit, 0.22, 0.22, Vector3(-0.2, 0, 0.15), 0.08)
	return kit.mesh()

func _leg() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.23, FUR, Vector3(0, 0.16, 0), Vector3(1, 1.35, 1))
	kit.ball(0.22, FUR.darkened(0.08), Vector3(0, 0.4, -0.08), Vector3(1.05, 0.75, 1.45))
	_band(kit, 0.215, 0.26, Vector3(0.15, 0, 0.12), 0.1)
	return kit.mesh()
