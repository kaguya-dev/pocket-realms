extends Node
## Development only: the Engineer's rules without a window. One piece at a time and two from level 15, how long
## each stands and how long the wait is, what a wrench does, shield but never health, and that nothing stays behind.
##   LIMIT=170 tools/run --headless res://dev/engineer_check.tscn -- --autopilot= --port=48010
##   ... --case=net      with a guest in a process of its own, who builds, is seen, sees, falls and leaves
##   ... --case=crowd    six Engineers with twelve pieces: what that costs

var failures := 0
var w: Node
var e: Engineer
var me: Player
var s: Dictionary
var here := Vector3.ZERO
var _pid := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func until(what: String, test: Callable, limit := 20.0) -> void:
	var end := Time.get_ticks_msec() + limit * 1000
	while not test.call() and Time.get_ticks_msec() < end: await get_tree().process_frame
	ok(test.call(), what)

func arg(name: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name): return a.get_slice("=", 1)
	return ""

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("engineer", "Rivet")
	Profile.account.characters[Profile.account.current] = Profile.data
	if arg("role") == "guest":
		_be_guest()
		return
	if arg("case") == "":
		_book()
	Profile.data.level = 10
	Net.host()
	await wait(0.4)
	if arg("case") == "net":
		_pid = OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "res://dev/engineer_check.tscn", "--", "--autopilot=", "--role=guest", "--port=%d" % Net.PORT])
		await until("a guest comes", func(): return Net.players.size() == 2)
	if arg("case") == "crowd":
		for i in range(2, 7):
			var info: Dictionary = Net.players[1].duplicate(true)
			info.slot = i - 1
			info.loadout.level = 30
			Net.players[i] = info
	Net.start_mission(0)
	while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
	w = Net.world
	e = w.engineer
	me = w.local_player()
	w.mission._running = false
	w.mission.set_physics_process(false)
	await wait(1.0)
	for foe in w.enemies.values(): w._remove_enemy(foe.id)
	s = w.sheets[1]
	here = w.realm.plan.islands[0].center
	_put(1, here)
	match arg("case"):
		"net": await _net()
		"crowd": await _crowd()
		_:
			await _pieces()
			await _turret()
			await _wall()
			await _post()
			await _perks()
			await _weapons()
			await _tidy()
	if _pid: OS.kill(_pid)
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

func _put(id: int, pos: Vector3) -> void:
	w.sheets[id].pos = pos
	w.players[id].global_position = pos
	w.players[id].velocity = Vector3.ZERO

func _foe(off: Vector3, kind := "minion", hp := 90000.0) -> Enemy:
	var foe: Enemy = w.spawn_enemy(kind, here + off + Vector3.UP * 0.05)
	foe.max_hp = hp
	foe.hp = hp
	foe.set_physics_process(false)
	return foe

func _clear() -> void:
	for foe in w.enemies.values(): w._remove_enemy(foe.id)
	e.fold_all()
	s.ready_at = [0.0, 0.0]
	me.ability_wait = [0.0, 0.0] as Array[float]
	s.merge({"talents": {}, "specs": [], "level": 10, "hp": s.stats.max_hp, "own": s.own_max, "shield": 0.0, "down": false, "safe_until": 0.0, "state": 0}, true)
	s.stats.crit = 0.0
	s.perk.wind_again = INF
	_put(1, here)

## As the host is asked over the line.
func _carry(first: String, second: String) -> void:
	me.abilities = [first, second]
	Net.players[1].loadout.abilities = [first, second]

func _use(slot: int, aim := Vector3(0, 0, 3)) -> void: w.host_ability(1, slot, s.pos, 0.0, aim)

func _kinds() -> Array: return e._of(1).map(func(p): return p.kind)

# --- Data ------------------------------------------------------------------------------------------

