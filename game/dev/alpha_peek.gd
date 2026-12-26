extends Node
## Development only: a private test version on a real graphics card: its pictures, what they cost, and how its own pages look.
##   LIMIT=110 tools/far tools/peek res://dev/alpha_peek.tscn -- --autopilot= --port=44660 --dir=/abs/dir [--portuguese]
## With --long (LIMIT=290) it fights for three minutes more, for the size of the file.
## Leaves alpha.prdata there, for tools/telemetry/report.py --pictures=folder.

const FILE := "user://alpha_peek.prdata"
var _dir := ""
var _times: Array[float] = []
var _last := 0
var _on := false

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _on:
		_times.append((now - _last) / 1000.0)
	_last = now

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(960, 540)
	image.save_webp("%s/%s.webp" % [_dir, what], true, 0.7)

func measure(what: String, seconds: float) -> void:
	_times = []
	_on = true
	var spent := Telemetry.alpha.spent if Telemetry.alpha else 0
	var pictures := Telemetry.alpha.taken if Telemetry.alpha else 0
	await wait(seconds)
	_on = false
	_times.sort()
	print("FRAMES %s: %d, average %.2f ms, middle %.2f, 99%% %.2f, worst %.2f%s" % [what, _times.size(), _times.reduce(func(a, b): return a + b, 0.0) / _times.size(), _times[_times.size() / 2], _times[_times.size() * 99 / 100], _times[-1],
		"; pictures took %.1f us a frame of the main thread, %d kept" % [(Telemetry.alpha.spent - spent) / float(_times.size()), Telemetry.alpha.taken - pictures] if Telemetry.alpha else ""])

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="):
			_dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("archer", "Flecha")
	Profile.account.characters[Profile.account.current] = Profile.data
	Settings.set_value("news_seen", UpdateFilm.version())
	Settings.set_value("vsync", false)
	DirAccess.remove_absolute(FILE)
	Telemetry.set_alpha(true)
	Telemetry._forced = FILE
	Telemetry._obey()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(6.0)
	await shot("menu")
	var menu: Node = get_tree().current_scene
	menu._open_settings()
	await wait(0.3)
	menu._popup._open_over(TelemetryPopup.new())
	await wait(5.0)
	await shot("popup")
	Net.host()
	await wait(5.0)
	Net.start_mission(1)
	await Autopilot.until(func(): return Telemetry._running, "the mission is noticed", 25.0)
	var world := Net.world
	var me: Player = world.local_player()
	world.sheets[1].stats.max_hp = 4000.0
	world.sheets[1].hp = 4000.0
	for i in 8:
		var foe: Enemy = world.spawn_enemy("minion", me.global_position + Vector3(5, 0, 0).rotated(Vector3.UP, i))
		foe.max_hp = 90000.0
		foe.hp = 90000.0
	await wait(3.0)
	if "--long" in OS.get_cmdline_user_args():      # how big the file gets
		for i in 9:
			for n in 6 - mini(world.enemies.size() - 8, 6):
				world.spawn_enemy("minion", me.global_position + Vector3(6, 0, 0).rotated(Vector3.UP, n))
			world.sheets[1].hp = 4000.0
			await Autopilot.fight(20.0)
	Autopilot.fight(26.0)
	await measure("alpha", 8.0)
	var was := Telemetry.alpha
	Telemetry.alpha = null
	await measure("ordinary telemetry", 8.0)
	Telemetry.alpha = was
	await measure("alpha again", 8.0)
	world.sheets[1].safe_until = 0.0
	world.host_hurt_player(1, 99999.0, me.global_position + Vector3.RIGHT)
	await wait(0.6)
	world.host_finish(false)
	await wait(5.5)
	await shot("question1")
	for i in 2:
		var ask: TelemetryQuestions = get_tree().root.find_children("*", "TelemetryQuestions", true, false)[0]
		(ask._col.get_child(1).get_child(1) as Button).pressed.emit()
		await wait(0.3)
		await shot("question%d" % (i + 2))
	await wait(4.0)
	Telemetry.finish()
	DirAccess.copy_absolute(ProjectSettings.globalize_path(FILE), _dir + "/alpha.prdata")
	Telemetry._close("quit")
	DirAccess.remove_absolute(FILE)
	print("PEEK DONE")
	get_tree().quit()
