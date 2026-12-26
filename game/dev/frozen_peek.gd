extends Node
## Development only: pictures of Frozen Music Box: its enemies, its boss, its twist and the clock.
##   tools/peek res://dev/frozen_peek.tscn -- --autopilot=none --port=N --world=frozen --out=/abs/dir --what=close|marks|play|boss|twist|clock|globe [--moves=baton,pipes,slide,notes,stage,chorus,snooze,die] [--kinds=i_dancer]
## What a guest sees: --what=host headless and --what=guest in a window, both on the same --port.
var out := ""
var what := "close"
var moves: Array = []             ## --moves=slide,stage: only these of the boss
var kinds: Array = []
var world: Node
var home := Vector3.ZERO

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.get_slice("=", 1)
		if arg.begins_with("--what="): what = arg.get_slice("=", 1)
		if arg.begins_with("--moves="): moves = Array(arg.get_slice("=", 1).split(","))
		if arg.begins_with("--kinds="): kinds = Array(arg.get_slice("=", 1).split(","))
	await get_tree().process_frame
	get_tree().current_scene = null
	if what == "globe":
		await _globe()
		get_tree().quit()
		return
	if what == "guest":
		Net.join("127.0.0.1")
	else:
		Net.host()
		await wait(0.4)
		while what == "host" and Net.players.size() < 2:
			await wait(0.2)
		await wait(0.5)
		Net.start_mission(0)
	while Net.world == null:
		await get_tree().process_frame
	world = Net.world
	world.mission._running = false
	if what == "guest":
		await _guest()
		return
	await wait(2.0)
	world.sheets[1].safe_until = INF
	var plan: LevelPlan = world.realm.plan
	if kinds.is_empty():
		kinds = plan.world.kinds.values() + ([plan.world.boss, "i_yeti", "i_mouse", "i_globe"] if what == "close" else [])
	home = plan.boss_spot if what in ["boss", "host"] else plan.islands[1].center
	_go(home + Vector3(0, 0, 5))
	await call("_" + what)
	get_tree().quit()

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, file])

func _go(at: Vector3) -> void:
	world.local_player().global_position = at + Vector3.UP * 0.1
	world.camera.snap()

func _camera() -> Camera3D:
	world.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 30.0
	world.add_child(cam)
	cam.make_current()
	return cam

## Everybody in a row, from near.
func _close() -> void:
	var cam := _camera()
	for kind in kinds:
		var foe: Enemy = world.spawn_enemy(kind, home + Vector3(0, 0.1, 0))
		var tall: float = foe.look.size
		foe.set_physics_process(false)
		await wait(3.0 if tall > 1.7 else 1.2)
		var far := 17.0 if tall > 1.7 else 5.5 * tall
		for turn: float in [0.5, 2.6]:
			foe.visual.rotation.y = 0.0
			cam.global_position = foe.global_position + Vector3(sin(turn), 0.42, cos(turn)) * far + Vector3.UP * tall
			cam.look_at(foe.global_position + Vector3.UP * (3.0 if tall > 1.7 else 1.15 * tall))
			await wait(0.15)
			await shot("close_%s_%d" % [kind, int(turn)])
		foe.gone = true
		world._remove_enemy(foe.id)
		await wait(0.2)

## The six landmarks one after another on the same spot, with a toy in front, through the game's camera.
func _marks() -> void:
	var realm: Realm = world.realm
	home = realm.plan.islands[1].center
	world.hud.visible = false
	var dresser = LevelDressing.of(realm.plan.world).new(realm, 1)
	for mark: String in realm.plan.world.landmarks:
		var before := realm.get_child_count()
		dresser.call("_mark_" + mark, home)
		world.local_player().global_position = home + Vector3(0.4, 0.1, 4.4).rotated(Vector3.UP, GameCamera.YAW)
		world.camera.snap()
		await wait(0.8)
		await shot("mark_" + mark)
		for i in range(before, realm.get_child_count()):      # hidden, not freed: some of them turn
			if realm.get_child(i) is Node3D: realm.get_child(i).hide()

## Each kind doing its thing, through the game's camera.
func _play() -> void:
	for kind in kinds:
		for i in 3 if kind != "i_cracker" else 2:
			world.spawn_enemy(kind, home + Vector3(5.0, 0.1, 0).rotated(Vector3.UP, i * 2.0 + 0.4))
		for i in 7 if kind != "i_snowman" else 11:
			await wait(0.7)
			await shot("play_%s_%d" % [kind, i])
		for foe in world.enemies.values(): world.host_strike(foe, 1e6, 1, Vector3.ZERO)
		await wait(0.35)
		await shot("play_%s_dead" % kind)
		await wait(1.0)