func _book() -> void:
	var classes := GameData.classes()
	ok(not classes.has("maker") and classes.engineer.perks.size() == 8 and classes.engineer.ultimates.size() == 3 and classes.engineer.specs.size() == 5, "a class with six perks, three ultimates and five choices of a path")
	for cls in classes:
		var rows := Stats.rows(cls, "class")
		ok(rows.size() == Stats.ROW_NEEDS.size() and rows[-1].all(func(p): return classes[cls].perks[p].has("ult")) and rows.reduce(func(n, r): return n + r.size(), 0) == classes[cls].perks.size(), "%s: four rows, ultimates last" % cls)
		for id in classes[cls].perks: ok(HudEngineerArt.new().has_method("_draw_" + ("ultimate_" if classes[cls].perks[id].has("ult") else "perk_") + id), "%s has a picture" % id)
		for at in classes[cls].specs:
			for id in classes[cls].specs[at]: ok(HudEngineerArt.new().has_method("_draw_path_" + id), "path %s has a picture" % id)
	for id in GameData.abilities(): ok(HudEngineerArt.new().has_method("_draw_" + id) and LobbyGadgetShow.LONG.has(id), "%s has a picture and a play" % id)
	for id in GameData.items(): ok(id == "lucky_coin" or classes.keys().any(func(cls): return Stats.suits(cls, id)), "%s suits somebody" % id)
	for name in ["tin_wrench", "cork_popper"]:
		ok(Stats.likes("engineer", {"id": name}) and not Stats.likes("guard", {"id": name}), "%s is for Engineers" % name)
		for rank in ["", "_1", "_2", "_3"]:
			var part := LookParts.part("weapon_" + name + rank)
			ok(part.v.size() > 60 and part.i.size() % 3 == 0 and Array(part.c).any(func(c): return roundi(c.a * 255.0) in [9, 10]), "weapon_%s%s is made, and takes the colours of its rarity" % [name, rank])
	Profile.data.level = 50
	Profile.data["class"] = "guard"
	var before: Array = Profile.build().abilities.duplicate()
	Profile.set_ability(0, "oil_post")
	ok(Profile.build().abilities == before or Profile.build().abilities[0] != "oil_post", "a Guard can't carry an Oil Post")
	ok(Loadout.clean({"class": "guard", "abilities": ["turret", "bomb"]}).abilities == ["whirl", "bomb"], "nor say so over the line")
	Profile.data["class"] = "engineer"
	Profile.set_ability(1, "oil_post")
	ok(Profile.build().abilities == ["turret", "oil_post"], "an Engineer can")
	Profile.set_ability(1, "leap")
	# Dressed alike, level by level: what a turret's corks are worth beside a bow that is always let go in time.
	for level in [1, 10, 25, 50]:
		var worn := func(cls: String, id: String): return Stats.compute(Loadout.clean({"class": cls, "level": level, "equip": {"weapon": {"id": id, "rarity": 1, "level": level}}}))
		var eng: Dictionary = worn.call("engineer", "tin_wrench")
		var bow: Dictionary = worn.call("archer", "rubber_bow")
		var n := Gadgets.numbers("turret", 0, 0)
		var shoots: float = n.cork * Engineer.might(eng) / n.every * (1.0 + eng.crit)
		var shot: Dictionary = GameData.combat().moves.bow[1]
		var draws: float = shot.damage * Stats.might(bow, "phys") * (1.0 + bow.crit) / (GameData.combat().draw.full / (1.0 + bow.haste) + shot.time / (1.0 + bow.haste) + 0.06)
		var part := shoots / draws
		ok(part > 0.16 and part < 0.3, "level %d: a turret deals %.0f%% of a bow's damage a second" % [level, part * 100.0])

# --- One, and then two ------------------------------------------------------------------------------------

