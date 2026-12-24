extends Node
## Development only. Plays a scripted session through the real controls and network,
## checks the results, and saves screenshots. Does nothing in a normal launch.
##   -- --autopilot=host|guest|bot --name=Ana --hero=1 --shots=/abs/dir
## The party fights for real for a while; after that the host strikes enemies down itself,
## so a whole mission fits in about a minute.

var active := false
var role := ""
var shots := ""
var world_id := ""        ## --world=haunted plays every mission there
var boss_id := ""         ## --boss=b_chef makes that one wait at the end
var hero := 0
var party := 4            ## how many the host waits for
var called := "Player"
var failures := 0

func _enter_tree() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--autopilot="): role = value
		elif arg.begins_with("--world="): world_id = value
		elif arg.begins_with("--boss="): boss_id = value
		elif arg.begins_with("--shots="): shots = value
		elif arg.begins_with("--name="): called = value
		elif arg.begins_with("--party="): party = int(value)
		elif arg.begins_with("--hero="): hero = int(value) % 4
	active = role != ""

func _ready() -> void:
	if active:
		Net.my_name = called
		get_tree().create_timer(140.0, true, false, true).timeout.connect(func(): check(false, "finished in time"); get_tree().quit(1))
		call_deferred("_run_" + role)
		if not "--keep-vsync" in OS.get_cmdline_user_args():
			Net.set_background.call_deferred(true)   # test windows are often hidden

var _last_frame := 0

## Reports freezes, which matter most on a first launch while shaders compile.
func _process(_delta: float) -> void:
	# Tests leave the graphics card to whatever else the PC is doing.
	if active and not "--keep-vsync" in OS.get_cmdline_user_args() and not "--fixed-fps" in OS.get_cmdline_args() and not "--round" in OS.get_cmdline_user_args():      # that one checks the pace itself
		Engine.max_fps = 30
	var now := Time.get_ticks_msec()
	if active and role != "bot" and now - _last_frame > 500:
		print("[%s] FREEZE %d ms at %d ms" % [role, now - _last_frame, now])
	_last_frame = now

## Host alone, just long enough to load everything once.
func _run_load() -> void:
	await wait(1.0)
	get_tree().current_scene.host()
	await until(func(): return in_lobby(), "enters the lobby", 40.0)
	await wait(1.0)
	get_tree().current_scene.start()
	await until(func(): return in_world(), "enters the world", 40.0)
	await wait(2.5)
	await tap("attack")
	await wait(1.0)
	done()

