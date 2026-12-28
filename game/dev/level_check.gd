extends Node
## Development only: proves that levels can be finished. Checks the layout of many seeds with
## real collisions, then plays whole missions as the host.
##   LIMIT=200 tools/run --headless res://dev/level_check.tscn -- --autopilot= --port=N [--world=table]
##     [--only=layout|play|rungs: the four missions of every world on every difficulty] [--rung=0..3: play or lay out that one] [--seeds=60] [--limit=seconds, 190] [--hard=0,4: difficulties, all five without it when only layouts are checked]
const SPEED := 8.0
const PLAY_SEEDS := [77777]

var failures := 0
var _hard := 1               ## the difficulty: it decides how many fights there are, and how wide the islands
var _most_tries := 0
var _rung := -1               ## which of the world's four missions, -1 = a plain one
var _space: PhysicsDirectSpaceState3D

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	# The autopilot's 55 s limit counts game time, which runs faster here. Use real time instead.
	for link in Autopilot.get_incoming_connections():
		if link.signal.get_object() is SceneTreeTimer:
			link.signal.disconnect(link.callable)
	get_tree().create_timer(float(_arg("limit", "190")), true, false, true).timeout.connect(func(): print("LEVEL CHECK FAIL (too slow)"); get_tree().quit(1))
	var only := _arg("only", "")
	var hards := Array(_arg("hard", "0,1,2,3,4" if only == "layout" else "1").split(",")).map(func(h): return int(h))
	_rung = int(_arg("rung", "-1"))
	if only == "rungs":
		await _check_rungs()
		print("LEVEL CHECK ", "FAIL (%d)" % failures if failures else "PASS")
		get_tree().quit(1 if failures else 0)
		return
	if only != "play":
		_check_waves()
		for hard in hards:
			_hard = hard
			var slowest := 0
			for i in int(_arg("seeds", "20")):
				LevelGround.painted = i < 3      # the paint takes longest and changes nothing about the layout
				slowest = maxi(slowest, await _check_layout(i * 4177 + 5))
			print("%s: slowest build %d ms, most tries for a layout %d" % [GameData.DIFFICULTIES[hard], slowest, _most_tries])
			expect(slowest < 6000, "levels build in time")      # shared with other tests; dev/load_check.tscn measures
			_check_variety()
		LevelGround.painted = true
	if only == "layout":
		print("LEVEL CHECK ", "FAIL (%d)" % failures if failures else "PASS")
		get_tree().quit(1 if failures else 0)
		return
	_hard = hards[0]
	Net.host()
	await get_tree().create_timer(0.2).timeout
	if only != "play":
		await _check_tightness(4177)
		await _check_party(1234)
	for hard in hards:
		_hard = hard
		for the_seed in PLAY_SEEDS:
			await _play(the_seed)
	print("LEVEL CHECK ", "FAIL (%d)" % failures if failures else "PASS")
	get_tree().quit(1 if failures else 0)

func expect(ok: bool, what: String) -> bool:
	if not ok:
		failures += 1
		print("FAIL  ", what)
	return ok

static func _arg(called: String, normal: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called): return arg.get_slice("=", 1)
	return normal

func _fights() -> int: return Progress.fights_for(_hard)

func _wide() -> float: return Balance.WIDE[_hard]

## Every fight is more trouble than the one before, whichever waves are picked, and nothing repeats.
func _check_waves() -> void:
	expect(LevelPlan.WAVES.size() == LevelPlan.MOST, "a list of waves for every fight")
	var before := 0.0
	var seen := {}
	for i in LevelPlan.WAVES.size():
		var least := LevelPlan.threat(LevelPlan.WAVES[i].map(func(o): return o.reduce(func(a, b): return a if LevelPlan.threat([a]) < LevelPlan.threat([b]) else b)))
		var most := LevelPlan.threat(LevelPlan.WAVES[i].map(func(o): return o.reduce(func(a, b): return a if LevelPlan.threat([a]) > LevelPlan.threat([b]) else b)))
		expect(least > before, "fight %d (%.1f to %.1f) is harder than the one before (%.1f)" % [i + 1, least, most, before])
		before = most
		for options in LevelPlan.WAVES[i]:
			for wave: String in options:
				expect(not seen.has(wave), "%s comes only once" % wave)
				seen[wave] = true
		print("fight %d: %d waves, %.1f to %.1f" % [i + 1, LevelPlan.WAVES[i].size(), least, most])

