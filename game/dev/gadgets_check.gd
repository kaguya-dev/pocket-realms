extends Node
## Development only: the six gadgets, each with every step and both last choices, alone and with two guests
## in processes of their own.
##   LIMIT=110 tools/run --headless res://dev/gadgets_check.tscn -- --autopilot=none --port=41500 [--alone]

const CROWD := 90000.0

var failures := 0
var w: Node
var me: Player
var s: Dictionary
var here := Vector3.ZERO
var seen := {}               ## what the host's PC was told: event -> how often

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func until(test: Callable, limit := 20.0) -> bool:
	var end := Time.get_ticks_msec() + limit * 1000
	while not test.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	return test.call()

func arg(name: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name): return a.get_slice("=", 1)
	return ""

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("guard", "Mabel")
	Profile.data.level = 30
	if arg("role") != "":
		_guest(arg("role"))
		return
	_words()
	Net.host()
	await wait(0.6)
	if not "--alone" in OS.get_cmdline_user_args():
		for role in ["leaper", "bomber"]:
			OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), scene_file_path, "--", "--autopilot=none", "--port=%d" % Net.PORT, "--role=" + role])
		ok(await until(func(): return Net.players.size() == 3), "two guests came")
	var many := Net.players.size()
	Net.start_mission(1)
	await until(func(): return Net.world and Net.world.players.size() == many and Net.world.local_player())
	await wait(2.0)
	w = Net.world
	w.mission.set_physics_process(false)
	w.mission.set_process(false)
	clear()
	me = w.local_player()
	s = w.sheets[1]
	here = _open_place(s.pos)
	if many == 1:
		await _whirl()
		await _leap()
		await _bomb()
		await _music_box()
		await _overwind()
		await _bubble()
	else:
		await _together()
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

func _words() -> void:
	var stats := Stats.compute(Loadout.clean(Profile.loadout()))
	for language in ["en", "pt_BR"]:
		TranslationServer.set_locale(language)
		var raw := []
		for id in GameData.abilities():
			for pick in 2:
				for step in 4:
					raw.append(Gadgets.about(id, "short", step, pick, stats))
					raw.append(Gadgets.about(id, "text", step, pick, stats))
				for i in 3:
					raw.append_array(Gadgets.step_words(id, i, pick, stats))
		ok(raw.all(func(t): return t != "" and not "{" in t and not " 0 " in t), "%s: every text has its numbers" % language)
	TranslationServer.set_locale("en")

## The islands are different every time: a place with nothing in the way as far as the checks reach.
func _open_place(from: Vector3) -> Vector3:
	var space := me.get_world_3d().direct_space_state
	var hits := func(a: Vector3, b: Vector3) -> bool: return not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()
	var best := from
	var most := -1
	for i in 200:
		var at := from + LevelPlan.toward(i * 2.4) * sqrt(i) * 0.8
		if not hits.call(at + Vector3.UP, at + Vector3.DOWN):
			continue
		var free := 0
		for way: Vector3 in [Vector3(0, 0, 8), Vector3(0, 0, -7.5), Vector3(5.5, 0, 0), Vector3(-6.5, 0, 0), Vector3(4.6, 0, 3), Vector3(1, 0, 7), Vector3(-1, 0, 7)]:
			if hits.call(at + way + Vector3.UP, at + way + Vector3.DOWN) and hits.call(at + way * 0.5 + Vector3.UP, at + way * 0.5 + Vector3.DOWN) and not hits.call(at + Vector3.UP * 0.4, at + way + Vector3.UP * 0.4):
				free += 1
		if free > most:
			most = free
			best = at
	print("a place with %d of 7 ways free" % most)
	return Vector3(best.x, from.y, best.z)

func clear() -> void:
	for e: Enemy in w.enemies.values():
		w._remove_enemy(e.id)

