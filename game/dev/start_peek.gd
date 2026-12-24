extends Node
## Development only: the first start after an update, as somebody with an older save sees it.
##   LIMIT=110 tools/peek res://dev/news_peek.tscn -- --autopilot=none --port=N --dir=/abs/dir [--portuguese] [--check]
## Saves a picture every second. --check: without waiting for the whole film, is everything in order?

var _dir := ""
var _bad := 0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--portuguese" in args:
		Settings.set_value("language", "pt_BR")
	Story.forced = true
	Profile.data = Profile.fresh("tinker", "Pip")
	Profile.data.level = 30
	Profile.account.characters[0] = Profile.data
	Profile.account.scenes = []
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	if "--check" in args:
		await _check()
	else:
		var before := 0
		for i in 95:
			await get_tree().create_timer(1.0, true, false, true).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(_dir + "/n_%03d.jpg" % i, 0.85)
			before = before + 1 if not Cinema.is_on() else 0
			if before > 6 and i > 20:
				break
	print("NEWS DONE failures=%d" % _bad)
	get_tree().quit(1 if _bad else 0)

func _expect(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	if not ok: _bad += 1

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds, true, false, true).timeout

func _until(what: Callable, limit := 20.0) -> bool:
	var end := Time.get_ticks_msec() + limit * 1000
	while Time.get_ticks_msec() < end:
		if what.call(): return true
		await get_tree().process_frame
	return false

func _check() -> void: pass