func _world_id() -> String: return Autopilot.world_id if Autopilot.world_id else "forest"

# --- Four missions per world ------------------------------------------------------------------

## No two rungs of a world feel the same, every one of them can be built, and all there is in a world comes on some rung.
func _check_rungs() -> void:
	var worlds := [Autopilot.world_id] if Autopilot.world_id else GameData.WORLDS
	LevelGround.painted = false
	for world_id: String in worlds:
		var info := GameData.world(world_id)
		var recipes := range(4).map(func(r): return Rungs.of(world_id, r))
		expect(recipes.all(func(r): return not r.is_empty()), world_id + ": a recipe for every rung")
		for what in ["light", "weather", "palettes", "marks"]:
			expect(_differ(recipes.map(func(r): return r[what])), "%s: %s is another on every rung" % [world_id, what])
		expect(_differ(recipes.map(func(r): return [r.light, r.weather, _sorted(r.cast)])), world_id + ": light, weather and cast never come together again")
		var seen := {}
		for r: Dictionary in recipes:
			for word in Array(r.cast.split("")) + r.palettes + r.marks:
				seen[word] = true
			expect(r.weather.is_empty() or Weather.all().has(r.weather.id), world_id + ": its weather exists")
			expect(range(r.get("guard", "").length()).all(func(i): return Rungs.has(r, r.guard[i])), world_id + ": the boss's guard is of the cast")
		expect((info.kinds.keys() + info.main + info.landmarks.keys()).all(func(word): return seen.has(word)), world_id + ": every foe, colour and landmark comes on some rung")
		expect(recipes[3].cast.length() == info.kinds.size() and recipes[0].cast.length() < info.kinds.size(), world_id + ": few kinds first, all at the end")
		expect(recipes.any(func(r): return r.get("side", true)) and recipes.any(func(r): return r.get("rival", 1.0) > 0.0) and recipes.any(func(r): return r.get("surprise", 1.0) > 0.0), world_id + ": treasure, rival and surprises come on some rung")
		Autopilot.world_id = world_id
		for rung in 4:
			_rung = rung
			Net.mission = {"world": world_id, "rung": rung}
			expect((Rungs.treasure_waits() == "") == recipes[rung].get("side", true), world_id + ": who misses the treasure island is told")
			for hard in GameData.DIFFICULTIES.size():
				_hard = hard
				for i in 12:
					_check_recipe(LevelPlan.new(i * 977 + 5, false, world_id, _fights(), _wide(), rung), recipes[rung], "%s, rung %d, %s, seed %d: " % [world_id, rung, GameData.DIFFICULTIES[hard], i * 977 + 5])
				await _check_layout(hard * 4177 + 5)
		print("%s: four missions checked" % world_id)

static func _differ(list: Array) -> bool:
	return range(list.size()).all(func(i): return range(i).all(func(j): return str(list[i]) != str(list[j])))

static func _sorted(letters: String) -> Array:
	var out := Array(letters.split(""))
	out.sort()
	return out