## One that stands there, keeps what is done to it and does nothing.
func foe(offset: Vector3, kind := "minion") -> Enemy:
	var e: Enemy = w.spawn_enemy(kind, here + offset)
	e.hp = CROWD
	e.max_hp = CROWD
	e._rest = 999.0
	e._stun = 99.0
	return e

func lost(e: Enemy) -> float: return CROWD - e.hp

## A gadget in the first slot with so many steps, ready.
func give(gadget: String, step: int, pick := 0) -> void:
	clear()
	await wait(0.3)
	Net.players[1].loadout.abilities = [gadget, "bubble" if gadget != "bubble" else "whirl"]
	Net.players[1].loadout.gadgets[gadget] = step
	Net.players[1].loadout.picks[gadget] = pick
	me.abilities = Net.players[1].loadout.abilities.duplicate()
	for i in 2:
		me.ability_wait[i] = 0.0
		me.again[i] = 0.0
		s.ready_at[i] = 0.0
	w.gadgets._shut(1)
	w.combos._moves = []
	s.perk.wound = {}
	s.perk.slack = 0.0
	s.overwind_until = 0.0
	s.shield = 0.0
	s.hp = s.stats.max_hp
	s.stats.crit = 0.0
	s.stats.lifesteal = 0.0
	me.global_position = here
	me.velocity = Vector3.ZERO
	s.pos = here
	s.state = Player.State.IDLE
	await wait(0.25)

func use(aim := Vector3(0, 0, 3)) -> void:
	w.host_ability(1, 0, s.pos, 0.0, aim)

func near(value: float, want: float, part := 0.13) -> bool: return absf(value - want) <= want * part

func might() -> float: return Gadgets.power(s.stats)

func bolt(offset: Vector3, dir: Vector3) -> Shot:
	w.spawn_shot({"from": here + offset + Vector3.UP * 0.9, "dir": dir, "speed": 5.0, "life": 3.0, "radius": 0.4, "damage": 5.0, "team": "foe", "owner": 0, "look": "spark_ball"})
	return w._shots.values().back()

# --- Alone ----------------------------------------------------------------------------

func _whirl() -> void:
	await give("whirl", 0)
	var small := foe(Vector3(0, 0, 4.0))
	var brute := foe(Vector3(4.0, 0, 0), "warrior")
	var far := foe(Vector3(-6.2, 0, 0))
	await wait(0.2)
	var shot := bolt(Vector3(0, 0, -3.2), Vector3(0, 0, 1))
	await wait(0.05)
	use()
	await wait(0.9)
	ok(Gadgets._flat(small.global_position - here).length() < 2.6, "Whirl gathers a small enemy (now %.1f m)" % Gadgets._flat(small.global_position - here).length())
	ok(Gadgets._flat(brute.global_position - here).length() > 3.2, "not a big one")
	ok(Gadgets._flat(far.global_position - here).length() > 5.5, "nor one too far away")
	ok(lost(small) > 0.0 and lost(small) < 27.0 * might() * 1.15, "and its blows add up to %d" % lost(small))
	ok(not is_instance_valid(shot) or not w._shots.values().has(shot), "bolts are turned away")
	ok(s.hp == s.stats.max_hp, "before they hurt")
	var before := lost(small)
	use()
	await wait(0.7)
	ok(lost(small) == before, "it has to recharge")
	await give("whirl", 1)
	small = foe(Vector3(0, 0, -7.0))
	await wait(0.2)
	bolt(Vector3(0, 0, -3.0), Vector3(0, 0, 1))
	use()
	await wait(1.0)
	ok(near(lost(small), 24.0 * might()), "Return to Sender: a bolt flies back for %d" % lost(small))
	await give("whirl", 2)
	small = foe(Vector3(0, 0, 5.8))
	await wait(0.2)
	use()
	await wait(0.9)
	ok(Gadgets._flat(small.global_position - here).length() < 4.6, "Long Ribbon reaches farther (now %.1f m)" % Gadgets._flat(small.global_position - here).length())
	await give("whirl", 3)
	small = foe(Vector3(0, 0, 2.2))
	small._stun = 0.0
	await wait(0.1)
	use()
	await wait(0.75)
	ok(small._stun > 0.3 and Gadgets._flat(small.global_position - here).length() > 2.0, "Big Finish throws and stuns")
	var n := Gadgets.numbers("whirl", 3, 0)
	ok(near(lost(small), (2.0 * n.damage + n["throw"]) * might()), "for %d in all" % lost(small))
	await give("whirl", 3, 1)
	small = foe(Vector3(0, 0, 2.0))
	await wait(0.1)
	use()
	await wait(1.4)
	ok(near(lost(small), 48.0 * might()), "Twice Around hits six times: %d" % lost(small))

