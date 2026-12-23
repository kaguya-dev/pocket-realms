class_name HauntedWitchLook
## A little witch doll riding a broom, with a lollipop for a wand.

const DRESS := Color("6b45b8")
const HAT := Color("4d3590")
const SKIN := Color("a8e664")
const HAIR := Color("ff8a3d")
const POP := Color("ff5fa8")

var toy := Node3D.new()
var candy: Node3D                ## swells before she casts

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	var mat := HauntedKit.paint(visual)
	HauntedKit.put(toy, HauntedKit.once("witch", _doll), mat)
	candy = HauntedKit.put(toy, HauntedKit.once("witch_candy", _lollipop), mat, Vector3(-0.62, 1.12, 0.38))
	candy.rotation = Vector3(0.25, 0, 0.3)
	HauntedKit.move_key(visual, toy, Vector3(0, 1.0, -0.52), Vector3(0.2, 0, 0), 0.9)

func _doll() -> Mesh:
	var kit := HauntedKit.new()
	# The broom, with its bristles behind her.
	kit.tube(0.055, 0.055, 1.9, Color("b8743f"), Vector3(0, 0.5, 0.15), Vector3(PI / 2, 0, 0))
	kit.tube(0.27, 0.1, 0.6, Color("f0b84a"), Vector3(0, 0.5, -1.02), Vector3(PI / 2, 0, 0))
	kit.ring(0.13, 0.045, Color("e8434f"), Vector3(0, 0.5, -0.74), Vector3(PI / 2, 0, 0))
	# Dress, sleeves and striped stockings with pointed shoes.
	kit.tube(0.5, 0.2, 0.72, DRESS, Vector3(0, 0.86, 0))
	kit.ring(0.49, 0.05, Color("ffc53d"), Vector3(0, 0.52, 0))
	for side: float in [-1.0, 1.0]:
		for i in 4:
			kit.tube(0.085, 0.085, 0.1, Color("fff0d2") if i % 2 else Color("ff8a3d"), Vector3(side * 0.24, 0.42 - i * 0.095, 0.24 + i * 0.03), Vector3(-0.3, 0, 0))
		kit.ball(0.13, HAT, Vector3(side * 0.24, 0.03, 0.42), Vector3(0.85, 0.7, 1.5))
		kit.tube(0.12, 0.08, 0.42, DRESS.lightened(0.1), Vector3(side * 0.4, 1.02, 0.18), Vector3(PI / 2 - 0.3, side * 0.75, 0))
		kit.ball(0.11, SKIN, Vector3(side * 0.56, 1.1, 0.36))
	# Head: round cheeks, a big nose, pigtails.
	kit.ball(0.43, SKIN, Vector3(0, 1.5, 0.02), Vector3(1.05, 0.95, 1.0))
	kit.ball(0.12, SKIN.darkened(0.08), Vector3(0, 1.42, 0.48), Vector3(0.8, 0.8, 1.25))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.07, HauntedKit.INK, Vector3(side * 0.17, 1.55, 0.415), Vector3(0.9, 1.4, 0.5))
		kit.ball(0.024, Color.WHITE, Vector3(side * 0.17 + 0.02, 1.59, 0.45))
		kit.ball(0.075, Color("ff9a8a"), Vector3(side * 0.28, 1.4, 0.36), Vector3(1, 0.7, 0.4), Vector3(0, side * 0.6, 0))
		kit.ball(0.2, HAIR, Vector3(side * 0.47, 1.36, -0.02), Vector3(0.75, 1.25, 0.8), Vector3(0, 0, side * 0.35))
		kit.ball(0.15, HAIR, Vector3(side * 0.57, 1.08, 0.0), Vector3(0.7, 1.2, 0.75), Vector3(0, 0, side * 0.2))
		kit.ball(0.2, HAIR, Vector3(side * 0.2, 1.74, 0.3), Vector3(1.1, 0.55, 0.6), Vector3(0, 0, -side * 0.35))
	kit.box(Vector3(0.2, 0.03, 0.03), HauntedKit.INK, Vector3(0, 1.28, 0.4))
	# The hat: a wide brim and a bent tip.
	kit.tube(0.78, 0.74, 0.07, HAT, Vector3(0, 1.8, 0), Vector3(-0.1, 0, 0.05))
	kit.tube(0.44, 0.27, 0.42, HAT, Vector3(0, 2.02, -0.02), Vector3(-0.1, 0, 0.05))
	kit.tube(0.46, 0.41, 0.13, Color("ff8a3d"), Vector3(0, 1.9, -0.01), Vector3(-0.1, 0, 0.05))
	kit.box(Vector3(0.2, 0.17, 0.05), Color("ffc53d"), Vector3(0, 1.9, 0.44), Vector3(-0.2, 0, 0))
	kit.tube(0.27, 0.1, 0.4, HAT, Vector3(-0.09, 2.36, -0.09), Vector3(-0.25, 0, 0.35))
	kit.tube(0.1, 0.02, 0.26, HAT, Vector3(-0.27, 2.55, -0.14), Vector3(-0.2, 0, 1.0))
	kit.ball(0.07, Color("ffc53d"), Vector3(-0.39, 2.6, -0.16))
	return kit.mesh()

func _lollipop() -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.04, 0.04, 0.8, Color("fff0d2"), Vector3(0, 0.3, 0))
	kit.ball(0.29, POP, Vector3(0, 0.85, 0), Vector3(1, 1, 0.5))
	for spot in [[0.23, 0.0], [0.12, 0.0]]:
		kit.ring(spot[0], 0.035, Color("fff0d2"), Vector3(0, 0.85, 0.09 if spot[0] > 0.2 else 0.135), Vector3(PI / 2, 0, 0))
		kit.ring(spot[0], 0.035, Color("fff0d2"), Vector3(0, 0.85, -0.09 if spot[0] > 0.2 else -0.135), Vector3(PI / 2, 0, 0))
	return kit.mesh()
