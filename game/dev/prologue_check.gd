extends "res://dev/net_check.gd"
## Development only: the playable prologue. Every step can be done, skipping works at every moment, friends come and go.
##   LIMIT=400 tools/run --headless res://dev/prologue_check.tscn -- --autopilot= --port=54000 --case=solo
##   --case=skip     every step is skipped, from the book
##   --case=party    three real processes: one crashes, one comes in late, everybody helps everybody up
## Its scene has the same root name as net_check, whose guests it extends.

func _init() -> void:
	case = "solo"
	Story.forced = true

func start(extra: Array) -> int:
	var args := ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "res://dev/prologue_check.tscn", "--", "--autopilot=", "--port=%d" % Net.PORT]
	var pid := OS.create_process(OS.get_executable_path(), args + extra)
	_pids.append(pid)
	return pid

func _my_view() -> Dictionary:
	var out := super()
	out.scenes = Profile.account.scenes
	out.film = Cinema.is_on()
	out.level = int(Net.players.get(Net.my_id(), {}).get("loadout", {}).get("level", 0))
	out.prologue = Prologue.on()
	if Net.world:
		out.gold_all = Profile.data.gold
		out.stopped = Net.world.local_player().stopped if Net.world.local_player() else -1
	return out

func film() -> Cinema: return Cinema.running if Cinema.is_on() else null
func pro() -> Prologue: return Net.world.mission as Prologue if Net.world and Prologue.on() else null
func step() -> String: return pro().state.pro.step if pro() else ""
func me() -> Player: return Net.world.local_player()

func fresh() -> void:
	Profile.data = Profile.fresh("guard")
	Profile.account.characters.fill(null)
	Profile.account.characters[int(Profile.account.current)] = Profile.data
	Profile.account.scenes = []
	Profile.account.medals = {}
	Profile.data.consumables = {"oil_can": 2}

func tap(action: String) -> void:
	for on in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = on
		Input.parse_input_event(event)
		await get_tree().physics_frame
		await get_tree().physics_frame

func skip_film() -> void:
	await until("a film", func(): return film() != null, 15.0)
	await wait(0.7)
	while film():
		pro().vote.press()
		await wait(0.3)

func go(at: Vector3) -> void:
	me().global_position = PrologueSet.spot(at) + Vector3.UP * 0.1
	me().velocity = Vector3.ZERO

## Hits whatever is near until `done`.
func fight(done: Callable, limit := 40.0) -> void:
	var end := Time.get_ticks_msec() + limit * 1000.0
	while not done.call() and Time.get_ticks_msec() < end:
		var foe := Autopilot.nearest_foe()
		if foe and pro() and pro().state.pro.lost < 3:
			var to: Vector3 = (foe.global_position - me().global_position) * Vector3(1, 0, 1)
			if to.length() > 2.0:
				me().global_position += to.normalized() * minf(to.length() - 1.6, 1.0)
			await Autopilot.swing(foe)
		else:
			await wait(0.1)

