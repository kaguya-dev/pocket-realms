class_name Realm
extends Node3D
## Builds a world from a seed. Every player gets the same seed, so nothing
## about the level itself needs to be sent over the network. LevelPlan decides what goes where.

var plan: LevelPlan
var world_id := "forest"
var sky: LevelSky                       ## the world's light and small life
var islands: Array:                     ## see LevelPlan
	get: return plan.islands if plan else []

var bridge_nodes: Array[Node3D] = []    ## in the order of plan.bridges

var _spinners: Array = []               # [node, axis, speed]
var _bobbers: Array = []                # [node, height, how far, phase]
var _time := 0.0

func build(realm_seed: int, only_main := false, the_world := "forest") -> void:
	world_id = the_world
	plan = LevelPlan.new(realm_seed, only_main, world_id)
	# Painting the ground is slow arithmetic, so every island gets its own worker thread.
	var grounds := islands.map(func(island): return LevelGround.new(island, realm_seed))
	var job := WorkerThreadPool.add_group_task(func(i: int): grounds[i].compute(), grounds.size(), -1, true)
	var dressing := (CraftForest if LookParts.crafted and world_id == "forest" else load(plan.world.scripts.dressing)).new(self, realm_seed) as LevelDressing
	_make_sky()
	for island in islands:
		dressing.dress(island)
		sky.add_life(island, dressing.rng)
	for info in plan.bridges:
		var before := get_child_count()
		dressing.bridge(info)
		bridge_nodes.append(get_child(before))
	if not only_main:
		_add_islets(dressing)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for ground: LevelGround in grounds:
		ground.add_to(self)

## Keeps a node turning. Cheaper than a script on every windmill and pinwheel.
func spin(node: Node3D, axis: Vector3, speed: float) -> void:
	_spinners.append([node, axis, speed])

func bob(node: Node3D, amount: float) -> void:
	_bobbers.append([node, node.position.y, amount, randf() * TAU])

func _process(delta: float) -> void:
	_time += delta
	for s in _spinners:
		s[0].rotate_object_local(s[1], s[2] * delta)
	for b in _bobbers:
		b[0].position.y = b[1] + sin(_time * 0.7 + b[3]) * b[2]

func _make_sky() -> void:
	if sky == null:
		sky = load(GameData.world(world_id).scripts.sky).new()
		sky.realm = self
		add_child(sky)

## Light and sky. May be used without build(): set world_id first.
func add_atmosphere(with_clouds := true) -> void:
	_make_sky()
	sky.light_up(with_clouds)

## Tiny islands floating lower down beside the path, so the sky never looks empty.
func _add_islets(dressing: LevelDressing) -> void:
	var rng := dressing.rng
	for island in islands:
		for i in 9:
			var pos: Vector3 = island.center + LevelPlan.toward(rng.randf() * TAU) * (island.radius * 1.2 + rng.randf_range(5.0, 11.0))
			if _is_open_sky(pos, 5.0):
				dressing.islet(pos + Vector3.DOWN * rng.randf_range(2.5, 6.0), island.colors)
				break

func _is_open_sky(pos: Vector3, room: float) -> bool:
	for island in islands:
		if island.center.distance_to(pos) < island.radius * 1.2 + room:
			return false
	for info in plan.bridges:
		if Geometry3D.get_closest_point_to_segment(pos, info.from, info.to).distance_to(pos) < room + 1.0:
			return false
	return true