func _pieces() -> void:
	_clear()
	_carry("turret", "spring_wall")
	_use(0)
	ok(_kinds() == ["turret"] and e.pieces.size() == 1 and e.stands_at(1, 0), "a turret stands")
	var p: Dictionary = e._of(1)[0]
	ok(p.pos.distance_to(here) > 1.4 and p.pos.distance_to(here) <= Engineer.REACH + 0.01 and absf(p.until - w.now() - 15.0) < 0.2, "within reach, for 15 seconds")
	ok(absf(s.ready_at[0] - w.now() - 15.0 - 12.0 * (1.0 - s.stats.cooldown) * Engineer.EARLY) < 0.3, "the next one 12 seconds after it is gone")
	_use(0)
	ok(_kinds() == ["turret"] and e._of(1)[0].no == p.no, "pressing again does nothing")
	w.perks.late._wind(1, -1, 99.0)
	ok(s.ready_at[0] > w.now() + 14.0, "nothing shortens a wait that hasn't begun")
	_use(1)
	ok(_kinds() == ["spring_wall"], "below level 15 a second one folds up the first")
	ok(absf(s.ready_at[0] - w.now() - 12.0 * (1.0 - s.stats.cooldown) * Engineer.EARLY) < 0.3, "whose wait begins now")
	_clear()
	s.level = 15
	_use(0)
	_use(1, Vector3(3, 0, 0))
	ok(_kinds() == ["turret", "spring_wall"] and e.pieces.size() == 2, "from level 15 two stand")
	_clear()
	me.ability_wait = [0.0, 0.0] as Array[float]
	me.aim_override = Vector3(0, 0, 3)
	me._use_ability(0)
	await wait(0.2)
	ok(absf(me.ability_wait[0] - 15.0 - 12.0 * (1.0 - me.stats.cooldown)) < 0.6 and _kinds() == ["turret"], "one press puts it down, and the button counts both times")
	e._fold(e._of(1)[0], "time")
	ok(me.ability_wait[0] < 12.1, "gone early, the button knows")
	me.aim_override = Vector3.ZERO
	# Over the edge there is no floor to stand on.
	_clear()
	var island: Dictionary = w.realm.plan.islands[0]
	var edge: Vector3 = here
	var out := LevelPlan.toward(2.0)
	while me._ground_at(edge + out * 0.5): edge += out * 0.5
	_put(1, edge - out * 1.2)
	_use(0, out * 4.0)
	ok(island and me._ground_at(e._of(1)[0].pos), "never over the edge")

# --- Each of them -------------------------------------------------------------------------------------------

func _turret() -> void:
	_clear()
	_carry("turret", "leap")
	_use(0, Vector3(0, 0, 2))
	var foe := _foe(Vector3(0, 0, 7))
	await wait(4.4)
	var first := 90000.0 - foe.hp
	var cork: float = 13.0 * Engineer.might(s.stats)
	ok(first > cork * 2.0 and first < cork * 7.0, "it shoots by itself: %.0f in 4 s" % first)
	var p: Dictionary = e._of(1)[0]
	e.struck(1, p.pos - Vector3(0, 0, 1.5), Vector3.FORWARD, 2.8, 120.0)
	ok(not e._is_wound(p), "a wrench swung the other way winds nothing")
	e.struck(1, p.pos - Vector3(0, 0, 1.5), Vector3.BACK, 2.8, 120.0)
	ok(e._is_wound(p) and absf(p.wound - w.now() - 4.0) < 0.1, "a bonk winds it up for 4 seconds")
	var shots: int = p.shots
	var until_then: float = p.wound
	await wait(1.0)
	e.struck(1, p.pos - Vector3(0, 0, 1.5), Vector3.BACK, 2.8, 120.0)
	ok(p.wound == until_then, "not twice in a row")
	await wait(2.9)
	ok(p.shots - shots >= 5, "and it shoots faster: %d in 4 s" % (p.shots - shots))
	ok(e.pieces[p.no]._wound > -1.0 and w.tally.of(1, "wound") == 1.0 and w.tally.of(1, "built") >= 1.0, "it is counted")
	p.rest = 0.0
	e.struck(1, p.pos - Vector3(0, 0, 1.5), Vector3.BACK, 2.8, 120.0)
	ok(e._is_wound(p), "after a rest it can be wound up again")
	p.until += 60.0
	foe.hp = 1.0
	await until("what falls to it counts", func(): return w.tally.of(1, "built_kills") >= 1.0, 4.0)
	for pick in 2:
		_clear()
		Net.players[1].loadout.gadgets = {"turret": 3}
		Net.players[1].loadout.picks = {"turret": pick}
		_use(0, Vector3(0, 0, 2))
		var one := _foe(Vector3(0, 0, 7))
		var two := _foe(Vector3(1.4, 0, 7.4))
		await wait(4.0)
		ok(one.hp < 90000.0 and two.hp < 90000.0, ["twin corks hit two", "popcorn bursts"][pick])
	Net.players[1].loadout.gadgets = {}