func _check_recipe(plan: LevelPlan, recipe: Dictionary, tag: String) -> void:
	expect(str(LevelPlan.new(plan.rng_seed, false, _world_id(), _fights(), _wide(), _rung).islands) == str(plan.islands), tag + "the same twice")
	var trouble := []
	for island in plan.islands:
		for wave: String in island.waves:
			expect(Array(wave.split("")).all(func(c): return Rungs.has(recipe, c)), tag + "%s is played by the cast" % wave)
			expect(wave.length() <= 18, tag + "%s is not too many" % wave)
		if island.kind == "fight":
			trouble.append(LevelPlan.threat(island.waves))
			expect(island.palette in recipe.palettes, tag + "its own colours")
	# A shorter list of waves may take a little more from one island than from the next.
	expect(trouble.max() <= trouble[-1] * 1.1 and trouble.min() == trouble[0], tag + "the last island is the hardest, the first the easiest (%s)" % [trouble])
	var marks: Array = plan.islands.filter(func(i): return i.landmark != "").map(func(i): return i.landmark)
	expect(marks.slice(0, recipe.marks.size()).all(func(mark): return mark in recipe.marks), tag + "its own landmarks come first")

# --- Layout --------------------------------------------------------------------------------

func _check_layout(the_seed: int) -> int:
	var began := Time.get_ticks_msec()
	var realm := Realm.new()
	add_child(realm)
	realm.build(the_seed, false, _world_id(), _fights(), _wide(), 99, _rung)
	_most_tries = maxi(_most_tries, realm.plan.tries)
	var took := Time.get_ticks_msec() - began
	var plan := realm.plan
	var crates := []
	for info in plan.crates:
		crates.append(LevelCrate.new(info))
		realm.add_child(crates[-1])
	await get_tree().physics_frame
	await get_tree().physics_frame
	_space = realm.get_world_3d().direct_space_state
	for i: int in CoinSpots.stalls(plan, _hard):
		expect(CoinSpots.stall_place(plan, i) != Vector3.INF, "seed %d: room for the stall on island %d (%s)" % [the_seed, i, plan.islands[i].kind])
	var tag := "seed %d: " % the_seed
	var before := failures
	var treasure: bool = Rungs.of(_world_id(), _rung).get("side", true)
	expect(plan.islands.size() == _fights() + 3 + int(treasure) and (plan.side != -1) == treasure, tag + "has %d islands" % plan.islands.size())
	var names: Array = plan.islands.map(func(i): return i.name)
	expect(names.all(func(n): return names.count(n) == 1), tag + "no two islands have one name")
	expect(range(1, plan.islands.size() - 1).all(func(i): return i == plan.arena or plan.islands[i].palette != plan.islands[i - 1].palette), tag + "neighbours have their own colours")
	expect(plan.chests.size() >= (3 if treasure else 2), tag + "has chests")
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
	for a in plan.islands:
		for b in plan.islands:
			if a.index < b.index and a.center.distance_to(b.center) < 60.0:
				var between: Vector3 = b.center - a.center
				var gap := LevelPlan.rim_gap(a, b, atan2(between.x, between.z))
				expect(gap >= 7.2, tag + "nobody can jump from island %d to %d (gap %.1f)" % [a.index, b.index, gap])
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

## A ray can slip through the seam between two triangles, where a foot cannot.
func _on_ground(pos: Vector3) -> bool:
	return [Vector3.ZERO, Vector3(0.03, 0, 0.02)].any(func(off):
		var at: Vector3 = (pos + off) * Vector3(1, 0, 1)
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN, 1)
		ray.hit_from_inside = true
		return not _space.intersect_ray(ray).is_empty())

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
		var plan := LevelPlan.new(i, false, _world_id(), _fights(), _wide(), _rung)
		looks[str(plan.islands.map(func(island): return [island.shape, island.landmark, island.center.snappedf(4.0)]))] = true
		expect(str(LevelPlan.new(i, false, _world_id(), _fights(), _wide(), _rung).islands) == str(plan.islands), "seed %d gives the same level twice" % i)
	expect(looks.size() == 12, "seeds look different")

# --- Gates ------------------------------------------------------------------------------------

