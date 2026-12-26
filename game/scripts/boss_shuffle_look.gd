extends TableBaronLook
## Madame Shuffle: a fortune teller made of cards. A skirt of them, a fan of them for hair, and a long
## rake to pull in whatever you lose.

const SILK := Color("7a4fb0")
const NIGHT := Color("35305f")
const ROSE := Color("e890bc")
const FACE := Color("f3cda8")

func _lift() -> float: return 0.3
func _tilt() -> float: return -0.26

func _shape(part: String) -> Mesh:
	return HauntedKit.once("shuffle_" + part, {"keep": _skirt, "chest": _bodice, "tower1": _puff, "tower-1": _puff, "helmet": _hair,
		"eyes": _long_lashes, "arm": _thin_arm, "fist": _long_glove, "spade": _rake, "shield": _deck}[part])

## `turn` leans the card; it looks along +Z before that.
static func _add_card(kit: HauntedKit, wide: float, pos: Vector3, turn: Basis, suit: int, back := NIGHT) -> void:
	TableKit.pour(TableKit.card(LevelKit.new(), wide, Vector3.ZERO, Basis.IDENTITY, suit, [TableKit.PLUM, HauntedKit.INK][suit % 2], back), kit, pos, turn.get_euler())

func _skirt() -> Mesh:
	var kit := HauntedKit.new().tube(0.95, 0.42, 1.0, SILK, Vector3(0, 0.5, 0)).ring(0.94, 0.06, GOLD, Vector3(0, 0.05, 0))
	for row in 2:
		for i in 10 - row * 2:
			var a := TAU * (i + 0.5 * row) / (10 - row * 2)
			var r := 0.88 - row * 0.24
			_add_card(kit, 0.46 - row * 0.05, Vector3(sin(a) * r, 0.36 + row * 0.38, cos(a) * r), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.5), i + row)
	return kit.mesh()

func _bodice() -> Mesh:
	var kit := HauntedKit.new().tube(0.3, 0.4, 0.62, NIGHT, Vector3(0, -0.06, 0)).ball(0.4, NIGHT, Vector3(0, 0.2, 0), Vector3(1.1, 0.55, 0.95)).tube(0.36, 0.34, 0.12, GOLD, Vector3(0, -0.34, 0))
	kit.ring(0.34, 0.06, ROSE, Vector3(0, 0.36, 0.04), Vector3(0.3, 0, 0)).ball(0.1, TableKit.SKY, Vector3(0, 0.2, 0.42), Vector3(1, 1.2, 0.6))
	for i in 7:
		kit.ball(0.04, GOLD, Vector3((i - 3) * 0.1, 0.27 - 0.05 * cos((i - 3) * 0.5), 0.36 + 0.05 * cos((i - 3) * 0.5)))
	for side: float in [-1.0, 1.0]:
		for i in 3:
			kit.ball(0.03, GOLD, Vector3(side * 0.07, 0.02 - i * 0.12, 0.36 - i * 0.02))
	return kit.mesh()

func _puff() -> Mesh:
	var kit := HauntedKit.new().ball(0.3, SILK, Vector3(0, 0.05, 0), Vector3(1, 0.85, 1)).ring(0.2, 0.05, GOLD, Vector3(0, 0.26, 0))
	for i in 3:
		_add_card(kit, 0.3, Vector3((i - 1) * 0.15, 0.48 - absf(i - 1) * 0.05, 0), Basis(Vector3.BACK, (1 - i) * 0.4), i)
	return kit.mesh()

func _hair() -> Mesh:
	var kit := HauntedKit.new().tube(0.15, 0.13, 0.2, FACE, Vector3(0, -0.06, 0)).ball(0.44, FACE, Vector3(0, 0.36, 0.04), Vector3(0.94, 1.02, 0.94)).ball(0.49, NIGHT, Vector3(0, 0.5, -0.1), Vector3(1.05, 0.9, 0.95))
	# The fan behind her head.
	for i in 7:
		var a := (3 - i) * 0.4
		var turn := Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, -0.12)
		_add_card(kit, 0.52, Vector3(0, 0.52, -0.2 - i * 0.012) + turn * Vector3(0, 0.62, 0), turn, i)
	kit.tube(0.47, 0.47, 0.1, GOLD, Vector3(0, 0.66, -0.02), Vector3(-0.16, 0, 0)).ball(0.12, ROSE, Vector3(0, 0.74, 0.44), Vector3(1, 1.2, 0.6))
	# A small mouth, blush, and earrings like dice.
	kit.ball(0.08, Color("b03a6a"), Vector3(0, 0.13, 0.42), Vector3(1.4, 0.6, 0.5)).ball(0.05, FACE.lightened(0.2), Vector3(0, 0.27, 0.46))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.07, ROSE, Vector3(side * 0.25, 0.22, 0.37), Vector3(1.2, 0.7, 0.4), Vector3(0, side * 0.55, 0))
		kit.box(Vector3(0.24, 0.045, 0.06), NIGHT, Vector3(side * 0.18, 0.6, 0.4), Vector3(0, side * 0.35, -side * 0.18))
		kit.box(Vector3.ONE * 0.13, TableKit.IVORY, Vector3(side * 0.45, 0.08, 0.05), Vector3(0.3, 0.5, 0.2)).tube(0.012, 0.012, 0.12, GOLD, Vector3(side * 0.44, 0.19, 0.05))
	return kit.mesh()

func _long_lashes() -> Mesh:
	var kit := BossParts.eyes(HauntedKit.new(), 0.42, 0.41, 0.17, 0.1)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.107, SILK, Vector3(side * 0.17, 0.475, 0.41), Vector3(1.08, 0.62, 0.62), Vector3(0, side * 0.35, 0))
		for i in 3:
			kit.box(Vector3(0.09, 0.02, 0.02), HauntedKit.INK, Vector3(side * (0.27 + 0.01 * i), 0.44 + i * 0.045, 0.4), Vector3(0, 0, side * (0.1 + i * 0.35)))
	return kit.mesh()

func _thin_arm() -> Mesh: return HauntedKit.new().ball(0.14, SILK).tube(0.1, 0.12, 0.26, FACE, Vector3(0, 0.12, 0)).mesh()

func _long_glove() -> Mesh:
	var kit := HauntedKit.new().ball(0.11, NIGHT).tube(0.11, 0.13, 0.26, NIGHT, Vector3(0, 0.13, 0)).ring(0.12, 0.035, GOLD, Vector3(0, 0.06, 0)).ball(0.16, NIGHT, Vector3(0, 0.38, 0))
	for i in 3:
		kit.ball(0.06, NIGHT.lightened(0.15), Vector3((i - 1) * 0.1, 0.48, 0.09))
	return kit.mesh()

func _rake() -> Mesh:
	var kit := HauntedKit.new().tube(0.05, 0.05, 2.1, TableKit.WOOD, Vector3(0, 0.6, 0)).ball(0.1, GOLD, Vector3(0, -0.46, 0)).ball(0.1, GOLD, Vector3(0, 1.6, 0))
	kit.box(Vector3(1.05, 0.34, 0.1), TableKit.WOOD, Vector3(0, 1.78, 0)).box(Vector3(1.12, 0.07, 0.14), GOLD, Vector3(0, 1.96, 0))
	return kit.mesh()

func _deck() -> Mesh:
	var kit := HauntedKit.new()
	for i in 4:
		_add_card(kit, 0.6, Vector3(0.0 + i * 0.07, 0.05, 0), Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, 0.14 * (i - 1.5)), i, SILK)
	return kit.mesh()
