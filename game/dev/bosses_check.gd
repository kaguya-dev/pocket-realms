extends Node
## Development only: a headless check of the boss variants, in the real arena.
##   LIMIT=60 tools/run --headless res://dev/bosses_check.tscn -- --autopilot= --port=44000 [--only=b_drum,h_moth] [--case=rules]
## The whole takes longer than a run may: --part=1/6 to --part=6/6 share the bosses out, each fits into LIMIT=170.
## --only takes kinds, or worlds ("forest"). --case=rules checks who is chosen, and the save, and is quick.
## --case=finale takes the great bosses instead: the new move of their last phase, that phase as a whole, and their end.
## --case=play lets every boss go through all moves of all phases instead, once.

const RUN := 6.8
const TRIES := 2
## The move each great boss keeps for his last phase.
const FINALE := {"boss": "hours", "d_pharaoh": "pyramid", "i_maestro": "spotlight", "h_count": "cobweb", "f_boss": "grid", "t_baron": "checkmate", "l_keeper": "crossword", "c_cartola": "encore"}

var world: Node
var home := Vector3.ZERO
var failures := 0
var only: Array = []
var _exit := Vector3.INF      ## where the walker is going: two ways out that are as good made it dither between them until it was hit
var _part := [1, 1]
var _time := 0.0
var _reach := 13.3          ## how far from the middle the walker goes
var _walk := false
var _play_all := false
var _great := false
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
		_great = case == "finale"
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
		var rungs := Progress.rungs(id)
		check(all.size() == 4 and all[0] == GameData.world(id).boss and all[0] == rungs[3] and Progress.is_great(id, all[0]) and Progress.is_a_great_one(all[0]), "%s: %s is its great boss" % [id, all[0]])
		check(not rungs.slice(0, 3).any(Progress.is_a_great_one) and rungs.all(func(b): return b in all and _world_of(b) == id), "%s: and the other three are not" % id)
		check(rungs.all(func(b): return Progress.trim(b).hp > 0.5 and Progress.trim(b).damage > 0.5 and Progress.trim(b).size() == 2), "%s: each of them has its trim" % id)
		for bad in [null, 5, "minion", "", ["b_chef"], "nobody"]:
			check(GameData.known_boss(id, bad) == all[0], "%s: %s becomes the great one" % [id, bad])
	_ladder()
	_again()
	_guests()
	_greats()
	var seen := GameData.enemies().keys()
	for id in GameData.variants():
		var info: Dictionary = GameData.enemies()[id]
		var base: Dictionary = GameData.enemies()[info.of]
		check(id in seen and ResourceLoader.exists(info.script) and ResourceLoader.exists(info.dress) and info.knockback == 0.0 and info.sure_items == base.sure_items, "%s is complete" % id)
		check(info.moves.size() == (4 if Progress.is_a_great_one(id) else 3) and info.moves != Toy.kept(base.script).get_script_constant_map().get("MOVES"), "%s has a fight of its own" % id)
		# Against a mix of both damage types nobody lasts much longer or hits much harder.
		var tough: float = info.hp / base.hp * (2.0 / ((0.75 if info.resist else 1.0) + (1.25 if info.weak else 1.0)))
		check(tough > 0.8 and tough < 1.1 and info.damage <= base.damage * 1.05, "%s is about as strong as the original (%.2f, %.2f)" % [id, tough, info.damage / base.damage])
		for word in [info.name, info.text]:
			check(TranslationServer.get_translation_object("pt_BR") != null and TranslationServer.get_translation_object("pt_BR").get_message(word) != "", "'%s' in Portuguese" % word)
	Profile.account.gems = 0
	Profile.account.bosses = []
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

func _new_account() -> void:
	Profile.account.medals = {}
	Profile.account.beaten = {}
	Profile.account.secrets = []
	Profile.run.opened = []

func _plan(world_id: String, wish := "") -> Dictionary: return Profile.progress.plan_mission(1, world_id, "", 1.0, 1, wish)