func _leap() -> void:
	await give("leap", 0)
	var small := foe(Vector3(0, 0, 2.0))
	small._stun = 0.0
	await wait(0.1)
	use(Vector3(0, 0, 0.5))
	await wait(0.7)
	ok(near(lost(small), 36.0 * might()) and small._stun > 0.5, "Spring Leap lands for %d and stuns" % lost(small))
	ok(s.perk.get("open", {}).is_empty(), "no second leap without the step")
	await give("leap", 0)
	me._use_ability(0)
	ok(me._leap.length() * Player.LEAP_TIME < 6.05, "it goes 6 m at most")
	await wait(0.8)
	await give("leap", 1)
	ok(me._leap_way(Vector3(0, 0, 20)).length() > 7.9, "Long Spring: 8 m")
	await give("leap", 2)
	small = foe(Vector3(0, 0, 2.0))
	small._stun = 0.0
	use(Vector3.ZERO)
	await wait(0.75)
	ok(small._stun > 1.5, "Star-Struck stuns longer")
	await give("leap", 3)
	small = foe(Vector3(0, 0, 2.0))
	use(Vector3.ZERO)
	await wait(0.8)
	ok(me.again[0] > 2.0, "Boing Again: a hit opens a second leap")
	var before := lost(small)
	small.global_position = here + Vector3(0, 0, 2.0)
	use(Vector3.ZERO)
	await wait(0.8)
	ok(lost(small) > before * 1.7 and me.again[0] <= 0.0, "it lands, too, and there is no third")
	before = lost(small)
	use(Vector3.ZERO)
	await wait(0.8)
	ok(lost(small) == before, "really not")
	await give("leap", 3)
	use(Vector3.ZERO)
	await wait(0.8)
	ok(me.again[0] <= 0.0, "a leap that hits nobody opens nothing")
	await give("leap", 3, 1)
	use(Vector3.ZERO)
	await wait(0.6)
	ok(w.gadgets._traps.size() == 1 and get_tree().get_nodes_in_group("gadget_traps").size() == 1, "Left-behind Spring lies there")
	small = foe(Vector3(0, 0, 0.6))
	await wait(0.4)
	ok(near(lost(small), 45.0 * might()) and w.gadgets._traps.is_empty(), "and jumps for %d" % lost(small))
	ok(await until(func(): return get_tree().get_nodes_in_group("gadget_traps").is_empty(), 2.0), "and is gone")

