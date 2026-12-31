extends "res://dev/comeback_check.gd"
## Development only: Hardcore. One life each, whatever tries to get somebody up; what it pays, and when.
## With two guests in real processes and a bot. Its scene has the same root name as net_check.
##   tools/run --headless res://dev/hardcore_check.tscn -- --autopilot= --port=42600

var _rested := []

func _init() -> void: case = "hardcore"

func _hardcore() -> void:
	_pay()
	await _open()
	var rui := await _choose()
	await _one_life(rui)
	await _lost()
	await _alone()

## The money side alone, without a mission.
func _pay() -> void:
	print("--- what it pays")
	Net.phase = "mission"
	Net.mission.merge({"hardcore": true, "run": 77, "difficulty": 2, "boss": "boss", "world": "table"}, true)      # toys of level 20 learn in full there
	Profile.data.level = 20
	Profile.data.xp = 0
	Profile.begin_run()
	Hardcore.began()
	var drop := {"gold": 0, "xp": 40, "items": [], "consumables": []}
	Profile.collect(drop)
	Profile.collect(drop)
	ok(Profile.run.xp == 80, "on the way only the ordinary XP")
	Profile.begin_run()      # crashed and came back: the same mission
	Hardcore.began()
	Profile.collect(drop)
	Hardcore.ended(true)
	ok(Profile.run.xp == 40 + 120 and Profile.data.xp == 240 and Profile.run.hardcore == 120, "a win pays all of it once more, a crash in between forgets nothing (%d)" % Profile.data.xp)
	Hardcore.ended(true)
	Hardcore.began()
	Hardcore.ended(true)
	ok(Profile.data.xp == 240, "and never twice")
	ok(Hardcore.skull("boss") == 3 and not Hardcore.with_bots("boss") and Profile.run.skull == "boss", "a skull for the boss")
	Net.mission.run = 78
	Profile.begin_run()
	Hardcore.began()
	Profile.collect(drop)
	Hardcore.ended(false)
	ok(Profile.data.xp == 280 and Profile.run.hardcore == 0, "a defeat leaves the ordinary XP")
	Net.mission.merge({"run": 79, "hardcore": false}, true)
	Profile.begin_run()
	Hardcore.began()
	Profile.collect(drop)
	Hardcore.ended(true)
	ok(Profile.data.xp == 320 and not Profile.run.has("hardcore"), "without the switch nothing changes")
	ok(Hardcore.rule("no_revive", true) == "" and Hardcore.rule("no_revive", false) == "no_revive" and Hardcore.rule("turbo", true) == "turbo", "No reviving and Hardcore are not paid together")
	Profile.account.hardcore = {"run": 5.0, "xp": -3.0}
	Profile._whole_account()
	ok(Profile.account.hardcore == {"run": 5, "xp": 0} and TrophyShelf.medal("boss") == 0, "saves stay tidy, a skull is no medal by itself")
	Net.phase = "lobby"
	Profile.account.medals = {}

func _choose() -> int:
	print("--- the switch")
	bring(ANA)
	var rui := bring(RUI)
	await until("two friends join", func(): return at(ANA) and at(RUI) and views.size() == 2, 30.0)
	Bots.add({"class": "engineer", "level": 2})
	var lobby := get_tree().current_scene
	lobby.choose_modifier("no_revive")
	lobby.choose_hardcore(true)
	ok(lobby.modifier == "", "it takes the rule No reviving away")
	lobby.choose_difficulty(2)
	await until("the guests see it", func(): return [ANA, RUI].all(func(t): return views[at(t)].get("hardcore") == true), 5.0)
	lobby.start()
	await until("a mission of three and a bot", func(): return Net.world != null and plays(ANA) and plays(RUI) and Net.world.sheets.size() == 4, 40.0)
	return rui

func _safe() -> void:
	for id in Net.world.sheets:
		Net.world.sheets[id].safe_until = 1e9

