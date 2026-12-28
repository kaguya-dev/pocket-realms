extends "res://dev/net_check.gd"
## Development only: scenes and Snatchet's tricks with a friend, who crashes and comes back. Real processes.
## Its scene has the same root name as net_check, whose guests it extends.
##   LIMIT=170 tools/run --headless res://dev/story_party_check.tscn -- --autopilot= --port=43200

func _init() -> void:
	case = "story"
	Story.forced = true

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scenes="):
			Profile.account.scenes = Array(arg.get_slice("=", 1).split(","))
	super()

func start(extra: Array) -> int:
	var args := ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "res://dev/story_party_check.tscn", "--", "--autopilot=", "--port=%d" % Net.PORT]
	var pid := OS.create_process(OS.get_executable_path(), args + extra)
	_pids.append(pid)
	return pid

func _my_view() -> Dictionary:
	var out := super()
	out.scenes = Profile.account.scenes
	out.film = Cinema.is_on()
	if Net.world:
		out.on = Net.world.mission.scenes.on
		out.hang = Net.world.mission.rival._hang if Net.world.mission.rival._bridge else -1.0
		out.note = Net.world.mission.rival._note != null
		out.boss_bar = Net.world.hud._boss.active
	return out

func film() -> Cinema: return Cinema.running if Cinema.is_on() else null

func both_skip() -> void:
	var vote: SkipVote = Net.world.mission.vote
	vote.press()
	vote.host_heard(guest(), vote.now.n, SkipVote.Say.YES)

func guest() -> int: return views.keys().filter(func(id): return Net.players.has(id)).back() if views.keys().any(func(id): return Net.players.has(id)) else 0

func see_now() -> Dictionary: return views.get(guest(), {})

func bring(scenes: Array) -> int:
	return start(["--role=guest", "--scenes=" + ",".join(scenes)])

func _begin(wish: Dictionary) -> void:
	Mission.wanted = wish
	get_tree().current_scene.start()
	await until("a mission of two", func(): return Net.world != null and Net.world.mission._running and see_now().get("scene") == "World" and see_now().get("awake", false), 40.0)
	for id in Net.world.sheets:
		Net.world.sheets[id].safe_until = 1e9

## Puts the whole party somewhere.
func gather(spot: Vector3) -> void:
	Net.world.local_player().global_position = spot + Vector3.UP * 0.1
	order.rpc_id(guest(), "go", [spot + Vector3(0.8, 0.1, 0)])

func beat(island: int) -> void:
	var m: Mission = Net.world.mission
	gather(m._goal(island))
	await until("island %d: a fight" % island, func(): return m.state.fight == island, 25.0)
	var end := Time.get_ticks_msec() + 45000
	while m.state.fight != -1 and Time.get_ticks_msec() < end:
		for foe: Enemy in Net.world.enemies.values():
			if not foe.is_dead():
				foe._host_die()
		await wait(0.1)

