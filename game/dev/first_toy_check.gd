extends Node
## Development only: the very first start. Story, then the first toy: does everybody see it being made?
##   LIMIT=60 tools/peek res://dev/first_toy_check.tscn [--rendering-method mobile] -- --autopilot=none --port=N [--dir=/abs/dir] [--watch]
## --watch: the story runs to its end instead of being skipped.

var _dir := ""
var _bad := 0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Story.forced = true
	Profile.account.characters.fill(null)
	Profile.account.scenes = []
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	_expect(await _until(func(): return Cinema.is_on(), 25.0), "the story begins")
	await _wait(1.5)
	if not "--watch" in OS.get_cmdline_user_args():
		Cinema.running.finish(true)
	_expect(await _until(func(): return _shelf() != null and _shelf()._create != null, 70.0), "then the first toy is made")
	for i in 2:
		await _wait(0.8)
		await _shot("first_%d" % i)
	_expect(get_viewport().get_camera_3d() == _shelf()._cam, "the camera looks at the toy")
	_expect(not Toy.world_bends, "the ground is flat, or the toy box sinks out of sight")
	_expect(_box_seen(), "the toy box is in the picture")
	_shelf()._finish()
	await _wait(0.5)
	UpdateFilm.show_on(get_tree().current_scene, [])
	await _wait(1.5)
	Cinema.running.finish(true)
	await _wait(0.5)
	_expect(not Toy.world_bends, "also flat after the film about the update")
	get_tree().current_scene.open_shelf()
	await _wait(1.0)
	_expect(_box_seen(), "and a new toy can be seen after it")
	await _shot("after_update_film")
	print("FIRST TOY DONE failures=%d" % _bad)
	get_tree().quit(1 if _bad else 0)

func _shelf() -> LobbyShelf:
	var menu := get_tree().current_scene
	return menu._shelf if menu and "_shelf" in menu else null

## The blue back of the Guard's box beside the toy, not the sky.
func _box_seen() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	var picture := get_viewport().get_texture().get_image()
	var blue := 0
	for x in range(0, int(picture.get_width() * 0.22), 8):
		var c := picture.get_pixel(x, int(picture.get_height() * 0.3))
		blue += int(c.b > c.r + 0.2 and c.b > 0.6)
	return blue > 5

func _shot(called: String) -> void:
	if _dir != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_dir + "/%s.png" % called)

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
