class_name BossParts
## Arms, legs and faces for the boss variants, in any colours. They ride on the bones of the hidden
## skeleton, so every variant moves like the boss it comes from and still has a body of its own.

const EYE := Color("fff8e8")

## colors: joint, sleeve, cuff, glove, trousers, shoe, trim
static func limbs(visual: CharacterVisual, mat: Material, key: String, colors: Dictionary, thick := 1.0) -> void:
	for side: String in ["l", "r"]:
		HauntedKit.put(FoeLook.on_bone(visual, "upperarm." + side), HauntedKit.once(key + "_arm", arm.bind(colors, thick)), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "lowerarm." + side), HauntedKit.once(key + "_hand", hand.bind(colors, thick)), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "upperleg." + side), HauntedKit.once(key + "_thigh", thigh.bind(colors, thick)), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "lowerleg." + side), HauntedKit.once(key + "_shoe", shoe.bind(colors, thick)), mat)

static func arm(c: Dictionary, thick: float) -> Mesh:
	return HauntedKit.new().ball(0.16 * thick, c.sleeve).tube(0.13 * thick, 0.14 * thick, 0.24, c.sleeve, Vector3(0, 0.13, 0)).mesh()

static func hand(c: Dictionary, thick: float) -> Mesh:
	var kit := HauntedKit.new().ball(0.115 * thick, c.joint).tube(0.12 * thick, 0.15 * thick, 0.2, c.sleeve, Vector3(0, 0.14, 0))
	kit.tube(0.16 * thick, 0.18 * thick, 0.08, c.cuff, Vector3(0, 0.25, 0)).ball(0.155 * thick, c.glove, Vector3(0, 0.37, 0), Vector3(1, 1.1, 0.95))
	for i in 3:
		kit.ball(0.06 * thick, c.glove, Vector3((i - 1) * 0.09 * thick, 0.49, 0), Vector3(1, 1.4, 1))
	return kit.mesh()

static func thigh(c: Dictionary, thick: float) -> Mesh:
	return HauntedKit.new().tube(0.15 * thick, 0.13 * thick, 0.22, c.trousers, Vector3(0, 0.09, 0)).mesh()

static func shoe(c: Dictionary, thick: float) -> Mesh:
	var kit := HauntedKit.new().ball(0.115 * thick, c.trousers).tube(0.12 * thick, 0.12 * thick, 0.14, c.shoe, Vector3(0, 0.09, 0))
	kit.ball(0.16 * thick, c.shoe, Vector3(0, 0.21, -0.08), Vector3(0.95, 0.75, 1.5)).ring(0.12 * thick, 0.03, c.trim, Vector3(0, 0.05, 0))
	return kit.mesh()

## Two round eyes with dark pupils on the front of a head.
static func eyes(kit: HauntedKit, y: float, z: float, apart := 0.17, size := 0.1) -> HauntedKit:
	for side: float in [-1.0, 1.0]:
		kit.ball(size, EYE, Vector3(side * apart, y, z), Vector3(1.0, 1.2, 0.5), Vector3(0, side * 0.35, 0))
		kit.ball(size * 0.5, HauntedKit.INK, Vector3(side * apart * 0.95, y - 0.01, z + size * 0.42), Vector3(0.9, 1.3, 0.5))
	return kit
