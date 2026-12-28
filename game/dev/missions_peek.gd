extends Node
## Development only: pictures of house rules, goals, coin spots, helpers, surprises, champions and results.
##   tools/peek res://dev/missions_peek.tscn -- --autopilot=none --port=42050 --dir=/abs --only=lobby,spots
## Parts: lobby join mission spots helper piggy rain champs hands dark down words win solo fail

var _dir := "/tmp"
var _only := ""
var w: Node
var m: Mission

func _wants(what: String) -> bool: return _only == "" or what in _only.split(",")

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func shot(what: String) -> void:
	MenuAudit.report(get_tree().root, what)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, what])

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): _only = arg.get_slice("=", 1)
		if arg == "--pt": TranslationServer.set_locale("pt_BR")
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.my_name = "Ana"
	Profile.data.level = 8
	Profile.data.gold = 430
	Net.host()
	await wait(1.2)
	if _wants("lobby"): await _lobby()
	if _wants("join"):
		await _join()
		Net.host()
		await wait(1.2)
	await _mission()
	get_tree().quit()

func _lobby() -> void:
	Profile._path = "user://peek_only.json"      # locks don't count for throwaway saves
	Profile.account.beaten = {"forest": 2}
	var lobby := get_tree().current_scene
	lobby._changed()
	await wait(1.6)
	await shot("lobby")
	lobby.open_map()
	await wait(0.6)
	lobby.map.press("frozen")
	await wait(0.6)
	await shot("lobby_locked")
	lobby._popup.close()
	await wait(0.2)
	lobby._pages.play._rule.pressed.emit()
	await wait(0.7)
	await shot("lobby_rules")
	lobby._popup.close()
	lobby.choose_modifier("glass")
	Profile._path = ""
	lobby.choose_world("desert")
	await wait(1.6)
	await shot("lobby_rule_on")
	lobby.choose_world("forest")
	lobby.choose_modifier("")

func _join() -> void:
	Profile.account.last_host = {"ip": "192.168.0.10", "name": "Rui", "run": 77}
	Net.leave()
	await wait(1.6)
	var game := {"players": 2, "max": 6, "v": Net.PROTOCOL, "seen": Time.get_ticks_msec() + 9000}
	Net.games["192.168.0.10"] = game.merged({"name": "Rui", "phase": "mission", "run": 77})
	Net.games["192.168.1.31"] = game.merged({"name": "Bia", "phase": "mission", "run": 5})
	Net.games["192.168.1.32"] = game.merged({"name": "Leo", "phase": "lobby", "run": 0})
	Net.games_changed.emit()
	get_tree().current_scene.show_join(true)
	await wait(0.7)
	await shot("join")
	Net.games.clear()

func _friends() -> void:
	for i in 3:
		var info: Dictionary = Net.players[1].duplicate(true)
		info.merge({"name": ["Maximiliana WW", "Rui", "Bartholomew Gw"][i], "slot": i + 1}, true)
		info.loadout["class"] = ["puppet", "tinker", "engineer"][i]
		Net.players[i + 2] = info
	Net.players_changed.emit()
	for id in w.sheets:
		w.sheets[id].safe_until = 1e9

func go(id: int, pos: Vector3) -> void:
	w.players[id].global_position = pos
	w.players[id].velocity = Vector3.ZERO
	w.sheets[id].pos = pos

func quiet() -> void:
	m._running = false
	for foe: Enemy in w.enemies.values(): foe.gone = true

func _begin(hard: int, wish: Dictionary, rule := "") -> void:
	Mission.wanted = wish
	Net.start_mission(hard, "forest", rule)
	await wait(3.0)
	w = Net.world
	m = w.mission
	w.sheets[1].safe_until = 1e9

func _back() -> void:
	Net.return_to_lobby()
	await wait(1.6)

func _look(at: Vector3) -> void:
	go(1, at)
	w.camera.snap()