func _solo() -> void:
	fresh()
	Net.host()
	await until("the lobby", func(): return scene() == "Lobby")
	var own := Loadout.clean(Profile.loadout())
	var before := [Profile.data.gold, Profile.data.xp, Profile.data.bag.size(), Profile.count("oil_can"), Profile.data.wins]
	ok(Story.prologue_due() and not Story.opening_due() and not Story.prologue_offer_due(), "somebody new begins with the prologue")
	get_tree().current_scene.start()
	await until("not the forest, but the shop", func(): return pro() != null and me() != null, 25.0)
	var clock := Time.get_ticks_msec()
	ok(Net.players[1].loadout.level == Prologue.LEVEL and Net.players[1].loadout.equip.weapon.rarity == 3, "in borrowed things")
	ok(Loadout.clean(Profile.loadout()) == own, "and one's own are untouched")
	await until("it opens with a picture", func(): return film() != null, 12.0)
	ok(film()._shots.size() == 2 and not me().controls_enabled, "two shots")
	await until("which ends by itself", func(): return film() == null, 14.0)
	await until("walk", func(): return step() == "walk" and me().controls_enabled, 3.0)
	Net.submit_consumable.rpc_id(1, "oil_can", me().global_position, Vector3.ZERO)
	for at: Vector3 in Prologue.SPRINGS:
		go(at)
		await wait(0.4)
	await until("then hit", func(): return step() == "hit", 3.0)
	await fight(func(): return step() != "hit")
	await until("then roll", func(): return step() == "roll", 3.0)
	await wait(1.5)
	if step() == "roll":
		await tap("dodge")
	await until("rolled: on to the gadgets", func(): return step() == "gadget", 9.0)
	await wait(1.5)
	await tap("ability_1")
	ok(Net.world.tally.of(1, "gadgets") >= 1, "a gadget was used")
	await fight(func(): return step() != "gadget")
	await until("then the ultimate", func(): return step() == "ult" and me().ult >= 1.0, 3.0)
	await wait(1.4)
	await tap("ultimate")
	await until("which was let go", func(): return Net.world.tally.of(1, "ults") >= 1, 3.0)
	await fight(func(): return step() != "ult")
	await until("the clock misses a beat", func(): return step() == "shield", 3.0)
	await wait(0.4)
	ok(Net.world.sheets[1].own < 1.0 and Net.world.sheets[1].hp >= Net.world.sheets[1].stats.max_hp * 0.5, "the shield is gone, health is not")
	go(Vector3(0, 0, 8.2))
	await until("back it comes, away from the blocks", func(): return step() == "friend", 11.0)
	ok(pro().state.pro.down and pro().pro_set._toys[2].key_speed < 1.0, "the little one runs down")
	go(Prologue.SPRINGS[4])
	await wait(0.5)
	ok(pro().state.pro.down, "from far away nothing happens")
	go(PrologueSet.FRIEND + Vector3(1.3, 0, 0.6))
	await until("up again", func(): return not pro().state.pro.down, 6.0)
	await until("somebody is at the clock", func(): return film() != null and step() == "stop", 6.0)
	await until("and he comes nearer", func(): return film() == null and step() == "count", 26.0)
	await until("he is there", func(): return Net.world.enemies.values().any(func(e): return e.kind == "counter"), 2.0)
	var he: Enemy = Net.world.enemies[pro().state.boss]
	ok(me().ult >= 1.0 and me().own >= me().own_max - 1.0, "with everything one has")
	for n in [1, 2, 3, 4]:
		await fight(func(): return pro() == null or pro().state.pro.lost >= n, 26.0)
		ok(pro().state.pro.lost == n, "he counts %d" % n)
		await wait(0.3)
		match n:
			1:
				var ults: float = Net.world.tally.of(1, "ults")
				await tap("ultimate")
				ok(me().ult == 0.0 and Net.world.tally.of(1, "ults") == ults, "no ultimate any more")
				await until("and his bar is whole again", func(): return he.hp >= he.max_hp - 0.5, 2.0)
			2:
				var gadgets: float = Net.world.tally.of(1, "gadgets")
				await tap("ability_1")
				await tap("ability_2")
				Net.submit_ability.rpc_id(1, 1, me().global_position, 0.0, Vector3.FORWARD)
				ok(Net.world.tally.of(1, "gadgets") == gadgets, "no gadgets")
			3:
				await wait(1.0)
				var hp := he.hp
				he.hp = he.max_hp
				for i in 4:
					await tap("attack")
				Net.submit_attack.rpc_id(1, 0, me().global_position, 0.0)
				await wait(0.5)
				ok(he.hp >= hp and me()._attack_time <= 0.0, "no weapon")
			4:
				var rolls: float = Net.world.tally.of(1, "rolls")
				await tap("dodge")
				await wait(0.2)
				ok(Net.world.tally.of(1, "rolls") == rolls and me().own < 1.0, "no roll, no shield")
				for i in 12:
					Net.world.host_hurt_player(1, 9999.0, me().global_position)
					await wait(0.05)
					Net.world.sheets[1].safe_until = 0.0
				ok(not Net.world.sheets[1].down and not Net.world.over, "and yet nobody ends here")
	await until("five", func(): return film() != null and step() == "key", 14.0)
	await until("the end", func(): return step() == "end", 32.0)
	await until("and then the wished mission", func(): return Net.world != null and not Prologue.on() and Net.phase == "mission" and me() != null, 45.0)
	print("the whole evening took %.0f s" % ((Time.get_ticks_msec() - clock) / 1000.0))
	ok(Net.players[1].loadout == own and not Net.players[1].has("real"), "in one's own things")
	ok(Net.world.mission.is_real() and Net.world.realm.plan.islands.size() > 4 and me().stopped == 0, "a real one")
	ok([Profile.data.gold, Profile.data.xp, Profile.data.bag.size(), Profile.count("oil_can"), Profile.data.wins] == before, "nothing was found, nothing used up")
	ok(Story.seen("prologue") and Story.seen("opening") and not Story.prologue_due() and Story.prologue_offer_due() == false, "it is in the book")
	ok(["move", "attack", "dodge", "gadgets", "ultimate"].all(func(a): return a in Settings.get_value("learned")), "and what was learned needs no note")