## Real players throw themselves at every shut gate, with everything that moves them.
func _check_tightness(the_seed: int) -> void:
	var w: Node = await _open_world(the_seed, 60)
	var m: Mission = w.mission
	m._running = false      # the host's safety net must not hide a leak
	var tries := []
	for number: int in m.state.closed:
		var gate: Dictionary = m.plan.gates[number]
		var out := LevelPlan.toward(gate.angle)
		var across := out.cross(Vector3.UP)
		for side: float in [-3.1, -2.4, -1.4, 0.0, 1.4, 2.4, 3.1]:
			for trick in ["dodge", "leap", "bounce", "shove"]:
				var start: Vector3 = gate.pos + across * side - out * 0.8
				if not m.plan.inside(gate.island, start, 0.2) or (absf(side) > 2.2 and not LevelPlan.is_clear(m.plan.islands[gate.island], start - m.plan.islands[gate.island].center, 0.45)):
					continue
				for goal: float in [2.5, 8.0]:
					tries.append([gate, start, gate.pos + out * goal, trick])
	var crossed := 0
	var jumpers: Array[Player] = []      # building a character is slow, so they take turns
	for i in 42:
		var p := Player.new()
		p.setup(1, Net.players[1], Vector3.ZERO)
		p.collision_mask = 1
		p._send_timer = -1000.0      # they are not the host's real player
		w.add_child(p)
		p.visual.process_mode = Node.PROCESS_MODE_DISABLED
		p.visual.visible = false
		jumpers.append(p)
	for first in range(0, tries.size(), jumpers.size()):
		var batch := tries.slice(first, first + jumpers.size())
		for i in batch.size():
			jumpers[i].global_position = batch[i][1] + Vector3.UP * 0.05
			jumpers[i].velocity = Vector3.ZERO
			jumpers[i]._leap_time = 0.0
			jumpers[i]._dodge_time = 0.0
			jumpers[i]._shove = Vector3.ZERO
		await _wait(0.15)
		for i in batch.size():
			var p := jumpers[i]
			var way: Vector3 = (batch[i][2] - p.global_position) * Vector3(1, 0, 1)
			match batch[i][3]:
				"dodge":
					p._dodge_time = Player.DODGE_TIME
					p._dodge_dir = way.normalized()
				"leap":
					p._leap_time = Player.LEAP_TIME
					p._leap = way.limit_length(6.0) / Player.LEAP_TIME
					p.velocity.y = Player.GRAVITY * Player.LEAP_TIME / 2.0
				"bounce": p.bounce_to(p.global_position + way.limit_length(10.0), 0.3)
				"shove": p.shove(way.normalized() * 22.0)
		var past := {}
		for step in 12:
			await _wait(0.1)
			for i in batch.size():
				if m._past_shut_gate(jumpers[i].global_position) and jumpers[i].global_position.y > -0.3:
					past[i] = true
		for i in past:
			crossed += 1
			expect(false, "a %s from %s gets past the gate to island %d" % [batch[i][3], (batch[i][1] - batch[i][0].pos).snappedf(0.1), batch[i][0].to])
	# The same dodge through an open gate must be noticed, or this test proves nothing.
	var gate: Dictionary = m.plan.gates[m.state.closed[0]]
	m._gates[m.state.closed[0]].set_closed(false, true)
	var control := Player.new()
	control.setup(1, Net.players[1], gate.pos - LevelPlan.toward(gate.angle) * 0.8 + Vector3.UP * 0.05)
	control.collision_mask = 1
	w.add_child(control)
	await _wait(0.2)
	control._dodge_time = Player.DODGE_TIME
	control._dodge_dir = LevelPlan.toward(gate.angle)
	await _wait(0.5)
	expect(m._past_shut_gate(control.global_position), "a dodge through an open gate is noticed")
	expect(tries.size() > 150, "tried the gates often enough (%d)" % tries.size())
	print("[%d s] " % (Time.get_ticks_msec()/1000), "gates: %d of %d tricks got through" % [crossed, tries.size()])
	await _close_world()

# --- A party ----------------------------------------------------------------------------------