func check(ok: bool, what: String) -> void:
	print("[%s] %s  %s" % [role, "PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func until(condition: Callable, what: String, limit := 12.0) -> bool:
	var end := Time.get_ticks_msec() + limit * 1000
	while Time.get_ticks_msec() < end:
		if condition.call():
			check(true, what)
			return true
		await get_tree().process_frame
	check(false, what)
	return false

func shot(file: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(file + ".png"))

func me() -> Player: return Net.world.local_player()

func in_world() -> bool: return Net.world != null and me() != null

func in_lobby() -> bool:
	return Net.active and get_tree().current_scene != null and get_tree().current_scene.name == "Lobby"

func hold(action: String, on: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	Input.parse_input_event(e)

func tap(action: String) -> void:
	hold(action, true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	hold(action, false)

func done() -> void:
	print("[%s] DONE failures=%d" % [role, failures])
	get_tree().quit(1 if failures else 0)

func walk_to(goal: Vector3, close := 0.6, limit := 6.0) -> void:
	var end := Time.get_ticks_msec() + limit * 1000
	while Time.get_ticks_msec() < end and Net.world:
		var to := goal - me().global_position
		to.y = 0
		if to.length() < close:
			break
		var local := to.normalized().rotated(Vector3.UP, -GameCamera.YAW)
		_steer(local.x, local.z)
		await get_tree().physics_frame
	_steer(0, 0)

func _steer(x: float, y: float) -> void:
	for pair in [["move_right", x], ["move_left", -x], ["move_down", y], ["move_up", -y]]:
		if pair[1] > 0.01: Input.action_press(pair[0], pair[1])
		else: Input.action_release(pair[0])

func swing(target: Node3D) -> void:
	me().aim_override = target.global_position - me().global_position
	await tap("attack")

func _join_first() -> void:
	# A freeze while shaders compile can briefly empty the list; the next search refills it.
	while Net.games.is_empty():
		await get_tree().process_frame
	get_tree().current_scene.join(Net.games.keys()[0])

func dress() -> void:
	var kit: String = ["knight", "barbarian", "mage", "rogue"][hero]
	Profile.data["class"] = ["guard", "brawler", "tinker", "puppet"][hero]
	Profile.set_look("top", kit)
	Profile.set_look("legs", kit)
	Profile.set_look("hat", ["knight", "barbarian", "mage", "none"][hero])
	Profile.set_look("cape", kit)

func nearest_foe(reach := 40.0) -> Enemy:
	var best: Enemy = null
	for foe: Enemy in Net.world.enemies.values():
		var far := foe.global_position.distance_to(me().global_position)
		if not foe.is_dead() and far < reach:
			reach = far
			best = foe
	return best

## Plays honestly, through the same controls a person uses.
func fight(seconds: float) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000
	while Time.get_ticks_msec() < end and in_world() and not Net.world.over:
		var foe := nearest_foe()
		if foe == null or me().is_down():
			await wait(0.2)
			continue
		var away := me().global_position - foe.global_position
		await walk_to(foe.global_position + away.normalized() * 1.6, 0.6, 0.7)
		if not in_world() or not is_instance_valid(foe):
			continue
		await swing(foe)
		if randf() < 0.3:
			await tap(["ability_1", "ability_2", "dodge"].pick_random())
		await wait(0.15)

## Follows the goal by stepping straight to it, so tests don't spend minutes walking.
func follow_goal() -> void:
	var goal: Variant = Net.world.mission.state.get("goal")
	if goal is Vector3 and not me().is_down():
		me().global_position = goal + Vector3(hero * 0.8 - 1.2, 0.3, 0.8)
		me().velocity = Vector3.ZERO

func _run_host() -> void:
	await wait(1.2)
	await shot("01_menu")
	dress()
	get_tree().current_scene.host()
	await until(func(): return in_lobby(), "host opens the lobby")
	await until(func(): return Net.players.size() == party, "everyone in the lobby", 40.0)
	await until(func(): return Net.players.values().filter(func(p): return p.ready).size() >= party - 1, "everyone else is ready", 15.0)
	await wait(0.6)
	await shot("03_lobby_party")
	for page in ["gear", "build", "look", "shop", "play"]:
		get_tree().current_scene.open_page(page)
		await wait(0.7)
		await shot("04_lobby_" + page)
	await _pick_world()
	get_tree().current_scene.start()
	await until(func(): return in_world(), "host starts the mission", 20.0)
	check(Net.world.realm.world_id == _expected_world(), "the mission is in the chosen world")
	_check_trees()
	await wait(0.8)
	await shot("05_arrival")
	await wait(1.6)
	await shot("05_start_island")
	await _play_mission(true)
	await wait(6.5)
	await shot("10_results")
	var gold: int = Profile.data.gold
	check(Profile.run.gold > 0 and Profile.data.xp + Profile.data.level > 1, "host earned gold and experience")
	Net.return_to_lobby()
	await until(func(): return in_lobby(), "host is back in the lobby")
	await wait(1.0)
	check(Net.players.size() == party, "the party stayed together")
	check(Profile.data.gold == gold, "gold came back to the lobby")
	check(get_tree().current_scene.world_id == _expected_world(), "the lobby remembers the chosen world")
	await shot("11_lobby_after")
	# A second mission without anyone reconnecting.
	get_tree().current_scene.start()
	await until(func(): return in_world(), "second mission starts", 20.0)
	await wait(2.5)
	check(Net.world.players.size() == party, "all of them are in the second mission")
	Net.leave()
	await wait(1.0)
	done()

## The host presses the globe button. Every PC expects the same world: --world, or the haunted one.
func _expected_world() -> String: return world_id if world_id != "" else "haunted"

## The globes on tables switch wind and see-through off on their own copies. Real trees keep theirs.
func _check_trees() -> void:
	var clear := 0
	var windy := 0
	for part: MultiMeshInstance3D in Net.world.realm.find_children("*", "MultiMeshInstance3D", true, false):
		for i in part.multimesh.mesh.get_surface_count():
			var m := part.multimesh.mesh.surface_get_material(i) as ShaderMaterial
			if m and m.get_shader_parameter("see_through"): clear += 1
			if m and m.get_shader_parameter("sway"): windy += 1
	check(clear > 0 and windy > 0, "trees still dissolve and sway after the lobby (%d, %d)" % [clear, windy])

func _pick_world() -> void:
	var lobby := get_tree().current_scene
	lobby._pages.play.map_button().pressed.emit()
	await wait(0.8)
	await shot("04_lobby_map")
	lobby.map.press(_expected_world())
	await wait(2.2)
	await shot("04_lobby_map_there")
	lobby.close_map()
	await wait(0.6)
	check(lobby.world_id == _expected_world() and lobby.stage.shown_world() == _expected_world(), "the picked globe is on the workbench")
	await shot("04_lobby_world")

func _play_mission(is_host_role: bool) -> void:
	var fought := false
	var last := ""
	var seen_boss := false
	var began := Time.get_ticks_msec()
	while in_world() and not Net.world.over and Time.get_ticks_msec() - began < 90000:
		var stage := "%s %s/%s" % [Net.world.mission.state.text, Net.world.mission.state.get("wave"), Net.world.mission.state.get("waves")]
		if is_host_role and stage != last:
			last = stage
			print("[host] %d s: %s" % [(Time.get_ticks_msec() - began) / 1000, stage])
		var boss: int = Net.world.mission.state.get("boss", -1)
		if Net.world.living_enemies() > 0:
			if not fought:
				fought = true
				shot_later("06_first_fight", 2.5)
				await fight(7.0)
				if in_world(): await shot("07_fight_later")
				if is_host_role: await _test_revive()
				Engine.time_scale = 2.5      # hurry through the middle, on every PC alike
			if boss >= 0 and not seen_boss:
				seen_boss = true
				Engine.time_scale = 1.0
				for i in 3:
					shot_later("08_boss_%d" % i, 2.0 + i * 1.7)
				await fight(6.5)
			if is_host_role and in_world():
				for foe: Enemy in Net.world.enemies.values():
					if not foe.is_dead():
						Net.world.host_strike(foe, 400.0 if foe.id == boss else 9999.0, 1, Vector3.RIGHT)
			await wait(0.25)
		else:
			follow_goal()
			if is_host_role:      # nobody here helps the fallen by itself
				for id in Net.world.sheets:
					Net.world.host_help_up(id, 0.5)
			await wait(0.35)
	Engine.time_scale = 1.0
	check(in_world() and Net.world.over, "the mission ends")
	check(seen_boss, "met the boss")
	if in_world():
		var apart := 0
		for p: Player in Net.world.players.values():
			if not p.is_local and p.max_hp == 100.0: apart += 1
		check(apart == 0, "sees everyone's real health")

func _test_revive() -> void:
	await until(func(): return Net.world.sheets.size() == Net.players.size(), "everyone has arrived", 20.0)
	var friend: int = Net.world.sheets.keys().filter(func(id): return id != 1).front()
	var s: Dictionary = Net.world.sheets[friend]
	for i in 40:       # friends dodge, so keep trying
		if s.down: break
		s.safe_until = 0.0
		Net.world.host_hurt_player(friend, 9999.0)
		await wait(0.05)
	await wait(0.4)
	check(Net.world.players[friend].is_down(), "a friend can go down (state %d, hp %d, down %s)" % [s.state, s.hp, s.down])
	for i in 40:       # winding takes 6 s alone, and stops while the helper is being hit
		if not s.down: break
		Net.world.sheets[1].merge({"hit_at": -9.0, "safe_until": Net.world.now() + 1.0, "down": false, "hp": Net.world.sheets[1].stats.max_hp}, true)
		me().global_position = s.pos + Vector3(0.8, 0.2, 0)
		await wait(0.25)
		if i == 4: await shot("07b_reviving")
	await wait(0.2)
	check(not s.down and not Net.world.players[friend].is_down(), "standing close winds a friend back up")

func shot_later(file: String, delay: float) -> void:
	await wait(delay)
	await shot(file)

func _run_guest() -> void:
	dress()
	await until(func(): return not Net.games.is_empty(), "guest finds the game by itself", 40.0)
	get_tree().current_scene.show_join(true)
	await wait(0.8)
	await shot("02_game_found")
	await _guest_plays()
	await tap("pause")
	await until(func(): return not Net.active, "guest notices the host closing", 15.0)
	await wait(0.6)
	check(get_tree().current_scene.name == "Menu", "guest returns to the menu")
	check(Profile.account.last_host.get("ip", "") != "", "guest remembers the host")
	get_tree().current_scene.show_join(true)
	get_tree().current_scene.join("192.168.1")
	await wait(0.8)
	await shot("15_join_error")
	done()

func _run_bot() -> void:
	dress()
	await until(func(): return not Net.games.is_empty(), "bot finds the game", 40.0)
	await wait(randf() * 0.5)
	await _guest_plays()
	await until(func(): return not Net.active, "bot notices the host closing", 15.0)
	done()

func _guest_plays() -> void:
	await _join_first()
	await until(func(): return in_lobby(), "joins the lobby")
	check(Net.players[Net.my_id()].loadout.look.top == Profile.data.look.top, "own look arrives in the lobby")
	Net.set_ready(true)
	await until(func(): return in_world() or in_lobby() and get_tree().current_scene.world_id == _expected_world(), "hears which world the host picked", 60.0)
	await wait(0.4)      # the host gives everyone time to look
	if in_lobby(): check(get_tree().current_scene.stage.shown_world() == _expected_world(), "sees it on the workbench")
	await until(func(): return in_world(), "follows the host into the mission", 60.0)
	check(Net.world.realm.world_id == _expected_world(), "enters the same world as the host")
	await _play_mission(false)
	await wait(5.5)
	if role == "guest": await shot("12_guest_results")
	check(Profile.run.gold > 0, "earned own gold")
	var gold: int = Profile.data.gold
	await until(func(): return in_lobby(), "returns to the lobby with the host", 20.0)
	check(Profile.data.gold == gold and Net.players.size() == party, "keeps the gold and the party")
	await until(func(): return in_world(), "joins the second mission without reconnecting", 20.0)
	if role == "guest": await wait(1.0)

func _run_none() -> void:
	pass      # dev scenes drive themselves
