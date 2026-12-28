extends "res://dev/net_check.gd"
## Development only: bots as members of a party, with real separate guests. The guests run net_check.
##   LIMIT=500 tools/run --headless res://dev/bots_check.tscn -- --autopilot= --port=25500 --case=lobby
##   --case=lobby     adding, levels, borrowed toys and the save, a full party that makes room, a person's things only
##   --case=mission   a guest leaves and comes back, a newcomer at the checkpoint takes a bot's place, the host closes
##   --case=seats     a friend drops out, another comes in for the bot, the first returns: a place for each, and the mark "with bots" stays
##   --case=alone     one person with a bot: Photo mode stops everything, gadgets too, and the Spare Key works
##   --case=rules     what a bot may do: the damage budget, the boss's last tenth, ultimates, orders, helping up, nobody left
##   --case=worlds    one mission in every world with two bots (--worlds=...): they keep up and stay out of the deep
##   --case=again     whole missions with 1, 3 and 5 bots, back to the lobby and off again, and leaving
## How well they play and how much they do: bot_sim_check.gd.

const NEW := "ffeeddccbbaa99887766554433221100"

func other() -> int: return Bots.people().filter(func(id): return id != 1).front()

func both_go() -> void:
	var m: Mission = Net.world.mission
	if m.state.goal is Vector3:
		me_go(m.state.goal + Vector3(0.6, 0.3, 0))
		for id in Bots.people():
			if id != 1:
				order.rpc_id(id, "go", [m.state.goal + Vector3(-0.6, 0.3, 0)])

func _lobby() -> void:
	await _open()
	Profile.account.characters[1] = Profile.fresh("engineer", "Grandma's Mimi")
	Profile.account.characters[1].level = 7
	Profile.account.characters[1].bag.append(Loot.make("tin_sword", 2, 7))
	Profile.data.level = 12
	var before := var_to_str(Profile.account.characters)
	var a := Bots.add({"toy": 1, "level": 2})
	ok(Bots.is_id(a) and Net.players[a].name.ends_with(Bots.MARK) and int(Net.players[a].loadout.level) == 12 and Net.players[a].loadout["class"] == "engineer", "a borrowed toy comes, marked, at the host's level: %s" % Net.players[a].name)
	for cls in ["guard", "tinker", "archer", "brawler"]:
		Bots.add({"class": cls, "level": 1})
	ok(Net.players.size() == 6 and Bots.ids().size() == 5, "five bots fill the party")
	ok(Bots.add({"class": "puppet"}) == 0, "and no more fit")
	ok(get_tree().current_scene.not_ready().is_empty(), "nobody waits for a bot to be ready")
	ok(Net.party_level() == 12.0 and Bots.people() == [1], "the party's level is the people's")
	Bots.set_level(a, 0)
	ok(int(Net.players[a].bot.level) == 0, "its level can be changed")
	Trade.ask_for(a)
	ok(Trade._deals.is_empty(), "it doesn't trade")
	await wait(1.0)
	await _shelf_and_picker(a)
	ok(var_to_str(Profile.account.characters) == before, "the host's own toys are as they were")
	view = {}
	start(["--role=guest"])
	await until("a guest finds room in the full party", func(): return Bots.people().size() == 2 and view.get("scene") == "Lobby", 40.0)
	ok(Net.players.size() == 6 and Bots.ids().size() == 4 and view.players == 6, "one bot gave its place up, and the guest sees everybody")
	ok(Net.players.values().map(func(p): return p.slot).all(func(s): return Net.players.values().filter(func(p): return p.slot == s).size() == 1), "everybody has a place of their own")
	ok(get_tree().current_scene.not_ready().size() == 1, "only the guest isn't ready")
	ok(not view.leak, "no secrets travel")
	tell("leave")
	await until("the guest leaves again", func(): return Bots.people().size() == 1)
	Bots.remove(Bots.ids()[0])
	ok(Bots.ids().size() == 3, "a bot can be sent home")

