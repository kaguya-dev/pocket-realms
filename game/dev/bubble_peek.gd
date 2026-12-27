extends Node
## Development only: six toys with a shield close together, as the game's camera sees them, and one from near.
##   tools/far tools/peek res://dev/bubble_peek.tscn -- --autopilot=none --port=N --dir=/abs/dir
func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _ready() -> void:
	var dir := "/tmp"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	var stage: GDScript = load("res://dev/trailer_peek.gd")
	Net.host()
	await wait(0.5)
	for i in 6: Net.players[i + 1] = {"name": stage.HEROES[i].name, "slot": i, "ready": true, "loadout": stage.loadout(stage.HEROES[i])}
	Net.start_mission(0)
	while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
	await wait(5.0)
	var w: Node = Net.world
	w.mission.set_physics_process(false)
	InputMode.now = InputMode.Kind.PAD
	var home: Vector3 = w.realm.plan.islands[0].center + Vector3.UP * 0.1
	for id in w.sheets:
		var at: Vector3 = home + (LevelPlan.toward(id * TAU / 5.0) * 1.5 if id > 1 else Vector3.ZERO)
		w.sheets[id].pos = at
		w.sheets[id].yaw = GameCamera.YAW + 0.4 * (id - 3)
		w.sheets[id].shield = 38.0
		w.players[id].global_position = at
	await wait(1.2)
	for shot in ["game", "near"]:
		if shot == "near":
			var cam := Camera3D.new()
			w.add_child(cam)
			cam.fov = 34.0
			cam.global_position = home + LevelPlan.toward(GameCamera.YAW) * 9.0 + Vector3.UP * 4.0
			cam.look_at(home + Vector3.UP * 1.2)
			cam.make_current()
			await wait(0.3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("bubble_%s.png" % shot))
	get_tree().quit()
