extends BossLook
## Sergeant Rattatat: a nutcracker drum major. A very tall hat with a plume, a drum on his belly and
## a flag on his back.

const COAT := Color("3f6fd8")
const DARK := Color("4a2f5c")
const SKIN := Color("f8d0a4")
const COLORS := {"joint": GOLD, "sleeve": COAT, "cuff": GOLD, "glove": Color("fffaf0"), "trousers": CREAM, "shoe": DARK, "trim": GOLD}

var _mat: ShaderMaterial

func _build_body(chest: Node3D) -> void:
	HauntedKit.bare(_visual)
	_mat = HauntedKit.paint(_visual, LINE)
	BossParts.limbs(_visual, _mat, "drummer", COLORS)
	HauntedKit.put(chest, HauntedKit.once("drummer_body", _body), _mat)

func _body() -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.33, 0.4, 0.6, COAT, Vector3(0, -0.1, 0)).ball(0.4, COAT, Vector3(0, 0.18, 0), Vector3(1, 0.45, 1))
	kit.tube(0.44, 0.34, 0.24, COAT.darkened(0.12), Vector3(0, -0.48, 0)).ring(0.43, 0.035, GOLD, Vector3(0, -0.58, 0))
	# White belts crossed on his chest.
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.11, 0.62, 0.05), CREAM, Vector3(side * 0.02, -0.02, 0.385), Vector3(-0.08, 0, side * 0.62))
		kit.ball(0.2, GOLD, Vector3(side * 0.43, 0.22, 0), Vector3(1.15, 0.5, 1.1))
		for i in 5:
			kit.tube(0.04, 0.03, 0.14, GOLD.lightened(0.15), Vector3(side * (0.5 + 0.12 * sin(i * PI / 4)), 0.13, 0.2 * cos(i * PI / 4)))
	# The drum hangs in front, tilted so you see its skin from above.
	var tilt := Vector3(0.3, 0, 0)
	var at := Vector3(0, -0.42, 0.68)
	kit.tube(0.42, 0.42, 0.4, RED, at, tilt)
	for y: float in [-0.2, 0.2]:
		kit.tube(0.46, 0.46, 0.08, GOLD, at + Vector3(0, y, 0).rotated(Vector3.RIGHT, 0.3), tilt)
	kit.tube(0.4, 0.4, 0.05, Color("fffaf0"), at + Vector3(0, 0.235, 0).rotated(Vector3.RIGHT, 0.3), tilt)
	for i in 8:
		var a := i * TAU / 8
		var out := Vector3(sin(a) * 0.43, 0, cos(a) * 0.43).rotated(Vector3.RIGHT, 0.3)
		kit.box(Vector3(0.035, 0.38, 0.035), CREAM, at + out, Vector3(0.3, 0, 0.35 if i % 2 else -0.35))
	# A flag on a pole.
	kit.tube(0.035, 0.035, 1.9, Color("b8743f"), Vector3(-0.42, 0.62, -0.42), Vector3(-0.1, 0, 0.16)).ball(0.09, GOLD, Vector3(-0.58, 1.58, -0.52))
	kit.sheet(_flag, func(u: float, _v: float) -> Color: return RED if int(u * 4.0) % 2 == 0 else CREAM, 12, 4)
	kit.sheet(func(u: float, v: float) -> Vector3: return _flag(1.0 - u, v) + Vector3(0, 0, -0.01), func(u: float, _v: float) -> Color: return RED if int((1.0 - u) * 4.0) % 2 == 0 else CREAM, 12, 4)
	return kit.mesh()

func _flag(u: float, v: float) -> Vector3:
	return Vector3(-0.56 - u * 0.95, 1.5 - lerpf(v * 0.62, 0.31, u * 0.85), -0.52 + sin(u * 6.0) * 0.07)

