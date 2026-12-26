class_name PiggyLook
extends FutureToy
## A fat china piggy bank on four short legs. It hops instead of walking.

const PINK := Color("ff9ec4")
const DEEP := Color("f0709f")

var _legs: Array[MeshInstance3D] = []
var _tail: MeshInstance3D

func _build() -> void:
	if handmade("foe_piggy"):
		var clay: Material = paint.get_meta("handmade")
		FoeLook.part_on(root, "foe_piggy", Vector3.ZERO, Vector3.ZERO, clay)
		for x: float in [-0.34, 0.34]:
			for z: float in [-0.42, 0.42]:
				_legs.append(FoeLook.part_on(root, "foe_piggy_leg_%d" % (_legs.size() + 1), Vector3(x, 0.36, z), Vector3(x, 0.36, z), clay))
		_tail = FoeLook.part_on(root, "foe_piggy_tail", Vector3(0, 1.08, -0.72), Vector3(0, 1.08, -0.72), clay)
		FoeLook.new_key(visual, "foe_piggy", Vector3(0, 0.773, 0), clay, root)
		return
	piece("pig", root, Vector3(0, 0.85, 0), func(china: LevelKit, light: LevelKit):
		china.ball(0.72, Vector3.ZERO, PINK, 18, Vector3(0.95, 0.86, 1.15))
		china.at(Vector3(0, 0.02, 0.78), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.0, 0.0, DEEP], [0.3, 0.0, DEEP], [0.29, 0.16, DEEP.lightened(0.15)], [0.0, 0.18, DEEP.lightened(0.15)]], 14).at(Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			china.ball(0.05, Vector3(side * 0.1, 0.02, 0.97), Color("a8436e"), 8, Vector3(0.8, 1.2, 0.4))
			china.ball(0.1, Vector3(side * 0.33, 0.25, 0.62), Color("3b2140"), 10, Vector3(0.8, 1.2, 0.5))
			light.ball(0.032, Vector3(side * 0.33 + 0.03, 0.3, 0.675), Color.WHITE, 6)
			china.ball(0.11, Vector3(side * 0.46, 0.02, 0.6), DEEP, 8, Vector3(0.6, 0.6, 0.5))
			china.tri(Vector3(side * 0.22, 0.52, 0.34), Vector3(side * 0.56, 0.4, 0.3), Vector3(side * 0.52, 0.86, 0.44), PINK, Vector3.BACK)
			china.tri(Vector3(side * 0.22, 0.52, 0.34), Vector3(side * 0.56, 0.4, 0.3), Vector3(side * 0.42, 0.52, 0.14), PINK, Vector3.FORWARD)
			china.tri(Vector3(side * 0.22, 0.52, 0.34), Vector3(side * 0.52, 0.86, 0.44), Vector3(side * 0.42, 0.52, 0.14), PINK, Vector3(-side, 0.2, -0.4))
			china.tri(Vector3(side * 0.56, 0.4, 0.3), Vector3(side * 0.52, 0.86, 0.44), Vector3(side * 0.42, 0.52, 0.14), PINK, Vector3(side, 0.2, -0.4))
		china.box(Vector3(0.14, 0.05, 0.5), Vector3(0, 0.62, -0.05), Color("3b2140"), 0.015)
		# A few painted flowers, as on every piggy bank.
		for spot in [[0.61, 0.16, -0.2], [-0.61, 0.16, -0.2], [0.55, -0.2, 0.2], [-0.55, -0.2, 0.2]]:
			for i in 5:
				var a := TAU * i / 5.0
				china.ball(0.055, Vector3(spot[0], spot[1] + sin(a) * 0.1, spot[2] + cos(a) * 0.1), Color("fff6df"), 6, Vector3(0.6, 1, 1))
			china.ball(0.05, Vector3(spot[0] * 1.04, spot[1], spot[2]), Color("ffc53d"), 6))
	for x: float in [-0.34, 0.34]:
		for z: float in [-0.42, 0.42]:
			_legs.append(piece("leg", root, Vector3(x, 0.36, z), func(china: LevelKit, _light: LevelKit):
				china.lathe([[0.0, -0.36, DEEP], [0.17, -0.36, DEEP], [0.17, -0.2, PINK], [0.2, 0.06, PINK], [0.0, 0.06, PINK]], 10)))
	_tail = piece("tail", root, Vector3(0, 0.95, -0.8), func(china: LevelKit, _light: LevelKit):
		for i in 9:
			var a := i * 0.9
			china.ball(0.06, Vector3(cos(a) * 0.09, sin(a) * 0.09, -i * 0.035), DEEP, 6))
	visual.key.position = Vector3(0, -0.2, -1.2)

func move(delta: float, speed: float) -> void:
	_time += delta * (4.0 + speed * 2.6)
	var gait := minf(speed / 4.0, 1.0)
	root.position.y = absf(sin(_time)) * 0.3 * gait
	root.rotation.x = sin(_time * 2.0) * 0.1 * gait
	root.rotation.z = sin(_time) * 0.07 * gait
	_tail.rotation.z += delta * 9.0
	for i in 4:
		_legs[i].rotation.x = sin(_time + (0.0 if i in [0, 3] else PI)) * 0.8 * gait
