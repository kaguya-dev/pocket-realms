class_name CircusClock
## A juggling ball that somebody made out of an alarm clock. It has stopped at five to twelve, in mid-air as it were.
## Nobody says anything about it. One lies somewhere in every mission, beside a landmark near the rim.

static func hide(realm: Realm, island: Dictionary, rng: RandomNumberGenerator) -> Node3D:
	var spot := DesertClock.place(island)
	if spot == Vector3.INF:
		return null
	var root := Node3D.new()
	root.name = "StoppedClock"
	root.position = island.center + spot
	root.rotation = Vector3(-0.3, GameCamera.YAW + rng.randf_range(-0.3, 0.3), 0.14)
	realm.add_child(root)
	_build().node(root)
	return root

static func is_here(plan: LevelPlan, island: Dictionary) -> bool: return DesertClock.is_here(plan, island)

static func _build() -> LevelKit:
	var kit := CircusKit.pedestal(LevelKit.new(), 0.34, 0.2, Vector3.ZERO, CircusKit.WINE, CircusKit.CREAM, 12)
	CircusKit.play_ball(kit, 0.42, Vector3(0, 0.6, 0), CircusKit.TEAL, CircusKit.CREAM, 18)
	kit.at(Vector3(0, 0.6, 0.3), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.32, -0.06, CircusKit.GOLD], [0.32, 0.1, CircusKit.GOLD], [0.27, 0.12, DesertClock.FACE], [0.0, 0.12, DesertClock.FACE]], 16)
	for i in 12:
		var a := TAU * i / 12.0
		kit.at(Vector3(sin(a) * 0.215, 0.6 + cos(a) * 0.215, 0.425), Basis(Vector3.BACK, -a)).box(Vector3(0.02, 0.055, 0.02), Vector3.ZERO, CircusKit.INK, 0.003)
	for hand in [[0.2, 0.028, -PI / 6.0], [0.13, 0.04, -0.04]]:
		kit.at(Vector3(0, 0.6, 0.435), Basis(Vector3.BACK, -hand[2])).box(Vector3(hand[1], hand[0], 0.02), Vector3(0, hand[0] / 2.0, 0), CircusKit.RED, 0.004)
	return kit.at(Vector3.ZERO)