func _wall() -> void:
	_clear()
	_carry("spring_wall", "leap")
	_use(0, Vector3(0, 0, 2))
	var p: Dictionary = e._of(1)[0]
	var foe := _foe(p.pos - here + Vector3(0.5, 0, 0.9))
	var giant := _foe(p.pos - here + Vector3(-1.5, 0, 0.9), "warrior")
	giant.data = giant.data.duplicate()
	giant.data.knockback = 0.0
	p.next = 0.0
	foe.set_physics_process(true)
	var most := 0.0
	for i in 60:
		await get_tree().physics_frame
		most = maxf(most, foe.global_position.z - p.pos.z)
	ok(foe.hp < 90000.0 and most > 2.0, "it throws a small one back: %.1f m" % most)
	ok(giant.hp < 90000.0 and absf(giant.global_position.z - p.pos.z - 0.9) < 0.3, "a big one is only hurt")
	ok(giant.hp > 90000.0 - 2.0 * 15.0 * Gadgets.power(s.stats) * 1.2 * 1.35, "at most twice in a second, not on every frame: %.0f" % (90000.0 - giant.hp))
	p.n = p.n.merged({"stops": 1}, true)
	w.spawn_shot({"from": p.pos + Vector3(0, 1, 3), "dir": Vector3.FORWARD, "speed": 9.0, "life": 2.0, "radius": 0.5, "damage": 30.0, "team": "foe", "look": "thorn"})
	await wait(0.8)
	ok(s.hp == s.stats.max_hp and s.own == s.own_max and w._shots.values().all(func(x): return not x.is_foes()), "a mattress stops bolts")
	ok(absf(p.until - w.now()) < 8.0, "8 seconds")

func _post() -> void:
	_clear()
	_carry("oil_post", "leap")
	_use(0, Vector3(0, 0, 2))
	s.hp = 30.0
	s.own = 0.0
	s.shield = 0.0
	s.own_at = INF      # it doesn't come back by itself meanwhile
	await wait(3.6)
	ok(s.hp == 30.0 and s.own > s.own_max * 0.1 and s.own < s.own_max * 0.35, "an oil post fills the own shield and mends no health: %.0f%% in 3 s" % (100.0 * s.own / s.own_max))
	s.own = s.own_max
	await wait(1.3)
	ok(s.shield == 0.0, "and puts nothing on top")
	# Two posts at once are no faster than one.
	var twin: Dictionary = e._of(1)[0].duplicate(true)
	twin.no = 999
	e._built[999] = twin
	s.own = 0.0
	await wait(3.2)
	var gained: float = s.own / s.own_max
	e._built.erase(999)
	ok(gained < 0.32, "two of them don't add up: %.0f%%" % (gained * 100.0))
	s.own_at = 0.0

