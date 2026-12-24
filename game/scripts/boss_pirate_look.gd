extends BossLook
## Captain Bubblebeard: a bath toy captain. A wide hat, a beard of foam, an anchor in one hand, a
## hook for the other, and a rubber duck where others have a parrot.

const NAVY := Color("2a5f86")
const SKIN := Color("f3b98e")
const FOAM := Color("eafaff")
const STEEL := Color("9fb6cc")
const DUCK := Color("ffd23f")
const COLORS := {"joint": GOLD, "sleeve": NAVY, "cuff": GOLD, "glove": SKIN, "trousers": Color("fff0d2"), "shoe": Color("4a2f4e"), "trim": GOLD}

var _mat: ShaderMaterial

func _build_body(chest: Node3D) -> void:
	HauntedKit.bare(_visual)
	_mat = HauntedKit.paint(_visual, LINE)
	BossParts.limbs(_visual, _mat, "pirate", COLORS, 1.15)
	HauntedKit.put(chest, HauntedKit.once("pirate_body", _body), _mat)

func _body() -> Mesh:
	var kit := HauntedKit.new()
	# A round belly in a striped shirt.
	for i in 6:
		var y := -0.5 + i * 0.13
		var wide := 0.5 - 0.35 * pow(y + 0.2, 2.0)
		kit.tube(wide, wide - 0.01, 0.135, RED if i % 2 else CREAM, Vector3(0, y, 0.05))
	kit.ball(0.42, CREAM, Vector3(0, 0.2, 0), Vector3(1, 0.4, 0.95))
	# The coat stands open in front.
	for layer in [[0.0, NAVY], [-0.05, NAVY.darkened(0.35)]]:
		var shift: float = layer[0]
		kit.sheet(func(u: float, v: float) -> Vector3:
			var t := (1.0 - u if shift < 0.0 else u) - 0.5
			var a := PI + t * lerpf(4.6, 4.1, v)
			var wide := lerpf(0.46, 0.74, pow(v, 0.7)) + shift
			return Vector3(-sin(a) * wide, 0.27 - v * 1.05, cos(a) * wide + 0.02),
			func(_u: float, v: float) -> Color: return GOLD if v > 0.93 and shift == 0.0 else layer[1], 32, 14)
	kit.tube(0.53, 0.53, 0.13, Color("6a3f34"), Vector3(0, -0.36, 0.05)).box(Vector3(0.27, 0.22, 0.08), GOLD, Vector3(0, -0.36, 0.57), Vector3.ZERO).box(Vector3(0.14, 0.1, 0.09), Color("6a3f34"), Vector3(0, -0.36, 0.58))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.22, GOLD, Vector3(side * 0.47, 0.22, 0), Vector3(1.1, 0.5, 1.1))
	# The duck on his shoulder.
	var at := Vector3(0.62, 0.47, 0.02)
	kit.ball(0.2, DUCK, at, Vector3(0.9, 0.8, 1.25)).ball(0.16, DUCK, at + Vector3(0, 0.23, 0.12)).ball(0.09, Color("ff8a3d"), at + Vector3(0, 0.2, 0.28), Vector3(1.1, 0.4, 1.0))
	kit.tube(0.12, 0.02, 0.16, DUCK, at + Vector3(0, 0.1, -0.25), Vector3(-0.8, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.035, HauntedKit.INK, at + Vector3(side * 0.09, 0.27, 0.24))
	return kit.mesh()

func _build_head(head: Node3D) -> void:
	HauntedKit.put(head, HauntedKit.once("pirate_head", _face), _mat)
	crown = HauntedKit.put(head, HauntedKit.once("pirate_hat", _hat), _mat, Vector3(0, 0.74, -0.03))
	crown.rotation = Vector3(-0.12, 0, 0.08)
	var gem := HauntedKit.paint(_visual, 0.03, 0.2)
	gems.append(gem)
	HauntedKit.put(crown, HauntedKit.once("pirate_badge", func():
		var kit := HauntedKit.new().ball(0.15, CREAM, Vector3.ZERO, Vector3(1, 1, 0.5)).ball(0.05, HauntedKit.INK, Vector3(-0.055, 0.02, 0.06)).ball(0.05, HauntedKit.INK, Vector3(0.055, 0.02, 0.06))
		return kit.box(Vector3(0.13, 0.08, 0.06), CREAM, Vector3(0, -0.13, 0.01)).mesh()), gem, Vector3(0, 0.27, 0.53))

func _face() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.46, SKIN, Vector3(0, 0.44, 0), Vector3(1.05, 0.95, 0.95)).ball(0.13, SKIN.darkened(0.12), Vector3(0, 0.37, 0.48))
	# Foam: many bubbles, big in the middle.
	for b in [[0.0, 0.02, 0.4, 0.23], [-0.22, 0.08, 0.36, 0.19], [0.22, 0.08, 0.36, 0.19], [-0.38, 0.2, 0.22, 0.17], [0.38, 0.2, 0.22, 0.17], [-0.12, -0.18, 0.44, 0.18], [0.14, -0.17, 0.44, 0.17],
			[0.0, -0.33, 0.45, 0.15], [-0.45, 0.36, 0.08, 0.13], [0.45, 0.36, 0.08, 0.13], [-0.29, -0.06, 0.42, 0.13], [0.3, -0.07, 0.42, 0.12]]:
		kit.ball(b[3], FOAM if b[3] > 0.16 else Color("c3ecfb"), Vector3(b[0], b[1], b[2]))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.11, FOAM, Vector3(side * 0.14, 0.25, 0.47), Vector3(1.5, 0.7, 0.8), Vector3(0, 0, side * -0.3))
		kit.ball(0.1, Color.WHITE, Vector3(side * 0.18, 0.67, 0.38), Vector3(1.3, 0.45, 0.6), Vector3(0, 0, side * 0.35))
	return BossParts.eyes(kit, 0.52, 0.41, 0.17, 0.09).mesh()