func _mission() -> void:
	if ["mission", "spots", "helper", "piggy", "rain", "champs", "hands", "words", "down", "win"].any(_wants):
		await _begin(3, {"helper": true, "who": "pop", "lock": "chest", "surprise": ""}, "glass")
		m.surprises.kind = ""
		if _wants("mission"):
			m.state.goals[0].done = true
			m.state.goals[1].gems = 2
			await wait(3.0)
			await shot("goals")
			w.hud.big.open()
			await wait(1.2)
			await shot("goals_map")
			w.hud.big.close()
			await wait(0.5)
		quiet()
		m.state.next = 3
		m.state.closed = []
		m._show_state(true)
		await wait(0.3)
		if _wants("spots"): await _spots()
		if _wants("helper"): await _helper()
		if _wants("champs"):
			await _champs()
			await _champs(true)
		if _wants("piggy"):
			m.waves.spawn(["piggy", 0], 1)
			var pig: Enemy = w.enemies.values()[-1]
			pig.set_physics_process(false)
			pig.visual.rotation.y = -0.5
			_look(pig.global_position + Vector3(2.0, 0.1, 1.0))
			await wait(0.8)
			await shot("piggy")
			pig.gone = true
		if _wants("rain"):
			_look(m.plan.islands[1].center + Vector3.UP * 0.1)
			m.surprises._begin("rain", 1)
			await wait(4.2)
			await shot("rain")
		if _wants("hands"):
			var arena: Dictionary = m.plan.islands[m.plan.arena]
			m.state.fight = m.plan.arena      # so nobody is brought back
			m.state.next = m.plan.arena + 1
			_look(arena.center + Vector3(3, 0.1, 5))
			await wait(0.5)
			w.sheets[1].safe_until = 1e9
			m._running = true      # so it can wait for its next beat
			m.hands.strike(1.0)
			await wait(1.2)
			await shot("hands_warn")
			await wait(0.62)
			await shot("hands_fall")
			await wait(0.3)
			await shot("hands_lie")
			await wait(1.5)
		if _wants("words"):
			Net.world_event.rpc("mission_words", [1])
			await wait(2.2)
			await shot("words")
			await wait(3.0)
		if _wants("down") or _wants("win"):
			_friends()
			await wait(0.5)
		if _wants("down"): await _down()
		if _wants("win"): await _win(true)
		await _back()
	if _wants("pad"):
		await _begin(0, {"lock": "pad", "helper": true, "who": "patch"})
		quiet()
		m.state.next = 2
		m.state.closed = []
		m._show_state(true)
		for i in m.state.spots.size():
			_look(m.spots.view(i).stand_at() + Vector3(1.9, 0.1, 0.9))
			await wait(1.0)
			await shot("pad_%d" % i)
		await _back()
	if _wants("stall"):
		await _begin(int(_arg_hard()), {"helper": true})
		quiet()
		m.state.next = m.plan.arena
		m.state.closed = []
		m._show_state(true)
		for i in m.state.spots.size():
			if m.state.spots[i].kind == "stall" and m.state.spots[i].what == "help":
				_look(m.spots.view(i).stand_at() + Vector3(2.4, 0.1, 1.6))
				await wait(1.5)
				await shot("stall_%d" % i)
				Profile.data.gold = 40
				go(1, m.spots.view(i).stand_at())
				await wait(2.5)
				await shot("stall_%d_paying" % i)
		await _back()
	if _wants("dark"):
		await _begin(2, {"helper": true}, "dark")
		await wait(1.5)
		go(1, m.plan.islands[1].center + Vector3(0, 0.1, 2))
		await wait(4.0)
		await shot("dark")
		await _back()
	if _wants("solo"):
		await _begin(1, {})
		quiet()
		await _win(false)

func _arg_hard() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hard="): return arg.get_slice("=", 1)
	return "2"

func _spots() -> void:
	for i in m.state.spots.size():
		if m.state.spots[i].kind == "chest":
			m.state.next = 3
			_look(m.spots.view(i).stand_at() + Vector3(1.6, 0.1, 1.2))
			await wait(1.0)
			await shot("chest_near")
			go(1, m.spots.view(i).stand_at() + Vector3(0.2, 0.1, 0.2))
			await wait(1.9)
			await shot("chest_paying")
			Profile.data.gold = 900
			await wait(5.0)
			await shot("chest_open")

func _helper() -> void:
	for i in m.state.spots.size():
		if m.state.spots[i].kind == "helper":
			_look(m.spots.view(i).stand_at() + Vector3(1.7, 0.1, 0.6))
			await wait(1.0)
			await shot("helper_asleep")
			m.host_wake_helper(i)
			m.state.spots[i].done = true
			m._send()
			await wait(1.6)
			var foe: Enemy = w.spawn_enemy("minion", m.helper.global_position + Vector3(3.5, 0.1, 1.5))
			foe.max_hp = 900.0
			foe.hp = 900.0
			await wait(1.7)
			await shot("helper_pop")
			foe.gone = true
			m.helper.queue_free()
			await wait(0.2)
			m._make_helper("patch", w.players[1].global_position + Vector3(1.4, 0.1, 0.6))
			await wait(1.4)
			await shot("helper_patch")
			m.helper.queue_free()

func _champs(other := false) -> void:
	var c: Vector3 = m.plan.islands[1].center
	_look(c + Vector3(0, 0.1, 4.0))
	var i := 0
	for mark in [Champion.QUICK, Champion.BUBBLE, Champion.POPPER, Champion.MENDER, Champion.GOLDEN]:
		var foe: Enemy = w.spawn_enemy((["rogue", "minion", "warrior", "mage", "minion"] if not other else ["h_ghost", "f_bot", "h_jack", "f_drone", "f_scoot"])[i], c + Vector3(i * 2.0 - 3.0, 0.1, 1.5 - i * 0.5), {"mark": mark})
		foe.set_physics_process(false)
		i += 1
	await wait(1.4)
	await shot("champs_other" if other else "champs")
	for foe: Enemy in w.enemies.values(): foe.gone = true
	await wait(0.4)

func _down() -> void:
	var c: Vector3 = m.plan.islands[1].center
	for id in w.sheets:
		go(id, c + Vector3(id * 1.6 - 4.0, 0.1, 1.0))
	w.camera.snap()
	w.sheets[2].merge({"down": true, "hp": 0.0, "revived": 9}, true)
	w.sheets[1].merge({"down": true, "hp": 0.0}, true)
	await wait(1.4)
	await shot("down_help")
	w.sheets[1].revived = 9
	await wait(1.2)
	await shot("down_out")
	for id in w.sheets: w.sheets[id].merge({"down": false, "hp": 90.0, "revived": 0}, true)

func _win(party: bool) -> void:
	for id in w.sheets:
		w.tally.add(id, ["crates", "cliff", "rolls", "healed"][id - 1], [22.0, 4.0, 50.0, 400.0][id - 1])
	for i in 7:
		Profile.collect({"gold": 23, "xp": 14, "items": [Loot.make(GameData.items().keys()[(i * 5) % 19], i % 4, 3)], "consumables": []})
	if party:
		Profile.run.gems = 3
		Profile.run.opened = ["frozen"]
		Profile.run.feats = [["Use 600 gadgets", false]]
	w.host_finish(true)
	await wait(1.7)
	await shot("win_early" if party else "solo_early")
	await wait(6.0)
	await shot("win" if party else "solo")