func _perks() -> void:
	_clear()
	_carry("turret", "oil_post")
	var plain := Stats.compute(Loadout.clean({"class": "engineer", "level": 30}))
	var good := Stats.compute(Loadout.clean({"class": "engineer", "level": 50, "talents": {"fine_tuning": 3, "hard_hat": 2, "built_to_last": 3}, "specs": {"10": "foreman", "50": "master_builder"}}))
	ok(is_equal_approx(plain.building, 1.0) and is_equal_approx(good.building, 1.44) and is_equal_approx(good.standing, 7.0), "perks make it stronger and let it stand longer")
	ok(Gadgets.about("turret", "short", 0, 0, good).contains("22"), "the card says so: " + Gadgets.about("turret", "short", 0, 0, good))
	var foe := _foe(Vector3(0, 0, 3))
	_use(0, Vector3(0, 0, 2))
	s.talents = {"elbow_grease": 3, "quick_hands": 1, "spare_parts": 1}
	ok(is_equal_approx(e.dealt(1), 0.15), "elbow grease")
	s.ready_at[1] = w.now() + 9.0
	e._wind(1, e._of(1)[0])
	ok(absf(s.ready_at[1] - w.now() - 7.0) < 0.1 and s.ready_at[0] > w.now() + 13.0, "quick hands, only for what waits")
	s.specs = [{"rule": "full_steam"}, {"rule": "safety_first"}, {"rule": "scrap_plate"}, {"rule": "shared_spring"}, {"rule": "mainspring"}]
	ok(is_equal_approx(e.dealt(1), 0.35) and is_equal_approx(e.taken(1), 0.9), "full steam and safety first")
	e._of(1)[0].rest = 0.0
	e._wind(1, e._of(1)[0])
	ok(absf(e._of(1)[0].wound - w.now() - 6.0) < 0.1 and w._haste(s) > 1.2, "long spring, shared spring")
	await wait(0.2)
	ok(me.buffs & Player.SPRING != 0 and me.haste() > 1.2, "and your own PC knows")
	foe.hp = 90000.0
	s.own = 0.0
	e._fold(e._of(1)[0], "time")
	ok(foe.hp < 90000.0 and s.own > 0.0, "spare parts go off, scrap plate shields")
	# Shared out from the class that is gone.
	s.talents = {"helping_hands": 1}
	Net.players[2] = Net.players[1].duplicate(true)
	Net.players[2].slot = 1
	w._match_players()
	_put(2, here + Vector3(1, 0, 0))
	var friend: Dictionary = w.sheets[2]
	friend.own = 0.0
	s.own = 0.0
	w.host_shield(1, 12.0, false, 0, "kills")
	ok(s.own > 11.0 and absf(friend.own - s.own / 3.0) < 1.0, "helping hands: a friend gets a third")
	w.life._host_lose_hp(2, 9999.0)
	friend.revive = 0.0
	s.hit_at = -9.0
	await wait(1.0)
	var fast: float = friend.revive
	ok(fast > 0.2, "and counts as two when helping up: %.2f a second" % fast)
	Net.players.erase(2)
	w._match_players()

func _weapons() -> void:
	_clear()
	_carry("turret", "leap")
	ok(me.weapon == "wrench", "starts with a wrench")
	_use(0, Vector3(0, 0, 2))
	s.next_attack = 0.0
	w.host_attack(1, 0, here, 0.0)
	await wait(0.4)
	ok(e._is_wound(e._of(1)[0]), "a real swing winds it up, too")
	_clear()
	me.weapon = "cork"
	me.moves = GameData.combat().moves.cork
	var near := _foe(Vector3(0, 0, 1.5))
	var far := _foe(Vector3(0.3, 0, 7.0))
	var beside := _foe(Vector3(4, 0, 2.0))
	s.next_attack = 0.0
	w.host_attack(1, 0, here, 0.0)
	await wait(0.7)
	ok(near.hp < 90000.0 and far.hp < 90000.0 and 90000.0 - near.hp > 1.5 * (90000.0 - far.hp) and beside.hp == 90000.0, "corks: %.0f close, %.0f far, none beside" % [90000.0 - near.hp, 90000.0 - far.hp])
	near.hp = 90000.0
	far.hp = 90000.0
	w.skills.host_do(1, "cork", Charge.skill("cork"), Vector3.BACK, 40.0, "phys")
	await wait(0.8)
	ok(near.hp < 90000.0 and far.hp < 90000.0, "a big cork rolls over everybody")
	me.weapon = "wrench"
	me.moves = GameData.combat().moves.wrench
	_clear()
	_use(0, Vector3(0, 0, -2))
	var back := _foe(Vector3(0, 0, -2.5))
	w.skills.host_do(1, "wrench", Charge.skill("wrench"), Vector3.BACK, 40.0, "phys")
	await wait(0.4)
	ok(back.hp < 90000.0 and e._is_wound(e._of(1)[0]), "a full turn hits behind you and winds up")
	for kind in ["wrench", "cork"]:
		me.weapon = kind
		SkillFx.show(me, kind)
	me.weapon = "cork"
	me.moves = GameData.combat().moves.cork
	me.play_attack(0)
	me.weapon = "wrench"
	me.moves = GameData.combat().moves.wrench
	await wait(0.6)

