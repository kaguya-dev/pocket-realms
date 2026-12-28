extends Node
## Development only: a headless check of the boss variants, in the real arena.
##   LIMIT=60 tools/run --headless res://dev/bosses_check.tscn -- --autopilot= --port=44000 [--only=b_drum,h_moth] [--case=rules]
## The whole takes longer than a run may: --part=1/6 to --part=6/6 share the bosses out, each fits into LIMIT=170.
## --only takes kinds, or worlds ("forest"). --case=rules checks who is chosen, and the save, and is quick.
## --case=play lets every boss go through all moves of all phases instead, once.

const RUN := 6.8
const TRIES := 2

var world: Node
var home := Vector3.ZERO
var failures := 0
var only: Array = []
var _exit := Vector3.INF      ## where the walker is going: two ways out that are as good made it dither between them until it was hit
var _part := [1, 1]
var _time := 0.0
var _walk := false
var _play_all := false
var _had := 0.0
var _last: Array = []        ## what was around in the last moment, to explain a hit

func _ready() -> void:
	var case := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only = Array(arg.get_slice("=", 1).split(","))
		if arg.begins_with("--part="): _part = [int(arg.get_slice("=", 1).get_slice("/", 0)), int(arg.get_slice("/", 1))]
		if arg.begins_with("--case="): case = arg.get_slice("=", 1)
	if case == "rules":
		_rules()
	else:
		_play_all = case == "play"
		await _fights()
	print("BOSSES CHECK %s failures=%d, %d s" % ["PASS" if failures == 0 else "FAIL", failures, Time.get_ticks_msec() / 1000])
	get_tree().quit(1 if failures else 0)

func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	failures += int(not ok)

# --- Who waits at the end -------------------------------------------------------------------

func _rules() -> void:
	for id in GameData.WORLDS:
		var all := GameData.bosses(id)
		check(all[0] == GameData.world(id).boss and all.size() in [1, 4], "%s has %d bosses" % [id, all.size()])
		var first := range(400).all(func(n): return GameData.pick_boss(id, n, false) == all[0])
		var count := {}
		for n in 100000:
			var one := GameData.pick_boss(id, n, true)
			count[one] = count.get(one, 0) + 1
		check(first, "%s: the original waits until it is beaten" % id)
		check(count.size() == all.size() and count.values().max() - count.values().min() <= 1, "%s: then all come equally often" % id)
		for bad in [null, 5, "minion", "", ["b_chef"], "nobody"]:
			check(GameData.known_boss(id, bad) == all[0], "%s: %s becomes the original" % [id, bad])
	var seen := GameData.enemies().keys()
	for id in GameData.variants():
		var info: Dictionary = GameData.enemies()[id]
		var base: Dictionary = GameData.enemies()[info.of]
		check(id in seen and ResourceLoader.exists(info.script) and ResourceLoader.exists(info.dress) and info.knockback == 0.0 and info.sure_items == base.sure_items, "%s is complete" % id)
		check(info.moves.size() == 3 and info.moves != Toy.kept(base.script).get_script_constant_map().get("MOVES"), "%s has a fight of its own" % id)
		# Against a mix of both damage types nobody lasts much longer or hits much harder.
		var tough: float = info.hp / base.hp * (2.0 / ((0.75 if info.resist else 1.0) + (1.25 if info.weak else 1.0)))
		check(tough > 0.8 and tough < 1.1 and info.damage <= base.damage * 1.05, "%s is about as strong as the original (%.2f, %.2f)" % [id, tough, info.damage / base.damage])
		for word in [info.name, info.text]:
			check(TranslationServer.get_translation_object("pt_BR") != null and TranslationServer.get_translation_object("pt_BR").get_message(word) != "", "'%s' in Portuguese" % word)
	Profile.account.gems = 0
	Profile.won("forest", 0, "boss")
	var gems: int = Profile.account.gems
	Profile.won("forest", 0, "b_chef")
	check(Profile.account.gems == gems + 1 and Profile.account.bosses == ["b_chef"], "a new variant pays one gem")
	Profile.won("forest", 0, "b_chef")
	check(Profile.account.gems == gems + 1 and Profile.account.bosses == ["b_chef"], "but only once")
	Profile.won("haunted", 2, "h_moth")
	check(int(Profile.account.beaten.haunted) == 3, "a variant counts as beating the world")
	Profile.account.bosses = ["b_chef", 4, null]
	Profile._whole_account()
	check(Profile.account.bosses == ["b_chef"], "nonsense in the save is dropped")

