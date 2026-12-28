extends Node
## Development only: what is behind and below the islands, through the real game camera: at the first island's edge, in the middle
## of a fight, at a bridge and at the boss, without the backdrop and with it (one mission, so nothing else differs).
##   SIZE=1280x720 LIMIT=110 tools/peek res://dev/back_peek.tscn -- --autopilot=none --port=N --out=/abs/dir --world=table [--seed=3] [--rung=0..3] [--wide=800] [--low] [--intro: how the mission begins, from far out] [--single] [--night: the light of another hour, set the way Rungs and Weather do it]
##   --list   (headless is enough) name, size and triangles of every handmade piece of scenery

func _arg(called: String, normal: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called): return arg.get_slice("=", 1)
	return normal

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--list" in OS.get_cmdline_user_args():
		_list()
		get_tree().quit()
		return
	var world_id := _arg("world", "forest")
	var out := _arg("out", "/tmp")
	if "--low" in OS.get_cmdline_user_args(): Settings.set_value("preset", "low")
	Net.host()
	await wait(0.5)
	Net.mission = {"seed": int(_arg("seed", "3")), "difficulty": 1, "world": world_id}
	if _arg("rung", ""): Net.mission.rung = int(_arg("rung", "0"))
	Net.phase = "mission"
	Net._enter_phase()
	while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
	var w: Node = Net.world
	await wait(4.0)
	w.mission._running = false
	w.hud.visible = false
	for s in w.sheets.values(): s.safe_until = 1e12
	var plan: LevelPlan = w.mission.plan
	if "--night" in OS.get_cmdline_user_args():
		var env: Environment = w.realm.sky.find_children("*", "WorldEnvironment", true, false)[0].environment
		var lamps: Array = w.realm.sky.find_children("*", "DirectionalLight3D", true, false)
		lamps[0].light_color = Color("bccbff")
		lamps[0].light_energy *= 0.78
		lamps[1].light_color = Color("ffb46a")
		env.ambient_light_color = Color("7f8ce6")
		env.fog_enabled = true
		env.fog_light_color = Color("2c2f74")
		env.fog_sky_affect = 0.8
		env.background_energy_multiplier *= 0.8
		env.fog_density = 0.004
	var size := Vector2i(int(_arg("wide", "800")), int(_arg("wide", "800")) * 9 / 16)
	var one: Dictionary = plan.islands[1]
	var two: Dictionary = plan.islands[2]
	var boss: Dictionary = plan.islands[plan.arena]
	var side := LevelPlan.UP + PI * 0.5
	var spots := [["edge", one.center + LevelPlan.rim(one, side, 0.86)], ["low_edge", two.center + LevelPlan.rim(two, side + PI * 0.75, 0.86)], ["bridge", (plan.bridges[1].from + plan.bridges[1].to) / 2.0], ["boss", boss.center + LevelPlan.rim(boss, LevelPlan.UP - 0.9, 0.8)]]
	if "--intro" in OS.get_cmdline_user_args(): spots = [["edge", spots[0][1]], ["swoop", one.center], ["swoop_low", one.center]]
	var sheet := Image.create_empty(size.x * 2, size.y * spots.size(), false, Image.FORMAT_RGB8)
	for row in spots.size():
		var me: Player = w.local_player()
		me.global_position = spots[row][1] + Vector3.UP * 0.1
		me.velocity = Vector3.ZERO
		w.camera._intro = {"swoop": 1.0, "swoop_low": 0.45}.get(spots[row][0], 0.0)
		w.camera.snap()
		await wait(0.9)
		for column in 2:
			_show(w, column == 1)
			w.camera._still = 0.0
			await wait(0.15)
			await RenderingServer.frame_post_draw
			var view := get_viewport().get_viewport_rid()
			print("BACK %s %s %s draws=%d ktris=%.1f" % [world_id, spots[row][0], "after" if column else "before",
				RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000.0])
			var pic := get_viewport().get_texture().get_image()
			pic.convert(Image.FORMAT_RGB8)
			if column == 1 and "--single" in OS.get_cmdline_user_args(): pic.save_jpg("%s/%s_%s.jpg" % [out, world_id, spots[row][0]], 0.85)
			pic.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(pic, Rect2i(Vector2i.ZERO, size), Vector2i(size.x * column, size.y * row))
	BackdropThings._shapes = {}
	var from := Time.get_ticks_usec()
	var again := Backdrop.new(w.realm)
	again._rich = w.realm.sky.backdrop._rich
	again._make()
	var points := {}
	for depth in again._depths: points[depth.rstrip("0123456789")] = points.get(depth.rstrip("0123456789"), 0) + again._depths[depth].v.size() / 3
	print("BACK %s built in %d ms, triangles %s" % [world_id, (Time.get_ticks_usec() - from) / 1000, points])
	again.free()
	sheet.save_jpg("%s/%s%s.jpg" % [out, world_id, _arg("tag", "")], 0.82)
	print("BACK done")
	get_tree().quit()

func _show(w: Node, on: bool) -> void:
	var back: Variant = w.realm.sky.get("backdrop")
	if back: back.visible = on

func _list() -> void:
	for name: String in CraftThings.all().piece_names():
		if name.begins_with("scene_") or name.begins_with("prop_"):
			var m: Dictionary = CraftThings.all().piece(name)
			var box := AABB(m.v[0], Vector3.ZERO)
			for p: Vector3 in m.v: box = box.expand(p)
			print("PIECE %s %.1f %.1f %.1f from %.1f tris %d %d %d" % [name, box.size.x, box.size.y, box.size.z, box.position.y, m.i.size() / 3, m.i1.size() / 3, m.i2.size() / 3])