func _bomb() -> void:
	await give("bomb", 0)
	var small := foe(Vector3(0, 0, 3.0))
	await wait(0.1)
	use()
	await wait(0.9)
	ok(near(lost(small), 50.0 * might()) and w.gadgets.bombs.is_empty(), "a bomb that hits bursts at once: %d" % lost(small))
	await give("bomb", 0)
	small = foe(Vector3(0, 0, 5.6))
	await wait(0.1)
	use(Vector3(0, 0, 2.5))
	await wait(0.95)
	var bomb: GadgetBomb = w.gadgets.bombs.values().front() if w.gadgets.bombs else null
	ok(bomb != null and bomb.is_lying() and lost(small) == 0.0, "a bomb that misses lies there ticking")
	if bomb:
		ok(is_instance_valid(bomb._sign) and is_instance_valid(bomb._mark), "with a sign that says: kick me")
		me.global_position = here + Vector3(0, 0, 1.6)
		w.host_player_state(1, here + Vector3(0, 0, 1.6), 0.0, Player.State.RUN)
		me.set_physics_process(false)
		await wait(0.6)
		me.set_physics_process(true)
		ok(near(lost(small), 70.0 * might()), "a kick rolls it into the enemy, 40%% stronger: %d" % lost(small))
	await give("bomb", 0)
	small = foe(Vector3(0, 0, 5.0))
	use(Vector3(0, 0, 2.0))
	await wait(3.0)
	ok(near(lost(small), 50.0 * might()) and w.gadgets.bombs.is_empty(), "left alone it bursts by itself: %d" % lost(small))
	await give("bomb", 1)
	small = foe(Vector3(0, 0, 7.0))
	use(Vector3(0, 0, 2.0))
	await wait(1.9)
	ok(near(lost(small), 50.0 * might()), "Little Legs run to the enemy: %d" % lost(small))
	await give("bomb", 2)
	use(Vector3(0, 0, 2.5))
	await wait(0.9)
	var wait_left: float = s.ready_at[0]
	w.host_player_state(1, here + Vector3(0, 0, 1.6), 0.0, Player.State.RUN)
	await wait(0.1)
	ok(s.ready_at[0] < wait_left - 1.4, "Hot Potato: the kicker's gadgets are ready sooner")
	await wait(2.5)
	await give("bomb", 3)
	small = foe(Vector3(0, 0, 3.0))
	use()
	await wait(1.6)
	ok(lost(small) > 63.0 * might(), "Confetti hits again: %d" % lost(small))
	await give("bomb", 3, 1)
	small = foe(Vector3(0, 0, 3.0))
	var beside := foe(Vector3(4.4, 0, 3.0))
	use()
	await wait(0.9)
	ok(near(lost(small), 66.0 * might()) and lost(beside) > 0.0, "Big Bang: %d, and wider" % lost(small))

func _music_box() -> void:
	await give("music_box", 0)
	s.hp = 40.0
	use()
	await wait(3.3)
	ok(s.hp > 40.0 + 8.0 * 2.5 and s.hp < 40.0 + 8.0 * might() * 3.6, "Music Box heals a little: %d in 3 beats" % (s.hp - 40.0))
	var off := 1.0
	var on := 1.0
	for i in 60:
		await get_tree().physics_frame
		var d: float = w.gadgets.dealt(1)
		off = minf(off, d)
		on = maxf(on, d)
	ok(off == 1.0 and is_equal_approx(on, 1.35), "blows on the beat hit 35% harder, others don't")
	s.pos = here + Vector3(9, 0, 0)
	me.global_position = s.pos
	ok(w.gadgets.dealt(1) == 1.0, "outside of the circle nothing happens")
	await wait(3.6)
	ok(w.gadgets._boxes.is_empty(), "after six beats it is over")
	await give("music_box", 1)
	var small := foe(Vector3(0, 0, 3.0))
	small._stun = 0.0
	use()
	var tripped := await until(func(): return small._stun > 0.3, 1.5)
	ok(tripped, "Trip-Up: a beat makes it stumble")
	await wait(6.5)
	await give("music_box", 2)
	use()
	var ready: float = s.ready_at[0]
	for i in 200:
		await get_tree().physics_frame
		w.gadgets.dealt(1)
	ok(s.ready_at[0] < ready - 1.1 and s.ready_at[0] > ready - 2.5, "Catchy Tune winds the gadgets, once a beat (%.1f s)" % (ready - s.ready_at[0]))
	await wait(4.0)
	await give("music_box", 3)
	s.hp = 1.0
	use()
	await wait(8.6)
	ok(w.gadgets._boxes.size() == 1, "Encore plays on")
	await wait(1.6)
	await give("music_box", 3, 1)
	small = foe(Vector3(0, 0, 3.0))
	use()
	await wait(6.4)
	ok(near(lost(small), 65.0 * might()), "Grand Chord: %d at the end" % lost(small))
	await wait(0.5)