func _one_life(rui: int) -> void:
	print("--- whoever falls stays down")
	var w := Net.world
	var m: Mission = w.mission
	_safe()
	ok(Hardcore.on() and Net.mission.hardcore, "everybody knows")
	var bot: int = Bots.ids()[0]
	for id in [at(RUI), bot]:
		w.sheets[id].perk.stand_again = INF
		w._host_lose_hp(id, 99999.0)
	await wait(0.5)
	var fallen := func(): return w.sheets[at(RUI)].down and w.sheets[bot].down and w.sheets[at(RUI)].hp == 0.0
	ok(fallen.call() and w.is_out(at(RUI)) and w.is_out(bot), "a guest and a bot are out")
	w.host_help_up(at(RUI), 0.5)
	w._host_revive(at(RUI), 1.0)
	w.host_heal(at(RUI), 50.0, true, "oil_can")
	w.host_shield(at(RUI), 50.0)
	ok(not m.helper_may_wind(at(RUI)) and fallen.call(), "no friend, no found helper, no oil")
	w.finisher._host_part("guard", 1, w.sheets[at(RUI)].pos, 1.0)
	w.sheets[1].pos = w.sheets[at(RUI)].pos
	me_go(w.sheets[at(RUI)].pos)
	order.rpc_id(at(RUI), "stock", [])
	order.rpc_id(at(RUI), "cheat", ["spare_key"])
	await wait(4.0)
	ok(fallen.call() and w.sheets[at(RUI)].revive == -1.0, "no ultimate, finisher or Spare Key, and nobody winds them up")
	ok(views[at(RUI)].watch in [1, at(ANA)], "their camera shows a friend who stands")
	ok(views[at(ANA)].watch == at(ANA), "others see themselves")
	crash(rui)
	await until("the fallen one is gone", func(): return at(RUI) == 0, 45.0)
	bring(RUI)
	await until("and back", func(): return plays(RUI), 40.0)
	ok(sheet(RUI).down and w.is_out(at(RUI)), "still fallen")

	print("--- the rest stop and the end")
	await _to_boss()
	ok(m.state.rested and fallen.call(), "the rest stop leaves them where they are")
	ok(_rested == [w.sheets[1].stats.max_hp, w.sheets[1].own_max], "and still mends the living")
	_safe()
	var gone := at(RUI)
	order.rpc_id(gone, "leave", [])
	await until("leaves again", func(): return at(RUI) == 0, 8.0)
	bring(RUI)
	await until("back after the rest", func(): return plays(RUI), 40.0)
	ok(sheet(RUI).down, "the rest stop does not help those who were away, either")
	w.host_give_loot(w.sheets[1].pos, func(_s): return {"gold": 0, "xp": 30, "items": [], "consumables": []})
	await until("the fallen find XP like the others", func(): return [ANA, RUI].all(func(t): return views[at(t)].get("xp", 0) >= 30), 5.0)
	m._win()
	await wait(1.0)
	ok(fallen.call(), "the ending gets nobody up")
	w.host_finish(true)
	await until("everybody sees the results", func(): return [ANA, RUI].all(func(t): return views[at(t)].results), 15.0)
	await wait(0.5)
	ok(Profile.run.hardcore > 0 and Profile.run.xp == Profile.run.hardcore * 2 and [ANA, RUI].all(func(t): return views[at(t)].paid > 0 and views[at(t)].xp == views[at(t)].paid * 2), "double XP for all three, the fallen one, too: %s %s %s" % [Profile.run.xp, views[at(ANA)].xp, views[at(RUI)].xp])
	ok(Hardcore.skull(Net.mission.boss) == 3 and Hardcore.with_bots(Net.mission.boss), "a skull, marked because a bot helped")
	var first := at(ANA)
	var before: int = views[first].wins
	(multiplayer as SceneMultiplayer).disconnect_peer(first)
	Net._on_peer_left(first)
	bring(ANA)
	await until("who comes back to the results", func(): return at(ANA) != first and plays(ANA) and views[at(ANA)].results, 40.0)
	ok(views[at(ANA)].paid == -1 and views[at(ANA)].wins <= before, "is not paid again, nor is the win counted twice: %s, %s wins" % [views[at(ANA)].paid, views[at(ANA)].wins])
	Net.return_to_lobby()
	await until("all go to the lobby", func(): return scene() == "Lobby" and [ANA, RUI].all(func(t): return at(t) and views[at(t)].scene == "Lobby"), 20.0)
	ok(get_tree().current_scene.hardcore, "the switch stays as it was")

func _lost() -> void:
	print("--- lost")
	await wait(1.0)
	get_tree().current_scene.start()
	await until("another mission", func(): return Net.world != null and plays(ANA) and plays(RUI), 40.0)
	var w := Net.world
	w.host_give_loot(w.sheets[1].pos, func(_s): return {"gold": 0, "xp": 30, "items": [], "consumables": []})
	await wait(0.6)
	var xp: int = Profile.run.xp
	for id in w.people():
		w.sheets[id].perk.stand_again = INF
		w._host_lose_hp(id, 99999.0)
	await until("all people down ends it at once, bot or not", func(): return w.over, 3.0)
	await wait(0.6)
	ok(Profile.run.xp == xp and Profile.run.hardcore == 0 and views[at(RUI)].paid == 0, "only the ordinary XP (%d)" % xp)
	Net.return_to_lobby()
	await until("back", func(): return scene() == "Lobby", 20.0)

func _alone() -> void:
	print("--- alone")
	Net.leave()
	await wait(2.0)
	Net.host()
	await until("a lobby", func(): return scene() == "Lobby", 15.0)
	await wait(0.5)
	get_tree().current_scene.choose_hardcore(true)
	get_tree().current_scene.start()
	await until("a mission alone", func(): return Net.world != null and Net.world.local_player() != null, 20.0)
	var w := Net.world
	await wait(1.0)
	Profile.data.consumables = {"spare_key": 3}
	w.sheets[1].safe_until = 0.0
	w.sheets[1].perk.stand_again = INF
	w._host_lose_hp(1, 99999.0)
	await wait(0.3)
	w.local_player()._use_consumable("spare_key", "belt_4")
	Net.submit_consumable("spare_key", w.local_player().global_position, Vector3.ZERO)
	ok(w.sheets[1].down and Profile.count("spare_key") == 3, "no Spare Key")
	await until("a fall ends it", func(): return w.over, 3.0)

## Like the other checks go there, but nobody is patched up on the way, and the host arrives at the rest stop hurt.
func _to_boss() -> void:
	var m: Mission = Net.world.mission
	m.rest_reached.connect(func(_i): _rested = [Net.world.sheets[1].hp, Net.world.sheets[1].own])
	var end := Time.get_ticks_msec() + 120000
	while m.state.boss == -1 and Time.get_ticks_msec() < end:
		if not m.state.rested:
			Net.world.sheets[1].merge({"hp": 20.0, "own": 0.0, "own_at": Net.world.now()}, true)
		if m.state.fight == -1:
			both_go()
		else:
			clear_foes()
		await wait(0.3)
	print("rested ", _rested, " boss ", m.state.boss)