## The signs in the lobby and the popup behind them.
func _shelf_and_picker(a: int) -> void:
	var lobby := get_tree().current_scene
	lobby.popup(BotPicker.new(a))
	await wait(0.3)
	ok(lobby._popup is BotPicker, "a bot's own sign opens")
	lobby._popup.close()
	Bots.remove(Bots.ids()[-1])
	var many := Bots.ids().size()
	var sign := BotPicker.new()
	lobby.popup(sign)
	await wait(0.3)
	sign._bring()
	sign.close()
	ok(Bots.ids().size() == many + 1, "and the one for a new bot brings one")
	await wait(0.2)

func _start(world_id: String, bots: Array, wise := 1) -> void:
	Net.host()
	await until("the lobby opens", func(): return scene() == "Lobby")
	for cls in bots:
		Bots.add({"class": cls, "level": wise})

func _go_in(world_id: String) -> void:
	get_tree().current_scene.choose_world(world_id)
	get_tree().current_scene.start()
	await until("in %s with everybody" % world_id, func(): return Net.world != null and Net.world.local_player() != null and Net.world.sheets.size() == Net.players.size(), 30.0)
	await wait(1.0)

func invite(where: String, extra := []) -> int:
	view = {}
	var pid := start(["--role=guest"] + extra)
	await until("a guest arrives in the %s" % where, func(): return Bots.people().size() == 2 and view.get("scene") == ("Lobby" if Net.phase == "lobby" else "World") and view.has("world"), 25.0)
	return pid

func bodies() -> Array: return Net.world.players.values().filter(func(p): return Bots.is_id(p.id))

func _mission() -> void:
	await _start("forest", ["engineer", "guard", "tinker", "archer"])
	await invite("lobby")
	ok(Net.players.size() == 6, "four bots and two people")
	await _go_in("forest")
	await until("the guest sees all six", func(): return view.get("toys", []).size() == 6 and view.toys.all(func(t): return t[1]), 25.0)
	var w := Net.world
	var m: Mission = w.mission
	me_go(m.state.goal + Vector3(0, 0.3, 0))
	await until("the room waits for two people, not for bots", func(): return m.state.waiting != null and m.state.waiting.need == 2)
	both_go()
	await until("the fight starts", func(): return m.state.fight == 1)
	await until("the bots are there, too", func(): return bodies().all(func(p): return m.plan.inside(1, p.global_position, -0.4)), 8.0)
	await until("the guest sees them where they are", func(): return view.get("toys", []).size() == 6 and view.toys.all(func(t): return w._in_slot(t[0]).global_position.distance_to(t[2]) < 4.0), 6.0)
	tell("leave")
	await until("the guest leaves", func(): return w.people().size() == 1)
	await invite("fight")
	ok(Net.players.size() == 6, "and comes back to the same place; the bots stayed")
	view = {}
	DirAccess.remove_absolute(note_of(NEW))
	start(["--role=guest", "--token=" + NEW])
	await until("nobody new comes in during a fight", func(): return Bots.ids().size() == 4 and FileAccess.file_exists(note_of(NEW)), 40.0)
	var end := Time.get_ticks_msec() + 90000
	while m.state.at != m.plan.rest and Time.get_ticks_msec() < end:
		for s in w.sheets.values():
			s.safe_until = INF
		if m.state.fight == -1:
			both_go()
		else:
			clear_foes()
		await wait(0.3)
	ok(m.state.at == m.plan.rest and Bots.door_open(), "the checkpoint opens the door")
	views = {}
	start(["--role=guest", "--token=" + NEW])
	await until("a newcomer takes a bot's place", func(): return Bots.ids().size() == 3 and Net.players.size() == 6 and Bots.people().size() == 3, 25.0)
	await until("and stands with the others", func(): return w.people().size() == 3 and w.players.size() == 6 and views.values().any(func(v): return v.get("toys", []).size() == 6 and v.get("state", {}).get("at") == m.plan.rest), 25.0)
	var last := views.duplicate()
	Net.leave()
	await until("the host closes with bots about, and nothing is left of them", func(): return scene() == "Menu" and Net.players.is_empty() and not Net.active and Net.world == null, 15.0)
	ok(last.size() >= 1, "guests were there")

