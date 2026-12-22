extends Node
## Development only: proves that levels can be finished. Checks the layout of many seeds with
## real collisions, then plays whole missions as the host.
##   timeout -k 2 60 tools/run --headless res://dev/level_check.tscn -- --autopilot=none --port=N
const LAYOUT_SEEDS := 24
const PLAY_SEEDS := [3, 1234, 77777]

var failures := 0
var _space: PhysicsDirectSpaceState3D

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	# The autopilot's 55 s limit counts game time, which runs faster here. Use real time instead.
	for link in Autopilot.get_incoming_connections():
		if link.signal.get_object() is SceneTreeTimer:
			link.signal.disconnect(link.callable)
	get_tree().create_timer(58.0, true, false, true).timeout.connect(func(): print("LEVEL CHECK FAIL (too slow)"); get_tree().quit(1))
	var slowest := 0
	for i in LAYOUT_SEEDS:
		slowest = maxi(slowest, await _check_layout(i * 4177 + 5))
	print("slowest build: %d ms" % slowest)
	expect(slowest < 2500, "levels build in time")
	_check_variety()
	Net.host()
	await get_tree().create_timer(0.2).timeout
	for the_seed in PLAY_SEEDS:
		await _play(the_seed)
	print("LEVEL CHECK ", "FAIL (%d)" % failures if failures else "PASS")
	get_tree().quit(1 if failures else 0)

func expect(ok: bool, what: String) -> bool:
	if not ok:
		failures += 1
		print("FAIL  ", what)
	return ok

# --- Layout --------------------------------------------------------------------------------

func _check_layout(the_seed: int) -> int:
	var began := Time.get_ticks_msec()
	var realm := Realm.new()
	add_child(realm)
	realm.build(the_seed)
	var took := Time.get_ticks_msec() - began
	var plan := realm.plan
	var crates := []
	for info in plan.crates:
		crates.append(LevelCrate.new(info))
		realm.add_child(crates[-1])
	await get_tree().physics_frame
	await get_tree().physics_frame
	_space = realm.get_world_3d().direct_space_state
	var tag := "seed %d: " % the_seed
	var before := failures
	expect(plan.islands.size() == 8 and plan.side != -1, tag + "has 8 islands")
	expect(plan.chests.size() >= 3, tag + "has chests")
	expect(_reachable(plan).size() == plan.islands.size(), tag + "bridges link every island")
	for bridge in plan.bridges:
		for t in 41:
			_expect_walkable(bridge.from.lerp(bridge.to, t / 40.0), tag + "bridge to island %d" % bridge.b)
	for island in plan.islands:
		var name_tag := tag + "island %d (%s, %s) " % [island.index, island.kind, island.shape]
		for path: PackedVector2Array in island.paths:
			for i in path.size() - 1:
				for t: float in [0.0, 0.5]:
					var p := path[i].lerp(path[i + 1], t)
					_expect_walkable(island.center + Vector3(p.x, 0, p.y), name_tag + "path")
		for spot: Vector3 in island.arrivals:
			_expect_walkable(spot, name_tag + "arrival point")
			expect(plan.inside(island.index, spot, 1.6), name_tag + "arrival point is well inside")
		if island.kind == "fight":
			var room := 0
			for i in 60:
				var a := i * 2.39996
				var spot: Vector3 = LevelPlan.rim(island, a, sqrt(i / 60.0) * 0.85)
				if _is_clear(island.center + spot, 0.6):
					room += 1
			expect(room > 38, name_tag + "has room to fight (%d/60)" % room)
	_expect_walkable(plan.boss_spot, tag + "boss spot", 1.4)
	for chest in plan.chests:
		expect(_on_ground(chest.pos), tag + "chest stands on ground")
		var ways := 0
		for i in 12:
			ways += 1 if _on_ground(chest.pos + LevelPlan.toward(i * TAU / 12.0) * 1.8) and _is_clear(chest.pos + LevelPlan.toward(i * TAU / 12.0) * 1.8, 0.45) else 0
		expect(ways >= 5, tag + "chest can be reached (%d/12)" % ways)
	for crate in plan.crates:
		expect(_on_ground(crate.pos), tag + "crate stands on ground")
	print("%s  seed %6d  %4d ms  %s" % ["ok  " if failures == before else "BAD ", the_seed, took, ", ".join(plan.islands.map(func(i): return i.landmark if i.landmark else i.kind))])
	realm.queue_free()
	await get_tree().process_frame
	return took

func _reachable(plan: LevelPlan) -> Dictionary:
	var seen := {0: true}
	var todo := [0]
	while todo:
		for exit in plan.islands[todo.pop_back()].exits:
			if not seen.has(exit.to):
				seen[exit.to] = true
				todo.append(exit.to)
	return seen

func _expect_walkable(pos: Vector3, what: String, radius := 0.5) -> void:
	if not _on_ground(pos):
		expect(false, what + ": no ground at %s" % pos)
	elif not _is_clear(pos, radius):
		expect(false, what + ": blocked at %s" % pos)

