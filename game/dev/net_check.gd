extends Node
## Development only: friends who come, go and crash, with real separate processes.
## The host starts, steers and kills its own guests.
##   tools/run --headless res://dev/net_check.tscn -- --autopilot= --port=25300 --worlds=forest,haunted,future
##   ... --case=orphan      the host is killed or leaves, in the lobby and in every world
##   ... --case=badline     a guest with 100 ms delay each way, uneven, and 5% of all packets lost
##                          (--good leaves the line alone, to compare)
##   ... --case=wayback     a guest whose line breaks in a mission comes back by itself, one whose host leaves does not
##   ... --case=emotes      host and guest see each other's emotes, in the lobby and on a mission
##   ... --case=body        a tall, chunky guest has the same numbers on both PCs, in the lobby and on a mission
##   ... --case=flood       a guest that sends nonsense

const TOKEN := "00112233445566778899aabbccddeeff"      ## the save of the guest who comes back again and again
const BAD_PORT := 7          ## added to the port

var role := "host"
var case := "party"
var worlds := ["forest", "haunted", "future"]
var failures := 0
var view := {}               ## what the guest sees, a few times a second
var views := {}              ## peer id -> the same, for more than one guest
var heard := 0               ## when that last came
var emotes := []             ## [who, which] of every emote seen on this PC
var felt := {}               ## slot -> {feeling: true}: every face seen on this PC
var _send := 0.0
var _pids: Array[int] = []
var _line: BadLine

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--role="): role = value
		elif arg.begins_with("--case="): case = value
		elif arg.begins_with("--worlds="): worlds = Array(value.split(","))
	Net.emoted.connect(func(id, which): emotes.append([id, which]))
	await get_tree().process_frame
	get_tree().current_scene = null      # so changing scenes keeps this script alive
	if case == "body":        # the host is little and slim, its guest tall, chunky and big-headed
		for part in LookBody.PARTS:
			LookBody.set_step(Profile.data.look, part, 2 if role == "guest" else -1)
		Profile.account.beaten = {}
		Profile.account.bosses = []
		Profile.account.medals = {"f_boss": 1} if role == "guest" else {"boss": 1}
		Profile.data.look.ride = "wagon" if role == "guest" else "beetle"
	if role == "guest":
		_be_guest()
		return
	if role == "victim":
		_be_victim()
		return
	await call("_" + case)
	for pid in _pids:
		OS.kill(pid)
	print("NET CHECK %s %s failures=%d" % [case, "PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func ok(good: bool, what: String) -> bool:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1
	return good

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

## Waits for something and says how long it took.
func until(what: String, test: Callable, limit := 15.0) -> bool:
	var start := Time.get_ticks_msec()
	while not test.call() and Time.get_ticks_msec() - start < limit * 1000:
		await get_tree().process_frame
	return ok(test.call(), "%s (%.1f s)" % [what, (Time.get_ticks_msec() - start) / 1000.0])

func start(extra: Array) -> int:
	var args := ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "res://dev/net_check.tscn", "--", "--autopilot=", "--port=%d" % Net.PORT]
	var pid := OS.create_process(OS.get_executable_path(), args + extra)
	_pids.append(pid)
	return pid

func crash(pid: int) -> void:
	OS.kill(pid)
	_pids.erase(pid)

func scene() -> String:
	return str(get_tree().current_scene.name) if get_tree().current_scene else ""

func _process(delta: float) -> void:
	if Net.world:
		for p: Player in Net.world.players.values():
			var life := p.visual.life
			var faces: Dictionary = felt.get_or_add(p.slot, {})
			if life._feeling_left > 0.0:
				faces[life._feeling] = true
			if life.worried:
				faces["worried"] = true
	_send -= delta
	if role == "guest" and Net.active and _send <= 0.0 and multiplayer.get_unique_id() != 1:
		_send = 0.1
		see.rpc_id(1, _my_view())

func _my_view() -> Dictionary:
	var out := {"scene": scene(), "phase": Net.phase, "players": Net.players.size(), "felt": felt, "emotes": emotes, "leak": "token" in var_to_str(Net.players) or var_to_str(Net.players).contains(Profile.account.token)}
	if case == "body":
		out.sums = Net.players.keys().map(func(id): return [id, Stats.compute(Net.players[id].loadout)])
		out.own = Stats.compute(Profile.loadout())
		out.ride = Net.party_ride()
		out.rides = Net.party_rides()
		out.took = Net.choose_ride("wagon")      # only the host may
		out.played = Net.world.players.values().map(func(p): return [p.id, p.stats, p.max_hp, p.top_speed()]) if Net.world else []
	if out.scene == "Lobby":
		out.world = get_tree().current_scene.world_id
		out.hardcore = get_tree().current_scene.hardcore
	if Net.world and Net.world.local_player():
		var w := Net.world
		var me: Player = w.local_player()
		out.merge({"world": w.realm.world_id, "pos": me.global_position, "hp": me.hp, "max": me.max_hp, "down": me.is_down(), "over": w.over, "foes": w.living_enemies(),
			"state": w.mission.state, "speed": me.velocity.length(), "awake": me.controls_enabled, "wisps": w.twist._wisps.filter(is_instance_valid).size() if w.twist and "_wisps" in w.twist else 0,
			"plates": w.twist._plates.count(null) if w.twist and "_plates" in w.twist and not w.twist._plates.is_empty() else -1, "beat": w.twist.shift + w.now() - Time.get_unix_time_from_system() if w.twist and "shift" in w.twist else 0.0,
			"toys": w.players.values().map(func(p): return [p.slot, p.is_visible_in_tree(), p.global_position]), "gold": Profile.run.gold, "wins": Profile.data.wins, "purse": Profile.data.gold, "belt": me.belt_wait, "cans": Profile.count("oil_can"), "cans_left": me.cans_left, "xp": Profile.run.xp, "paid": Profile.run.get("hardcore", -1), "watch": w.camera.target.id if w.camera.target else 0, "shield": [me.own, me.own_max, me.buffs & Player.COMING != 0], "helper": w.mission.helper.global_position if is_instance_valid(w.mission.helper) else null, "ult": me.ult, "results": w.hud._results != null, "filming": Cinema.is_on(), "pace": Engine.time_scale})
	return out

@rpc("any_peer", "call_remote", "unreliable_ordered")
func see(what: Dictionary) -> void:
	view = what
	views[multiplayer.get_remote_sender_id()] = what
	heard = Time.get_ticks_msec()

var _echoes: Array = []

@rpc("any_peer", "call_remote", "unreliable")
func echo(sent: int) -> void: _echoes.append(Time.get_ticks_msec() - sent)

# --- The guest does as it is told ---------------------------------------------------------------

func _be_guest() -> void:
	var port := Net.PORT
	if "--bad" in OS.get_cmdline_user_args():
		_line = BadLine.new()
		add_child(_line)
		_line.open(port + BAD_PORT, port)
		Net.PORT = port + BAD_PORT
	Net.my_name = "Guest"
	Profile.account.token = TOKEN
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--token="): Profile.account.token = arg.get_slice("=", 1)
	Net.join_failed.connect(func(why): print("[guest] ", why); if case != "wayback": _write_down(why); get_tree().quit())
	Net.join("127.0.0.1")
	if case == "wayback":      # the title screen does it all; this only watches
		var said := FileAccess.open("user://wayback.txt", FileAccess.WRITE)
		said.close()
		while true:
			await get_tree().process_frame
			var menu := get_tree().current_scene
			if not Net.active and menu and menu.name == "Menu" and menu.is_node_ready() and menu._status.text == "The host closed the game.":
				await wait(3.0)      # would it knock now?
				FileAccess.open("user://wayback.txt", FileAccess.WRITE).store_string(menu._status.text if not Net.active and Net._join_timer <= 0.0 else "it knocks")
				await wait(1.0)
				get_tree().quit()
				return
	while true:       # an orphan must not stay behind
		await wait(3.0)
		if not Net.active and Net._join_timer <= 0.0:
			get_tree().quit()

## Where the host of this check can read why somebody wasn't let in.
static func note_of(token: String) -> String: return "user://refused_%s.txt" % token

func _write_down(why: String) -> void:
	FileAccess.open(note_of(Profile.account.token), FileAccess.WRITE).store_string(why)

@rpc("authority", "call_remote", "reliable")
func order(what: String, data: Array) -> void:
	var me: Player = Net.world.local_player() if Net.world else null
	match what:
		"leave": Net.leave()
		"cut":
			_line.cut = true
			await wait(data[0])
			_line.cut = false
		"go":
			me.global_position = data[0]
			me.velocity = Vector3.ZERO
		"rich": Profile.data.gold = data[0]
		"press": Input.action_press(data[0])
		"release": Input.action_release(data[0])
		"swing":
			var foe := Autopilot.nearest_foe()
			if foe:
				await Autopilot.swing(foe)
		"emote": Net.submit_emote.rpc_id(1, data[0])
		"stock": Profile.data.consumables = {"oil_can": 9, "firecracker": 9, "candy": 9, "spare_key": 3}
		"use": me._use_consumable(data[0], "belt_1")
		"cheat": Net.submit_consumable.rpc_id(1, data[0], me.global_position, Vector3.ZERO)      # past the game's own check
		"flood": _send_nonsense()
		"echo": echo.rpc_id(1, data[0])

## Everything a guest can send, with values no honest game would send.
func _send_nonsense() -> void:
	var far := Vector3(1e30, 1e30, -1e30)
	var deep := {"class": "x".repeat(100000), "look": {"hair": [], "hide": {"armor": {}}}, "talents": {"might": NAN}, "level": INF, "abilities": ["leap", null],
		"equip": {"weapon": {"id": "tin_sword", "rarity": -INF, "level": NAN, "keep": {}, "uid": "u".repeat(2000000), "affixes": [{"stat": "power", "value": NAN}, {"stat": "max_hp", "value": INF}, {"stat": "crit", "value": -5}]}}}
	Net._submit_loadout.rpc_id(1, "\n\t" + "n".repeat(500000), deep)
	Net._register.rpc_id(1, 4, "again", deep)
	Net._submit_ready.rpc_id(1, true)
	for bad: Vector3 in [far, Vector3(NAN, 0, 0), Vector3(INF, INF, INF), Vector3(0, 1e9, 0)]:
		Net.submit_state.rpc_id(1, bad, NAN, 99)
		Net.submit_state.rpc_id(1, bad, 1e30, -99)
		Net.submit_attack.rpc_id(1, -2147483648, bad, 1e30)
		Net.submit_ability.rpc_id(1, 2147483647, bad, 0.0, bad)
		Net.submit_ultimate.rpc_id(1, bad, bad)
		Net.submit_consumable.rpc_id(1, "firecracker", bad, bad)
		Net.submit_consumable.rpc_id(1, "nonsense".repeat(50000), bad, bad)
	Net.story_seen.rpc_id(1, [null, {}, 7, "after_nowhere", "x".repeat(50000)])
	for which in [-1, 99, 0, 0, 0, 0]:
		Net.submit_emote.rpc_id(1, which)
	# Only the host may say these.
	Net.show_emote.rpc_id(1, 1, 99)
	for kind in ["twist_moon", "twist_caught", "mission_pull", "foe_wave", "ult", "loot", "hit"]:
		Net.world_event.rpc_id(1, kind, [])
		Net.world_event.rpc_id(1, kind, ["x", {}, null, 9999999])
	Net.mission_state.rpc_id(1, {})
	Net._set_phase.rpc_id(1, "lobby", {})
	Net._sync_players.rpc_id(1, {})
	Net._mission_over.rpc_id(1, true)
	Net.snapshot.rpc_id(1, PackedFloat32Array([0, NAN]), PackedFloat32Array([1]))
	Net.world_ready.rpc_id(1)
	for n in 200:      # votes for films that don't run, that ran once, and more hands than one player has
		Net.submit_vote.rpc_id(1, [n, -n, 2147483647][n % 3], [1, 0, 2, -9, 99][n % 5])
	for n in 20:
		Net.wave_back.rpc_id(1)
		Net.submit_coins.rpc_id(1, [-1, 0, 99999999][n % 3], [-50, 999999999, 0][n % 3])
	if scene() == "Lobby":
		get_tree().current_scene._tell_choice.rpc_id(1, 99, "../../x")
		get_tree().current_scene._ask_choice.rpc_id(1)

# --- A party, world after world, without restarting ---------------------------------------------------

func _open() -> void:
	Net.host()
	await until("the host's lobby opens", func(): return scene() == "Lobby")
	get_tree().current_scene.difficulty = 0

func invite(where: String, extra := []) -> int:
	view = {}
	var pid := start(["--role=guest"] + extra)
	await until("a guest arrives in the %s" % where, func(): return Net.players.size() == 2 and view.get("scene") == ("Lobby" if Net.phase == "lobby" else "World") and view.has("world"), 25.0)
	return pid

func other() -> int: return Net.players.keys().filter(func(id): return id != 1).front()

func tell(what: String, data := []) -> void: order.rpc_id(other(), what, data)

func me_go(pos: Vector3) -> void:
	var me: Player = Net.world.local_player()
	me.global_position = pos
	me.velocity = Vector3.ZERO

func both_go() -> void:
	var m: Mission = Net.world.mission
	if m.state.goal is Vector3:
		me_go(m.state.goal + Vector3(0.6, 0.3, 0))
		if Net.players.size() > 1:
			tell("go", [m.state.goal + Vector3(-0.6, 0.3, 0)])

func clear_foes() -> void:
	for foe: Enemy in Net.world.enemies.values():
		if not foe.is_dead() and foe.id != Net.world.mission.state.boss:
			Net.world.host_strike(foe, 99999.0, 1, Vector3.RIGHT)

func same_view() -> bool:
	if not view.has("state") or not Net.world:
		return false
	var s: Dictionary = Net.world.mission.state
	return view.state.fight == s.fight and view.state.closed == s.closed and view.foes == Net.world.living_enemies() and view.toys.size() == Net.world.players.size() \
		and view.toys.all(func(t): return t[1]) and view.awake and Net.world.mission.plan.inside(maxi(s.fight, 0), view.pos, -1.0) if s.fight >= 0 else true

func _emotes() -> void:
	await _open()
	await invite("lobby")
	await _trade_emotes("lobby", 1)
	get_tree().current_scene.start()
	await until("both are on a mission", func(): return view.get("scene") == "World" and view.has("state") and Net.world != null, 25.0)
	await wait(1.0)
	await _trade_emotes("mission", 3)

func _trade_emotes(where: String, which: int) -> void:
	tell("emote", [which])
	await until("%s: the guest's emote reaches both" % where, func(): return [other(), which] in emotes and [other(), which] in view.get("emotes", []), 5.0)
	var toy: CharacterVisual = Net.world.players[other()].visual if Net.world else get_tree().current_scene._toy_of(other())
	ok(toy.emote != null, "%s: the guest's toy plays it on the host's screen" % where)
	Net.submit_emote.rpc_id(1, which + 1)
	await until("%s: the host's emote reaches the guest" % where, func(): return [1, which + 1] in view.get("emotes", []), 5.0)

func _body() -> void:
	await _open()
	var pid := await invite("lobby", ["--case=body"])
	await until("the guest sees whose rides there are, and the host's favourite", func(): return view.get("rides", []) == [{"id": "wagon", "owners": [1, other()]}, {"id": "beetle", "owners": [1]}, {"id": "starship", "owners": [other()]}] and view.ride == "beetle", 5.0)
	ok(Net.choose_ride("starship") and not Net.choose_ride("warhorse"), "the host takes the guest's starship, but nothing nobody owns")
	await until("and the guest sees it", func(): return view.get("ride") == "starship" and not view.took, 5.0)
	views = {}
	start(["--role=guest", "--case=body", "--token=ffeeddccbbaa99887766554433221100"])
	await until("a late guest arrives and sees it, too", func(): return views.size() == 2 and views.values().all(func(v): return v.get("ride") == "starship" and v.players == 3), 25.0)
	crash(_pids[-1])
	crash(pid)
	await until("with its owners gone the host's favourite is back", func(): return Net.players.size() == 1 and Net.party_ride() == "beetle", 25.0)
	views = {}
	await invite("lobby", ["--case=body"])
	var host_says := func(id): return Stats.compute(Net.players[id].loadout)
	var same := func(): return view.get("sums", []).size() == 2 and view.sums.all(func(s): return s[1] == host_says.call(s[0])) and view.own == host_says.call(other())
	await until("host and guest work out the same numbers for both", same, 5.0)
	var bare: Dictionary = Net.players[other()].loadout.duplicate(true)
	bare.look = Loadout.default_look()
	ok(Net.players[other()].loadout.look.height == "tall" and host_says.call(other()).max_hp == Stats.compute(bare).max_hp + roundf(Stats.compute(bare).max_hp * 0.08), "the guest's weight counts")
	get_tree().current_scene.start()
	await until("both are on a mission", func(): return view.get("scene") == "World" and view.has("state") and Net.world != null, 25.0)
	await wait(1.0)
	var here := func(id): return [id, Net.world.sheets[id].stats, Net.world.sheets[id].stats.max_hp, Net.world.players[id].top_speed()]
	await until("and play with them", func(): return view.get("played", []).size() == 2 and view.played.all(func(p): return p == here.call(p[0])), 5.0)

func _party() -> void:
	await _open()
	for id in GameData.WORLDS:      # the lobby keeps every globe it has shown: all of them before anything is counted
		get_tree().current_scene.choose_world(id)
		await wait(0.6)
	var before := {}
	var kinds := {}
	for round in worlds.size():
		var id: String = worlds[round]
		print("--- %s" % id)
		await _one_mission(id)
		await until("%s: back in the lobby" % id, func(): return scene() == "Lobby" and Net.world == null)
		await wait(2.0)
		var now := {"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
			"objects": Performance.get_monitor(Performance.OBJECT_COUNT), "memory": roundi(OS.get_static_memory_usage() / 1048576.0), "toys": CharacterVisual.around.size()}
		print("LEFT after %s: %s" % [id, now])
		if now.orphans > 0:
			print("ORPHANS ", Node.get_orphan_node_ids().map(func(one): return instance_from_id(one)).map(func(n): return "%s %s %s" % [n.get_script().resource_path.get_file() if n.get_script() else n.get_class(), n.name, n.draw.get_connections().map(func(c): return c.callable) if n is CanvasItem else ""]))
		if before:
			ok(now.nodes <= before.nodes + 40 and now.orphans <= before.orphans + 5 and now.toys <= before.toys + 1, "nothing is left over (%d nodes more%s)" % [now.nodes - before.nodes, NodeCount.more(kinds, NodeCount.kinds(get_tree().root))])
		before = now
		kinds = NodeCount.kinds(get_tree().root)
		ok(get_tree().get_processed_tweens().size() < 60, "no pile of tweens (%d)" % get_tree().get_processed_tweens().size())

func _one_mission(id: String) -> void:
	var lobby := get_tree().current_scene
	var guest: int = await invite("lobby") if Net.players.size() == 1 else _pids[-1]
	lobby.choose_world("haunted" if id != "haunted" else "future")
	await wait(0.3)
	lobby.choose_world(id)
	await until("the guest sees %s chosen" % id, func(): return view.get("world") == id and view.scene == "Lobby")
	crash(guest)
	await until("a crashed guest is gone from the lobby", func(): return Net.players.size() == 1, 40.0)
	guest = await invite("lobby")
	ok(view.world == id, "and a new one hears the choice")
	lobby.start()
	await until("both are in the mission", func(): return Net.world != null and view.get("scene") == "World" and view.get("world") == id, 25.0)
	var w := Net.world
	var m: Mission = w.mission
	await wait(0.5)
	me_go(m.state.goal + Vector3(0, 0.3, 0))
	await until("the room waits for the guest", func(): return m.state.waiting != null and m.state.waiting.need == 2)
	crash(guest)
	await until("it stops waiting for a crashed guest", func(): return m.state.fight != -1, 40.0)
	await until("foes come", func(): return w.living_enemies() > 0)
	w.sheets[1].safe_until = INF      # the host only stands there, and nobody could help
	guest = await invite("fight")
	await until("who sees the same fight", same_view)
	ok(m.state.fight == 1 and m.state.closed.size() > 0, "and is shut in with the rest")
	tell("swing")
	await wait(0.5)
	var slot: int = Net.players[other()].slot
	await until("the guest's face shows effort here", func(): return felt.get(slot, {}).has("effort"), 3.0)
	w.sheets[other()].safe_until = 0.0
	w.sheets[other()].own = 0.0
	w.host_hurt_player(other(), w.sheets[other()].hp * 0.93 / (1.0 - w.sheets[other()].stats.armor))
	await until("hurt shows on both PCs", func(): return felt[slot].has("hurt") and view.felt.get(slot, {}).has("hurt"), 3.0)
	await until("then worry, on both PCs", func(): return felt[slot].has("worried") and view.felt.get(slot, {}).has("worried"), 3.0)
	w.sheets[other()].safe_until = 0.0
	w.host_hurt_player(other(), 9999.0)
	await until("the guest falls", func(): return view.get("down", false))
	tell("leave")
	await until("a fallen guest who leaves is gone at once", func(): return w.sheets.size() == 1 and w.players.size() == 1, 3.0)
	guest = await invite("fight again")
	await until("back in the same party, and still down", func(): return same_view() and view.down)
	print("they see: ", view, " | here: ", _my_view())
	w._host_revive(other(), 1.0)
	await until("until somebody helps", func(): return not view.down)
	if id == "haunted":
		w.twist._wait = 0.0
		await until("the moon hides for both", func(): return view.wisps > 0 and w.twist._wisps.size() > 0)
		tell("leave")
		await until("and the guest leaves", func(): return w.sheets.size() == 1, 3.0)
		guest = await invite("dark")
		await wait(0.5)
		if w.twist.has_method("host_greet"):
			for i in 20:      # a busy PC tells us a little later
				if view.wisps == 0 and not w.twist._spots.is_empty():
					await wait(0.1)
			if w.twist._spots.is_empty():
				print("NOTE  the dark was over before the guest had loaded")
			else:
				ok(view.wisps > 0, "someone who joins in the dark sees the wisps")
		else:
			print("NOTE  someone who joins in the dark sees no wisps (%d here, %d there)" % [w.twist._spots.size(), view.wisps])
		tell("leave")
		await until("and may leave in the dark", func(): return w.sheets.size() == 1, 3.0)
		guest = await invite("fight")
	if id == "frozen":
		await _melody(w)
		guest = await invite("fight")
	await _to_boss()
	await until("the boss is there for both", func(): return m.state.boss != -1 and view.get("state", {}).get("boss") == m.state.boss, 20.0)
	await wait(2.0)
	crash(guest)
	await until("the boss fight loses a crashed guest", func(): return w.sheets.size() == 1, 40.0)
	guest = await invite("boss fight")
	await until("who is in the arena", same_view)
	tell("leave")
	await until("leaves", func(): return w.sheets.size() == 1, 3.0)
	guest = await invite("boss fight")
	var end := Time.get_ticks_msec() + 45000
	while not w.over and Time.get_ticks_msec() < end:
		for s in w.sheets.values():
			s.hp = s.stats.max_hp
			s.down = false
		clear_foes()
		if w.enemies.has(m.state.boss) and not w.enemies[m.state.boss].is_dead():
			w.host_strike(w.enemies[m.state.boss], 400.0, 1, Vector3.ZERO)
		await wait(0.25)
	await until("the mission is won for both", func(): return w.over and view.get("over", false), 5.0)
	await wait(0.5)
	ok(felt[0].has("joy") and view.felt.get(slot, {}).has("joy"), "and both cheer")
	crash(guest)
	await wait(0.3)
	guest = await invite("results")
	Net.return_to_lobby()
	await until("someone who joined at the results follows to the lobby", func(): return view.scene == "Lobby" and scene() == "Lobby")

## Frozen Music Box: both hear the same beat and see the same notes on the floor, latecomers too.
func _melody(w: Node) -> void:
	var beat := func(): return absf(wrapf(view.beat - (w.twist.shift + w.now() - Time.get_unix_time_from_system()), -1.0, 1.0)) < 0.12
	await until("both count the same beat", beat)
	w.twist._wait = 1e6
	ok(w.twist.host_play(), "there is room for a melody")
	await until("both see its notes", func(): return view.plates == 0 and w.twist._plates.size() == 5)
	await until("the first one rings for both", func(): return view.plates >= 1, 9.0)
	tell("leave")
	await until("the guest leaves in the middle of it", func(): return w.sheets.size() == 1, 3.0)
	await invite("melody")
	await until("someone who joins in the melody sees what is left of it", func(): return view.plates >= 1 or w.twist._times.is_empty())
	await until("and hears the beat", beat)
	tell("leave")
	await until("and may leave again", func(): return w.sheets.size() == 1, 3.0)

func _to_boss() -> void:
	var m: Mission = Net.world.mission
	var end := Time.get_ticks_msec() + 90000
	while m.state.boss == -1 and Time.get_ticks_msec() < end:
		for s in Net.world.sheets.values():
			s.hp = s.stats.max_hp
			s.safe_until = INF
			if s.down: Net.world._host_revive(Net.world.sheets.find_key(s), 1.0)
		if m.state.fight == -1:
			both_go()
		else:
			clear_foes()
		await wait(0.3)
	if m.state.boss == -1:
		print("STUCK ", m.state, " | seed ", Net.mission, " | at ", Net.world.sheets.values().map(func(s): return [s.pos, s.down]), " | foes ", Net.world.enemies.values().map(func(e): return [e.kind, e.global_position, e.hp]))

# --- The host goes away ---------------------------------------------------------------------------------

func _be_victim() -> void:
	Net.host()
	await until("[victim] lobby", func(): return scene() == "Lobby")
	if case != "lobby":
		await until("[victim] guest", func(): return Net.players.size() == 2, 20.0)
		Net.start_mission(0, case)
		if "--polite" in OS.get_cmdline_user_args():
			await wait(6.0)
			Net.leave()
			await wait(1.0)
			get_tree().quit()

func _orphan() -> void:
	for how in ["lobby", "forest", "haunted", "future", "polite"]:
		var pid := start(["--role=victim", "--case=" + (how if how != "polite" else "haunted")] + (["--polite"] if how == "polite" else []))
		await wait(4.0)
		Net.join("127.0.0.1")
		var place := "Lobby" if how == "lobby" else "World"
		await until("in the %s of a host (%s)" % [place, how], func(): return scene() == place, 20.0)
		await wait(2.0)
		if how != "polite":
			crash(pid)
		await until("back at the menu when the host is gone (%s)" % how, func(): return scene() == "Menu" and not Net.active, 60.0)
		ok(Net.world == null and not get_tree().paused, "nothing keeps running")

# --- The line breaks --------------------------------------------------------------------------------------

func _wayback() -> void:
	await _open()
	var pid := await invite("lobby", ["--bad", "--case=wayback"])
	Net.start_mission(0, worlds[0])
	await until("both are in the mission", func(): return Net.world != null and view.get("scene") == "World", 25.0)
	var w := Net.world
	await wait(2.0)
	var id := other()
	w.sheets[id].hp = 40.0
	tell("cut", [5.0])
	await wait(7.0)
	await until("five silent seconds change nothing", func(): return Net.players.has(id) and view.get("scene") == "World" and Time.get_ticks_msec() - heard < 1000, 6.0)
	for round in 2:
		id = other()
		tell("cut", [13.0 + 9.0 * round])
		await until("a longer silence breaks the line (%d)" % round, func(): return not Net.players.has(id), 45.0)
		view = {}
		await until("and the guest is back without doing anything (%d)" % round, func(): return Net.players.size() == 2 and view.get("scene") == "World" and w.sheets.size() == 2, 45.0)
		ok(w.sheets[other()].hp < 60.0, "with the health of before (%d)" % w.sheets[other()].hp)
	ok(OS.is_process_running(pid), "the same game all the time")
	Net.leave()
	await wait(8.0)
	var log := FileAccess.get_file_as_string("user://wayback.txt")
	ok(log == "The host closed the game.", "a host who leaves says so, and nobody knocks (%s)" % log)

# --- Nonsense from a guest ----------------------------------------------------------------------------------

func _flood_here(where: String) -> void:
	var state := Net.phase
	tell("flood")
	await wait(2.5)
	ok(Net.players.size() == 2 and Net.phase == state, "nonsense changes nothing (%s)" % where)
	var info: Dictionary = Net.players[other()]
	ok(info.name.length() <= 16 and var_to_bytes(info).size() < 4000, "and is not passed on (%d bytes)" % var_to_bytes(info).size())
	ok(is_finite(Stats.compute(info.loadout).max_hp) and is_finite(Stats.compute(info.loadout).power), "stats stay numbers")

func _flood() -> void:
	await _open()
	await invite("lobby")
	await _flood_here("lobby")
	ok(scene() == "Lobby" and get_tree().current_scene.world_id in GameData.WORLDS, "the choice is still the host's")
	Net.start_mission(0, "haunted")
	await until("both are in the mission", func(): return Net.world != null and view.get("scene") == "World", 25.0)
	await _flood_here("mission")
	var s: Dictionary = Net.world.sheets[other()]
	ok(is_finite(s.hp) and s.pos.length() < 1000.0 and is_finite(s.yaw), "the guest is still somewhere sensible")
	s.state = 0
	Net.world.host_player_state(other(), s.pos, 0.0, Player.State.DODGE)
	s.quick_since = Net.world.now() - 5.0
	Net.world.host_player_state(other(), s.pos, 0.0, Player.State.DODGE)
	s.safe_until = 0.0
	var hp: float = s.hp
	Net.world.host_hurt_player(other(), 20.0)
	ok(s.hp < hp, "nobody can dodge forever")

# --- A bad line -----------------------------------------------------------------------------------------------

func _badline() -> void:
	await _open()
	await invite("lobby", [] if "--good" in OS.get_cmdline_user_args() else ["--bad"])
	Net.start_mission(0, worlds[0])
	await until("both are in the mission", func(): return Net.world != null and view.get("scene") == "World", 25.0)
	var w := Net.world
	await wait(1.0)
	var id := other()
	var from: Vector3 = w.sheets[id].pos
	tell("press", ["move_up"])
	await until("the guest sets off", func(): return w.sheets[id].state == Player.State.RUN, 5.0)
	var jumps := 0.0
	var last: Vector3 = w.players[id].global_position
	for i in 60:
		await get_tree().physics_frame
		jumps = maxf(jumps, w.players[id].global_position.distance_to(last))
		last = w.players[id].global_position
	tell("release", ["move_up"])
	await wait(1.0)
	ok(from.distance_to(w.sheets[id].pos) > 2.0, "the guest walks (%.1f m)" % from.distance_to(w.sheets[id].pos))
	ok(jumps < 1.2, "and is seen walking smoothly (biggest step %.2f m)" % jumps)
	await until("both agree where the guest stands", func(): return view.pos.distance_to(w.sheets[id].pos) < 0.3, 3.0)
	both_go()
	await until("a fight starts", func(): return w.living_enemies() > 0)
	var hits := 0
	for i in 12:
		clear_far(w, id)
		var foe: Enemy = w.enemies.values().filter(func(e): return not e.is_dead()).front() if w.living_enemies() else null
		if foe == null:
			await wait(0.5)
			continue
		foe.hp = 5000.0
		foe.max_hp = 5000.0
		w.sheets[id].hp = w.sheets[id].stats.max_hp
		tell("go", [foe.global_position + Vector3(1.4, 0.2, 0)])
		await wait(0.45)
		tell("swing")
		var hp := foe.hp
		await wait(0.9)
		if not is_instance_valid(foe) or foe.hp < hp:
			hits += 1
	ok(hits >= 9, "swings of the guest land: %d of 12" % hits)
	for i in 60:       # a warning goes there, the escape comes back
		tell("echo", [Time.get_ticks_msec()])
		await wait(0.1)
	await wait(2.0)
	_echoes.sort()
	print("warning there and answer back: usually %d ms, 1 in 10 over %d ms, worst %d ms" % [_echoes[_echoes.size() / 2], _echoes[_echoes.size() * 9 / 10], _echoes[-1]])
	ok(Net.players.size() == 2, "the line holds")

## Leaves one foe, so the guest's swings have one target.
func clear_far(w: Node, _id: int) -> void:
	var left: Array = w.enemies.values().filter(func(e): return not e.is_dead())
	for foe: Enemy in left.slice(1):
		w.host_strike(foe, 99999.0, 1, Vector3.ZERO)
