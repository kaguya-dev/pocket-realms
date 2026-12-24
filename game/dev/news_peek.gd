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
	var last := ""      # --last=0.6.0: somebody who saw that version
	for arg in args:
		if arg.begins_with("--last="): last = arg.get_slice("=", 1)
	Settings.set_value("news_seen", last)
	print("shots: %s" % [UpdateFilm.shots().map(func(s): return s.card[0])])
	Story.forced = true
	Profile.data = Profile.fresh("tinker", "Pip")
	Profile.data.level = 30
	Profile.account.characters[0] = Profile.data
	Profile.account.scenes = []
	_expect(UpdateFilm.due(), "an older save is due for the news")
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

func _check() -> void:
	for id in GameData._load("news.json"):
		_expect(UpdateFilm.usable(UpdateFilm.news(id).shots).size() == UpdateFilm.news(id).shots.size(), "every shot of %s can be shown" % id)
	_expect(not UpdateFilm.news().is_empty(), "this version has news: " + UpdateFilm.version())
	_expect(await _until(func(): return UpdateFilm.playing and Cinema.is_on()), "the trailer plays by itself")
	await _wait(0.6)
	var film := Cinema.running
	film.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _wait(0.2)
	var at := film._time + film._shot * 100.0
	await _wait(1.5)
	_expect(is_equal_approx(at, film._time + film._shot * 100.0) and get_tree().paused, "it waits while the window is in the background")
	film.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await _wait(0.5)
	_expect(film._time + film._shot * 100.0 > at and not get_tree().paused, "and goes on afterwards")
	film.finish(true)
	_expect(await _until(func(): return not UpdateFilm.playing and Cinema.is_on()), "the story's opening follows")
	_expect(not UpdateFilm.due(), "the trailer has been seen")
	_expect(not Story.seen("opening"), "the opening counts only once it is over")
	Cinema.running.finish(true)
	await _wait(1.0)
	_expect(Story.seen("opening") and not Cinema.is_on() and not get_tree().paused, "then the title screen, and nothing is paused")
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await _wait(2.0)
	_expect(not Cinema.is_on(), "neither comes again")
	var menu := get_tree().current_scene
	menu._open_about()
	menu._popup.show_page("news")
	await _wait(0.3)
	var buttons: Array = menu._popup.find_children("*", "Button", true, false).filter(func(b): return b is LobbyKit.SignedButton and b.words == "Watch the trailer")
	_expect(buttons.size() == 1, "the version page offers it again")
	if buttons:
		buttons[0].pressed.emit()
		_expect(await _until(func(): return UpdateFilm.playing and Cinema.is_on(), 5.0), "and plays it")
		Cinema.running.finish(true)
		await _wait(0.8)
	Settings.set_value("news_seen", "")
	Profile.account.characters[0] = null
	_expect(not UpdateFilm.due(), "a new player is not bothered with news")
