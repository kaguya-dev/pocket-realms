class_name CircusLook
extends TableLook
## What the toys of the circus share: TableLook with names of its own, a painted face, and a wobble when they are hit.

var _wobble := 0.0               ## how far it leans from the last hit, and how fast
var _wobbling := 0.0

func _part(name: String, shape: Callable, pos := Vector3.ZERO, parent: Node3D = toy) -> MeshInstance3D:
	return HauntedKit.put(parent, HauntedKit.once("c_" + name, shape), _mat, pos)

func hit() -> void: _wobbling += 7.0

## Swings back like something with a weight in its foot.
func swing(delta: float) -> float:
	delta = minf(delta, 0.03)
	_wobbling += (-_wobble * 90.0 - _wobbling * 3.2) * delta
	_wobble += _wobbling * delta
	return _wobble

func _free() -> bool: return not (_tween and _tween.is_running())

## Small painted eyes, far apart, with a spark.
static func eyes(kit: HauntedKit, apart: float, size: float, pos: Vector3, turn := 0.3) -> HauntedKit:
	for side: float in [-1.0, 1.0]:
		var at := pos + Vector3(side * apart, 0, 0)
		kit.ball(size, HauntedKit.INK, at, Vector3(0.8, 1.25, 0.5), Vector3(0, side * turn, 0))
		kit.ball(size * 0.34, Color.WHITE, at + Vector3(size * 0.2, size * 0.45, size * 0.42), Vector3(1, 1, 0.6))
	return kit

static func brow(kit: HauntedKit, apart: float, wide: float, pos: Vector3, tilt := 0.35, color := HauntedKit.INK) -> HauntedKit:
	for side: float in [-1.0, 1.0]:
		kit.ball(wide * 0.5, color, pos + Vector3(side * apart, 0, 0), Vector3(1.0, 0.3, 0.45), Vector3(0, side * 0.25, side * tilt))
	return kit

## A small ball with few corners, for wool and frills: there are many of them.
static func puff(kit: HauntedKit, r: float, color: Color, pos: Vector3, stretch := Vector3.ONE, turn := Vector3.ZERO) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 8
	m.rings = 3
	kit.add(m, color, pos, turn, stretch)

## A pleated collar all the way round.
static func ruff(kit: HauntedKit, r: float, pos: Vector3, one: Color, two: Color, folds := 12) -> HauntedKit:
	for i in folds:
		var a := TAU * i / folds
		puff(kit, r * 0.36, one if i % 2 else two, pos + Vector3(sin(a), 0, cos(a)) * r, Vector3(0.8, 0.5, 1.1), Vector3(0, a, 0))
	return kit

static func legs(color: Color, apart := 0.2, shoe := 0.14) -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.tube(0.065, 0.075, 0.26, color, Vector3(side * apart, 0.17, 0)).ball(shoe, HauntedKit.INK, Vector3(side * apart, 0.08, 0.08), Vector3(1, 0.62, 1.55))
	return kit.mesh()