func _check_party(the_seed: int) -> void:
	var w: Node = await _open_world(the_seed)
	var m: Mission = w.mission
	var plan := m.plan
	var me: Player = w.local_player()
	_add_friend(2)
	_add_friend(3)
	expect(w.sheets.size() == 3 and m.state.closed.size() == plan.fights + 2, "party: three players, every way onward shut (%s)" % [m.state.closed])
	_expect_map(m, "start", {0: "here", 1: "open", 2: "unknown", plan.rest: "unknown", plan.arena: "unknown", plan.side: "unknown"})
	expect(m.map().chests.is_empty(), "party: no chests on the map yet")
	# One waits, for a long time.
	_put(me, m.state.goal)
	await _wait(25.0)
	expect(m.state.waiting == {"here": 1, "need": 3} and m.state.fight == -1, "party: one player alone never starts a room (%s)" % [m.state.waiting])
	expect(m.state.text == "Waiting for everyone: 1 of 3 here", "party: says who is missing")
	expect(plan.inside(0, w.sheets[2].pos) and plan.inside(0, w.sheets[3].pos), "party: nobody is dragged in to start")
	expect(not _gate(m, 1, 0).closed, "party: the entrance stays open while waiting")
	# Two in, the third fallen inside the room.
	w.sheets[2].pos = _spot(m, 1, 1)
	w.sheets[3].pos = plan.islands[1].center
	w.sheets[3].down = true
	await _wait(1.0)
	expect(m.state.fight == -1 and m.state.waiting == {"here": 2, "need": 3}, "party: a fallen friend holds the start (%s)" % [m.state.waiting])
	expect(m.state.text.begins_with("Help your fallen friend"), "party: says to help the friend")
	# Walking out again counts down.
	w.sheets[2].pos = Vector3.ZERO
	await _wait(0.6)
	expect(m.state.waiting == {"here": 1, "need": 3}, "party: walking out counts")
	w.sheets[2].pos = _spot(m, 1, 1)
	w.sheets[3].down = false
	w.sheets[3].hp = 100.0
	await _wait(0.6)
	expect(m.state.fight == 1 and m.state.waiting == null, "party: starts when all three stand in the room")
	expect(_gate(m, 1, 0).closed and _gate(m, 1, 2).closed, "party: the room shuts")
	_expect_map(m, "fight 1", {0: "beaten", 1: "here", 2: "locked", 3: "unknown"})
	w.sheets[2].pos = Vector3.ZERO
	await _wait(1.0)
	expect(plan.inside(0, w.sheets[2].pos), "party: strays get a moment to come back")
	await _wait(2.0)
	expect(plan.inside(1, w.sheets[2].pos, 1.0), "party: then they are brought back")
	await _beat_room(m)
	expect(m.state.next == 2 and not _gate(m, 1, 0).closed and not _gate(m, 1, 2).closed and _gate(m, 2, 3).closed, "party: beaten room opens both ways, the next one stays shut")
	_expect_map(m, "after 1", {0: "beaten", 1: "here", 2: "open", 3: "unknown"})
	# Going back is fine; getting ahead is not, whatever the trick.
	w.sheets[3].pos = Vector3.ZERO
	w.sheets[2].pos = plan.islands[3].center
	await _wait(1.2)
	expect(plan.inside(0, w.sheets[3].pos), "party: beaten rooms can be revisited")
	expect(plan.inside(1, w.sheets[2].pos), "party: a player who got ahead is brought back")
	# Someone disconnects while the others wait.
	_put(me, m.state.goal)
	w.sheets[2].pos = _spot(m, 2, 1)
	await _wait(1.0)
	expect(m.state.waiting == {"here": 2, "need": 3}, "party: waits for the third")
	Net.players.erase(3)
	Net.players_changed.emit()
	await _wait(0.6)
	expect(m.state.fight == 2, "party: a disconnected player no longer counts")
	_add_friend(3)
	expect(plan.inside(2, w.sheets[3].pos, 1.5), "party: a late joiner lands in the running fight")
	await _beat_room(m)
	_add_friend(4)
	expect(plan.inside(2, w.sheets[4].pos, 1.5), "party: a late joiner lands in the last beaten room")
	# The treasure island never needs everyone.
	if _status(m, plan.side) == "locked":      # it hangs off room 3
		await _enter_all(m, w, 3)
		await _beat_room(m)
	expect(_status(m, plan.side) == "open", "party: the treasure island opens with the room it hangs off")
	expect(not m.map().chests.any(func(c): return c.pos == _grand(plan).pos), "party: its chest is not on the map before a visit")
	w.sheets[2].pos = plan.islands[plan.side].center
	await _wait(0.6)
	expect(m.state.guarded, "party: one player is enough to wake the guards")
	expect(m.map().chests.any(func(c): return c.pos == _grand(plan).pos), "party: its chest is on the map after a visit")
	_remove_foes(m)
	await _wait(0.6)
	expect(_status(m, plan.side) == "beaten" and m.state.locked.is_empty(), "party: beating them frees the treasure")
	while m.state.next < plan.rest:
		await _enter_all(m, w, m.state.next)
		await _beat_room(m)
	expect(_gate(m, plan.rest, plan.arena).closed, "party: the way to the boss is shut before the checkpoint")
	w.sheets[2].pos = _spot(m, plan.rest, 0)
	w.sheets[4].down = true
	w.sheets[4].bleed = 0.0
	await _wait(0.6)
	expect(m.state.rested and not w.sheets[4].down and not _gate(m, plan.rest, plan.arena).closed, "party: one player reaches the checkpoint for all")
	_put(me, m.state.goal)
	w.sheets[2].pos = _spot(m, plan.arena, 1)
	w.sheets[3].pos = _spot(m, plan.arena, 2)
	await _wait(5.0)
	expect(m.state.boss == -1 and m.state.waiting == {"here": 3, "need": 4}, "party: the boss waits for everyone too")
	w.sheets[4].pos = _spot(m, plan.arena, 3)
	await _wait(3.0)
	expect(m.state.boss != -1 and _gate(m, plan.arena, plan.rest).closed, "party: then he comes and the arena shuts")
	var before := Time.get_ticks_usec()
	for i in 20:
		m.map()
	print("[%d s] " % (Time.get_ticks_msec()/1000), "party rules checked; one map() takes %.2f ms" % ((Time.get_ticks_usec() - before) / 20000.0))
	for id in [2, 3, 4]:
		Net.players.erase(id)
	Net.players_changed.emit()
	await _close_world()

