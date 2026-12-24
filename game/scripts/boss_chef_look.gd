extends BossLook
## Chef Flapjack: as round as his pancakes. A puffy white hat, a frying pan, a whisk, and breakfast
## for a whole island on his back.

const WHITE := Color("fffdf4")
const SKIN := Color("ffc9a8")
const ORANGE := Color("ff9238")
const PAN := Color("5a5070")
const CAKE := Color("eeb055")
const COLORS := {"joint": ORANGE, "sleeve": WHITE, "cuff": ORANGE, "glove": SKIN, "trousers": Color("6d7fc4"), "shoe": Color("5b3a4e"), "trim": WHITE}

var _mat: ShaderMaterial

func _build_body(chest: Node3D) -> void:
	HauntedKit.bare(_visual)
	_mat = HauntedKit.paint(_visual, LINE)
	BossParts.limbs(_visual, _mat, "chef", COLORS, 1.1)
	HauntedKit.put(chest, HauntedKit.once("chef_body", _body), _mat)

func _body() -> Mesh:
	var kit := HauntedKit.new()
	kit.ball(0.6, WHITE, Vector3(0, -0.2, 0.04), Vector3(1.0, 0.86, 0.95))
	# An apron with checks, and a scarf.
	kit.sheet(func(u: float, v: float) -> Vector3:
		var a := (u - 0.5) * 1.9
		var y := lerpf(0.0, -0.86, v)
		var wide := 0.625 * sqrt(maxf(1.0 - pow(minf((y + 0.2) / 0.6, 0.0) * 0.55, 2.0), 0.05)) if y < -0.2 else 0.625 * sqrt(1.0 - pow((y + 0.2) / 0.62, 2.0))
		return Vector3(-sin(a) * -wide, y, cos(a) * wide * 0.97 + 0.045),
		func(u: float, v: float) -> Color: return ORANGE if (int(u * 6.0) + int(v * 6.0)) % 2 == 0 else Color("ffd9a0"), 24, 24)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.05, GOLD, Vector3(side * 0.12, 0.13, 0.5)).ball(0.13, RED, Vector3(side * 0.13, 0.26, 0.42), Vector3(1.2, 0.7, 0.6), Vector3(0, 0, side * 0.4))
	kit.ring(0.36, 0.09, RED, Vector3(0, 0.28, 0.02)).ball(0.09, RED.lightened(0.15), Vector3(0, 0.26, 0.45))
	# The stack on his back.
	for i in 6:
		var lean := Vector3(sin(i * 2.0) * 0.05, -0.5 + i * 0.2, -0.86 + cos(i * 2.6) * 0.04)
		kit.tube(0.46, 0.46, 0.1, CAKE.darkened(0.22), lean, Vector3.ZERO).tube(0.42, 0.42, 0.17, CAKE, lean)
	kit.ball(0.36, Color("c4692a"), Vector3(0, 0.62, -0.86), Vector3(1, 0.16, 1)).box(Vector3(0.24, 0.15, 0.24), Color("ffe36b"), Vector3(0, 0.72, -0.86), Vector3(0, 0.5, 0))
	for a: float in [0.4, 2.0, 3.4, 4.9]:
		kit.ball(0.07, Color("c4692a"), Vector3(sin(a) * 0.43, 0.46, -0.86 + cos(a) * 0.43), Vector3(1, 2.4, 1))
	return kit.mesh()

func _build_head(head: Node3D) -> void:
	HauntedKit.put(head, HauntedKit.once("chef_head", _face), _mat)
	crown = HauntedKit.put(head, HauntedKit.once("chef_hat", _hat), _mat, Vector3(0, 0.74, -0.03))
	crown.rotation = Vector3(-0.1, 0, 0.12)
	var gem := HauntedKit.paint(_visual, 0.0, 0.2)
	gems.append(gem)
	HauntedKit.put(head, HauntedKit.once("chef_nose", func(): return HauntedKit.new().ball(0.12, Color("ff6f61")).mesh()), gem, Vector3(0, 0.36, 0.5), false)

func _face() -> Mesh:
	var kit := HauntedKit.new()
	var dark := Color("4b2c46")
	kit.ball(0.47, SKIN, Vector3(0, 0.42, 0), Vector3(1.08, 0.95, 0.95)).ball(0.2, SKIN, Vector3(0, 0.08, 0.24), Vector3(1.4, 0.7, 1))
	# A thin moustache that curls up at both ends.
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var t := i / 5.0
			kit.ball(0.075 - t * 0.03, dark, Vector3(side * (0.08 + t * 0.44), 0.22 - sin(t * PI) * 0.06 + t * t * 0.26, 0.5 - t * 0.12), Vector3(1.5, 1, 1), Vector3(0, 0, side * (t * 1.3 - 0.3)))
		kit.ball(0.1, Color("ff9a9a"), Vector3(side * 0.34, 0.33, 0.34), Vector3(1, 0.8, 0.4), Vector3(0, side * 0.7, 0))
		kit.ball(0.09, dark, Vector3(side * 0.18, 0.66, 0.38), Vector3(1.3, 0.35, 0.5), Vector3(0, 0, side * -0.25))
	kit.ball(0.13, dark, Vector3(0, 0.1, 0.44), Vector3(1.0, 0.45, 0.4))
	return BossParts.eyes(kit, 0.51, 0.41).mesh()

func _hat() -> Mesh:
	var kit := HauntedKit.new().tube(0.42, 0.46, 0.42, WHITE.darkened(0.05), Vector3(0, 0.1, 0)).tube(0.445, 0.445, 0.09, ORANGE, Vector3(0, -0.06, 0))
	for i in 7:
		var a := i * TAU / 7
		kit.ball(0.31, WHITE, Vector3(sin(a) * 0.36, 0.5 + 0.05 * (i % 2), cos(a) * 0.36))
	return kit.ball(0.42, WHITE, Vector3(0, 0.66, 0)).mesh()

func _build_mallet(hand: Node3D) -> void:
	mallet = HauntedKit.put(hand, HauntedKit.once("chef_pan", _pan), _mat)
	HauntedKit.put(FoeLook.on_bone(_visual, "handslot.l"), HauntedKit.once("chef_whisk", _whisk), _mat)

func _pan() -> Mesh:
	var kit := HauntedKit.new().tube(0.07, 0.085, 0.95, Color("b8743f"), Vector3(0, 0.12, 0)).tube(0.06, 0.06, 0.2, PAN, Vector3(0, 0.65, 0))
	var flat := Vector3(PI / 2, 0, 0)
	return kit.tube(0.5, 0.58, 0.16, PAN, Vector3(0, 1.22, 0), flat).tube(0.52, 0.52, 0.02, PAN.darkened(0.25), Vector3(0, 1.22, 0.085), flat).tube(0.4, 0.4, 0.1, CAKE, Vector3(0, 1.22, 0.1), flat).tube(0.33, 0.33, 0.02, CAKE.lightened(0.25), Vector3(0, 1.22, 0.16), flat).mesh()

func _whisk() -> Mesh:
	var kit := HauntedKit.new().tube(0.06, 0.07, 0.5, ORANGE, Vector3(0, 0.0, 0))
	for i in 3:
		kit.ring(0.24, 0.026, Color("dfe8f2"), Vector3(0, 0.6, 0), Vector3(PI / 2, i * PI / 3, 0), Vector3(0.75, 1, 1.45))
	return kit.mesh()

## Behind his breakfast.
func _build_key() -> void:
	super()
	key.position = Vector3(0, -0.05, -1.62)