func _skip() -> void:
	fresh()
	Net.host()
	await until("the lobby", func(): return scene() == "Lobby")
	Profile.data.level = 7
	Profile.account.scenes = ["opening"]
	ok(not Story.prologue_due() and Story.prologue_offer_due(), "who played before is only asked")
	for at: String in Prologue.STEPS:
		Net.start_prologue()
		await until("%s: in the shop" % at, func(): return pro() != null and me() != null and pro()._running, 20.0)
		Net.world._clock = 5.0
		pro()._go(at)
		await wait(0.8)
		if film():
			pro().vote.press()
			await wait(0.3)
		if pro():
			pro().vote.press()
		await until("%s: skipped" % at, func(): return scene() == "Lobby" and Net.phase == "lobby", 12.0)
		ok(Net.players[1].loadout.level == 7 and Net.players[1].loadout.equip.weapon.rarity < 3, "%s: own things" % at)
	ok(not Story.prologue_offer_due(), "and not again")
	print("--- first mission, skipped at once")
	fresh()
	Net._send_loadout()
	get_tree().current_scene.start()
	await until("the shop", func(): return pro() != null and me() != null, 20.0)
	await wait(0.3)
	pro().vote.press()
	await until("straight to the forest", func(): return Net.world != null and not Prologue.on() and Net.phase == "mission" and me() != null, 25.0)
	Net.return_to_lobby()
	await until("home", func(): return scene() == "Lobby", 15.0)
	get_tree().current_scene.start()
	await until("and no second time", func(): return Net.world != null and me() != null, 25.0)
	ok(not Prologue.on(), "a mission at once")
	Net.return_to_lobby()
	await until("home again", func(): return scene() == "Lobby", 15.0)
	print("--- left in the middle, with bots")
	fresh()
	Net._send_loadout()
	Bots.add({"class": "guard", "level": 1})
	Bots.add({"class": "tinker", "level": 1})
	var bots := Bots.ids()
	get_tree().current_scene.start()
	await until("without the bots", func(): return pro() != null and me() != null and Bots.ids().is_empty(), 20.0)
	Net.return_to_lobby()
	await until("back, and they are, too", func(): return scene() == "Lobby" and Bots.ids() == bots and bots.size() == 2, 15.0)
	ok(not Net.players[1].has("real") and not Story.prologue_due(), "and nobody is asked twice")

func guests() -> Array: return Net.players.keys().filter(func(id): return id != 1)
func all_see(test: Callable) -> bool: return guests().size() > 0 and guests().all(func(id): return views.has(id) and test.call(views[id]))
func say(id: int, what: String, data := []) -> void: order.rpc_id(id, what, data)