## Three brims turned up around a round crown.
func _hat() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.47, NAVY.darkened(0.15), Vector3(0, 0.06, 0), Vector3(1, 0.85, 1))
	for flip: float in [0.0, 1.0]:
		kit.sheet(func(u: float, v: float) -> Vector3:
			var a := TAU * (1.0 - u if flip > 0.0 else u)
			var corner := 0.5 + 0.5 * cos(a * 3.0 + PI)        # 1 at the corners, one of them in front... of each side
			var wide := lerpf(0.44, 0.72 + 0.34 * corner, v) - flip * 0.03
			return Vector3(-sin(a) * wide, v * lerpf(0.5, 0.12, corner) - flip * 0.02, cos(a) * wide),
			func(_u: float, v: float) -> Color: return GOLD if v > 0.86 else NAVY if flip == 0.0 else NAVY.darkened(0.3), 48, 8)
	return kit.mesh()

func _build_mallet(hand: Node3D) -> void:
	mallet = HauntedKit.put(hand, HauntedKit.once("pirate_anchor", anchor), _mat)
	HauntedKit.put(FoeLook.on_bone(_visual, "handslot.l"), HauntedKit.once("pirate_hook", _hook), _mat)

static func anchor() -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.075, 0.09, 1.7, STEEL, Vector3(0, 0.5, 0)).ring(0.17, 0.05, GOLD, Vector3(0, -0.48, 0), Vector3(PI / 2, 0, 0))
	kit.tube(0.06, 0.06, 0.85, Color("b8743f"), Vector3(0, -0.16, 0), Vector3(PI / 2, 0, 0)).ball(0.13, STEEL, Vector3(0, 1.38, 0))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.1, 0.085, 0.5, STEEL, Vector3(0, 1.3, side * 0.24), Vector3(side * 1.15, 0, 0)).tube(0.085, 0.07, 0.36, STEEL, Vector3(0, 1.06, side * 0.55), Vector3(side * 0.35, 0, 0))
		kit.tube(0.2, 0.0, 0.36, STEEL.lightened(0.2), Vector3(0, 0.84, side * 0.64), Vector3(side * 0.2, 0, 0), Vector3(1, 1, 0.55))
	return kit.mesh()

func _hook() -> Mesh:
	var kit := HauntedKit.new().tube(0.2, 0.15, 0.2, GOLD, Vector3(0, 0.02, 0)).tube(0.05, 0.05, 0.2, STEEL, Vector3(0, 0.2, 0))
	for i in 6:
		var a := -0.4 + i * 0.62
		kit.tube(0.055, 0.055 if i < 5 else 0.0, 0.15, STEEL, Vector3(0.16 - cos(a) * 0.16, 0.38 + sin(a) * 0.16, 0), Vector3(0, 0, -a))
	return kit.mesh()
