class_name TableBaronLook
extends DesertKnightLook
## Baron Boardom: a pawn that has made itself king. He stands in a dice cup on a miniature's foot, wears
## a crown far too big, a collar of cards, and rules with a die on a stick.

const WINE := TableKit.PLUM
const GOLD := Color("ffc53d")
const IVORY := TableKit.IVORY
const SKIN := Color("d8a06c")            ## varnished wood

func _shape(part: String) -> Mesh:
	return HauntedKit.once("baron_" + part, {"keep": _foot, "chest": _coat, "tower1": _stack.bind(1), "tower-1": _stack.bind(0), "helmet": _head,
		"eyes": _sour_eyes, "arm": _sleeve, "fist": _glove, "spade": _mace, "shield": _hand}[part])

func _lift() -> float: return 0.42 if LookParts.crafted else 0.3
func _tilt() -> float: return -0.44 if LookParts.crafted else -0.26

## A head a size bigger than the others', out of the cup and in the light: his bored face is the joke.
func _init(visual: CharacterVisual) -> void:
	super(visual)
	if LookParts.crafted and get_script() == TableBaronLook:      # not his relatives
		helmet.scale = Vector3.ONE * 1.12
		helmet.position += Vector3(0, 0.05, 0.06)
		for tower in towers: tower.position += Vector3(signf(tower.position.x) * 0.1, -0.12, -0.12)

## A round foot with flock on it, and a leather cup full of him.
func _foot() -> Mesh:
	var kit := HauntedKit.new().tube(1.02, 0.96, 0.16, HauntedKit.INK, Vector3(0, 0.08, 0)).ball(0.94, TableKit.FELT, Vector3(0, 0.14, 0), Vector3(1, 0.1, 1))
	for i in 11:
		var a := i * 2.4
		kit.ball(0.11, TableKit.FELT.lightened(0.14 if i % 2 else 0.04), Vector3(sin(a) * 0.82, 0.2, cos(a) * 0.82), Vector3(1.2, 0.7, 1.2))
	kit.tube(0.62, 0.76, 0.74, TableCupLook.LEATHER, Vector3(0, 0.54, 0)).tube(0.79, 0.82, 0.14, TableKit.DARK, Vector3(0, 0.9, 0))
	kit.ring(0.65, 0.04, TableKit.BRASS, Vector3(0, 0.28, 0)).ring(0.79, 0.045, TableKit.BRASS, Vector3(0, 0.8, 0))
	for i in 12:
		var a := TAU * i / 12.0
		kit.ball(0.045, TableKit.BRASS, Vector3(sin(a) * 0.685, 0.44, cos(a) * 0.685))
	# His coat of arms: a die that shows one.
	kit.box(Vector3(0.36, 0.36, 0.08), IVORY, Vector3(0, 0.58, 0.71), Vector3(0.18, 0, 0)).ball(0.075, HauntedKit.INK, Vector3(0, 0.58, 0.755), Vector3(1, 1, 0.4))
	return kit.mesh()

func _coat() -> Mesh:
	var kit := HauntedKit.new().tube(0.5, 0.36, 0.72, WINE, Vector3(0, -0.06, 0)).ball(0.42, WINE.lightened(0.08), Vector3(0, 0.22, 0), Vector3(1.08, 0.5, 0.95))
	kit.box(Vector3(0.3, 0.62, 0.08), IVORY, Vector3(0, -0.06, 0.4), Vector3(-0.17, 0, 0))
	for i in 3:
		kit.ball(0.05, GOLD, Vector3(0, 0.14 - i * 0.19, 0.42 + i * 0.03))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.07, 0.68, 0.1), GOLD, Vector3(side * 0.18, -0.06, 0.4), Vector3(-0.17, 0, side * 0.05))
	kit.tube(0.52, 0.5, 0.1, GOLD, Vector3(0, -0.36, 0))
	# The collar: cards all round, like a ruff.
	for i in 9:
		var a := (i - 4) * 0.52 + PI
		var turn := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.62)
		kit.box(Vector3(0.34, 0.5, 0.03), IVORY, Vector3(sin(a) * 0.42, 0.44, cos(a) * 0.42 - 0.02), turn.get_euler())
		kit.box(Vector3(0.16, 0.16, 0.04), [TableKit.NAVY, WINE][i % 2], Vector3(sin(a) * 0.42, 0.45, cos(a) * 0.42 - 0.02), (turn * Basis(Vector3.BACK, PI / 4.0)).get_euler())
	return kit.mesh()

## Wooden tokens for epaulettes: what he has won. One pile goes with every phase.
func _stack(first: int) -> Mesh:
	var kit := HauntedKit.new().ball(0.25, WINE, Vector3.ZERO, Vector3(1.1, 0.6, 1.1))
	for i in 5:
		var color: Color = IVORY if (i + first) % 2 else [TableKit.NAVY, TableKit.FELT][first]
		kit.tube(0.24, 0.24, 0.085, color, Vector3(sin(i * 2.0) * 0.02, 0.14 + i * 0.095, cos(i * 2.0) * 0.02)).tube(0.17, 0.17, 0.09, color.lightened(0.12), Vector3(sin(i * 2.0) * 0.02, 0.143 + i * 0.095, cos(i * 2.0) * 0.02))
	return kit.mesh()

