class_name LibraryClock
## A mantel clock that somebody used as a bookend. It has stopped at five to twelve. Nobody says anything
## about it. One stands somewhere in every mission, beside a landmark near the rim.

## Puts it on one of the fight islands. The seed decides which one.
static func hide(realm: Realm, island: Dictionary, rng: RandomNumberGenerator) -> Node3D:
	var spot := DesertClock.place(island)
	if spot == Vector3.INF:
		return null
	var root := Node3D.new()
	root.name = "StoppedClock"
	root.position = island.center + spot
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.3, 0.3)
	realm.add_child(root)
	var made := CraftThings.toy("l_clock")
	if made: HauntedKit.put(root, made, null)
	else: _build().node(root)
	return root

static func is_here(plan: LevelPlan, island: Dictionary) -> bool: return DesertClock.is_here(plan, island)

static func _build() -> LevelKit:
	var kit := LevelKit.new()
	var wood := LibraryKit.OAK
	kit.box(Vector3(0.8, 0.1, 0.34), Vector3(-0.06, 0.05, 0), LibraryKit.DARK, 0.03)
	# An arch of wood: a box with half a barrel on top.
	kit.box(Vector3(0.6, 0.42, 0.24), Vector3(-0.06, 0.3, 0), wood, 0.02)
	kit.at(Vector3(-0.06, 0.5, 0), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, -0.12, wood], [0.3, -0.12, wood], [0.3, 0.12, wood.lightened(0.1)], [0.0, 0.12, wood.lightened(0.1)]], 20)
	var face := Vector3(-0.06, 0.48, 0.12)
	kit.at(face, Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.24, -0.01, LibraryKit.BRASS], [0.24, 0.025, LibraryKit.BRASS], [0.205, 0.03, LibraryKit.PAPER], [0.0, 0.03, LibraryKit.PAPER]], 18)
	for i in 12:
		var a := TAU * i / 12.0
		kit.at(face + Vector3(sin(a) * 0.17, cos(a) * 0.17, 0.032), Basis(Vector3.BACK, -a)).box(Vector3(0.014, 0.04, 0.01), Vector3.ZERO, HauntedKit.INK, 0.002)
	for hand in [[0.155, 0.022, -PI / 6.0], [0.1, 0.032, -0.04]]:
		kit.at(face + Vector3(0, 0, 0.038), Basis(Vector3.BACK, -hand[2])).box(Vector3(hand[1], hand[0], 0.012), Vector3(0, hand[0] / 2.0, 0), LibraryKit.NAVY, 0.003)
	kit.at(Vector3.ZERO)
	# The books it holds up. One of them leans.
	for i in 3:
		LibraryKit.upright(kit, Vector3(0.15, 0.62 - 0.07 * i, 0.4), Vector3(0.44 + i * 0.17, 0, 0), Basis(Vector3.BACK, 0.0 if i < 2 else 0.2), LibraryKit.COVERS[i])
	return kit
