class_name FrozenClock
## A small brass clock, caught in a block of ice at five to twelve. One is hidden in every mission
## in Frozen Music Box, somewhere behind the trees of a fight island. Nobody explains it.

const HOUR := 11
const MINUTE := 55

## The island it stands on, and where (local). Both follow from the level's seed.
static func place(plan: LevelPlan, the_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([the_seed, "stopped clock"])
	var island: Dictionary = plan.islands[rng.randi_range(1, LevelPlan.FIGHTS)]
	var best := Vector3.INF
	var most := -INF
	for i in 160:
		var angle := LevelPlan.UP + rng.randf_range(-1.5, 1.5)
		var p := LevelPlan.rim(island, angle, rng.randf_range(0.78, 0.92))
		if LevelPlan.depth(island, p) < 1.0 or not LevelPlan.is_clear(island, p, 0.5, true):
			continue
		# The more trees around it, the better it is hidden; but none may stand between it and the camera.
		var hidden := 0.0
		for tree in island.trees:
			var to: Vector3 = tree.pos - p
			var ahead := to.dot(LevelPlan.toward(GameCamera.YAW))
			hidden += maxf(3.5 - to.length(), 0.0) - maxf(1.4 - to.length(), 0.0) * 6.0
			if ahead > 0.0 and ahead < 6.0 and absf(to.dot(LevelPlan.toward(GameCamera.YAW + PI / 2.0))) < 1.6:
				hidden -= 8.0
		if hidden > most:
			most = hidden
			best = p
	return {"island": island.index, "pos": best}

static func build(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "StoppedClock"
	root.position = pos
	root.rotation = Vector3(0, GameCamera.YAW + 0.25, 0.1)
	parent.add_child(root)
	var clock := HauntedKit.once("frozen_clock", _clock)
	HauntedKit.put(root, clock, LevelKit.tinted(true, 0.0, 0.15), Vector3(0, 0.55, 0.2))
	HauntedKit.put(root, HauntedKit.once("frozen_clock_ice", _block), FrozenKit.scenery_ice())
	return root

static func _clock() -> Mesh:
	var kit := FrozenKit.new()
	var up := Vector3(PI / 2, 0, 0)
	kit.tube(0.36, 0.36, 0.16, FrozenKit.GOLD, Vector3.ZERO, up)
	kit.ring(0.35, 0.045, FrozenKit.BRASS, Vector3(0, 0, 0.09), up)
	kit.tube(0.31, 0.31, 0.04, Color("fff4dc"), Vector3(0, 0, 0.08), up)
	for i in 12:
		var a := TAU * i / 12.0
		kit.box(Vector3(0.024, 0.06, 0.02), HauntedKit.INK, Vector3(sin(a) * 0.25, cos(a) * 0.25, 0.105), Vector3(0, 0, -a))
	for hand in [[TAU * (HOUR + MINUTE / 60.0) / 12.0, 0.15, 0.04], [TAU * MINUTE / 60.0, 0.23, 0.026]]:
		var a: float = hand[0]
		kit.box(Vector3(hand[2], hand[1], 0.02), HauntedKit.INK, Vector3(sin(a), cos(a), 0) * hand[1] * 0.5 + Vector3(0, 0, 0.115), Vector3(0, 0, -a))
	kit.ball(0.03, FrozenKit.RED, Vector3(0, 0, 0.12))
	# Two bells and little feet.
	for side: float in [-1.0, 1.0]:
		kit.ball(0.14, FrozenKit.GOLD, Vector3(side * 0.22, 0.38, 0), Vector3(1, 0.75, 1), Vector3(0, 0, -side * 0.5))
		kit.ball(0.06, FrozenKit.BRASS, Vector3(side * 0.2, -0.38, 0.02))
	return kit.mesh()

## The ice behind and around it. Its face stays free, so you can read it.
static func _block() -> Mesh:
	var kit := FrozenKit.new()
	kit.gem([[0.62, 0.0], [0.66, 0.3], [0.5, 0.95], [0.2, 1.25], [0.0, 1.3]], 6, Color("a9e2fb"), Vector3(0, 0, -0.32), Vector3.ZERO, Vector3(1, 1, 0.75))
	kit.crystal(0.18, 0.62, Color("cdf2ff"), Vector3(0.55, 0, 0.12), Vector3(0.1, 0, -0.35))
	kit.crystal(0.14, 0.45, Color("cdf2ff"), Vector3(-0.56, 0, 0.16), Vector3(0.1, 0, 0.4))
	return kit.mesh()