# --- Nothing stays behind --------------------------------------------------------------------------------------

func _left() -> int: return w.find_children("*", "", true, false).filter(func(n): return n is EngineerPiece and not n.is_queued_for_deletion()).size()

func _tidy() -> void:
	_carry("turret", "spring_wall")
	for how in ["falls", "goes far away", "ends the room", "leaves"]:
		_clear()
		s.level = 20
		Net.players[2] = Net.players[1].duplicate(true)
		Net.players[2].slot = 1
		w._match_players()
		_put(2, here + Vector3(1, 0, 0))
		w.sheets[2].level = 20
		w.host_ability(2, 0, w.sheets[2].pos, 0.0, Vector3(0, 0, 3))
		w.host_ability(2, 1, w.sheets[2].pos, 0.0, Vector3(3, 0, 0))
		await wait(0.6)
		ok(e._of(2).size() == 2 and _left() == 2, "two pieces stand")
		match how:
			"falls": w.life._host_lose_hp(2, 99999.0)
			"goes far away": _put(2, here + Vector3(60, 0, 0))
			"ends the room": w.on_event("mission_clear", [0])
		if how in ["leaves"]:
			Net.players.erase(2)
			w._match_players()
		await wait(0.8)
		ok(e._of(2).is_empty() and e.pieces.is_empty() and _left() == 0, "nothing is left when somebody %s" % how)
		if how != "leaves":
			ok(w.sheets[2].ready_at[0] < w.now() + 12.1, "and the wait has begun")
			Net.players.erase(2)
			w._match_players()
	_clear()
	_use(0)
	e._of(1)[0].until = w.now() + 0.2
	await wait(0.9)
	ok(e.pieces.is_empty() and _left() == 0, "its time is up")
	_use(0)
	s.ready_at[0] = 0.0
	_use(0)
	w.host_finish(true)
	await wait(1.0)
	ok(e._built.is_empty() and _left() == 0, "nor when the mission is over")

# --- What it costs ------------------------------------------------------------------------------------------------

func _crowd() -> void:
	ok(w.sheets.size() == 6, "six Engineers")
	for i in 14: _foe(LevelPlan.toward(i * 0.45) * 6.0)
	await wait(1.0)
	var stage := Node3D.new()
	w.add_child(stage)
	EngineerPiece.warm(stage)      # as behind the iris
	stage.queue_free()
	var empty := await _cost(120)
	for id in w.sheets:
		_put(id, here + LevelPlan.toward(id) * 2.0)
		w.sheets[id].level = 30
		Net.players[id].loadout.abilities = ["turret", "spring_wall"]
		w.host_ability(id, 0, w.sheets[id].pos, 0.0, LevelPlan.toward(id) * 2.0)
		w.host_ability(id, 1, w.sheets[id].pos, 0.0, LevelPlan.toward(id + 0.5) * 3.0)
	ok(e._built.size() == 12 and e.pieces.size() == 12, "twelve pieces, never more")
	var full := await _cost(300)
	print("COST  %.2f ms a frame without, %.2f ms with twelve pieces" % [empty, full])
	ok(full - empty < 2.5, "they stay cheap")
	var nodes := 0
	for p: EngineerPiece in e.pieces.values(): nodes += p.find_children("*", "MeshInstance3D", true, false).size()
	ok(nodes <= 12 * 4, "%d meshes" % nodes)

