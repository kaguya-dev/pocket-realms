extends Node
## Development only: every boss of a world as the game's camera sees it: under fire from four toys, and in its change of phase.
##   tools/far tools/peek res://dev/boss_change_peek.tscn -- --autopilot=none --port=N --world=forest --dir=/abs/dir
var world: Node
func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _ready() -> void:
	var dir := "/tmp"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await wait(0.4)
	Net.start_mission(0)
	while Net.world == null: await get_tree().process_frame
	world = Net.world
	world.mission._running = false
	await wait(2.0)
	world.sheets[1].safe_until = INF
	var home: Vector3 = world.realm.plan.boss_spot
	world.local_player().global_position = home + LevelPlan.toward(GameCamera.YAW) * 6.0 + Vector3.UP * 0.1
	world.camera.snap()
	for kind in GameData.bosses(Net.mission.world):
		world.realm.plan.world.boss = kind
		var boss: Enemy = world.spawn_enemy(kind, home + Vector3(0, 0.1, 0))
		boss.set_physics_process(false)
		await wait(4.2)
		var fire := create_tween().set_loops(12)      # four toys at work
		fire.tween_callback(func(): if is_instance_valid(boss): boss.show_hit()).set_delay(0.07)
		await wait(0.55)
		await _shot("%s/%s_1.png" % [dir, kind])
		await wait(0.6)
		boss._next_phase()
		await wait(0.25)
		await _shot("%s/%s_2.png" % [dir, kind])
		await wait(1.1)
		await _shot("%s/%s_3.png" % [dir, kind])
		await wait(0.2)
		world._remove_enemy(boss.id)
		await wait(0.2)
	get_tree().quit()

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var all := get_viewport().get_texture().get_image()
	var foe: Node3D = world.enemies.values()[-1]
	var at: Vector2 = world.camera.unproject_position(foe.global_position + Vector3.UP * 3.0)
	var part := Rect2i(Vector2i(at) - Vector2i(260, 230), Vector2i(520, 460)).intersection(Rect2i(Vector2i.ZERO, all.get_size()))
	var out := Image.create_empty(520, 460, false, all.get_format())
	out.blit_rect(all, part, Vector2i.ZERO)
	out.save_png(file)
