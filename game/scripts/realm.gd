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

## Something new stands in the realm: the last islands are dressed while the first ones are played.
signal dressed(from: int)               ## its first node, see grown_since()

var _wet: Array = []                    # islands whose ground is being painted: [island, ground, number of the task]
var _far: Array = []                    # the same for those that also stand bare
var _dressing: LevelDressing
var _pause := INF                       # until the next of them

var _spinners: Array = []               # [node, axis, speed]
var _bobbers: Array = []                # [node, height, how far, phase]
var _time := 0.0

## With `at_once`, islands from that number on only get their ground, and all paint dries while the rest of the mission
## is made ready. Call go_on() then: the first islands are finished at once, the others one by one. What they look like
## changes nothing about where anybody can stand, so a long mission loads as fast as a short one.
func build(realm_seed: int, only_main := false, the_world := "forest", fights := 4, wide := 1.0, at_once := 99, rung := -1, great := false) -> void:
	world_id = the_world
	plan = LevelPlan.new(realm_seed, only_main, world_id, fights, wide, rung, great)
	# Painting the ground is slow arithmetic, so every island gets its own worker thread.
	var grounds := islands.map(func(island): return LevelGround.new(island, realm_seed))
	var job := WorkerThreadPool.add_group_task(func(i: int): grounds[i].compute(at_once >= grounds.size()), grounds.size(), -1, true)
	var dressing := LevelDressing.of(plan.world).new(self, realm_seed) as LevelDressing
	_dressing = dressing
	_make_sky()
	for island in islands.slice(0, at_once):
		_dress(island)
	for info in plan.bridges:
		var before := get_child_count()
		dressing.bridge(info)
		bridge_nodes.append(get_child(before))
	if not only_main:
		_add_islets(dressing)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for ground: LevelGround in grounds:
		ground.add_to(self)
	if at_once >= grounds.size():
		return
	for island in islands:
		(_wet if island.index < at_once else _far).append([island, grounds[island.index], WorkerThreadPool.add_task(grounds[island.index].paint)])

func _dress(island: Dictionary) -> void:
	_dressing.dress(island)
	sky.add_life(island, _dressing.rng)

## Plants and other small things among the nodes from this number on.
func grown_since(from: int) -> Array:
	var out := []
	for i in range(from, get_child_count()):
		out += ([get_child(i)] if get_child(i) is MultiMeshInstance3D else []) + get_child(i).find_children("*", "MultiMeshInstance3D", true, false)
	return out

func go_on() -> void:
	for one in _wet:
		WorkerThreadPool.wait_for_task_completion(one[2])
		one[1].show_paint()
	_wet.clear()
	_pause = 0.3

## The next bare island, once its paint is dry; one at a time, so nobody feels it.
func _finish_one() -> void:
	var one: Array = _far[0]
	if not WorkerThreadPool.is_task_completed(one[2]):
		return
	_far.pop_front()
	WorkerThreadPool.wait_for_task_completion(one[2])
	one[1].show_paint()
	var before := get_child_count()
	_dress(one[0])
	_pause = 0.2
	dressed.emit(before)

func _exit_tree() -> void:
	for one in _wet + _far:
		WorkerThreadPool.wait_for_task_completion(one[2])
	_wet.clear()
	_far.clear()

## Keeps a node turning. Cheaper than a script on every windmill and pinwheel.
func spin(node: Node3D, axis: Vector3, speed: float) -> void:
	_spinners.append([node, axis, speed])

func bob(node: Node3D, amount: float) -> void:
	_bobbers.append([node, node.position.y, amount, randf() * TAU])

func _process(delta: float) -> void:
	_time += delta
	if _far:
		_pause -= delta
		if _pause <= 0.0:
			_finish_one()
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
	if with_clouds: sky.fill_up()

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