func _overwind() -> void:
	await give("overwind", 0)
	use()
	await wait(0.3)
	ok(w._haste(s) > 1.4 and me.buffs & Player.OVERWIND, "Overwind speeds you up")
	await wait(6.3)
	ok(get_tree().get_nodes_in_group("gadget_springs").any(func(n): return is_instance_valid(n._sign)), "a sign says when to roll")
	await wait(0.7)
	ok(w.gadgets.is_slack(s) and w._haste(s) < 0.75 and me.buffs & Player.SLACK, "then the spring is slack")
	await wait(1.6)
	ok(not w.gadgets.is_slack(s) and not me.buffs & Player.SLACK, "for a moment")
	await give("overwind", 0)
	use()
	await wait(6.4)
	w.host_player_state(1, s.pos, 0.0, Player.State.DODGE)
	await wait(0.2)
	w.host_player_state(1, s.pos, 0.0, Player.State.IDLE)
	await wait(0.7)
	ok(not w.gadgets.is_slack(s) and w._haste(s) > 0.95, "a roll in the last second: no slack")
	await give("overwind", 0)
	use()
	await wait(2.0)
	w.host_player_state(1, s.pos, 0.0, Player.State.DODGE)
	await wait(0.2)
	w.host_player_state(1, s.pos, 0.0, Player.State.IDLE)
	await wait(5.2)
	ok(w.gadgets.is_slack(s), "one that comes too early doesn't count")
	await give("overwind", 1)
	use()
	var end: float = s.overwind_until
	for i in 6:
		var weak := foe(Vector3(0, 0, 2.0))
		w.host_strike(weak, CROWD * 9.0, 1, Vector3.ZERO, false)
	ok(near(s.overwind_until - end, 3.0, 0.02), "Keep It Going: beaten enemies add time, 3 s at most")
	await give("overwind", 2)
	s.ready_at[1] = w.now() + 10.0
	use()
	ok(s.ready_at[1] < w.now() + 6.1, "Contagious: the other gadget is ready sooner")
	await give("overwind", 3)
	var small := foe(Vector3(0, 0, 2.0))
	use()
	await wait(7.3)
	ok(near(lost(small), 60.0 * might()), "Snap! %d at the end" % lost(small))
	await give("overwind", 3, 1)
	use()
	await wait(7.3)
	ok(s.shield > 25.0 and not w.gadgets.is_slack(s), "Well Oiled: a shield of %d, never slack" % s.shield)

func _bubble() -> void:
	await give("bubble", 0)
	var small := foe(Vector3(0, 0, 2.5))
	use()
	await wait(0.2)
	ok(near(s.shield, 38.0 * might(), 0.02) and me.again[0] > 5.0, "Soap Bubble: a shield of %d, and it may be popped" % s.shield)
	use()
	await wait(0.4)
	ok(s.shield <= 0.0 and near(lost(small), 26.0 * might()) and Gadgets._flat(small.global_position - here).length() > 3.2, "popped: %d and a push" % lost(small))
	ok(me.again[0] <= 0.0, "once")
	await give("bubble", 0)
	use()
	await wait(6.5)
	ok(s.shield > 20.0 and me.again[0] <= 0.0, "whoever doesn't pop it keeps the shield")
	await wait(4.0)
	ok(s.shield <= 0.0 and not me._bubble.visible, "but not for good: after %d s it goes" % Gadgets.SHIELD_STAYS)
	await give("bubble", 0)
	use()
	await wait(0.2)
	s.shield = 0.0
	await wait(0.2)
	ok(me.again[0] <= 0.0, "a bubble that broke can't be popped")
	await give("bubble", 1)
	use()
	await wait(0.2)
	use()
	await wait(0.7)
	small = foe(Vector3(0, 0, 1.5))
	small._stun = 0.0
	ok(await until(func(): return small._stun > 0.5, 1.0), "Soapy Floor: it slips")
	await wait(0.4)
	await give("bubble", 2)
	use()
	var ready: float = s.ready_at[0]
	await wait(0.2)
	use()
	ok(near(ready - s.ready_at[0], 4.0, 0.02), "Fresh Soap: the next one comes sooner")
	await give("bubble", 3, 1)
	use()
	await wait(0.2)
	use()
	ok(near(s.shield, 38.0 * 0.6 * might(), 0.03), "Bubble in a Bubble: %d stays" % s.shield)
	await give("bubble", 0)
	use()
	w._throw_bomb(1, here, Vector3(0, 0, 2.0), 0.0, 0.1)
	w.gadgets._throw(1, Gadgets.numbers("bomb", 0, 0), 1.0, here, Vector3(0, 0, 2.0))
	await wait(1.0)
	use()
	await wait(0.1)
	ok(w.gadgets.bombs.values().any(func(b): return b._speed.length() > 5.0), "a pop rolls a bomb on")
	await wait(2.0)