func _boss() -> void:
	var boss = world.spawn_enemy(world.realm.plan.world.boss, home)
	world.mission.state.boss = boss.id
	for i in 4 if moves.is_empty() else 0:
		await wait(0.65)
		await shot("boss_arrive_%d" % i)
	await wait(1.5 if moves.is_empty() else 4.0)
	for move in moves if moves else ["baton", "pipes"]:
		if move == "die":
			break
		boss.phase = {"stage": 1, "chorus": 1, "notes": 2}.get(move, 0)
		boss._drop_plan()
		boss._rest = 1e6
		boss._choose_target()
		await wait(0.5)
		boss.call("_do_" + move)
		var n := 0
		while not boss._plan.is_empty() and n < 9:
			await wait(0.5)
			await shot("boss_%s_%d" % [move, n])
			n += 1
		boss._drop_plan()
		await wait(0.8)
	if moves and not "die" in moves:
		return
	boss.phase = 0
	boss._safe = false
	boss.host_damage(1e6, Vector3.ZERO)
	await wait(0.7)
	await shot("boss_phase")
	await wait(2.0)
	boss.phase = 2
	boss._safe = false
	boss.host_damage(1e6, Vector3.ZERO)
	for i in 10:
		await wait(0.45)
		await shot("boss_die_%d" % i)

func _twist() -> void:
	for i in 2:
		_go(world.twist._ponds[i][0] + Vector3(0, 0, 1))
		await wait(0.4)
		await shot("twist_ice_%d" % i)
	_go(home)
	for i in 4:
		var foe: Enemy = world.spawn_enemy(kinds[i], home + Vector3(4.0, 0.1, 0).rotated(Vector3.UP, i * 1.6))
		foe._rest = 1e6
	world.twist.host_play()
	await wait(1.4)
	await shot("twist_melody")
	for i in 5:
		var spot: Vector3 = world.twist._spots[i]
		_go(spot)
		while not world.twist._times.is_empty() and world.now() < world.twist._times[i] - 0.5:
			await get_tree().process_frame
		if i < 3:
			await shot("twist_note_%d" % i)
		await wait(0.62)
		if i in [0, 4]:
			await shot("twist_caught_%d" % i)
	await wait(0.6)
	await shot("twist_frozen")

## The hidden clock: from near, and as you see it in the game.
func _clock() -> void:
	var clock: Node3D = world.realm.find_children("StoppedClock", "", true, false)[0]
	_go(clock.global_position + Vector3(1.0, 0, 1.5))
	await wait(0.6)
	await shot("clock_game")
	var cam := _camera()
	world.local_player().visible = false
	cam.global_position = clock.global_position + LevelPlan.toward(GameCamera.YAW) * 4.0 + Vector3.UP * 1.8
	cam.look_at(clock.global_position + Vector3.UP * 0.6)
	await wait(0.2)
	await shot("clock_near")

## The snow globe on the table and its button on the shelf.
func _globe() -> void:
	for id in ["haunted", "future"]:
		Profile.won(id, 0)
	Net.host()
	await wait(1.4)
	var lobby: Node = get_tree().current_scene
	lobby.open_page("play")
	lobby.choose_world("frozen")
	await wait(2.5)
	await shot("globe")

## Every foe and boss move, for a guest to look at.
func _host() -> void:
	for sheet in world.sheets.values(): sheet.safe_until = INF
	for kind in kinds:
		world.spawn_enemy(kind, home + Vector3(randf_range(-6, 6), 0.1, -4))
	world.twist.host_play()
	await wait(7.0)
	for foe in world.enemies.values(): world.host_strike(foe, 1e6, 1, Vector3.ZERO)
	await wait(1.5)
	var boss = world.spawn_enemy(world.realm.plan.world.boss, home)
	await wait(4.2)
	for move in ["baton", "stage", "slide", "notes"]:
		boss.phase = 1
		boss._drop_plan()
		boss._rest = 1e6
		boss._choose_target()
		boss.call("_do_" + move)
		await wait(5.0)
	boss._safe = false
	boss.phase = 2
	boss.host_damage(1e6, Vector3.ZERO)
	await wait(5.0)

func _guest() -> void:
	var i := 0
	while is_instance_valid(world) and Net.world == world and i < 72:
		if world.realm and world.local_player():
			world.local_player().global_position = world.realm.plan.boss_spot + Vector3(1, 0.1, 6)
		await wait(0.55)
		if is_instance_valid(world):
			await shot("guest_%02d" % i)
		i += 1
	get_tree().quit()