func _party() -> void:
	fresh()
	Net.host()
	await until("the lobby", func(): return scene() == "Lobby")
	var one := start(["--role=guest", "--token=" + "1".repeat(32)])
	start(["--role=guest", "--token=" + "2".repeat(32)])
	await until("two friends", func(): return Net.players.size() == 3 and all_see(func(v): return v.get("scene") == "Lobby"), 40.0)
	get_tree().current_scene.start()
	await until("three in the shop, all in borrowed things", func(): return pro() != null and all_see(func(v): return v.prologue and v.level == Prologue.LEVEL and v.get("pos") != null), 40.0)
	await until("everybody sees the picture", func(): return film() != null and all_see(func(v): return v.film), 15.0)
	await wait(0.8)
	pro().vote.press()
	await wait(0.5)
	ok(film() != null and pro() != null, "one of three skips nothing")
	pro().vote.host_heard(guests()[0], pro().vote.now.n, SkipVote.Say.YES)
	await until("two do", func(): return step() == "walk", 5.0)
	await wait(0.8)
	pro().vote.press()
	await wait(0.6)
	ok(pro() != null and not pro()._left, "nor the whole evening")
	pro().vote.press()
	say(guests()[0], "go", [PrologueSet.spot(Prologue.SPRINGS[0])])
	say(guests()[1], "go", [PrologueSet.spot(Prologue.SPRINGS[1])])
	await until("friends pick up springs", func(): return pro().state.pro.springs.size() == 2, 5.0)

	print("--- one crashes")
	crash(one)
	for i in [2, 3, 4]:
		go(Prologue.SPRINGS[i])
		await wait(0.4)
	await until("it goes on", func(): return step() == "hit", 4.0)
	await until("gone", func(): return Net.players.size() == 2, 45.0)
	views.clear()
	one = start(["--role=guest", "--token=" + "1".repeat(32)])
	await until("and back in the middle", func(): return Net.players.size() == 3 and all_see(func(v): return v.prologue and v.level == Prologue.LEVEL and v.get("pos") != null), 40.0)
	print("--- somebody new comes in")
	start(["--role=guest", "--token=" + "3".repeat(32)])
	await until("is let in and dressed up", func(): return Net.players.size() == 4 and all_see(func(v): return v.prologue and v.level == Prologue.LEVEL and v.get("pos") != null), 40.0)
	await wait(1.0)
	pro()._go("roll")
	await wait(1.6)
	await tap("dodge")
	await wait(3.0)
	ok(step() == "roll" and 1 in pro().state.pro.did, "it waits for those who haven't")
	for id in guests():
		say(id, "press", ["dodge"])
	await wait(0.3)
	for id in guests():
		say(id, "release", ["dodge"])
	await until("everybody rolled", func(): return step() == "gadget", 12.0)

	print("--- up with each other")
	for foe: Enemy in Net.world.enemies.values():
		foe.gone = true
	pro()._later.clear()
	pro()._go("friend")
	for turn in 2:
		await until("half of them run down", func(): return Net.world.sheets.values().filter(func(s): return s.down).size() == 2, 8.0)
		var fallen: Array = Net.world.sheets.keys().filter(func(id): return Net.world.sheets[id].down)
		var up: Array = Net.world.sheets.keys().filter(func(id): return not Net.world.sheets[id].down)
		await until("they see it, too", func(): return guests().all(func(id): return views[id].down == (id in fallen)), 3.0)
		for i in 2:
			var to: Vector3 = Net.world.sheets[fallen[i]].pos + Vector3(1.0, 0.1, 0)
			if up[i] == 1:
				me().global_position = to
			else:
				say(up[i], "go", [to])
		await until("wound up again", func(): return fallen.all(func(id): return not Net.world.sheets[id].down), 10.0)
	await until("then he comes", func(): return step() == "stop" and film() != null and all_see(func(v): return v.film), 8.0)
	await wait(0.8)
	pro().vote.press()
	for id in guests():
		pro().vote.host_heard(id, pro().vote.now.n, SkipVote.Say.YES)
	await until("he counts", func(): return step() == "count" and pro().state.boss != -1, 6.0)
	pro()._age = 99.0
	await until("one, for everybody", func(): return all_see(func(v): return v.get("stopped") == 1 and v.ult == 0.0), 4.0)
	print("--- a crash while he counts")
	crash(one)
	for n in 3:
		await wait(1.0)
		pro()._age = 99.0
	await until("four", func(): return pro().state.pro.lost == 4, 4.0)
	pro()._age = 99.0
	await until("the last pictures", func(): return step() == "key" and film() != null, 4.0)
	await until("everybody comes to the forest", func(): return Net.world != null and not Prologue.on() and Net.phase == "mission" and guests().size() == 2 and all_see(func(v): return not v.prologue and v.get("pos") != null and v.get("scene") == "World"), 90.0)
	ok(all_see(func(v): return v.level == 1 and v.stopped == 0), "with their own things")
	ok(all_see(func(v): return "prologue" in v.scenes and v.gold_all == Profile.fresh("guard").gold), "it is in their books, and nobody got richer")
