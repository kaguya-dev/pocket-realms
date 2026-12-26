extends Node
## Development only: pictures of Haunted Hollow's enemies, its boss and its twist.
##   tools/peek res://dev/haunted_peek.tscn -- --autopilot=none --port=N --world=haunted --out=/abs/dir --what=close|marks|play|boss|twist [--moves=cape,bats,drop,web,mirror,tangle,die]
## What a guest sees: --what=host headless and --what=guest in a window, both on the same --port.
var out := ""
var what := "close"
var moves: Array = []             ## --moves=cape,web: only these of the boss
var kind_of_boss := ""            ## --kind=h_moth: a relative of the boss instead
var world: Node
var home := Vector3.ZERO

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.get_slice("=", 1)
		if arg.begins_with("--kind="): kind_of_boss = arg.get_slice("=", 1)
		if arg.begins_with("--what="): what = arg.get_slice("=", 1)
		if arg.begins_with("--moves="): moves = Array(arg.get_slice("=", 1).split(","))
	await get_tree().process_frame
	get_tree().current_scene = null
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
	home = plan.boss_spot if what in ["boss", "host"] else plan.islands[1].center
	world.local_player().global_position = home + Vector3(0, 0.1, 5)
	world.camera.snap()
	await call("_" + what)
	get_tree().quit()

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, file])

## Everybody in a row, from near.
func _close() -> void:
	world.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 30.0
	world.add_child(cam)
	for kind in world.realm.plan.world.kinds.values() + [world.realm.plan.world.boss, "h_moth", "h_straw", "h_patch"]:
		var foe: Enemy = world.spawn_enemy(kind, home + Vector3(0, 0.1, 0))
		var tall: float = foe.look.size
		foe.set_physics_process(false)
		await wait(3.0 if tall > 2.0 else 1.2)
		foe.visual.show()
		if tall > 2.0: foe.visual.position = Vector3.ZERO
		var far := 17.0 if tall > 2.0 else 5.5 * tall
		for turn: float in [0.5, 2.6]:
			foe.visual.rotation.y = 0.0
			cam.global_position = foe.global_position + Vector3(sin(turn), 0.42, cos(turn)) * far + Vector3.UP * tall
			cam.look_at(foe.global_position + Vector3.UP * (3.6 if tall > 2.0 else 1.15 * tall))
			cam.make_current()
			await wait(0.15)
			await shot("close_%s_%d" % [kind, int(turn)])
		foe.gone = true
		world._remove_enemy(foe.id)
		await wait(0.2)

## Each kind doing its thing, through the game's camera.
func _play() -> void:
	for kind in world.realm.plan.world.kinds.values():
		for i in 3 if kind != "h_bear" else 2:
			world.spawn_enemy(kind, home + Vector3(5.0, 0.1, 0).rotated(Vector3.UP, i * 2.0 + 0.4))
		for i in 7 if kind != "h_witch" else 11:
			await wait(0.7)
			await shot("play_%s_%d" % [kind, i])
		for foe in world.enemies.values(): world._remove_enemy(foe.id)
		await wait(0.3)

func _boss() -> void:
	var boss = world.spawn_enemy(kind_of_boss if kind_of_boss else world.realm.plan.world.boss, home)
	world.mission.state.boss = boss.id
	for i in 4 if moves.is_empty() else 0:
		await wait(0.65)
		await shot("boss_arrive_%d" % i)
	await wait(1.5 if moves.is_empty() else 4.0)
	for move in moves if moves else ["cape", "bats", "drop"]:
		if move == "die":
			break
		boss.phase = {"bats": 1, "drop": 1, "web": 2, "mirror": 2}.get(move, 0)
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
		boss._tell("untangle")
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
	for i in 6:
		await wait(0.55)
		await shot("boss_die_%d" % i)

func _twist() -> void:
	await wait(0.5)
	world.twist._wait = 0.0
	await wait(0.4)
	await shot("twist_0")
	await wait(2.0)
	await shot("twist_1")
	for spot in world.twist._spots:
		if spot != null:
			world.local_player().global_position = spot + Vector3(1.8, 0.1, 0)
			break
	await wait(1.2)
	await shot("twist_2")
	world.local_player().global_position += Vector3(-1.8, 0, 0)
	await wait(0.35)
	await shot("twist_3")
	await wait(10.5)
	await shot("twist_4")

## Every foe and boss move, for a guest to look at.
func _host() -> void:
	for sheet in world.sheets.values(): sheet.safe_until = INF
	for kind in world.realm.plan.world.kinds.values():
		world.spawn_enemy(kind, home + Vector3(randf_range(-6, 6), 0.1, -4))
	world.twist._wait = 1.0
	await wait(6.0)
	for foe in world.enemies.values(): world.host_strike(foe, 1e6, 1, Vector3.ZERO)
	await wait(1.5)
	var boss = world.spawn_enemy(kind_of_boss if kind_of_boss else world.realm.plan.world.boss, home)
	await wait(4.2)
	for move in ["mirror", "drop", "tangle"]:
		boss.phase = 1
		boss._drop_plan()
		boss._rest = 1e6
		boss._choose_target()
		boss.call("_do_" + move)
		await wait(6.5 if move == "mirror" else 5.0)
	boss._safe = false
	boss.phase = 2
	boss.host_damage(1e6, Vector3.ZERO)
	await wait(4.0)

func _guest() -> void:
	var i := 0
	while is_instance_valid(world) and Net.world == world and i < 64:
		if world.realm and world.local_player():
			world.local_player().global_position = world.realm.plan.boss_spot + Vector3(1, 0.1, 6)
		await wait(0.55)
		if is_instance_valid(world):
			await shot("guest_%02d" % i)
		i += 1
	get_tree().quit()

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
