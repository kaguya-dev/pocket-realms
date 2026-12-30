extends Node
## Development only: a headless check of what is special in Frozen Music Box: the beat, the frozen
## puddles, the melody, the hidden clock, and a boss who is tied up at awkward moments. Enemies in
## general: foe_check with --world=frozen.
##   LIMIT=110 tools/run --headless res://dev/frozen_check.tscn -- --autopilot= --port=N --world=frozen

const SEEDS := 40

var world: Node
var failures := 0

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	for file in DirAccess.get_files_at("res://scripts"):
		if file.begins_with("frozen_") and file.ends_with(".gd") and not load("res://scripts/" + file).can_instantiate():
			check(false, "%s loads" % file)
	if failures:
		get_tree().quit(1)
		return
	_places()
	Net.host()
	await wait(0.3)
	Net.start_mission(0)
	while Net.world == null:
		await get_tree().process_frame
	world = Net.world
	world.mission._running = false
	await wait(1.0)
	world.twist._wait = 1e6
	_clock()
	await _ice()
	await _melody()
	await _on_the_beat()
	await _boss_in_ropes()
	print("FROZEN CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func check(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += int(not good)

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func until(condition: Callable, limit: float) -> bool:
	var end: float = Time.get_ticks_msec() + limit * 1000.0
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await get_tree().physics_frame
	return false

func me() -> Player: return world.local_player()

func _stand(at: Vector3) -> void:
	me().global_position = at + Vector3.UP * 0.1
	me().velocity = Vector3.ZERO

# --- The level, over many seeds ----------------------------------------------------------------

func _places() -> void:
	var twist: Script = load("res://scripts/frozen_twist.gd")
	var clocks := 0
	var seen := {}
	var ponds := []
	var bad := 0
	for i in SEEDS:
		var plan := LevelPlan.new(i * 4177 + 5, false, "frozen", 3 + i % 5, 1.0 + 0.1 * (i % 5))
		var clock := FrozenClock.place(plan, i * 4177 + 5)
		if clock.pos != Vector3.INF:
			var island: Dictionary = plan.islands[clock.island]
			clocks += int(island.kind == "fight" and LevelPlan.depth(island, clock.pos) >= 1.0 and LevelPlan.is_clear(island, clock.pos, 0.5, true))
			seen[clock.island] = true
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		for island in plan.islands:
			if island.kind != "fight":
				continue
			var spots: Array = twist.places(island, rng)
			ponds.append(spots.size())
			for pond in spots:
				bad += int(LevelPlan.depth(island, pond[0]) < pond[1] + 2.0 or not LevelPlan.is_clear(island, pond[0], pond[1]))
	check(clocks == SEEDS, "%d of %d levels hide a stopped clock on open ground" % [clocks, SEEDS])
	check(seen.size() >= 3, "not always on the same island %s" % [seen.keys()])
	check(bad == 0, "no puddle touches a rim, a tree or a landmark")
	check(ponds.count(0) == 0, "every fight island has puddles (%d with one, %d with two)" % [ponds.count(1), ponds.count(2)])

func _clock() -> void:
	check(world.realm.find_children("StoppedClock", "", true, false).size() == 1, "one stopped clock stands in the level")

# --- The twist ---------------------------------------------------------------------------------

func _ice() -> void:
	var pond: Array = world.twist._ponds[0]
	_stand(pond[0])
	await wait(0.3)
	check(me().grip < 0.5, "no grip on the ice")
	var island: Dictionary = world.realm.plan.islands[1]
	_stand(island.center + island.shrine if island.kind == "rest" else world.mission.spawn_point(0))
	await wait(0.4)
	check(me().grip == 1.0, "and all of it next to it")

func _melody() -> void:
	var twist: Node = world.twist
	var home: Vector3 = world.realm.plan.islands[1].center
	var rooms := 0
	for island in world.realm.plan.islands:
		if island.kind == "fight":
			for i in 6:
				_stand(island.center + LevelPlan.toward(i) * 4.0)
				await get_tree().physics_frame
				rooms += int(twist._pick_path().size() == 5)
	check(rooms >= world.realm.plan.fights * 6 - 2, "there is room for a melody nearly everywhere (%d of %d)" % [rooms, world.realm.plan.fights * 6])
	_stand(home)
	var sheet: Dictionary = world.sheets[1]
	sheet.safe_until = INF
	for catch_all: bool in [true, false]:
		var foe: Enemy = world.spawn_enemy("i_cracker", home + Vector3(3, 0.1, 0))
		foe._choose_target()
		sheet.hp = 1.0
		sheet.merge({"own": 0.0, "own_at": INF, "shield": 0.0}, true)
		check(twist.host_play(), "a melody begins")
		var spots: Array = twist._spots.duplicate()
		var off := 0.0
		for i in 5:
			_stand(spots[i] if catch_all or i != 2 else spots[i] + Vector3(4, 0, 0))
			var rung := await until(func(): return twist._spots.is_empty() or twist._spots[i] == null, 9.0)
			off = maxf(off, absf(wrapf(FrozenBeat.time(world), -0.5 * FrozenBeat.BEAT, 0.5 * FrozenBeat.BEAT)))
			if not rung:
				check(false, "note %d rings" % (i + 1))
		check(off < 0.1, "its notes ring on the beat (%.3f s off)" % off)
		if catch_all:
			check(sheet.hp == 1.0 and sheet.own > 30.0, "caught notes give a shield (%d)" % (sheet.own + sheet.shield))
			check(foe.tied_until > world.now() + 1.0, "all five freeze the enemies")
			await until(func(): return foe.state == Enemy.State.STAGGER, 0.5)
			check(foe.state == Enemy.State.STAGGER and foe._plan.is_empty(), "a frozen enemy drops what it was doing")
			_stand(foe.global_position + (home - foe.global_position).normalized() * 2.5)
			check(await until(func(): return not foe._plan.is_empty(), 12.0), "and starts again later (%s, %.1f m away)" % [foe.state, foe.global_position.distance_to(me().global_position)])
		else:
			check(foe.tied_until < world.now(), "a missed note freezes nobody")
		foe.gone = true
		await wait(0.4)
	sheet.hp = sheet.stats.max_hp

# --- The beat ----------------------------------------------------------------------------------

## Every mark that an enemy puts down fills up right on a beat.
## (A tenth of a second of slack: meanwhile the clock drifts toward the music, and this PC is busy.)
func _on_the_beat() -> void:
	var home: Vector3 = world.realm.plan.islands[1].center
	_stand(home)
	world.sheets[1].safe_until = INF
	for kind: String in ["i_penguin", "i_dancer", "i_snowman", "i_cracker"]:
		world.spawn_enemy(kind, home + Vector3(4.5, 0.1, 0))
		var seen := {}
		var worst := [0.0]
		await until(func():
			for node in get_tree().get_nodes_in_group("foe_things"):
				if node is FoeMark and not node._done and not seen.has(node):
					seen[node] = true
					var off := wrapf(FrozenBeat.time(world) + node._time - node._age, -0.5 * FrozenBeat.BEAT, 0.5 * FrozenBeat.BEAT)
					worst[0] = maxf(worst[0], absf(off))
			return seen.size() >= 3, 14.0)
		check(seen.size() >= 1 and worst[0] < 0.1, "%s strikes on the beat (%d marks, %.3f s off at most)" % [kind, seen.size(), worst[0]])
		for foe in world.enemies.values():
			foe.gone = true
		await wait(0.4)

# --- The boss ------------------------------------------------------------------------------------

func _boss_in_ropes() -> void:
	var home: Vector3 = world.realm.plan.boss_spot
	_stand(home + Vector3(0, 0, 6))
	Engine.time_scale = 3.0
	var boss = world.spawn_enemy("i_maestro", home)
	await wait(1.0)
	boss.tied_until = world.now() + 1.0
	check(await until(func(): return not boss._safe, 8.0), "tied up while he arrives, he still begins")
	boss.host_damage(1e6, Vector3.ZERO)
	await wait(0.3)
	boss.asleep_until = world.now() + 1.0
	check(boss._safe and boss.phase == 1, "phase two")
	check(await until(func(): return not boss._safe, 8.0), "put to sleep between two phases, he still goes on")
	check(await until(func(): return not boss._plan.is_empty(), 8.0), "and plays")
	for move: String in ["slide", "snooze"]:
		boss._drop_plan()
		boss.call("_do_" + move)
		await wait(2.2)
		boss.tied_until = world.now() + 0.6
		await wait(0.8)
		check(boss._motion == Vector3.ZERO and not boss._ghost, "ropes stop his %s cleanly" % move)
		check(await until(func(): return not boss._plan.is_empty(), 6.0), "and he plays on")
	boss.finale = true      # the great one has had its fourth phase too (bosses_check --case=finale)
	boss.phase = 2
	boss._safe = false
	boss.host_damage(1e6, Vector3.ZERO)
	check(boss.is_dead() and await until(func(): return world.enemies.is_empty(), 9.0), "his last concert ends")