func _add_friend(id: int) -> void:
	Net.players[id] = {"name": "Toy %d" % id, "slot": id - 1, "ready": false, "loadout": Net.players[1].loadout.duplicate(true)}
	Net.players_changed.emit()

func _wait(seconds: float) -> void:
	for i in ceili(seconds * Engine.physics_ticks_per_second / SPEED):
		for s in Net.world.sheets.values():
			s.hp = maxf(s.hp, 100.0)
		await get_tree().physics_frame

func _spot(m: Mission, island: int, slot: int) -> Vector3:
	return m._goal(island) + LevelPlan.toward(slot * 2.1) * 0.6

func _enter_all(m: Mission, w: Node, island: int) -> void:
	for id in w.sheets:
		w.sheets[id].pos = _spot(m, island, id)
	_put(w.local_player(), _spot(m, island, 1))
	await _wait(0.8)
	expect(m.state.fight == island, "party: room %d starts with all in" % island)

## Takes the foes away without loot, which friends who aren't really connected couldn't receive.
func _beat_room(m: Mission) -> void:
	var room: int = m.state.fight
	for i in 200:
		if m.state.fight != room:
			return
		_remove_foes(m)
		await _wait(0.2)
	expect(false, "party: room %d can be beaten" % room)

func _remove_foes(m: Mission) -> void:
	for id in m.world.enemies.keys():
		m.world._remove_enemy(id)

func _gate(m: Mission, island: int, to: int) -> LevelGate:
	for i in m.plan.gates.size():
		if m.plan.gates[i].island == island and m.plan.gates[i].to == to:
			return m._gates[i]
	return null