# --- Fights ---------------------------------------------------------------------------------------

func _fights() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	var kinds := GameData.variants().keys().filter(func(k): return only.is_empty() or k in only or _world_of(k) in only)
	kinds = kinds.filter(func(k): return kinds.find(k) % _part[1] == _part[0] - 1)
	print("PART %d of %d: %s" % [_part[0], _part[1], ", ".join(kinds)])
	Autopilot.world_id = _world_of(kinds[0])
	Autopilot.boss_id = kinds[0]
	Net.host()
	await get_tree().create_timer(0.3).timeout
	Net.start_mission(0)
	while Net.world == null or Net.world.realm == null or Net.world.local_player() == null:      # a busy PC needs its time
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	world = Net.world
	check(Net.mission.boss == kinds[0] and world.realm.plan.world.boss == kinds[0] and GameData.world(Autopilot.world_id).boss != kinds[0], "--boss brings %s" % kinds[0])
	home = world.realm.plan.boss_spot * Vector3(1, 0, 1)
	Engine.time_scale = 10.0
	for arg in OS.get_cmdline_user_args():      # --pace=3: slower, when a hit may only be the fast clock's fault
		if arg.begins_with("--pace="): Engine.time_scale = float(arg.get_slice("=", 1))
	Engine.physics_ticks_per_second = 400      # or every step would be a sixth of a second long
	Engine.max_fps = 0
	Engine.max_physics_steps_per_frame = 6     # marks count in frames, blows in steps: on a busy PC they must not drift apart
	for kind: String in kinds:
		await _fight(kind, kind == kinds[-1])

func _world_of(kind: String) -> String:
	for id in GameData.WORLDS:
		if kind in GameData.bosses(id):
			return id
	return ""

func _physics_process(delta: float) -> void:
	_time += delta
	if world and _walk:
		if sheet().hp < _had:
			print("      hit %.1f at %s, %s" % [_had - sheet().hp, _here(me().global_position), "; ".join(_last)])
		_had = sheet().hp
		_last = [_foes()] + things().map(func(n): return "%s%s %s %.2f" % [n.get_script().get_global_name(), [n._shape, n._a, n._b] if n is FoeMark else "", _here(n.global_position), n._age if "_age" in n else 0.0])
		me().global_position += _leave_danger(delta)

func _here(at: Vector3) -> String: return "(%.1f, %.1f)" % [at.x - home.x, at.z - home.z]
func _foes() -> String: return " ".join(world.enemies.values().map(func(e): return "%s %s" % [e.kind, _here(e.global_position)]))

func me() -> Player: return world.local_player()
func sheet() -> Dictionary: return world.sheets[1]
func things() -> Array: return get_tree().get_nodes_in_group("foe_things")

func until(condition: Callable, limit: float) -> bool:
	var end := _time + limit
	while _time < end:
		if condition.call():
			return true
		await get_tree().physics_frame
	return false

func rest(seconds: float) -> void: await until(func(): return false, seconds)

func heal() -> void: sheet().merge({"hp": sheet().stats.max_hp, "down": false, "safe_until": 0.0, "shield": 0.0}, true)

func _fight(kind: String, last: bool) -> void:
	var mission: Mission = world.mission
	mission._running = false
	world.realm.plan.world.boss = kind
	Net.mission.boss = kind
	mission.state.stage = 0
	mission.state.fight = world.realm.plan.arena
	mission.state.at = world.realm.plan.arena
	sheet().safe_until = INF
	me().global_position = home + Vector3(0, 0.1, 8)
	mission._call_boss()
	var boss: Enemy = world.enemies[mission.state.boss]
	check(boss.kind == kind and is_equal_approx(boss.max_hp, boss.data.hp * (1.0 + 0.16 * world.level) * Balance.by(Balance.TOUGH)), "%s arrives with a boss's health" % kind)
	world.host_strike(boss, 500.0, 1, Vector3.ZERO)
	check(boss.hp == boss.max_hp and await until(func(): return not boss._safe, 8.0), "%s starts to fight" % kind)
	if _play_all:
		await _plays(boss)
		await _falls(boss, last)
		return
	for arg in OS.get_cmdline_user_args():      # --moves=flakes --tries=30: one move, many times
		if arg.begins_with("--moves="):
			for move in arg.get_slice("=", 1).split(","):
				for phase in 3:
					await _can_be_left(boss, move, phase, 1)
			return
	for move: String in boss.data.fair:
		await _hurts(boss, move)
		for phase in 3:
			await _can_be_left(boss, move, phase, 1)
		await _can_be_left(boss, move, 2, 6)
	if kind == "i_mouse":
		await _every_other(boss)
	await _falls(boss, last)