func _cost(frames: int) -> float:
	var began := Lean.busy()      # what this program itself worked, however busy the PC is
	var first := Engine.get_physics_frames()
	for i in frames:
		await get_tree().physics_frame
	return (Lean.busy() - began) / maxi(Engine.get_physics_frames() - first, 1)

# --- Over a real line ----------------------------------------------------------------------------------------------

var _seen := {}

@rpc("any_peer", "call_remote", "reliable")
func saw(what: String, much: float) -> void: _seen[what] = much

@rpc("authority", "call_remote", "reliable")
func do(what: String) -> void:
	match what:
		"build": Net.world.local_player().aim_override = Vector3(0, 0, 3); Net.world.local_player()._use_ability(0)
		"swing": Net.submit_attack.rpc_id(1, 0, Net.world.local_player().global_position, 0.0)
		"quit": get_tree().quit()

func _net() -> void:
	var id: int = Net.players.keys().filter(func(x): return x != 1)[0]
	await until("the guest is in the world", func(): return w.sheets.has(id) and not Net.comeback.is_loading(id), 40.0)
	await wait(2.5)
	_carry("oil_post", "leap")
	s.level = 10
	do.rpc_id(id, "build")
	await until("a guest builds, and the host's rules put it there", func(): return e._of(id).size() == 1 and e.pieces.values().any(func(p): return p.owner_id == id), 6.0)
	await until("the guest sees it stand, and its button waits", func(): return _seen.get("mine", 0) == 1.0 and _seen.get("wait", 0) > 18.0, 6.0)
	_use(0, Vector3(2, 0, 2))
	await until("and what the host built", func(): return _seen.get("all", 0) == 2.0, 6.0)
	do.rpc_id(id, "swing")
	await until("a guest's wrench winds its turret up", func(): return e._of(id).any(e._is_wound), 6.0)
	await until("and the guest sees that", func(): return _seen.get("wound", 0) > 0.0, 6.0)
	e.host_greet(id)      # as for somebody who comes in later: nothing doubles
	await wait(1.0)
	ok(_seen.get("all", 0) == 2.0, "told twice, it still stands once")
	w.life._host_lose_hp(id, 99999.0)
	await until("the guest falls: gone on both sides", func(): return e._of(id).is_empty() and _seen.get("mine", 1) == 0.0, 6.0)
	ok(_seen.get("wait", 99) < 12.5, "its button waits only the rest")
	w.life._host_revive(id, 1.0)
	w.sheets[id].ready_at = [0.0, 0.0]
	await wait(0.5)
	w.host_ability(id, 0, w.sheets[id].pos, 0.0, Vector3(0, 0, 2))
	ok(e._of(id).size() == 1, "it builds once more")
	do.rpc_id(id, "quit")
	await until("the guest leaves, and nothing of it stays", func(): return not w.sheets.has(id) and e._of(id).is_empty() and _left() == e._of(1).size(), 40.0)

func _be_guest() -> void:
	Net.my_name = "Guest"
	Net.join("127.0.0.1")
	while true:
		await wait(0.2)
		if not Net.active and Net._join_timer <= 0.0: get_tree().quit()
		if Net.world == null or Net.world.local_player() == null: continue
		var all: Array = Net.world.engineer.pieces.values()
		var mine := all.filter(func(p): return p.owner_id == Net.my_id())
		saw.rpc_id(1, "all", float(all.size()))
		saw.rpc_id(1, "mine", float(mine.size()))
		saw.rpc_id(1, "wound", all.reduce(func(n, p): return maxf(n, p._wound), 0.0))
		saw.rpc_id(1, "wait", Net.world.local_player().ability_wait[0])
