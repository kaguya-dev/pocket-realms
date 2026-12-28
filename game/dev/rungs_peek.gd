extends Node
## Development only: the four missions of a world side by side, one column each. Rows: by a landmark in clear weather,
## a fight with warnings beside the way out in this rung's weather, and the boss's island.
##   SIZE=1280x720 LIMIT=150 tools/peek res://dev/rungs_peek.tscn -- --autopilot=none --port=N --dir=/abs --world=desert [--hard=1] [--seed=5] [--wide=640]

func _arg(called: String, normal: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called): return arg.get_slice("=", 1)
	return normal

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	var world_id := _arg("world", "forest")
	var size := Vector2i(int(_arg("wide", "640")), int(_arg("wide", "640")) * 9 / 16)
	var sheet := Image.create_empty(size.x * 4, size.y * 3, false, Image.FORMAT_RGB8)
	Mission.wanted = {"helper": false, "surprise": "golden", "surprise_at": 9}
	Net.host()
	await wait(1.0)
	for rung in 4:
		Net.mission = Profile.progress.plan_mission(int(_arg("hard", "1")), world_id, "", 1.0)
		Net.mission.merge({"seed": int(_arg("seed", "5")), "rung": rung, "boss": Progress.rungs(world_id)[rung]}, true)
		Net.phase = "mission"
		Net._enter_phase()
		while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
		var w: Node = Net.world
		var m: Mission = w.mission
		await wait(5.0)
		m._running = false
		m.set_physics_process(false)
		w.hud.visible = false
		for s in w.sheets.values(): s.safe_until = 1e12
		var one: Dictionary = m.plan.islands[1]
		_put(w, one.center + one.mark + LevelPlan.toward(GameCamera.YAW) * 5.0)
		await _shot(sheet, size, rung, 0)
		if m.weather.starts > 0: m.weather.host_island_cleared(m.weather.starts)
		var out := LevelPlan.toward(one.exits[1].angle)
		var at: Vector3 = one.center + out * (LevelPlan.edge(one, one.exits[1].angle) - 6.0)
		_put(w, at)
		var cast := Array(Rungs.recast(m.plan.recipe, "mrdw").split("")) + ([] if m.plan.recipe.cast.find("t") < 0 else ["t"])
		for i in cast.size():
			w.spawn_enemy(m.plan.world.kinds[cast[i]], at + LevelPlan.toward(GameCamera.YAW + PI + (i - cast.size() / 2.0 + 0.5) * 0.7) * 5.0)
		await wait(3.0)
		for foe: Enemy in w.enemies.values(): foe.set_physics_process(false)
		var side := Vector3.RIGHT.rotated(Vector3.UP, GameCamera.YAW)
		FoeFx.add(w, 0, FoeMark.new("circle", 2.2, 0.0, 1.4), at - side * 5.0)
		FoeFx.add(w, 0, FoeMark.new("lane", 7.0, 1.8, 1.4), at + side * 3.0, GameCamera.YAW + PI)
		await _shot(sheet, size, rung, 1)
		for id in w.enemies.keys(): w._remove_enemy(id)
		m.weather.host_stop()
		_put(w, m.plan.boss_spot + LevelPlan.toward(GameCamera.YAW) * 5.0)
		w.spawn_enemy(Net.mission.boss, m.plan.boss_spot + LevelPlan.toward(LevelPlan.UP) * 2.0)
		await wait(3.0)
		for foe: Enemy in w.enemies.values(): foe.set_physics_process(false)
		await _shot(sheet, size, rung, 2)
		Net.phase = "lobby"
		Net._enter_phase()
		while Net.world != null: await get_tree().process_frame
		await wait(0.3)
	sheet.save_jpg("%s/rungs_%s.jpg" % [_arg("dir", "/tmp"), world_id], 0.85)
	print("PICTURES done")
	get_tree().quit()

func _put(w: Node, at: Vector3) -> void:
	var me: Player = w.local_player()
	me.global_position = at * Vector3(1, 0, 1) + Vector3.UP * 0.1
	me.velocity = Vector3.ZERO
	w.camera.snap()

func _shot(sheet: Image, size: Vector2i, column: int, row: int) -> void:
	await wait(0.7)
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, size), Vector2i(column * size.x, row * size.y))