func _rules() -> void:
	await _start("forest", ["engineer", "guard"], 2)
	await _go_in("forest")
	var w := Net.world
	var m: Mission = w.mission
	var crew: BotCrew = w.crew
	await until("bots have minds", func(): return crew.brains.size() == 2)
	var a: int = crew.brains.keys()[0]
	var b: int = crew.brains.keys()[1]
	ok(is_equal_approx(GameData.for_party("health", 1, 2), lerpf(1.0, 1.45, 2.0 * Bots.data().counts.health)), "two bots count as part of a player")
	me_go(m.state.goal + Vector3(0, 0.3, 0))
	await until("a fight", func(): return m.state.fight == 1 and w.living_enemies() > 0)
	w.sheets[1].safe_until = INF
	var gold: float = w.tally.of(a, "gold") + w.tally.of(b, "gold")
	var foe: Enemy = Autopilot.nearest_foe()
	w.tally.put(1, {"damage": 1000.0})
	w.tally.put(a, {"damage": 0.0})
	ok(is_equal_approx(crew.host_measure(a, foe, 10.0), 10.0), "a bot with room in its budget hits as hard as anybody")
	w.tally.put(a, {"damage": 2000.0})
	ok(crew.pressure(a) > 1.15 and crew.host_measure(a, foe, 10.0) < 5.0, "one that did too much hardly hurts any more")
	w.tally.put(a, {})
	ok(not crew.may_ult(), "no bot's ultimate before a person's")
	w.tally.add(1, "ults")
	ok(crew.may_ult(), "but afterwards")
	Net.submit_emote.rpc_id(1, Emotes.ids().find("wave"))
	await wait(0.2)
	ok(crew.brains[a].order == "come" and crew.brains[b].order == "come", "a wave calls them")
	await wait(0.8)
	Net.submit_emote.rpc_id(1, Emotes.ids().find("angry"))
	await wait(0.2)
	ok(crew.brains[a].order == "attack" and w.enemies.has(crew.brains[a].order_foe), "angry sends them after an enemy")
	w.sheets[1].safe_until = 0.0
	w.host_hurt_player(1, 99999.0)
	ok(w.sheets[1].down, "the only person falls")
	await until("a bot winds them up again", func(): return not w.sheets[1].down and not w.over, 16.0)
	w.sheets[1].safe_until = 0.0
	w.host_hurt_player(1, 99999.0)
	await until("but only once a room: then it is lost", func(): return w.over, 8.0)
	ok(w.tally.of(a, "gold") + w.tally.of(b, "gold") == gold, "bots collect nothing")
	await wait(1.0)
	ok(m.state.star == 0 and m.state.awards.size() == 3, "everybody has a title, and the star is a person")
	ok(not Profile.data.feats.has("bots:nothing"), "feats are as they were")
	Net.return_to_lobby()
	await until("back in the lobby with the bots", func(): return scene() == "Lobby" and Bots.ids().size() == 2)
	await wait(1.0)
	await _go_in("forest")
	w = Net.world
	m = w.mission
	await _to_boss()
	await until("the boss", func(): return m.state.boss != -1 and not m.films.holding() and m.scenes.on == "", 40.0)
	var boss: Enemy = w.enemies[m.state.boss]
	boss.hp = boss.max_hp * 0.105
	ok(w.crew.host_measure(w.crew.brains.keys()[0], boss, 99999.0) <= boss.max_hp * 0.0051, "a bot can't take the boss's last tenth")
	boss.hp = boss.max_hp * 0.09
	ok(w.crew.is_yours(boss) and w.crew.host_measure(w.crew.brains.keys()[0], boss, 50.0) == 0.0, "that is for people")