## Black squares, then white ones: nobody who just stands there is caught by both.
func _every_other(boss: Enemy) -> void:
	for i in 6:
		await _play(boss, "traps", 2)
		var hits := [0]
		var had := [sheet().hp]
		await until(func():
			hits[0] += int(sheet().hp < had[0])
			had[0] = sheet().hp
			return boss._plan.is_empty(), 20.0)
		check(hits[0] <= 3, "i_mouse: a square snaps every other time (%d of 5)" % hits[0])

func _plays(boss: Enemy) -> void:
	var farthest := [0.0]
	for phase in 3:
		boss._drop_plan()
		boss._safe = false
		boss.phase = phase
		boss._next = 0
		boss._rest = 0.2
		var start := _time
		var size: int = boss.data.moves[phase].size()
		var done := await until(func():
			me().global_position = home + Vector3(sin(_time * 0.5), 0.0, cos(_time * 0.5)) * 8.0 + Vector3.UP * 0.1
			farthest[0] = maxf(farthest[0], ((boss.global_position - home) * Vector3(1, 0, 1)).length())
			return boss._next >= size and boss._plan.is_empty(), 110.0)
		check(done, "%s, phase %d: plays all %d moves in %d s" % [boss.kind, phase + 1, size, _time - start])
	check(farthest[0] < 13.5, "%s stays in the arena (%.1f m out)" % [boss.kind, farthest[0]])

## Plays one move from the start.
func _play(boss: Enemy, move: String, phase: int) -> void:
	_walk = false
	boss._drop_plan()
	boss._rest = 1e6
	for other in world.enemies.values():         # helpers from another move would only confuse the count
		if other != boss:
			world._remove_enemy(other.id)
	await until(func(): return things().is_empty(), 6.0)
	boss.phase = phase
	boss.global_position = home + Vector3(0, 0.05, 0)
	me().global_position = home + Vector3(0, 0.1, 6.5).rotated(Vector3.UP, randf() * TAU)
	me().velocity = Vector3.ZERO
	await rest(0.25)
	heal()
	boss._target = {}
	boss._choose_target()
	boss.call("_do_" + move)

func _hurts(boss: Enemy, move: String) -> void:
	for i in 8:      # some moves leave corridors, and he may stand in one
		await _play(boss, move, 0)
		if await until(func(): return sheet().hp < sheet().stats.max_hp or boss._plan.is_empty(), 25.0) and sheet().hp < sheet().stats.max_hp:
			check(true, "%s: %s hurts a player who stands still" % [boss.kind, move])
			return
	check(false, "%s: %s hurts a player who stands still" % [boss.kind, move])

func _can_be_left(boss: Enemy, move: String, phase: int, party: int) -> void:
	var lost := 0.0
	var tries := TRIES if party == 1 else 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tries="): tries = int(arg.get_slice("=", 1))
	for i in range(2, party + 1):      # friends who stand around and can't be hurt
		var friend: Dictionary = sheet().duplicate()
		friend.merge({"pos": home + Vector3(0, 0, randf_range(4.0, 12.0)).rotated(Vector3.UP, i * 1.1), "safe_until": INF}, true)
		world.sheets[i] = friend
		world.players[i] = me()
	for i in tries:
		await _play(boss, move, phase)
		_had = sheet().hp
		_walk = true
		check(await until(func(): return boss._plan.is_empty(), 40.0), "%s: %s ends" % [boss.kind, move]) if i == 0 else await until(func(): return boss._plan.is_empty(), 40.0)
		boss._rest = 1e6         # or the next move starts already
		await until(func(): return things().is_empty(), 6.0)
		lost += sheet().stats.max_hp - sheet().hp
	_walk = false
	for i in range(2, party + 1):
		world.sheets.erase(i)
		world.players.erase(i)
	check(lost <= 0.0, "%s: %s, phase %d, %d players: who walks away isn't hit (%d hp lost)" % [boss.kind, move, phase + 1, party, lost])

