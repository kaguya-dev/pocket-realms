extends TableBaronLook
## Double Dominic: a domino in a hat. His body is one stone, his head another, and he carries a third.

const HAT := TableKit.NAVY
const STONE := TableKit.IVORY

func _shape(part: String) -> Mesh:
	return HauntedKit.once("domino_" + part, {"keep": _pile, "chest": _body, "tower1": _shoulder_stone.bind(4), "tower-1": _shoulder_stone.bind(2), "helmet": _face,
		"eyes": _sly_eyes, "arm": _sleeve, "fist": _glove, "spade": _hammer, "shield": _spare}[part])

static func _stone(kit: HauntedKit, tall: float, pos: Vector3, turn: Vector3, high: int, low: int, color := STONE) -> void:
	TableKit.pour(TableKit.domino(LevelKit.new(), tall, Vector3.ZERO, Basis.IDENTITY, high, low, color), kit, pos, turn)

func _lift() -> float: return 0.5
func _tilt() -> float: return -0.42

## He stands on what he won: dominoes, crosswise.
func _pile() -> Mesh:
	var kit := HauntedKit.new()
	for i in 3:
		for side: float in [-1.0, 1.0]:
			var across := i % 2 == 0
			_stone(kit, 1.72 - i * 0.12, Vector3(0.0 if across else side * 0.4, 0.13 + i * 0.25, side * 0.4 if across else 0.0), Vector3(-PI / 2.0, 0, PI / 2.0) if across else Vector3(-PI / 2.0, 0, 0), 1 + i, 6 - i, STONE if i % 2 else STONE.darkened(0.08))
	return kit.mesh()

func _body() -> Mesh:
	var kit := HauntedKit.new()
	_stone(kit, 1.3, Vector3(0, 0.0, 0.04), Vector3.ZERO, 5, 5)
	kit.box(Vector3(0.7, 1.24, 0.32), HAT, Vector3(0, 0.0, -0.1))
	# A scarf and a watch chain.
	kit.ring(0.33, 0.1, TableKit.PLUM, Vector3(0, 0.46, 0.0), Vector3(0.2, 0, 0)).box(Vector3(0.2, 0.44, 0.07), TableKit.PLUM, Vector3(0.24, 0.24, 0.26), Vector3(-0.1, 0, 0.12))
	for i in 6:
		kit.ball(0.03, GOLD, Vector3(-0.25 + i * 0.1, -0.06 - 0.09 * sin(i * PI / 5.0), 0.17))
	return kit.mesh()

func _shoulder_stone(pips: int) -> Mesh:
	var kit := HauntedKit.new().ball(0.22, HAT, Vector3.ZERO, Vector3(1.1, 0.7, 1.1))
	_stone(kit, 0.72, Vector3(0, 0.36, 0), Vector3.ZERO, pips, pips)
	return kit.mesh()

## Lying across, so he has a broad face: pips for cheeks, a pencil line of a moustache, a wide hat.
func _face() -> Mesh:
	var kit := HauntedKit.new()
	kit.box(Vector3(1.0, 0.72, 0.5), STONE, Vector3(0, 0.36, 0.05)).box(Vector3(1.05, 0.62, 0.44), STONE, Vector3(0, 0.36, 0.05))
	kit.ball(0.12, SKIN, Vector3(0, 0.3, 0.33), Vector3(1.1, 1.0, 1.0)).box(Vector3(0.5, 0.05, 0.06), HauntedKit.INK, Vector3(0, 0.17, 0.32))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.18, 0.05, 0.06), HauntedKit.INK, Vector3(side * 0.3, 0.2, 0.315), Vector3(0, 0, side * 0.5)).ball(0.06, HauntedKit.INK, Vector3(side * 0.4, 0.09, 0.3), Vector3(1, 1, 0.3))
		kit.box(Vector3(0.28, 0.07, 0.07), HauntedKit.INK, Vector3(side * 0.24, 0.62, 0.31), Vector3(0, 0, side * 0.3))
	kit.tube(0.7, 0.68, 0.08, HAT, Vector3(0, 0.78, -0.1), Vector3(-0.12, 0, 0)).tube(0.5, 0.42, 0.42, HAT, Vector3(0, 0.98, -0.12)).tube(0.51, 0.5, 0.11, TableKit.PLUM, Vector3(0, 0.86, -0.11))
	kit.ball(0.3, HAT.darkened(0.12), Vector3(0, 1.18, -0.12), Vector3(0.6, 0.2, 1.2))
	_stone(kit, 0.42, Vector3(0.42, 1.0, 0.08), Vector3(-0.1, 0.6, -0.3), 6, 6)
	return kit.mesh()

func _sly_eyes() -> Mesh:
	var kit := BossParts.eyes(HauntedKit.new(), 0.47, 0.31, 0.24, 0.11)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.118, STONE.darkened(0.12), Vector3(side * 0.24, 0.545, 0.31), Vector3(1.05, 0.55, 0.62))
	return kit.mesh()

func _hammer() -> Mesh:
	var kit := HauntedKit.new().tube(0.065, 0.065, 1.7, TableKit.WOOD, Vector3(0, 0.42, 0)).ball(0.11, GOLD, Vector3(0, -0.46, 0)).tube(0.13, 0.13, 0.2, GOLD, Vector3(0, 1.2, 0))
	_stone(kit, 1.5, Vector3(0, 1.55, 0), Vector3(0, 0, PI / 2.0), 6, 6)
	return kit.mesh()

func _spare() -> Mesh:
	var kit := HauntedKit.new()
	_stone(kit, 1.1, Vector3.ZERO, Vector3(0, PI / 2.0, 0), 3, 4)
	return kit.mesh()
