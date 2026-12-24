extends DesertKnightLook
## Pharaoh Naptime: a mummy in a golden headdress, still half in bed. He rises out of a little step
## pyramid, wrapped in bandages, with cat jars on his shoulders and a crook as long as himself.

const GOLD := Color("ffc53d")
const BLUE := Color("2f6fd0")
const WRAP := Color("fff0d2")
const LINE := Color("d9b98a")
const FACE := Color("6fbfa0")

func _shape(part: String) -> Mesh:
	return HauntedKit.once("pharaoh_" + part, {"keep": _steps, "chest": _wrapped, "tower1": _jar, "tower-1": _jar, "helmet": _headdress,
		"eyes": _painted_eyes, "arm": _bandaged_arm, "fist": _bandaged_fist, "spade": _crook, "shield": _fan}[part])

func _lift() -> float: return 0.35
func _tilt() -> float: return -0.28

## A square step pyramid with a door.
func _steps() -> Mesh:
	var kit := HauntedKit.new().ball(1.0, DRY, Vector3(0, 0, 0), Vector3(1.15, 0.14, 1.15))
	for i in 3:
		var wide := 1.62 - i * 0.3
		kit.box(Vector3(wide, 0.2, wide), DAMP if i % 2 else DAMP.lightened(0.12), Vector3(0, 0.1 + i * 0.2, 0)).box(Vector3(wide + 0.05, 0.05, wide + 0.05), DRY.lightened(0.15), Vector3(0, 0.2 + i * 0.2, 0))
	kit.box(Vector3(0.42, 0.4, 0.1), GOLD, Vector3(0, 0.2, 0.82)).box(Vector3(0.28, 0.32, 0.12), DesertKit.INK, Vector3(0, 0.17, 0.83))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.13, 0.13, 0.06, BLUE, Vector3(side * 0.5, 0.11, 0.82), Vector3(PI / 2, 0, 0))
	return kit.mesh()

## Bandages around a body: rings that lie a little askew.
static func _wind(kit: HauntedKit, bottom: float, top: float, tall: float, from: float, turns: int) -> void:
	kit.tube(bottom, top, tall, WRAP, Vector3(0, from + tall * 0.5, 0))
	for i in turns:
		var t := (i + 0.5) / turns
		kit.ring(lerpf(bottom, top, t), 0.035, WRAP.lightened(0.3) if i % 2 else LINE, Vector3(0, from + tall * t, 0), Vector3(0.14 * sin(i * 2.0), 0, 0.14 * cos(i * 2.0)))

func _wrapped() -> Mesh:
	var kit := HauntedKit.new()
	_wind(kit, 0.38, 0.46, 0.66, -0.4, 6)
	# The wide collar, ring by ring.
	for i in 4:
		kit.tube(0.64 - i * 0.09, 0.56 - i * 0.09, 0.08, [GOLD, BLUE, DesertKit.CORAL, GOLD][i], Vector3(0, 0.13 + i * 0.065, 0.02), Vector3(0.12, 0, 0))
	kit.ball(0.12, DesertKit.CORAL, Vector3(0, 0.08, 0.6), Vector3(1, 1, 0.5))
	# A scarab for a belt buckle, and one end that came loose.
	kit.ball(0.15, BLUE, Vector3(0, -0.2, 0.42), Vector3(1.0, 1.2, 0.5))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.16, GOLD, Vector3(side * 0.2, -0.17, 0.39), Vector3(1.3, 0.5, 0.3), Vector3(0, side * 0.4, side * 0.4))
	kit.box(Vector3(0.12, 0.5, 0.04), WRAP, Vector3(-0.3, -0.5, 0.36), Vector3(-0.3, -0.5, 0.2))
	return kit.mesh()

## A jar with the head of a cat.
func _jar() -> Mesh:
	var kit := HauntedKit.new().ball(0.24, GOLD, Vector3.ZERO, Vector3(1.1, 0.6, 1.1)).tube(0.17, 0.24, 0.34, DesertKit.CREAM, Vector3(0, 0.22, 0)).tube(0.235, 0.235, 0.07, BLUE, Vector3(0, 0.34, 0))
	kit.ball(0.21, Color("4a3a6a"), Vector3(0, 0.54, 0), Vector3(1.05, 0.9, 0.95)).ball(0.05, GOLD, Vector3(0, 0.5, 0.19))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.085, 0.0, 0.24, Color("4a3a6a"), Vector3(side * 0.13, 0.76, 0), Vector3(0, 0, -side * 0.2)).ball(0.045, Color("ffe96b"), Vector3(side * 0.085, 0.57, 0.17), Vector3(1.2, 0.9, 0.5))
	return kit.mesh()