# --- With friends -----------------------------------------------------------------------

func _together() -> void:
	var ids: Array = w.players.keys().filter(func(i): return i != 1)
	var by := {}
	for id in ids:
		by[Net.players[id].loadout.abilities[0]] = id
	ok(by.has("leap") and by.has("bomb"), "the guests brought their gadgets")
	var leaper: int = by.leap
	var bomber: int = by.bomb
	var crowd := func():
		clear()
		here = w.sheets[leaper].pos
		foe(Vector3(0, 0, 2.0))
	crowd.call()
	var end: float = w.now() + 60.0
	var done := {}
	var kinds := {}
	while w.now() < end and done.size() < 7:
		await get_tree().physics_frame
		for id in ids:
			if not w.sheets.has(id):
				continue
			w.sheets[id].hp = w.sheets[id].stats.max_hp
		var a: Dictionary = w.sheets.get(leaper, {})
		var b: Dictionary = w.sheets.get(bomber, {})
		if a.is_empty() or b.is_empty():
			break
		var open: Dictionary = a.perk.get("open", {})
		if not open.is_empty():
			kinds[open.gadget] = true
		if kinds.has("leap") and w.tally.of(leaper, "gadgets") >= 1: done["a guest may leap again"] = true
		if kinds.has("bubble"): done["a guest's bubble may be popped"] = true
		if b.perk.get("wound", {}).get("soft", false): done["a guest rolled in the last second"] = true
		for bomb: GadgetBomb in w.gadgets.bombs.values():
			if bomb._kicks > 0: done["a guest kicked a bomb on"] = true
		if w.players[leaper].shield > 0.5 and w.sheets[1].shield > 0.5: done["a guest's bubble covers the host"] = true
		if b.perk.get("combos", 0) > 0 or a.perk.get("combos", 0) > 0: done["two gadgets mixed"] = true
		if w.enemies.values().any(func(e): return lost(e) > 0.0): done["guests' gadgets hurt"] = true
		if w.enemies.is_empty(): crowd.call()
		if Engine.get_physics_frames() % 60 == 0:      # the leaper gets about
			for e: Enemy in w.enemies.values():
				e.global_position = a.pos + Vector3(0, 0, 1.6)
			me.global_position = a.pos + Vector3(2.0, 0, 0)
	for what in ["a guest may leap again", "a guest's bubble may be popped", "a guest rolled in the last second", "a guest kicked a bomb on", "a guest's bubble covers the host", "two gadgets mixed", "guests' gadgets hurt"]:
		ok(done.has(what), what)
	clear()
	if not (w.sheets.has(leaper) and w.sheets.has(bomber)):
		ok(false, "the guests stayed")
		return
	# The host's friend sees an open move and what to press.
	me.abilities = ["whirl", "bubble"]
	me.ability_wait[0] = 0.0
	me.ability_wait[1] = 0.0
	w.combos.show_open(leaper, "bomb", me.global_position, true, 4.0)
	ok(w.combos.offered(0) == "fire_whirl", "a friend's bomb offers a Fire Whirl")
	for recipe in ["fire_whirl", "bubble_burst", "boom_box", "twin_tornado", "dance_party", "soap_trap", "double_drop"]:
		var of: Array = Combos.recipes()[recipe].of
		var had: int = w.sheets[leaper].perk.get("combos", 0)
		w.combos._moves = []
		w.combos._again = {}
		w.combos.host_note(1, of[0], me.global_position)
		w.combos.host_note(leaper, of[1], me.global_position)
		ok(w.sheets[leaper].perk.get("combos", 0) == had + 1, "%s mixes" % recipe)
		await wait(0.2)
	# A guest with Chain Pop makes the host's bubble push as well, and the host keeps the shield.
	w.sheets[1].shield = 30.0
	w.sheets[leaper].shield = 30.0
	w.sheets[1].pos = w.sheets[leaper].pos + Vector3(3, 0, 0)
	here = w.sheets[1].pos
	var beside := foe(Vector3(3.0, 0, 0))
	w.gadgets._pop(leaper, 1, Gadgets.numbers("bubble", 3, 0), 1.0)
	ok(lost(beside) > 0.0 and w.sheets[1].shield == 30.0, "Chain Pop: a friend's bubble pushes, too, and stays")
	await wait(1.0)