func _head() -> Mesh:
	var kit := HauntedKit.new().tube(0.3, 0.24, 0.14, WINE.lightened(0.12), Vector3(0, -0.04, 0)).ball(0.52, SKIN, Vector3(0, 0.38, 0))
	# A nose, a sour mouth, and a moustache of two pencils.
	kit.ball(0.13, SKIN.lightened(0.18), Vector3(0, 0.34, 0.53), Vector3(1, 1.15, 1))
	kit.ball(0.12, HauntedKit.INK, Vector3(0, 0.07, 0.43), Vector3(1.4, 0.45, 0.5))
	for side: float in [-1.0, 1.0]:
		var turn := Vector3(0, side * 0.35, side * -1.32)
		var out := Basis.from_euler(turn) * Vector3.UP
		kit.tube(0.05, 0.05, 0.36, GOLD, Vector3(0, 0.19, 0.52) + out * 0.22, turn).tube(0.05, 0.012, 0.13, IVORY, Vector3(0, 0.19, 0.52) + out * 0.46, turn).ball(0.02, HauntedKit.INK, Vector3(0, 0.19, 0.52) + out * 0.52)
		kit.box(Vector3(0.24, 0.075, 0.1), TableKit.DARK, Vector3(side * 0.19, 0.64, 0.45), Vector3(-0.3, side * 0.3, side * 0.42))
	# The crown sits on a cushion and has a die where others have a jewel.
	kit.tube(0.47, 0.54, 0.24, GOLD, Vector3(0, 0.84, -0.03)).ring(0.49, 0.05, GOLD.lightened(0.25), Vector3(0, 0.74, -0.03)).ball(0.46, WINE, Vector3(0, 0.94, -0.03), Vector3(1, 0.62, 1))
	for i in 7:
		var a := TAU * i / 7.0
		var at := Vector3(sin(a) * 0.55, 1.08, cos(a) * 0.55 - 0.03)
		kit.tube(0.13, 0.03, 0.34, GOLD, at, Vector3(cos(a) * 0.16, 0, -sin(a) * 0.16)).ball(0.075, IVORY if i % 2 else TableKit.SKY, at + Vector3(sin(a) * 0.03, 0.2, cos(a) * 0.03))
	var die := TableKit.die(LevelKit.new(), 0.24, Vector3.ZERO, Basis.IDENTITY, IVORY, HauntedKit.INK, 6)
	return TableKit.pour(die, kit, Vector3(0, 0.84, 0.51), Vector3(0.1, 0, PI / 4.0)).mesh()

## Half closed: everybody bores him.
func _sour_eyes() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.12, Color("fffbe8"), Vector3(side * 0.19, 0.5, 0.43), Vector3(1.05, 1.0, 0.5), Vector3(0, side * 0.35, 0)).ball(0.055, HauntedKit.INK, Vector3(side * 0.175, 0.475, 0.49), Vector3(1, 1.2, 0.5))
		kit.ball(0.127, SKIN.darkened(0.12), Vector3(side * 0.19, 0.555, 0.43), Vector3(1.08, 0.6, 0.62), Vector3(0, side * 0.35, 0))
	return kit.mesh()

func _sleeve() -> Mesh:
	return HauntedKit.new().ball(0.17, WINE).tube(0.13, 0.17, 0.26, WINE.lightened(0.08), Vector3(0, 0.12, 0)).mesh()

func _glove() -> Mesh:
	var kit := HauntedKit.new().ball(0.13, WINE).tube(0.14, 0.17, 0.22, WINE.lightened(0.08), Vector3(0, 0.12, 0)).tube(0.21, 0.23, 0.09, GOLD, Vector3(0, 0.24, 0)).ball(0.19, IVORY, Vector3(0, 0.39, 0))
	for i in 3:
		kit.ball(0.07, IVORY.lightened(0.3), Vector3((i - 1) * 0.11, 0.48, 0.11))
	return kit.mesh()

func _mace() -> Mesh:
	var kit := HauntedKit.new().tube(0.065, 0.065, 1.7, TableKit.WOOD, Vector3(0, 0.42, 0)).ball(0.11, GOLD, Vector3(0, -0.46, 0)).tube(0.12, 0.2, 0.18, GOLD, Vector3(0, 1.16, 0))
	for i in 3:
		kit.tube(0.075, 0.075, 0.07, WINE, Vector3(0, 0.0 + i * 0.16, 0))
	var die := TableKit.die(LevelKit.new(), 0.78, Vector3.ZERO, Basis.IDENTITY, IVORY, HauntedKit.INK, 8)
	return TableKit.pour(die, kit, Vector3(0, 1.6, 0), Vector3(0, 0.4, 0)).mesh()

## His cards, held where he thinks nobody sees them. The fan faces +X, away from his arm.
func _hand() -> Mesh:
	var kit := HauntedKit.new()
	var cards := LevelKit.new()
	for i in 5:
		var turn := Basis(Vector3.BACK, (2 - i) * 0.34)
		TableKit.card(cards, 0.46, turn * Vector3(0, 0.36, 0) + Vector3(0, -0.12, i * 0.035), turn, i, [WINE, HauntedKit.INK][i % 2], TableKit.NAVY)
	return TableKit.pour(cards, kit, Vector3.ZERO, Vector3(0, PI / 2.0, 0)).mesh()
