class_name DesertClock
## A little alarm clock, half buried and stopped at five to twelve. Nobody says anything about it.
## One lies somewhere in every mission, behind a landmark near the rim.

const BRASS := Color("e8b04a")
const FACE := Color("fff6df")

## Puts it on one of the fight islands. The seed decides which one.
static func hide(realm: Realm, island: Dictionary, rng: RandomNumberGenerator) -> Node3D:
	var spot := place(island)
	if spot == Vector3.INF:
		return null
	var root := Node3D.new()
	root.name = "StoppedClock"
	root.position = island.center + spot
	root.rotation = Vector3(-0.35, GameCamera.YAW + rng.randf_range(-0.3, 0.3), 0.24)
	realm.add_child(root)
	_build().node(root)
	return root

static func is_here(plan: LevelPlan, island: Dictionary) -> bool:
	return island.kind == "fight" and island.index == 1 + absi(plan.rng.seed) % LevelPlan.FIGHTS

## Beside the landmark, near the rim, where only curious toys look.
static func place(island: Dictionary) -> Vector3:
	if island.landmark == "":
		return Vector3.INF
	var mark: Vector3 = island.mark
	var angle := atan2(mark.x, mark.z)
	for off: float in [0.0, 0.24, -0.24, 0.34, -0.34, 0.45, -0.45]:
		var p := LevelPlan.rim(island, angle + off) - LevelPlan.toward(angle + off) * 1.1
		if LevelPlan.is_clear(island, p, 0.35, true):
			return p
	return Vector3.INF

static func _build() -> LevelKit:
	var kit := LevelKit.new()
	var up := Basis(Vector3.RIGHT, PI / 2.0)
	kit.at(Vector3(0, 0.3, 0), up).lathe([[0.0, -0.16, BRASS], [0.36, -0.14, BRASS], [0.42, 0.0, BRASS], [0.42, 0.12, BRASS], [0.36, 0.16, BRASS], [0.34, 0.12, FACE], [0.0, 0.12, FACE]], 16)
	kit.at(Vector3.ZERO)
	# Twelve strokes, and two hands that stand at five to twelve.
	for i in 12:
		var a := TAU * i / 12.0
		kit.at(Vector3(sin(a) * 0.27, 0.3 + cos(a) * 0.27, 0.13), Basis(Vector3.BACK, -a)).box(Vector3(0.025, 0.07, 0.02), Vector3.ZERO, DesertKit.INK, 0.004)
	for hand in [[0.25, 0.03, -PI / 6.0], [0.16, 0.045, -0.04]]:
		kit.at(Vector3(0, 0.3, 0.145), Basis(Vector3.BACK, -hand[2])).box(Vector3(hand[1], hand[0], 0.02), Vector3(0, hand[0] / 2.0, 0), DesertKit.CORAL, 0.004)
	kit.at(Vector3.ZERO)
	# Two bells, a hammer, and the sand that has blown against it.
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 0.24, 0.7, 0), Basis(Vector3.BACK, -side * 0.5)).lathe([[0.17, 0.0, DesertKit.TEAL], [0.15, 0.08, DesertKit.TEAL], [0.0, 0.16, DesertKit.TEAL]], 10)
	kit.at(Vector3.ZERO).box(Vector3(0.05, 0.16, 0.05), Vector3(0, 0.76, 0), BRASS, 0.01).ball(0.05, Vector3(0, 0.86, 0), BRASS, 6)
	kit.at(Vector3.ZERO, Basis.from_euler(Vector3(-0.35, 0, 0.24)).inverse()).ball(0.6, Vector3(0.08, -0.05, 0.1), DesertKit.SAND, 11, Vector3(1.25, 0.34, 0.9))
	return kit
