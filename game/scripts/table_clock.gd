class_name TableClock
## A game clock with two faces, forgotten in the middle of a match. Both have stopped at five to twelve.
## Nobody says anything about it. One stands somewhere in every mission, beside a landmark near the rim.

## Puts it on one of the fight islands. The seed decides which one.
static func hide(realm: Realm, island: Dictionary, rng: RandomNumberGenerator) -> Node3D:
	var spot := DesertClock.place(island)
	if spot == Vector3.INF:
		return null
	var root := Node3D.new()
	root.name = "StoppedClock"
	root.position = island.center + spot
	root.rotation = Vector3(-0.12, GameCamera.YAW + rng.randf_range(-0.3, 0.3), 0.06)
	realm.add_child(root)
	if LookParts.crafted and CraftThings.has("scene_table_clock"):
		root.add_child(CraftThings.node("scene_table_clock"))
	else:
		_build().node(root)
	return root

static func is_here(plan: LevelPlan, island: Dictionary) -> bool: return DesertClock.is_here(plan, island)

static func _build() -> LevelKit:
	var kit := LevelKit.new().box(Vector3(1.05, 0.56, 0.3), Vector3(0, 0.32, 0), TableKit.WOOD, 0.05).box(Vector3(1.15, 0.08, 0.38), Vector3(0, 0.05, 0), TableKit.DARK, 0.02)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.25, 0.34, 0.15)
		kit.at(at, Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.215, -0.02, TableKit.BRASS], [0.215, 0.03, TableKit.BRASS], [0.185, 0.035, TableKit.IVORY], [0.0, 0.035, TableKit.IVORY]], 16)
		for i in 12:
			var a := TAU * i / 12.0
			kit.at(at + Vector3(sin(a) * 0.15, cos(a) * 0.15, 0.036), Basis(Vector3.BACK, -a)).box(Vector3(0.012, 0.035, 0.01), Vector3.ZERO, TableKit.INK, 0.002)
		for hand in [[0.135, 0.02, -PI / 6.0], [0.09, 0.03, -0.04]]:
			kit.at(at + Vector3(0, 0, 0.042), Basis(Vector3.BACK, -hand[2])).box(Vector3(hand[1], hand[0], 0.012), Vector3(0, hand[0] / 2.0, 0), TableKit.PLUM, 0.003)
		# One button is down: it was somebody's turn.
		kit.at(Vector3.ZERO).post(0.055, 0.14 if side > 0.0 else 0.07, Vector3(side * 0.25, 0.59, 0), TableKit.BRASS, 8)
	return kit