func _build_head(head: Node3D) -> void:
	HauntedKit.put(head, HauntedKit.once("drummer_head", _face), _mat)
	crown = HauntedKit.put(head, HauntedKit.once("drummer_hat", _hat), _mat, Vector3(0, 0.66, -0.02))
	crown.rotation = Vector3(-0.08, 0, 0.05)
	var gem := HauntedKit.paint(_visual, 0.03, 0.2)
	gems.append(gem)
	HauntedKit.put(crown, HauntedKit.once("drummer_star", func(): return HauntedKit.new().ball(0.15, GOLD, Vector3.ZERO, Vector3(1, 1.2, 0.5)).ball(0.07, RED, Vector3(0, 0, 0.06)).mesh()), gem, Vector3(0, 0.4, 0.44))

func _face() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.46, SKIN, Vector3(0, 0.42, 0), Vector3(1.0, 1.0, 0.95))
	# A nutcracker's jaw, with all his teeth showing.
	kit.box(Vector3(0.44, 0.26, 0.2), SKIN.darkened(0.08), Vector3(0, 0.12, 0.33)).box(Vector3(0.36, 0.13, 0.06), Color.WHITE, Vector3(0, 0.17, 0.43))
	for i in 3:
		kit.box(Vector3(0.018, 0.13, 0.02), HauntedKit.INK, Vector3((i - 1) * 0.09, 0.17, 0.465))
	kit.ball(0.09, Color("ff9a7a"), Vector3(0, 0.37, 0.47))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.1, Color("ff8f8f"), Vector3(side * 0.3, 0.32, 0.34), Vector3(1, 0.8, 0.4), Vector3(0, side * 0.7, 0))
		kit.ball(0.12, DARK, Vector3(side * 0.14, 0.27, 0.46), Vector3(1.3, 0.5, 0.6), Vector3(0, 0, side * -0.25))
		kit.ball(0.08, DARK, Vector3(side * 0.31, 0.32, 0.42), Vector3(1.2, 0.6, 0.7), Vector3(0, 0, side * 0.7))
		kit.ball(0.1, DARK, Vector3(side * 0.18, 0.64, 0.38), Vector3(1.3, 0.35, 0.5), Vector3(0, 0, side * 0.3))
	return BossParts.eyes(kit, 0.5, 0.4).mesh()

func _hat() -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.44, 0.5, 0.9, DARK, Vector3(0, 0.4, 0)).tube(0.47, 0.47, 0.12, GOLD, Vector3(0, 0.02, 0)).tube(0.53, 0.53, 0.1, GOLD, Vector3(0, 0.84, 0))
	kit.ball(0.4, DARK.darkened(0.2), Vector3(0, 0.0, 0.3), Vector3(1.0, 0.18, 0.9), Vector3(0.25, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.07, 0.62, 0.04), GOLD.lightened(0.1), Vector3(side * 0.24, 0.55, 0.42), Vector3(-0.06, side * 0.5, side * 0.75))
	# Red and white plume.
	for i in 4:
		kit.ball(0.21 - i * 0.025, RED if i % 2 == 0 else Color.WHITE, Vector3(0, 1.0 + i * 0.2, 0.18 + i * 0.03), Vector3(1, 0.95, 1))
	return kit.mesh()

func _build_mallet(hand: Node3D) -> void:
	mallet = HauntedKit.put(hand, HauntedKit.once("drummer_stick", _stick), _mat)
	HauntedKit.put(FoeLook.on_bone(_visual, "handslot.l"), HauntedKit.once("drummer_stick", _stick), _mat)

func _stick() -> Mesh:
	var kit := HauntedKit.new().tube(0.05, 0.065, 1.25, Color("c98a4e"), Vector3(0, 0.4, 0)).ball(0.29, Color("fffaf0"), Vector3(0, 1.1, 0))
	return kit.ring(0.285, 0.05, RED, Vector3(0, 1.1, 0)).ball(0.09, GOLD, Vector3(0, -0.24, 0)).mesh()