func _story() -> void:
	Profile.account.scenes = Story.pages().filter(func(p): return not p.begins_with("duel")) + ["prologue"]      # the host knows it all
	Autopilot.boss_id = "boss"        # only a great boss has a story
	await _open()
	var pid := bring(["opening"])
	await until("a friend joins", func(): return views.size() == 1 and Net.players.size() == 2, 30.0)
	await _begin({"rival": "bridge", "rival_at": 1, "lock": "chest"})
	var m: Mission = Net.world.mission
	await until("who tells what they have seen", func(): return m.scenes._others.has(guest()) and m.scenes._others[guest()] == ["opening"], 5.0)

	print("--- the bridge")
	await beat(1)
	await until("he cuts it", func(): return m.state.rival.gate >= 0, 10.0)
	await until("the friend sees it hang", func(): return see_now().get("hang", 0.0) > Rival.DROP - 0.05, 6.0)
	crash(pid)
	await until("the friend is gone", func(): return Net.players.size() == 1, 45.0)
	views.clear()
	pid = bring(["opening"])
	await until("back, and the bridge still hangs", func(): return see_now().get("hang", 0.0) > Rival.DROP - 0.05, 30.0)
	gather(m.state.rival.crank)
	await until("two at the crank are faster", func(): return m.state.rival.gate < 0, 3.6)
	await until("whole again for both", func(): return absf(see_now().get("hang", 9.0)) < 0.02, 5.0)

	print("--- before the boss")
	for id in Net.world.sheets:
		Net.world.sheets[id].safe_until = 1e9
	m.state.next = m.plan.arena
	m.state.closed = []
	m._send()
	gather(m._goal(m.plan.arena))
	await until("new to one of two: it plays for both", func(): return m.scenes.on == "before_forest" and film() != null and see_now().get("film", false), 25.0)
	await wait(1.2)
	ok(not see_now().awake and m.state.boss == -1, "both wait")
	m.vote.host_heard(guest(), m.vote.now.n, SkipVote.Say.YES)
	await wait(0.4)
	ok(see_now().film and film() != null, "the friend alone can't skip it")
	ok("before_forest" in see_now().scenes, "in the friend's book, too")
	crash(pid)
	pid = bring(["opening"])
	views.clear()
	await until("the friend comes back while it still plays, or the boss just comes", func(): return see_now().get("scene") == "World" and see_now().get("pos") != null, 30.0)
	if film() and m.scenes.on != "":
		both_skip()
	await until("the boss comes for both", func(): return m.scenes.on == "" and m.state.boss != -1 and see_now().state.boss == m.state.boss, 8.0)
	m.films.host_skip()
	await until("both can fight", func(): return not m.films.holding() and film() == null and not see_now().film and see_now().awake, 8.0)
	for id in Net.world.sheets:
		Net.world.sheets[id].safe_until = 1e9
	Net.world.enemies[m.state.boss]._host_die()
	await until("he winds down for both", func(): return m.state.film.get("kind") == "defeat" and see_now().film, 5.0)
	m.films.host_skip()
	await until("then the scene after him", func(): return m.scenes.on == "after_forest" and see_now().get("on") == "after_forest" and see_now().film, 12.0)

	print("--- gone in the middle of a scene")
	crash(pid)
	film().skip_asked.call()      # whoever just vanished still counts for some seconds
	await until("results", func(): return Net.world.over, 12.0)
	await until("gone", func(): return Net.players.size() == 1, 45.0)
	views.clear()
	pid = bring(["opening", "before_forest"])
	await until("who missed the end has the piece all the same", func(): return "after_forest" in see_now().get("scenes", []), 30.0)
	Net.return_to_lobby()
	await until("home", func(): return see_now().get("scene") == "Lobby" and scene() == "Lobby", 20.0)

	print("--- the duel, seen from the other side")
	await _begin({"rival": "duel"})
	m = Net.world.mission
	m.state.next = m.plan.fights
	m.state.closed = []
	m._send()
	gather(m._goal(m.plan.fights))
	await until("the last fight", func(): return m.state.fight == m.plan.fights, 12.0)
	while film() == null:
		for foe: Enemy in Net.world.enemies.values():
			if not foe.is_dead():
				foe._host_die()
		await wait(0.1)
	await wait(0.5)
	both_skip()
	await until("both see his health", func(): return m.state.rival.duel != -1 and see_now().boss_bar, 5.0)
	await wait(1.5)
	m.rival.foe.host_damage(9e9, Vector3.ZERO)
	ok(m.rival.foe._hidden, "under a cup, however hard the blow")
	m._pull_in(guest())
	await until("he comes out", func(): return not m.rival.foe._hidden, 16.0)
	m.rival.foe.host_damage(9e9, Vector3.ZERO)
	await until("and again", func(): return not m.rival.foe._hidden, 16.0)
	m.rival.foe.host_damage(9e9, Vector3.ZERO)
	await until("both see how it ends", func(): return m.scenes.on == "duel_after" and see_now().film, 6.0)
	both_skip()
	await until("and go on", func(): return m.state.next == m.plan.rest and see_now().awake, 4.0)