func _falls(boss: Enemy, last: bool) -> void:
	sheet().safe_until = INF
	boss._drop_plan()
	boss._rest = 1e6
	boss.phase = 0
	for phase in 3:
		await until(func(): return not boss._safe, 8.0)
		world.host_strike(boss, 1e6, 1, Vector3.ZERO)
	check(boss.is_dead() and world.mission.state.stage == world.mission.state.stages, "%s falls, and the mission is won" % boss.kind)
	world.mission._later.clear()
	world.mission.state.film = {}      # not what is tested here
	world.mission.films.close()
	boss._dead_for = minf(boss._dead_for, 7.5)
	var id := boss.id
	var kind := boss.kind
	if last:
		var over := [null]
		Net.mission_over.connect(func(won): over[0] = won)
		world.mission._running = true
		world.mission._in(6.0, func(): world.host_finish(true))
		check(await until(func(): return over[0] == true, 9.0) and kind in Profile.account.bosses, "everybody sees the results, and %s is in the album" % kind)
	else:
		check(await until(func(): return not world.enemies.has(id), 9.0), "%s is cleaned up" % kind)
	world.mission.state.boss = -1

## Walks to the nearest spot that nothing threatens. If there is none, to the one that is free
## soonest. Shockwaves are for rolling through, so they go.
func _leave_danger(delta: float) -> Vector3:
	var threats := []
	for node in things():
		if node is FoeWave:
			node.queue_free()
		elif node is FoeMark and (not node._done or node._age >= node._time):      # the blow may come a moment after it is full
			threats.append([_covers.bind(node), node._time - node._age])
		elif node is FoeMarble and node._mark:
			threats.append([func(at): return (at - node.global_position).length() < node._radius + 0.5, node._delay + node._wait - node._age])
		elif node.has_method("covers"):
			threats.append([node.covers, node._time - node._age if node is BossFlood else node._wait - node._age if node is BossTraps else 0.4])
	# While he dashes there is no mark any more, but nobody sensible steps in front of him.
	for foe in world.enemies.values():
		if foe._motion.length() > 6.0 and not foe.is_dead():
			var from: Vector3 = foe.global_position
			var way: Vector3 = foe._motion.normalized()
			threats.append([func(at): return (at - from).dot(way) > -2.0 and absf((at - from).cross(way).y) < 2.7, 0.2])
	var pools := things().filter(func(n): return "_landed" in n and n._landed and n.has_method("covers") and not n.covers(me().global_position))
	var here := (me().global_position - home) * Vector3(1, 0, 1)
	var best := Vector3.ZERO
	var best_cost := INF
	for far in range(-1, 28):
		if far < 0 and not _exit.is_finite():
			continue
		for i in 24 if far > 0 else 1:
			var spot := _exit if far < 0 else here + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 24) * far * 0.5
			if spot.length() > 13.3:
				continue
			var cost := far * 0.5 if far >= 0 else maxf(here.distance_to(spot) - 1.5, 0.0)
			for t in threats:
				if t[0].call(home + spot):
					cost += 40.0 - 8.0 * t[1]
			for n in pools:      # walking through costs a little health, so better go around
				if cost < best_cost and range(1, 6).any(func(k): return n.covers(home + here.lerp(spot, k / 6.0))):
					cost += 6.0
			for foe in world.enemies.values():      # nobody walks through a boss
				if cost < best_cost and far and Geometry3D.get_closest_point_to_segment(foe.global_position, home + here, home + spot).distance_to(foe.global_position) < foe.body_radius + 0.55:
					cost += 8.0
			if cost < best_cost:
				best_cost = cost
				best = spot - here
	_exit = here + best if best.length() > RUN * delta else Vector3.INF
	return best.limit_length(RUN * delta)

func _covers(at: Vector3, mark: FoeMark) -> bool:
	var local: Vector3 = mark.global_transform.affine_inverse() * at * Vector3(1, 0, 1)
	match mark._shape:
		"lane": return absf(local.x) < mark._b * 0.5 + 0.4 and local.z > -0.6 and local.z < mark._a + 0.6
		"fan": return local.length() < mark._a + 0.5 and (local.length() < 0.8 or absf(atan2(local.x, local.z)) < deg_to_rad(mark._b) * 0.5 + 0.16)
	return local.length() < mark._a + 0.4
