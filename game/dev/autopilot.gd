extends Node
## Development only. Plays a scripted session through the real controls and network,
## checks the results, and saves screenshots. Does nothing in a normal launch.
##   -- --autopilot=host|guest|bot --name=Ana --hero=1 --shots=/abs/dir

var active := false
var role := ""
var shots := ""
var hero := 0
var failures := 0

func _enter_tree() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--autopilot="): role = value
		elif arg.begins_with("--shots="): shots = value
		elif arg.begins_with("--name="): Net.my_name = value
		elif arg.begins_with("--hero="): hero = int(value)
	active = role != ""

func _ready() -> void:
	if active:
		get_tree().create_timer(55.0).timeout.connect(func(): check(false, "finished in time"); get_tree().quit(1))
		call_deferred("_run_" + role)
		if not "--keep-vsync" in OS.get_cmdline_user_args():
			Net.set_background.call_deferred(true)   # test windows are often hidden

var _last_frame := 0

## Reports freezes, which matter most on a first launch while shaders compile.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if active and role != "bot" and now - _last_frame > 500:
		print("[%s] FREEZE %d ms at %d ms" % [role, now - _last_frame, now])
	_last_frame = now

## Host alone, just long enough to load everything once.
func _run_load() -> void:
	await wait(1.0)
	get_tree().current_scene.host()
	await until(func(): return Net.world != null and me() != null, "enters world", 40.0)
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

## From this side, knockback pushes the enemy toward the middle of the island.
func _outward(foe: Enemy) -> Vector3:
	return (foe.global_position * Vector3(1, 0, 1)).normalized()

func _run_host() -> void:
	await wait(1.5)
	await shot("01_menu")
	get_tree().current_scene.host()
	await until(func(): return Net.world != null and me() != null, "host enters world")
	await wait(0.5)
	await shot("02b_swoop_in")
	await wait(1.6)
	await shot("03_host_waiting")
	await until(func(): return Net.players.size() == 4, "four players connected", 30.0)
	await wait(1.2)
	await shot("04_party_joined")
	# Fight the first dummy.
	var foe: Enemy = Net.world.enemies[1]
	await walk_to(foe.global_position + Vector3(2.2, 0, 0))
	await walk_to(foe.global_position + _outward(foe) * 1.7, 0.4)
	await swing(foe)
	await wait(0.17)
	await shot("06_attack")
	await until(func(): return foe.hp < 60, "attack damages enemy", 2.0)
	for i in 14:
		if foe.is_dead(): break
		await walk_to(foe.global_position + _outward(foe) * 1.7, 0.5, 1.5)
		if i == 1: shot_later("07_combo_finisher", 0.3)
		await swing(foe)
		await wait(0.3)
	check(foe.is_dead(), "enemy dies")
	check(me().hp == 100, "host fought without falling")
	await wait(0.4)
	await shot("08_enemy_down")
	await until(func(): return not foe.is_dead(), "enemy respawns", 5.0)
	await wait(0.35)
	await shot("09_enemy_respawn")
	await until(func(): return Net.players.size() < 4, "host sees a guest leave", 25.0)
	await wait(0.4)
	await shot("13_guest_left")
	await wait(1.5)
	done()

func shot_later(file: String, delay: float) -> void:
	await wait(delay)
	await shot(file)

func _run_guest() -> void:
	await until(func(): return not Net.games.is_empty(), "guest finds the game by itself", 25.0)
	get_tree().current_scene.show_join(true)
	await wait(0.8)
	await shot("02_game_found")
	await _join_first()
	await until(func(): return Net.world != null and me() != null, "guest enters world")
	await until(func(): return Net.players.size() == 4, "guest sees four players", 30.0)
	await wait(0.6)
	var start := me().global_position
	Input.action_press("move_left")
	await wait(0.45)
	await shot("05_running")
	Input.action_release("move_left")
	check(me().global_position.distance_to(start) > 1.5, "guest can run")
	await wait(0.3)
	start = me().global_position
	Input.action_press("move_right")
	await tap("dodge")
	await wait(0.1)
	await shot("05b_dodge")
	await wait(0.25)
	Input.action_release("move_right")
	check(me().global_position.distance_to(start) > 3.0, "guest can dodge")
	# Damage from a guest has to go through the host.
	var foe: Enemy = Net.world.enemies[2]
	await walk_to(foe.global_position + Vector3(0.5, 0, 1.6))
	await swing(foe)
	await until(func(): return foe.hp < 60, "guest damages enemy through host", 2.0)
	# Cross the bridge, then step off.
	await walk_to(Vector3(2.7, 0, -9.2), 0.5)
	await walk_to(Vector3(4.2, 0, -14.4), 0.5)
	await shot("10_bridge")
	await walk_to(Vector3(7, 0, -22), 0.8)
	check(me().global_position.y > -0.5 and me().hp == 100, "guest crosses bridge")
	await walk_to(Vector3(4.2, 0, -14.4), 0.5)
	await walk_to(Vector3(9.0, 0, -13.0), 0.5, 1.0)
	check(me().global_position.y > -0.5 and me().hp == 100, "bridge railing holds")
	await walk_to(Vector3(4.2, 0, -14.4), 0.5)
	await walk_to(Vector3(7, 0, -22), 0.8)
	var rim := Vector3(0, 0, 1).rotated(Vector3.UP, GameCamera.YAW)
	await walk_to(Vector3(7, 0, -24) + rim * 6.0, 0.4)
	for i in 6:
		me().aim_override = rim
		await tap("attack")
		await wait(0.5)
	check(me().global_position.y > -0.5 and me().hp == 100, "attacking at an edge doesn't throw you off")
	_steer(0.0, 1.0)
	await until(func(): return me().state == Player.State.FALL, "guest falls off the edge", 5.0)
	await wait(0.12)
	await shot("11_falling")
	_steer(0, 0)
	await until(func(): return me().hp < 100, "fall costs health", 5.0)
	await wait(0.06)
	await shot("12_after_fall")
	check(me().global_position.y > -1.0, "guest is back on solid ground")
	await wait(1.0)
	check(me().global_position.y > -1.0, "guest stays on solid ground")
	await tap("pause")
	await wait(0.3)
	await shot("14_pause_menu")
	Net.leave()
	await wait(1.0)
	check(get_tree().current_scene.name == "Menu", "guest returns to menu")
	get_tree().current_scene.show_join(true)
	get_tree().current_scene.join("192.168.1")
	await wait(0.6)
	await wait(0.4)
	await shot("15_join_error")
	done()

func _run_bot() -> void:
	await until(func(): return not Net.games.is_empty(), "bot finds the game", 25.0)
	await wait(randf() * 0.5 + 0.8)
	await _join_first()
	await until(func(): return Net.world != null and me() != null, "bot enters world")
	var foe: Enemy = Net.world.enemies[3 if Net.my_name < "M" else 0]
	while Net.active and Net.world:
		if not foe.is_dead():
			await walk_to(foe.global_position + (me().global_position - foe.global_position).normalized() * 1.7, 0.5, 1.0)
			if Net.active and Net.world: await swing(foe)
		await wait(0.35)
		if not Net.world: break
	await wait(0.5)
	check(Net.last_message == "" and get_tree().current_scene.name == "Menu", "bot returned to menu when host closed")
	done()

func _run_none() -> void:
	pass      # dev scenes drive themselves