func _grand(plan: LevelPlan) -> Dictionary:
	return plan.chests.filter(func(c): return c.grand)[0]

func _status(m: Mission, island: int) -> String:
	return m._room_status(island)

func _expect_map(m: Mission, when: String, want: Dictionary) -> void:
	var rooms: Array = m.map().rooms
	for i in want:
		expect(rooms[i].status == want[i], "map, %s: room %d is %s, should be %s" % [when, i, rooms[i].status, want[i]])
		expect((rooms[i].name == "") == (want[i] == "unknown"), "map, %s: room %d is named only once seen" % [when, i])

# --- Playing ---------------------------------------------------------------------------------

func _play(the_seed: int) -> void:
	var tag := "mission %d: " % the_seed
	var w: Node = await _open_world(the_seed)
	var m: Mission = w.mission
	var results := []
	Net.mission_over.connect(func(won): results.append(won), CONNECT_ONE_SHOT)
	var me: Player = w.local_player()
	var seconds := 0.0
	var most := 0
	var strayed := false
	var threw := false
	var frozen: Enemy = null
	var frozen_at := Vector3.ZERO
	var visited := [0]
	var told := []      # what a shop or a saved way would hear
	m.room_cleared.connect(func(i): told.append(i))
	m.rest_reached.connect(func(i): told.append("rest %d" % i))
	var seen_foes := 0
	var known := {}
	while results.is_empty() and seconds < 400.0:
		await get_tree().create_timer(0.1).timeout
		seconds += 0.1
		most = maxi(most, w.living_enemies())
		w.sheets[1].safe_until = INF
		if m.state.fight == -1:
			if m.plan.side != -1 and not m.state.guarded and m.state.at > 2 and not m.state.closed.any(func(i): return m.plan.gates[i].to == m.plan.side):
				_put(me, m.plan.islands[m.plan.side].center)
			elif not m.waves.guards.is_empty():
				pass
			elif m.state.goal != null:
				var chest := _closed_chest(m)
				_put(me, m.state.goal if chest == Vector3.INF else chest)
		else:
			if not m.state.at in visited:
				visited.append(m.state.at)
				_check_late_joiner(m, tag)
			if not strayed:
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
	expect(results == [true], tag + "ends in victory (state: %s)" % m.state)
	expect(m.state.stage == m.state.stages and m.state.rested, tag + "went through every stage")
	expect(visited.size() == m.plan.fights + 2, tag + "fought on every island")
	expect(told == range(1, m.plan.fights + 1) + ["rest %d" % m.plan.rest], tag + "every cleared room and the rest island are told once (%s)" % [told])
	expect(m.state.locked.is_empty() and m.state.opened.size() == m.plan.chests.size(), tag + "every chest opened")
	expect(most <= 18, tag + "never too crowded")
	expect(frozen != null, tag + "tried a stuck enemy")
	print("[%d s] " % (Time.get_ticks_msec()/1000), "%s victory %s after %.0f game seconds, %d enemies, at most %d at once, %d/%d chests" % [tag, results, seconds, seen_foes, most, m.state.opened.size(), m.plan.chests.size()])
	await _close_world()

## `steps` = physics steps per game second. Jumps need the real 60; fights are fine with fewer.
func _open_world(the_seed: int, steps := 15) -> Node:
	Net.mission = {"seed": the_seed, "difficulty": _hard, "fights": _fights(), "world": _world_id(), "rung": _rung}
	Net.phase = "mission"
	Net._enter_phase()
	while Net.world == null:
		await get_tree().process_frame
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = int(steps * SPEED)
	Engine.max_physics_steps_per_frame = 40
	Engine.max_fps = 0
	await get_tree().physics_frame
	return Net.world

func _close_world() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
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
	copy._here = m._here
	expect(str(copy.map()) == str(m.map()), tag + "late joiner has the same map")
	expect(m.plan.inside(m.state.at, copy.spawn_point(3), 1.5), tag + "late joiner appears where the party is")
	copy.free()
