class_name CircusRide
## The parade wagon of the Wind-Up Circus, for the map: a golden lion's head in front with a mane like the sun, three rows of seats that
## climb like a grandstand, organ pipes behind the last row and four wheels with stars. Real size; feet at 0, nose toward +Z.

const K = preload("res://scripts/circus_kit.gd")
const PLAN := {"seats": [[0.68, 1.1, 1.05], [-0.68, 1.1, 1.05], [0.68, 1.44, -0.45], [-0.68, 1.44, -0.45], [0.68, 1.78, -1.95], [-0.68, 1.78, -1.95]], "alone": [0, 1.1, 1.05],
	"parts": [{"piece": "parade_body", "at": [0, 0, 0]}, {"piece": "parade_wheel", "at": [1.62, 0.66, 1.35], "spin": 0.66}, {"piece": "parade_wheel", "at": [-1.62, 0.66, 1.35], "spin": 0.66},
		{"piece": "parade_wheel", "at": [1.62, 0.66, -1.75], "spin": 0.66}, {"piece": "parade_wheel", "at": [-1.62, 0.66, -1.75], "spin": 0.66}, {"piece": "parade_mane", "at": [0, 1.3, 2.62], "wag": 7}, {"piece": "parade_puff", "at": [0.42, 4.1, -3.0], "puff": 1}]}

static func build(piece: String, kit: LevelKit) -> void:
	match piece:
		"parade_wheel": _wheel(kit)
		"parade_mane": _mane(kit)
		"parade_puff": kit.ball(0.32, Vector3.ZERO, Color("fff0d4"), 9)
		_: _body(kit)

static func _wheel(kit: LevelKit) -> void:
	kit.at(Vector3.ZERO, Basis(Vector3.BACK, PI / 2.0)).lathe([[0.0, -0.13, K.GOLD], [0.5, -0.12, K.CREAM], [0.52, -0.14, K.RED], [0.66, -0.12, K.RED], [0.66, 0.12, K.RED], [0.52, 0.14, K.CREAM], [0.5, 0.12, K.CREAM], [0.0, 0.13, K.GOLD]], 18)
	kit.at(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		K.star(kit, 0.44, Vector3(side * 0.15, 0, 0), Basis(Vector3.UP, side * PI / 2.0), K.GOLD, 0.12)
		kit.ball(0.12, Vector3(side * 0.18, 0, 0), K.NAVY, 9, Vector3(0.6, 1, 1))

## Rays all the way round; it nods a little as the wagon rolls.
static func _mane(kit: LevelKit) -> void:
	for i in 16:
		var a := TAU * i / 16.0
		kit.at(Vector3(sin(a) * 0.62, cos(a) * 0.62, 0), Basis(Vector3.BACK, -a)).lathe([[0.17, -0.1, K.RED if i % 2 else K.GOLD], [0.13, 0.16, K.RED if i % 2 else K.GOLD], [0.0, 0.46 if i % 2 else 0.34, K.GOLD]], 6)
	kit.at(Vector3.ZERO)
	var fur := Color("f0ad4e")
	kit.ball(0.68, Vector3(0, 0, 0.1), K.GOLD, 16, Vector3(1, 1, 0.5)).ball(0.58, Vector3(0, 0, 0.24), fur, 16, Vector3(1, 0.96, 0.82)).ball(0.3, Vector3(0, -0.16, 0.66), Color("ffe2ae"), 12, Vector3(1.15, 0.8, 0.8)).ball(0.12, Vector3(0, -0.03, 0.9), K.DARK, 9, Vector3(1.4, 0.8, 0.7))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.17, Vector3(side * 0.44, 0.48, 0.12), fur, 9, Vector3(1, 1, 0.6)).ball(0.1, Vector3(side * 0.44, 0.47, 0.2), K.PINK, 8, Vector3(1, 1, 0.5))
		kit.ball(0.075, Vector3(side * 0.24, 0.14, 0.68), K.INK, 9, Vector3(0.85, 1.3, 0.6)).ball(0.025, Vector3(side * 0.24 + 0.025, 0.18, 0.735), Color.WHITE, 6)
		kit.at(Vector3(side * 0.25, 0.31, 0.64), Basis(Vector3.BACK, side * 0.3)).box(Vector3(0.24, 0.06, 0.08), Vector3.ZERO, K.DARK, 0.02).at(Vector3.ZERO)
	kit.ball(0.15, Vector3(0, -0.34, 0.68), K.INK, 9, Vector3(1.2, 0.55, 0.5))

