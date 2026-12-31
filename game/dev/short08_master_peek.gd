extends "res://dev/sim_player_check.gd"
## Development only: a whole mission of a test player, filmed upright from the game's own camera, with a line for every
## picture (health, shield, foes, room, health of the boss), so that the editor finds the moments worth showing.
##   SIZE=1080x1920 LIMIT=3000 tools/peek --fixed-fps 60 --disable-vsync res://dev/short08_master_peek.tscn -- --autopilot= --port=N --who=master ... --film=/abs/dir --take=name
var _folder := ""
var _take := "master"
var _pipe := {}
var _notes: FileAccess
var _spots: FileAccess
var _n := 0
var _above: Camera3D      ## --above=SECONDS: from there on the film looks steeply down, where a crowd hides nobody. What any camera sees rolls dice, so compare the notes with those of the film without it: they agree for a while
var _second: SubViewport      ## it looks through a screen of its own: what the game's camera sees rolls dice
var _middle := Vector3.INF
var _from := INF
var _hud := false            ## --hud: with everything a player sees
var _ways: FileAccess        ## --ways: every way the brain thinks about, on the screen: one line of JSON a picture
var _wide := false           ## --wide=SECONDS: from there on, and only from there, the film is 16:9 and sees what the game's camera sees. The same mission as the upright film: compare the notes
var _until := INF            ## --until=SECONDS: enough of the film
var _follows := false
var _turned := 0.0            ## --turned: from another side, in radians

## With --hz=30 and --fixed-fps 30 a seed gives the very mission that the simulation without a screen played.
func _choose() -> Array:
	Lean.parts = ["same"] if "--hud" in OS.get_cmdline_user_args() else ["hud", "same"]
	Lean._by_the_seed()
	return super()

func _enter() -> void:
	super()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--film="): _folder = arg.get_slice("=", 1)
		if arg.begins_with("--take="): _take = arg.get_slice("=", 1)
	_hud = "--hud" in OS.get_cmdline_user_args()
	if not _hud: _world.hud.hide()
	Settings._data.language = "pt_BR"
	TranslationServer.set_locale("pt_BR")
	_film()

func _film() -> void:
	var size := get_window().size
	_notes = FileAccess.open(_folder.path_join(_take + ".csv"), FileAccess.WRITE)
	_spots = FileAccess.open(_folder.path_join(_take + ".spots"), FileAccess.WRITE)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--wide="):
			_wide = true
			_follows = true
			_from = float(arg.get_slice("=", 1)) * Engine.physics_ticks_per_second
		if arg == "--lying": _wide = true
		if arg.begins_with("--until="): _until = float(arg.get_slice("=", 1)) * Engine.physics_ticks_per_second
		if arg == "--ways" and _brain:
			_brain.show = true
			_ways = FileAccess.open(_folder.path_join(_take + ".ways"), FileAccess.WRITE)
		if arg.begins_with("--turned="): _turned = float(arg.get_slice("=", 1))
		if arg.begins_with("--above="): _from = float(arg.get_slice("=", 1)) * Engine.physics_ticks_per_second

	if _wide: size = Vector2i(1920, 1080)
	else: _record(size)
	var after := 0
	while is_instance_valid(_world) and after < 120:
		if _n >= _from and _second == null:
			_above = Camera3D.new()
			_above.fov = 40.0
			_above.far = 400.0
			_second = SubViewport.new()
			_second.size = size
			_second.msaa_3d = Viewport.MSAA_4X
			_second.world_3d = _world.get_world_3d()
			_second.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(_second)
			_second.add_child(_above)
			if _wide: _record(size)
			for many: MultiMeshInstance3D in _world.find_children("*", "MultiMeshInstance3D", true, false):      # tree tops: this camera alone doesn't see them
				if many.multimesh and many.multimesh.mesh and many.multimesh.mesh.get_aabb().size.y > 0.75: many.layers = 1 << 19
			if not _follows: _above.cull_mask = 0xFFFFF & ~(1 << 19)
		if _above and is_instance_valid(_me):
			var at := _me.global_position
			_middle = at if not _middle.is_finite() or _middle.distance_to(at) > 8.0 else _middle.lerp(at, 0.12)
			if _follows:
				_above.global_transform = _world.camera.global_transform
				_above.fov = _world.camera.fov
				_above.h_offset = _world.camera.h_offset
				_above.v_offset = _world.camera.v_offset
			else:
				var yaw := GameCamera.YAW + _turned
				_above.position = _middle + Vector3(sin(yaw) * cos(1.08), sin(1.08), cos(yaw) * cos(1.08)) * 14.5
				_above.look_at(_middle + Vector3.UP * 0.6)
			_above.current = true
		await RenderingServer.frame_post_draw
		if not is_instance_valid(_world) or not _world.is_inside_tree() or Net.phase != "mission": break
		if not _hud: _world.hud.hide()
		if _world.over: after += 1
		if _pipe:
			var picture := (_second if _second else get_viewport()).get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			_pipe.stdio.store_buffer(picture.get_data())
		var s: Dictionary = _world.sheets.get(1, {})
		var boss: Enemy = _world.enemies.get(_world.mission.state.get("boss", -1))
		if not s.is_empty():
			var spot := Vector2(-1, -1)      # its head on the screen, 0 to 1
			if is_instance_valid(_me):
				spot = (_above if _above else _world.camera).unproject_position(_me.global_position + Vector3.UP * 2.3) / (Vector2(_second.size) if _second else get_viewport().get_visible_rect().size)
			_spots.store_line("%d,%.4f,%.4f" % [_n, spot.x, spot.y])
			_notes.store_line("%d,%.3f,%.3f,%d,%d,%.3f,%d,%d,%d" % [_n, s.hp / s.stats.max_hp, s.own / maxf(s.own_max, 1.0), _world.living_enemies(), int(_world.mission.state.get("at", 0)), boss.hp / boss.max_hp if boss else -1.0, int(s.down), int(_world.tally.of(1, "dodged")), int(_world.over)])
		if _ways: _ways.store_line(JSON.stringify(_on_screen()))
		_n += 1
		if _n > _until: break
	_notes.close()
	_spots.close()
	if _pipe:
		_pipe.stdio.close()
		while OS.is_process_running(_pipe.pid): OS.delay_msec(5)
	print("FILMED %s %d pictures" % [_take, _n])
	if _n > _until: get_tree().quit()

func _on_screen() -> Array:
	var out := []
	var cam: Camera3D = _world.camera
	var size := get_viewport().get_visible_rect().size
	var up := _me.global_position.y + 0.15 if is_instance_valid(_me) else 0.0
	for way: Array in _brain.seen_ways:
		var line := []
		for i in range(0, way[0].size(), 3):
			var at: Vector2 = cam.unproject_position(Vector3(way[0][i].x, up, way[0][i].y)) / size
			line.append([snappedf(at.x, 0.001), snappedf(at.y, 0.001)])
		out.append([line, snappedf(way[1], 0.01), int(way[2])])
	return out

func _record(size: Vector2i) -> void:
	_pipe = OS.execute_with_pipe("ffmpeg", ["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % [size.x, size.y], "-r", str(Engine.physics_ticks_per_second), "-i", "-",
		"-c:v", "libx264", "-threads", "3", "-preset", "superfast", "-crf", "21", "-g", "30", "-pix_fmt", "yuv420p", _folder.path_join(_take + ".mkv")])