## The host walks and fights like a test; what counts is where the bots are meanwhile.
func _worlds() -> void:
	if not Array(OS.get_cmdline_user_args()).any(func(arg): return arg.begins_with("--worlds=")):
		worlds = GameData.WORLDS
	await _start("forest", ["guard", "archer"])
	for id: String in worlds:
		print("--- %s" % id)
		await _go_in(id)
		var w := Net.world
		var m: Mission = w.mission
		var end := Time.get_ticks_msec() + 150000
		var began := Time.get_ticks_msec()
		var astray := 0.0
		var rooms := 0
		var room := -1
		var since := 0
		while is_instance_valid(w) and not w.over and Time.get_ticks_msec() < end:
			for one in w.sheets:
				w.sheets[one].safe_until = INF
			if m.state.fight != room:
				room = m.state.fight
				rooms += 1 if room != -1 else 0
				since = Time.get_ticks_msec()
			if m.state.fight == -1:
				me_go(m.state.goal + Vector3(0.6, 0.3, 0)) if m.state.goal is Vector3 else null
			elif Time.get_ticks_msec() - since > 6000:
				if m.state.boss == -1:
					clear_foes()
				elif w.enemies.has(m.state.boss):
					w.host_strike(w.enemies[m.state.boss], w.enemies[m.state.boss].max_hp * 0.03, 1, Vector3.ZERO)
					clear_foes()
			if m.state.fight != -1 and Time.get_ticks_msec() - since > 4000:
				for p: Player in bodies():
					astray += 0.25 if not m.plan.inside(m.state.fight, p.global_position, -0.5) else 0.0
			await wait(0.25)
		ok(w.over and rooms == int(Net.mission.fights) + 1, "%s: played to the end in %d s" % [id, (Time.get_ticks_msec() - began) / 1000.0])
		ok(astray < 3.0, "the bots were in the room with the host (%.1f s outside)" % astray)
		var falls := 0.0
		for one in Bots.ids():
			falls += w.tally.of(one, "cliff")
		ok(falls <= 2.0, "and didn't keep falling off (%d falls)" % falls)
		await wait(1.0)
		Net.return_to_lobby()
		await until("back in the lobby", func(): return scene() == "Lobby" and Net.world == null)
		await wait(1.0)

## A mission with 1, 3 and 5 bots in each world, twice from the same lobby, the second one broken off: nothing may
## hang, and the same bots are there again.
func _again() -> void:
	if not Array(OS.get_cmdline_user_args()).any(func(arg): return arg.begins_with("--worlds=")):
		worlds = ["forest", "table", "library"]
	var many := [["engineer"], ["engineer", "guard", "archer"], ["engineer", "guard", "archer", "tinker", "brawler"]]
	for i in worlds.size():
		await _start(worlds[i], many[i % many.size()])
		var who := Bots.ids().map(Bots.name_of)
		for round in 2:
			await _go_in(worlds[i])
			var w := Net.world
			ok(bodies().size() == who.size(), "%s, round %d: %d bots" % [worlds[i], round + 1, who.size()])
			if round == 0:
				await _to_boss()
				var end := Time.get_ticks_msec() + 60000
				while not w.over and Time.get_ticks_msec() < end:
					for s in w.sheets.values():
						s.safe_until = INF
					clear_foes()
					if w.enemies.has(w.mission.state.boss):
						w.host_strike(w.enemies[w.mission.state.boss], w.enemies[w.mission.state.boss].max_hp * 0.08, 1, Vector3.ZERO)
					await wait(0.3)
				ok(w.over, "it ends")
				ok(Bots.report().bots.size() == who.size() and Bots.report().people == 1, "report: %s" % JSON.stringify(Bots.report()))
				await wait(2.0)
			else:
				me_go(w.mission.state.goal + Vector3(0, 0.3, 0))
				await wait(4.0)
			Net.return_to_lobby()
			await until("back in the lobby", func(): return scene() == "Lobby" and Net.world == null)
			ok(Bots.ids().map(Bots.name_of) == who, "with the same bots")
			await wait(1.0)
		Net.leave()
		await until("and out to the menu", func(): return scene() == "Menu" and Net.players.is_empty())
		await wait(1.0)