## The striped cloth stands out wide at both sides; a snake of gold on the brow.
func _headdress() -> Mesh:
	var kit := HauntedKit.new().ball(0.4, FACE, Vector3(0, 0.36, 0.1), Vector3(0.92, 1.05, 0.92))
	kit.ball(0.5, GOLD, Vector3(0, 0.62, -0.12), Vector3(1.08, 0.78, 0.98))
	for i in 7:
		var y := 0.66 - i * 0.135
		var wide := 1.05 + 0.5 * sin(minf(i / 5.0, 1.0) * PI * 0.62)
		kit.box(Vector3(wide, 0.14, 0.42), BLUE if i % 2 else GOLD, Vector3(0, y, -0.13 - i * 0.012))
	for side: float in [-1.0, 1.0]:
		# Two striped ends lie over the chest.
		for i in 5:
			kit.box(Vector3(0.24 - i * 0.012, 0.12, 0.14), GOLD if i % 2 else BLUE, Vector3(side * 0.49, 0.06 - i * 0.115, 0.26 + i * 0.05), Vector3(-0.35, 0, 0))
		kit.box(Vector3(0.22, 0.05, 0.08), DesertKit.INK, Vector3(side * 0.17, 0.58, 0.44), Vector3(0, side * 0.35, -side * 0.12))
		kit.box(Vector3(0.14, 0.035, 0.05), DesertKit.INK, Vector3(side * 0.34, 0.41, 0.38), Vector3(0, side * 0.8, -side * 0.3))
	kit.tube(0.5, 0.5, 0.11, GOLD.lightened(0.2), Vector3(0, 0.72, -0.03), Vector3(-0.1, 0, 0), Vector3(1.0, 1, 0.94))
	for i in 6:
		kit.ball(0.085 - i * 0.004, GOLD if i % 2 else DesertKit.CORAL, Vector3(0, 0.72 + i * 0.09, 0.52 + 0.1 * sin(i * 1.1)), Vector3(1.3 if i > 2 else 1.0, 1, 0.8))
	# A bandage around the chin, a yawn, and the long royal beard.
	kit.ring(0.37, 0.05, WRAP, Vector3(0, 0.12, 0.1), Vector3(0.25, 0, 0)).ball(0.1, DesertKit.INK, Vector3(0, 0.2, 0.44), Vector3(1.1, 0.9, 0.5))
	for i in 4:
		kit.tube(0.075 + i * 0.012, 0.07 + i * 0.012, 0.11, BLUE if i % 2 else GOLD, Vector3(0, 0.02 - i * 0.1, 0.49 + i * 0.015))
	return kit.mesh()

## Heavy lids: he would rather sleep.
func _painted_eyes() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.115, Color("fffbe8"), Vector3(side * 0.16, 0.42, 0.44), Vector3(1.15, 0.95, 0.5), Vector3(0, side * 0.3, 0)).ball(0.052, DesertKit.INK, Vector3(side * 0.15, 0.4, 0.495), Vector3(1, 1.2, 0.5))
		kit.ball(0.122, Color("4f9c80"), Vector3(side * 0.16, 0.47, 0.44), Vector3(1.15, 0.62, 0.62), Vector3(0, side * 0.3, 0))
	return kit.mesh()

func _bandaged_arm() -> Mesh:
	var kit := HauntedKit.new().ball(0.17, WRAP)
	_wind(kit, 0.13, 0.15, 0.28, 0.0, 3)
	return kit.mesh()

func _bandaged_fist() -> Mesh:
	var kit := HauntedKit.new().ball(0.13, WRAP)
	_wind(kit, 0.13, 0.15, 0.22, 0.02, 2)
	kit.tube(0.19, 0.19, 0.1, GOLD, Vector3(0, 0.26, 0)).tube(0.195, 0.195, 0.035, BLUE, Vector3(0, 0.26, 0)).ball(0.175, FACE, Vector3(0, 0.4, 0))
	for i in 3:
		kit.ball(0.065, FACE.lightened(0.15), Vector3((i - 1) * 0.105, 0.49, 0.1))
	return kit.mesh()

func _crook() -> Mesh:
	var kit := HauntedKit.new()
	for i in 10:
		kit.tube(0.075, 0.075, 0.2, BLUE if i % 2 else GOLD, Vector3(0, -0.45 + i * 0.2, 0))
	for i in 12:
		var a := i / 11.0 * PI * 1.25
		kit.ball(0.105, BLUE if i / 2 % 2 else GOLD, Vector3(0, 1.55 + sin(a) * 0.38, 0.38 - cos(a) * 0.38))
	return kit.mesh()

## A palm-leaf fan with an eye on it. Faces +X, away from his arm.
func _fan() -> Mesh:
	var kit := HauntedKit.new()
	for i in 7:
		var a := (i - 3) * 0.42
		kit.ball(0.26, DesertKit.TEAL if i % 2 else BLUE, Vector3(0, cos(a) * 0.42, sin(a) * 0.42), Vector3(0.2, 1.5, 0.6), Vector3(a, 0, 0))
	kit.ball(0.2, GOLD, Vector3(0.04, 0.02, 0), Vector3(0.4, 1, 1)).ball(0.09, DesertKit.INK, Vector3(0.11, 0.02, 0), Vector3(0.4, 1, 1))
	return kit.mesh()