## A new account from the first boss to the last, trying at every step what it may not do yet.
func _ladder() -> void:
	_new_account()
	Profile._path = "user://bosses_check.json"      # an account that counts; nothing is written
	var order := Progress.order()
	for i in order.size():
		var id: String = order[i]
		var rungs := Progress.rungs(id)
		check(order.filter(Profile.is_unlocked) == order.slice(0, i + 1), "%s is the last open world" % id)
		if i + 1 < order.size():
			check(_plan(order[i + 1]).world == "forest" and not Net.may_enter(order[i + 1]), "nobody gets into %s yet" % order[i + 1])
		var good := true
		for rung in 4:
			good = good and Profile.progress.next_boss(id) == rungs[rung] and Profile.progress.choices(id) == rungs.slice(0, rung + 1)
			for wish: String in [""] + rungs.slice(rung):      # whoever comes later can't be called
				var plan := _plan(id, wish)
				good = good and plan.world == id and plan.boss == rungs[rung] and plan.rung == rung and plan.level == Progress.rung_level(id, rung)
			for wish: String in rungs.slice(0, rung):
				good = good and _plan(id, wish).boss == wish and _plan(id, wish).rung == rungs.find(wish)
			Profile.run.opened = []
			if rung == 3:      # gears for two worlds, so that he is all that is missing
				Profile.found_secret(id)
				Profile.account.beaten[id] = 3
			Profile.progress.won(id, 1, rungs[rung])
			good = good and Profile.run.opened == (order.slice(i + 1, i + 2) if rung == 3 else [])
		check(good, "%s: one after the other, the great one last, and he alone opens the next world" % id)
	check(Profile.progress.next_boss(order[-1]) == "" and order.all(func(id): return Profile.progress.choices(id).size() == 4), "then everybody can be chosen everywhere")
	Profile._path = ""

func _again() -> void:
	_new_account()
	var rungs := Progress.rungs("forest")
	for boss in rungs: Profile.progress.won("forest", 0, boss)
	var met := {}
	for i in 200: met[_plan("forest").boss] = true
	check(met.size() == 4, "all beaten and none chosen: any of them may wait")
	check(range(20).all(func(_i): return _plan("forest", "b_chef").boss == "b_chef"), "a chosen one does come")
	check(_plan("desert", "b_chef").boss == "d_digger" and _plan("forest", "nobody").boss in rungs, "but only in a world of its own")
	var span: Vector2i = Profile.progress.level_span("forest", 0, 1.0, "b_chef")
	check(not Net.is_host() or span == Vector2i(2, 3), "the lobby knows its level")
	Story.forced = true
	Profile.account.scenes = []
	check(_plan("forest").boss == "boss" and _plan("forest", "b_drum").boss == "b_drum", "who missed the story meets the great one first, but may choose")
	Story.forced = false

## What a guest is told is what the host planned, and a guest's own ladder has no say in it.
func _guests() -> void:
	_new_account()
	for id in Progress.order():
		for boss: String in Progress.rungs(id):
			var plan := _plan("forest").merged({"world": id, "boss": boss, "rung": Progress.rung_of(id, boss)}, true)
			var got := Net.clean_mission(plan)
			if got.boss != boss or got.world != id or got.rung != Progress.rung_of(id, boss):
				check(false, "%s arrives at a guest as %s" % [boss, got.boss])
	Net.mission = Net.clean_mission(_plan("forest").merged({"world": "library", "boss": "l_keeper"}, true))
	Profile.progress.won("library", 1, "l_keeper")
	check(Profile.progress.has_beaten("l_keeper") and Profile.progress.next_boss("library") == "l_overdue", "a guest keeps the medal of a boss it helped to beat far ahead")
	check(Profile.is_unlocked("forest") and not Profile.is_unlocked("library") and Profile.progress.next_boss("forest") == "b_drum", "and climbs its own ladder from where it was")