## Plays on its own, with the same calls a finger or a key makes.
func _guest(role: String) -> void:
	var kits := {"leaper": ["leap", "bubble"], "bomber": ["bomb", "overwind"]}
	Profile.data.name = role
	Profile.data.gadgets = {"leap": 3, "bubble": 3, "bomb": 2, "overwind": 1}
	Profile.data.builds[0].abilities = kits[role]
	Net.join("127.0.0.1")
	if not await until(func(): return Net.world and Net.world.local_player(), 40.0):
		print("FAIL  %s never got in" % role)
		get_tree().quit(1)
		return
	await wait(2.0)
	w = Net.world
	me = w.local_player()
	var signs := {}
	var end := Time.get_ticks_msec() + 75000
	var turn := 1.0
	while Time.get_ticks_msec() < end and is_instance_valid(me) and me.is_inside_tree():
		await get_tree().process_frame
		if me.ability_wait.max() > 0.0:
			turn = 1.0 if int(Time.get_ticks_msec() / 4000) % 2 else -1.0
		me.aim_override = Vector3(0, 0, 2.6 * turn)
		if role == "leaper":
			for slot in 2:
				if me.again[slot] > 0.0:
					signs[me.abilities[slot]] = true
				if me.ability_wait[slot] <= 0.0 or me.again[slot] > 0.0 and me.again[slot] < 2.6:
					me._use_ability(slot)
		else:
			for bomb: GadgetBomb in w.gadgets.bombs.values():
				if bomb.is_lying() and is_instance_valid(bomb._sign):
					signs.kick = true
			for spring in get_tree().get_nodes_in_group("gadget_springs"):
				if spring._sign and me.state != Player.State.DODGE:
					signs.roll = true
					Autopilot.tap("dodge")
			var lying: Array = w.gadgets.bombs.values().filter(func(b): return b.is_lying())
			if lying:
				var way := Gadgets._flat(lying[0].global_position - me.global_position)
				var local := way.normalized().rotated(Vector3.UP, -GameCamera.YAW)
				Autopilot._steer(local.x, local.z)
			else:
				Autopilot._steer(0, 0)
			for slot in 2:
				if me.ability_wait[slot] <= 0.0:
					me._use_ability(slot)
	var want: Array = ["leap", "bubble"] if role == "leaper" else ["kick", "roll"]
	print("%s  the %s saw the signs %s" % ["PASS" if want.all(func(k): return signs.has(k)) else "FAIL", role, signs.keys()])
	get_tree().quit()