func _seats() -> void:
	await _start("forest", [])
	await invite("lobby")      # place 1
	Bots.add({"class": "guard", "level": 1})
	await _go_in("forest")
	var w := Net.world
	var m: Mission = w.mission
	tell("leave")
	await until("the friend is gone", func(): return w.people().size() == 1)
	var end := Time.get_ticks_msec() + 90000
	while m.state.at != m.plan.rest and Time.get_ticks_msec() < end:
		for s in w.sheets.values(): s.safe_until = INF
		if m.state.fight == -1: me_go(m.state.goal + Vector3(0.6, 0.3, 0))
		else: clear_foes()
		await wait(0.3)
	views = {}
	start(["--role=guest", "--token=" + NEW])
	await until("another friend takes the bot's place", func(): return Bots.people().size() == 2 and Bots.ids().is_empty(), 30.0)
	await until("and is there", func(): return views.values().any(func(v): return v.get("scene") == "World" and v.get("state", {}).get("bots", false)), 30.0)
	ok(Bots.took_part(), "that a bot has played isn't forgotten, on either PC")
	Profile.account.medals = {"boss": 2, "bots:boss": 1}
	Profile.medal("boss", 1)
	ok(Profile.account.medals.has("bots:boss"), "so the mark on a medal stays")
	Profile.medal("boss", 3)
	ok(Profile.account.medals.boss == 4 and Profile.account.medals.has("bots:boss"), "and a better one gets it")
	start(["--role=guest"])
	await until("the first friend comes back", func(): return Bots.people().size() == 3, 30.0)
	var places := Net.players.values().map(func(p): return p.slot)
	places.sort()
	ok(places == [0, 1, 2], "everybody has a place of their own: %s" % [places])
	await until("both see their world", func(): return views.size() == 2 and views.values().all(func(v): return v.get("scene") == "World" and v.has("hp")), 30.0)
	var ids := Bots.people().filter(func(id): return id != 1)
	for i in 2:
		w.sheets[ids[i]].hp = [11.0, 44.0][i]
	await until("and their own health", func(): return range(2).all(func(i): return is_equal_approx(views[ids[i]].get("hp", -1.0), w.sheets[ids[i]].hp)), 3.0)

func _alone() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Profile.data.level = 30
	Profile.build().abilities = ["music_box", "whirl"]
	Profile.data.consumables = {"spare_key": 2}
	await _start("forest", ["guard"])
	await _go_in("forest")
	var w := Net.world
	ok(PhotoMode.allowed(w) and HudDown.key_works(), "with a bot there are photos and Spare Keys")
	me_go(w.mission.state.goal + Vector3(0, 0.3, 0))
	await until("a fight", func(): return w.mission.state.fight == 1 and w.living_enemies() > 0)
	await wait(1.0)
	var me: Player = w.local_player()
	var bot: int = Bots.ids()[0]
	w.sheets[1].merge({"safe_until": INF, "hp": 10.0, "own": 0.0, "own_at": INF}, true)      # the shield does not come back by itself
	var foe: Enemy = Autopilot.nearest_foe()
	foe.max_hp = 100000.0
	foe.hp = 100000.0
	foe.global_position = me.global_position + Vector3(1.5, 0, 0)
	Net.submit_ability.rpc_id(1, 0, me.global_position, 0.0, Vector3.ZERO)
	Net.submit_ability.rpc_id(1, 1, me.global_position, 0.0, Vector3.ZERO)
	var photo := PhotoMode.in_mission(w)
	w.hud.add_child(photo)
	await get_tree().process_frame
	ok(get_tree().paused, "Photo mode stops the game")
	var hp: float = w.sheets[1].hp
	var its: float = foe.hp
	var own: float = w.sheets[1].own
	await wait(4.0)
	ok(w.sheets[1].hp == hp and w.sheets[1].own == own and foe.hp == its, "Music Box and Whirl stand still, too (%.1f to %.1f, %.0f to %.0f)" % [hp, w.sheets[1].hp, its, foe.hp])
	photo.close()
	await until("then the music goes on", func(): return not get_tree().paused and w.sheets[1].own > own, 5.0)
	for id in [bot, 1]:      # both fall
		w.sheets[id].safe_until = 0.0
		w._host_lose_hp(id, 99999.0)
	await wait(2.0)
	ok(w.sheets[1].down and not w.over, "with the bot down as well there is time for the key")
	Net.submit_consumable.rpc_id(1, "spare_key", me.global_position, Vector3.ZERO)
	await until("and it winds you up", func(): return not w.sheets[1].down and not w.over, 2.0)