static func _body(kit: LevelKit) -> void:
	var red := K.RED.darkened(0.06)
	kit.box(Vector3(2.7, 0.34, 5.5), Vector3(0, 0.72, -0.25), K.DARK, 0.08)
	# Three steps, a cushion on each, sides that climb with them.
	for row in 3:
		var z := 1.05 - row * 1.5
		var y := 1.1 + row * 0.34
		kit.box(Vector3(2.5, y - 0.72, 1.5), Vector3(0, 0.78 + (y - 0.86) / 2.0, z - 0.05), red, 0.05).box(Vector3(2.3, 0.14, 0.95), Vector3(0, y - 0.05, z), K.NAVY, 0.06).box(Vector3(2.3, 0.62, 0.16), Vector3(0, y + 0.3, z - 0.62), K.NAVY.lightened(0.08), 0.06)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.18, y - 0.36, 1.52), Vector3(side * 1.32, 0.62 + (y - 0.36) / 2.0, z - 0.05), red if row % 2 == 0 else K.CREAM, 0.05).box(Vector3(0.26, 0.12, 1.54), Vector3(side * 1.32, y + 0.28, z - 0.05), K.GOLD, 0.04)
			K.star(kit, 0.3, Vector3(side * 1.43, y - 0.18, z - 0.05), Basis(Vector3.UP, side * PI / 2.0), K.CREAM if row % 2 == 0 else K.RED, 0.1)
	# The prow carries the lion.
	kit.box(Vector3(2.3, 0.9, 0.5), Vector3(0, 1.05, 2.1), red, 0.12).box(Vector3(2.5, 0.14, 0.6), Vector3(0, 1.5, 2.1), K.GOLD, 0.05).box(Vector3(0.7, 0.4, 0.6), Vector3(0, 1.1, 2.4), K.GOLD, 0.08)
	for side: float in [-1.0, 1.0]: kit.post(0.05, 0.62, Vector3(side * 1.1, 1.5, 2.1), K.GOLD).ball(0.15, Vector3(side * 1.1, 2.18, 2.1), Color("ffe6a0"), 9)
	# The organ behind the last row.
	kit.box(Vector3(2.7, 1.5, 0.6), Vector3(0, 1.6, -3.0), K.TEAL, 0.1).box(Vector3(2.9, 0.16, 0.76), Vector3(0, 2.36, -3.0), K.GOLD, 0.05)
	for i in 7:
		var tall: float = [0.75, 1.0, 1.25, 1.5, 1.25, 1.0, 0.75][i]
		kit.lathe([[0.1, 2.4, K.GOLD], [0.145, 2.55, K.GOLD], [0.145, 2.4 + tall, K.GOLD.lightened(0.18)], [0.1, 2.4 + tall, K.INK], [0.0, 2.35 + tall, K.INK]], 10, Vector3((i - 3) * 0.36, 0, -3.0))
	for i in 5: K.star(kit, 0.17, Vector3((i - 2) * 0.52, 1.7, -3.32), Basis(Vector3.UP, PI), K.GOLD if i % 2 else K.CREAM, 0.1)
	for side: float in [-1.0, 1.0]: K.pennant(kit, 2.0, [K.GOLD, K.PINK][int(side > 0.0)], Vector3(side * 1.36, 2.2, -2.9), 0.9)
