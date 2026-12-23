extends Node
## Development only: saves a picture of every island through the real game camera.
##   tools/peek res://dev/level_peek.tscn -- --autopilot=none --port=N --out=/abs/dir --seeds=3,4
## With --warnings every island also shows the marks and waves that enemies put on the floor.
## With --marks the pictures are taken in front of each island's landmark or checkpoint.
func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	var out := ""
	var seeds := ["3"]
	var only := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.get_slice("=", 1)
		if arg.begins_with("--seeds="): seeds = arg.get_slice("=", 1).split(",")
		if arg.begins_with("--only="): only = Array(arg.get_slice("=", 1).split(","))
	Net.host()
	for text in seeds:
		await get_tree().create_timer(0.3).timeout
		Net.mission = {"seed": int(text), "difficulty": 0, "world": Autopilot.world_id if Autopilot.world_id else "forest"}
		Net.phase = "mission"
		var t0 := Time.get_ticks_msec()
		Net._enter_phase()
		while Net.world == null:
			await get_tree().process_frame
		print("seed ", text, " scene ready in ", Time.get_ticks_msec() - t0, " ms")
		var w: Node = Net.world
		w.mission._running = false
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
		await get_tree().create_timer(1.7).timeout
		var plan: LevelPlan = w.mission.plan
		for island in plan.islands:
			if only and not str(island.index) in only:
				continue
			var player: Player = w.local_player()
			player.global_position = island.center + Vector3(0, 0.1, 0) if island.kind != "start" else w.mission.spawn_point(0)
			if "--marks" in OS.get_cmdline_user_args() and (island.landmark != "" or island.kind == "rest"):
				player.global_position = island.center + (island.mark if island.landmark != "" else island.shrine) + LevelPlan.toward(GameCamera.YAW) * 3.6
			player.velocity = Vector3.ZERO
			w.camera.snap()
			w.camera._still = 0.0
			if "--warnings" in OS.get_cmdline_user_args():
				_warn(w, player.global_position)
			var frames := Engine.get_frames_drawn()
			await get_tree().create_timer(0.8).timeout
			print("  island ", island.index, " ", island.kind, " ", island.landmark, " fps ", (Engine.get_frames_drawn() - frames) / 0.8,
				" gpu ms ", snappedf(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), 0.01), " cpu ms ", snappedf(RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()), 0.01), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				" tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/s%s_%d_%s.png" % [out, text, island.index, island.kind])
		Net.phase = "lobby"
		Net._enter_phase()
		await get_tree().create_timer(0.3).timeout
	get_tree().quit()

func _warn(w: Node, at: Vector3) -> void:
	var side := Vector3.RIGHT.rotated(Vector3.UP, GameCamera.YAW)
	var up := Vector3.FORWARD.rotated(Vector3.UP, GameCamera.YAW)
	FoeFx.add(w, 0, FoeMark.new("circle", 2.2, 0.0, 1.4), at - side * 5.0 + up * 1.0)
	FoeFx.add(w, 0, FoeMark.new("lane", 7.0, 1.8, 1.4), at + side * 3.0 - up * 2.5, GameCamera.YAW + PI)
	FoeFx.add(w, 0, FoeMark.new("fan", 3.2, 120.0, 1.4), at + up * 2.0, GameCamera.YAW + PI)
	FoeFx.add(w, 0, FoeWave.new(9.0, 4.0, 0.0), at - up * 2.0)
	FoeFx.add(w, 0, FoeVolley.new(-1, PackedFloat32Array([0.0, 0.7, 1.4, 2.1]), 3.0, 3.0, 0.0), at)