func _on_ground(pos: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(pos * Vector3(1, 0, 1) + Vector3.UP * 0.5, pos * Vector3(1, 0, 1) + Vector3.DOWN, 1)
	ray.hit_from_inside = true
	return not _space.intersect_ray(ray).is_empty()

func _is_clear(pos: Vector3, radius: float) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = radius
	query.shape = ball
	query.collision_mask = 1
	query.transform.origin = pos * Vector3(1, 0, 1) + Vector3.UP * (radius + 0.15)
	return _space.intersect_shape(query, 1).is_empty()

func _check_variety() -> void:
	var looks := {}
	for i in 12:
		var plan := LevelPlan.new(i)
		looks[str(plan.islands.map(func(island): return [island.shape, island.landmark, island.center.snappedf(4.0)]))] = true
		expect(str(LevelPlan.new(i).islands) == str(plan.islands), "seed %d gives the same level twice" % i)
	expect(looks.size() == 12, "seeds look different")

# --- Playing ---------------------------------------------------------------------------------

func _play(the_seed: int) -> void:
	var tag := "mission %d: " % the_seed
	Net.mission = {"seed": the_seed, "difficulty": 0}
	Net.phase = "mission"
	Net._enter_phase()
	while Net.world == null:
		await get_tree().process_frame
	var w: Node = Net.world
	var m: Mission = w.mission
	var results := []
	Net.mission_over.connect(func(won): results.append(won), CONNECT_ONE_SHOT)
	Engine.time_scale = 6.0
	Engine.max_physics_steps_per_frame = 24
	await get_tree().physics_frame
	var me: Player = w.local_player()
	var seconds := 0.0
	var most := 0
	var strayed := false
	var threw := false
	var frozen: Enemy = null
	var frozen_at := Vector3.ZERO
	var visited := [0]
	var seen_foes := 0
	var known := {}
	while results.is_empty() and seconds < 240.0:
		await get_tree().create_timer(0.1).timeout
		seconds += 0.1
		most = maxi(most, w.living_enemies())
		w.sheets[1].hp = 100.0
		if m.state.fight == -1:
			if m.plan.side != -1 and not m._guards_called and m.state.at > 2 and not m.state.closed.any(func(i): return m.plan.gates[i].to == m.plan.side):
				_put(me, m.plan.islands[m.plan.side].center)
			elif not m._guards.is_empty():
				pass
			elif m.state.goal != null:
				var chest := _closed_chest(m)
				_put(me, m.state.goal if chest == Vector3.INF else chest)
		else:
			if not m.state.at in visited:
				visited.append(m.state.at)
				_check_late_joiner(m, tag)
			if not strayed and m._gate_wait < 0.0:
				# Wander off to the start island: the mission has to bring us back.
				strayed = true
				_put(me, Vector3(0, 0.1, 0))
				await get_tree().create_timer(3.5).timeout
				expect(m.plan.inside(m.state.fight, me.global_position, 1.0), tag + "strays are brought back")
		for foe: Enemy in w.enemies.values():
			if foe.is_dead():
				continue
			if not known.has(foe.id):
				known[foe.id] = seconds
				seen_foes += 1
				expect(_stands_well(m, foe), tag + "%s appears on solid ground" % foe.kind)
			elif not threw:
				threw = true
				foe.global_position += Vector3(500, 0, 500)      # knocked off the island
			elif frozen == null and m.state.fight == 2 and foe.global_position.distance_to(me.global_position) > 6.0:
				frozen = foe              # stuck behind something: it must be brought back by itself
				frozen_at = foe.global_position
				foe.set_physics_process(false)
			elif foe == frozen and foe.global_position.distance_to(frozen_at) < 0.5:
				pass
			elif seconds - known[foe.id] > 1.2:
				w.host_strike(foe, 99999.0, 1, Vector3.ZERO)
	Engine.time_scale = 1.0
	expect(results == [true], tag + "ends in victory (state: %s)" % m.state)
	expect(m.state.stage == m.state.stages and m.state.rested, tag + "went through every stage")
	expect(visited.size() == LevelPlan.FIGHTS + 2, tag + "fought on every island")
	expect(m.state.locked.is_empty() and m.state.opened.size() == m.plan.chests.size(), tag + "every chest opened")
	expect(most <= 18, tag + "never too crowded")
	expect(frozen != null, tag + "tried a stuck enemy")
	print("%s victory %s after %.0f game seconds, %d enemies, at most %d at once, %d/%d chests" % [tag, results, seconds, seen_foes, most, m.state.opened.size(), m.plan.chests.size()])
	Net.phase = "lobby"
	Net._enter_phase()
	while Net.world != null:
		await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout

func _put(player: Player, pos: Vector3) -> void:
	player.global_position = pos * Vector3(1, 0, 1) + Vector3.UP * 0.1
	player.velocity = Vector3.ZERO

func _closed_chest(m: Mission) -> Vector3:
	for i in m.plan.chests.size():
		var info: Dictionary = m.plan.chests[i]
		if not i in m.state.opened and not i in m.state.locked and (info.island <= m.state.at or info.island == m.plan.side):
			return info.pos + LevelPlan.toward(info.yaw) * 1.6
	return Vector3.INF

func _stands_well(m: Mission, foe: Enemy) -> bool:
	for island in m.plan.islands:
		var p: Vector3 = foe.global_position - island.center
		if LevelPlan.depth(island, p) > 0.5:
			return LevelPlan.is_clear(island, p, 0.2)
	return false

## A second copy fed only with the sent state must end up looking the same.
func _check_late_joiner(m: Mission, tag: String) -> void:
	var copy := Mission.new()
	copy.setup(m.world)
	add_child(copy)
	copy.state = bytes_to_var(var_to_bytes(m.state))
	copy._show_state(true)
	for i in m._gates.size():
		expect(copy._gates[i].closed == m._gates[i].closed, tag + "late joiner sees gate %d right" % i)
	expect(m.plan.inside(m.state.at, copy.spawn_point(3), 1.5), tag + "late joiner appears where the party is")
	copy.free()
