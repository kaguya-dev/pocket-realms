extends Node
## Development only: pictures of the boss variants.
##   tools/peek res://dev/bosses_peek.tscn -- --autopilot=none --port=44100 --world=forest --out=/abs/dir --what=stand|moves|die [--only=b_chef] [--moves=pancakes]
## stand: from near, both sides, and as the game shows them. moves: everything in "fair", or --moves.
var out := ""
var what := "stand"
var only: Array = []
var moves: Array = []
var world: Node
var home := Vector3.ZERO

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--out="): out = value
		if arg.begins_with("--what="): what = value
		if arg.begins_with("--only="): only = Array(value.split(","))
		if arg.begins_with("--moves="): moves = Array(value.split(","))
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await wait(0.4)
	Net.start_mission(0)
	while Net.world == null:
		await get_tree().process_frame
	world = Net.world
	world.mission._running = false
	await wait(2.0)
	world.sheets[1].safe_until = INF
	home = world.realm.plan.boss_spot
	world.local_player().global_position = home + Vector3(2, 0.1, 6.5)
	world.camera.snap()
	for kind in GameData.bosses(Net.mission.world):
		if only.is_empty() or kind in only:
			world.realm.plan.world.boss = kind
			await call("_" + what, kind)
	get_tree().quit()

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, file], 0.85)

func _stand(kind: String) -> void:
	var boss: Enemy = world.spawn_enemy(kind, home + Vector3(0, 0.1, 0))
	boss.set_physics_process(false)
	await wait(2.6)
	await shot("%s_game" % kind)
	world.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 30.0
	world.add_child(cam)
	cam.make_current()
	for turn: float in [0.4, 2.7]:
		boss.visual.rotation.y = 0.0
		cam.global_position = boss.global_position + Vector3(sin(turn), 0.42, cos(turn)) * 17.0 + Vector3.UP * 2.0
		cam.look_at(boss.global_position + Vector3.UP * 3.3)
		await wait(0.15)
		await shot("%s_near_%d" % [kind, int(turn)])
	cam.queue_free()
	world.hud.visible = true
	world.camera.make_current()
	world._remove_enemy(boss.id)
	await wait(0.2)

func _moves(kind: String) -> void:
	var boss: Enemy = world.spawn_enemy(kind, home + Vector3(0, 0.1, 0))
	world.mission.state.boss = boss.id
	await wait(3.9)
	for move: String in moves if moves else boss.data.get("fair", ["slam"]):
		boss.phase = 1
		boss._drop_plan()
		boss._rest = 1e6
		boss.global_position = home
		boss._target = {}
		boss._choose_target()
		await wait(0.4)
		boss.call("_do_" + move)
		for i in 8:
			await wait(0.42)
			await shot("%s_%s_%d" % [kind, move, i])
	world.mission.state.boss = -1
	world._remove_enemy(boss.id)
	await wait(0.3)

func _die(kind: String) -> void:
	var boss: Enemy = world.spawn_enemy(kind, home + Vector3(0, 0.1, 0))
	await wait(3.9)
	boss.phase = 2
	boss._safe = false
	boss.host_damage(1e6, Vector3.ZERO)
	for i in 5:
		await wait(0.6)
		await shot("%s_die_%d" % [kind, i])
	world.camera.forget_boss()
	world._remove_enemy(boss.id)
	await wait(0.3)