func _greats() -> void:
	var great := Progress.great()
	check(great.marks.size() == 3 and great.floor > 14.0 and great.island > 17.5 and great.island * 0.875 - great.floor > 1.0, "a great boss has a fourth phase and more floor, all of it on his island")
	for id in Progress.order():
		var boss: Dictionary = GameData.enemies()[Progress.rungs(id)[3]]
		var script: GDScript = Toy.kept(boss.script)
		var moves: Array = boss.get("moves", script.get_script_constant_map().get("MOVES", []))
		check(moves.size() == 4 and FINALE[boss_of(id)] in moves[3] and not moves.slice(0, 3).any(func(m): return FINALE[boss_of(id)] in m), "%s keeps a move for the last phase" % boss.name)
		var plain := LevelPlan.new(77, false, id, 4, 1.0)
		var wide := LevelPlan.new(77, false, id, 4, 1.0, -1, true)
		check(plain.islands[plain.arena].radius == 17.5 and wide.islands[wide.arena].radius == float(great.island) and wide.islands.size() == plain.islands.size(), "%s: his island is wider" % id)

static func boss_of(world_id: String) -> String: return Progress.rungs(world_id)[3]

# --- Fights ---------------------------------------------------------------------------------------

func _fights() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	var kinds: Array = (FINALE.keys() if _great else GameData.variants().keys()).filter(func(k): return only.is_empty() or k in only or _world_of(k) in only)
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
	check(Net.mission.boss == kinds[0] and world.realm.plan.world.boss == kinds[0], "--boss brings %s" % kinds[0])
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

func heal() -> void: sheet().merge({"hp": sheet().stats.max_hp, "down": false, "safe_until": 0.0, "shield": 0.0, "own": 0.0, "own_max": 0.0}, true)      # no shield of its own, or that would hide a hit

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
	check(boss.kind == kind and is_equal_approx(boss.max_hp, boss.data.hp * (1.0 + 0.16 * world.level) * Balance.by(Balance.TOUGH) * Progress.trim(kind).hp), "%s arrives with a boss's health" % kind)
	world.host_strike(boss, 500.0, 1, Vector3.ZERO)
	check(boss.hp == boss.max_hp and await until(func(): return not boss._safe, 8.0), "%s starts to fight" % kind)
	if _great:
		check(boss.arena == float(Progress.great().floor) and boss.marks.size() == 3, "%s has more floor and a phase more" % kind)
		_reach = boss.arena - 0.7
		await _hurts(boss, FINALE[kind])
		for party in [1, 1, 3, 6]:
			await _can_be_left(boss, FINALE[kind], 2, party)
	if _play_all or _great:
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
	sheet().safe_until = INF
	for phase in boss.marks.size() + 1:
		boss._drop_plan()
		boss._safe = false
		boss.phase = mini(phase, 2)
		boss.finale = phase == 3
		boss._next = 0
		boss._rest = 0.2
		var start := _time
		var size: int = boss.data.get("moves", boss.get("MOVES"))[phase].size()
		var done := await until(func():
			me().global_position = home + Vector3(sin(_time * 0.5), 0.0, cos(_time * 0.5)) * 8.0 + Vector3.UP * 0.1
			farthest[0] = maxf(farthest[0], ((boss.global_position - home) * Vector3(1, 0, 1)).length())
			return boss._next >= size and boss._plan.is_empty(), 110.0)
		check(done, "%s, phase %d: plays all %d moves in %d s" % [boss.kind, phase + 1, size, _time - start])
	check(farthest[0] < boss.arena - 0.5, "%s stays in the arena (%.1f m out)" % [boss.kind, farthest[0]])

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
	boss.finale = false
	for phase in boss.marks.size() + 1:
		await until(func(): return not boss._safe, 8.0)
		check(not boss.is_dead() and BossFinale.step(boss) == phase and is_equal_approx(BossFinale.heat(boss), [0.0, 0.6, 1.0][phase] if boss.marks.size() == 2 else [0.0, 0.6, 0.8, 1.0][phase]), "%s: phase %d, and the music knows" % [boss.kind, phase + 1])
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
		check(await until(func(): return over[0] == true, 9.0) and (kind in Profile.account.bosses or not kind in GameData.variants()) and Profile.progress.has_beaten(kind), "everybody sees the results, and %s is in the album" % kind)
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
			if spot.length() > _reach:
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
