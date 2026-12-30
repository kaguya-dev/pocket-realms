extends "res://dev/sim_player_check.gd"
## Development only: a whole mission of a test player, filmed upright from the game's own camera, with a line for every
## picture (health, shield, foes, room, health of the boss), so that the editor finds the moments worth showing.
##   SIZE=1080x1920 LIMIT=3000 tools/peek --fixed-fps 60 --disable-vsync res://dev/short08_master_peek.tscn -- --autopilot= --port=N --who=master ... --film=/abs/dir --take=name
var _folder := ""
var _take := "master"
var _pipe := {}
var _notes: FileAccess
var _n := 0
var _said := ""

func _enter() -> void:
	super()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--film="): _folder = arg.get_slice("=", 1)
		if arg.begins_with("--take="): _take = arg.get_slice("=", 1)
	_world.hud.hide()
	Settings._data.language = "pt_BR"
	TranslationServer.set_locale("pt_BR")
	_film()

func _film() -> void:
	var size := get_window().size
	_notes = FileAccess.open(_folder.path_join(_take + ".csv"), FileAccess.WRITE)
	_pipe = OS.execute_with_pipe("ffmpeg", ["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % [size.x, size.y], "-r", "60", "-i", "-",
		"-c:v", "libx264", "-threads", "3", "-preset", "superfast", "-crf", "21", "-g", "30", "-pix_fmt", "yuv420p", _folder.path_join(_take + ".mkv")])
	var after := 0
	while is_instance_valid(_world) and after < 240:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(_world) or not _world.is_inside_tree() or Net.phase != "mission": break
		_world.hud.hide()
		if _world.over: after += 1
		var picture := get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		_pipe.stdio.store_buffer(picture.get_data())
		var s: Dictionary = _world.sheets.get(1, {})
		var boss: Enemy = _world.enemies.get(_world.mission.state.get("boss", -1))
		if not s.is_empty():
			_notes.store_line("%d,%.3f,%.3f,%d,%d,%.3f,%d,%d,%d" % [_n, s.hp / s.stats.max_hp, s.own / maxf(s.own_max, 1.0), _world.living_enemies(), int(_world.mission.state.get("at", 0)), boss.hp / boss.max_hp if boss else -1.0, int(s.down), int(_world.tally.of(1, "dodged")), int(_world.over)])
		_n += 1
	_notes.close()
	_pipe.stdio.close()
	while OS.is_process_running(_pipe.pid): OS.delay_msec(5)
	print("FILMED %s %d pictures" % [_take, _n])
	get_tree().quit()
