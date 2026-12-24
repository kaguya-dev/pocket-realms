extends Node
## Development only: photographs the settings sign everywhere it appears, and every quality in play.
##   tools/peek res://dev/settings_peek.tscn -- --autopilot=none --port=25600 --dir=/abs/dir [--big]

var _dir := "/tmp"
var _tag := ""
var failures := 0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--big" in OS.get_cmdline_user_args():
		_tag = "_big"
		get_window().size = Vector2i(1920, 1080)
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await _wait(3.0)
	var menu: Node = get_tree().current_scene
	menu._open_settings()
	await _wait(0.6)
	var sign: SettingsPopup = menu._popup
	await _shot("game")
	sign.show_page("picture")
	await _wait(0.3)
	await _shot("graphics")
	sign._scroll.scroll_vertical = 9999
	await _wait(0.2)
	await _shot("graphics_end")
	await _keys(sign)
	for page in ["sound", "controls", "camera", "comfort"]:
		sign.show_page(page)
		await _wait(0.3)
		await _shot(page)
	await _press("ui_cancel")
	_expect(not is_instance_valid(sign) or sign.is_queued_for_deletion(), "escape closes the sign")
	Net.host()
	seed(11)
	await _wait(0.5)
	Net.start_mission(1)
	await _wait(3.5)
	Autopilot.follow_goal()
	await _wait(2.0)
	for preset in ["low", "medium", "high"]:
		Settings.set_value("preset", preset)
		await _wait(0.8)
		await _shot("play_" + preset)
		await _time(preset)
	Net.world.spawn_enemy("minion", Net.world.local_player().global_position + Vector3(6, 0, 0))
	Net.world_event.rpc("foe_wave", [0, Net.world.local_player().global_position * Vector3(1, 0, 1), 9.0, 6.0, 0.0])
	await _wait(0.6)
	await _shot("wave")
	Net.world.hud.toggle_pause()
	await _wait(0.6)
	await _shot("pause")
	Net.world.hud.pause_menu._open_settings()
	await _wait(0.6)
	await _shot("pause_settings")
	await _press("pause")
	_expect(Net.world.hud.pause_menu.visible, "escape only closes the sign, not the break menu")
	Net.world.hud.pause_menu._ask_lobby()
	await _wait(0.5)
	await _shot("pause_ask")
	await _press("pause")
	_expect(Net.phase == "mission" and Net.world.hud.pause_menu.visible, "ending the mission asks first, and escape says no")
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

## Works without a mouse: pick a row, change it with left and right.
func _keys(sign: SettingsPopup) -> void:
	for knob in sign._page.find_children("*", "", true, false):
		if knob is SettingsPopup.Picker and knob._key == "preset":
			knob.grab_focus()
	await _press("ui_left")
	await _wait(0.2)
	_expect(Settings.get_value("preset") == "medium" and Settings.get_value("shadows") == 1, "left picks the lower quality")
	var before: float = Settings.get_value("scale")
	for knob in sign._page.find_children("*", "", true, false):
		if knob is SettingsPopup.Slide and knob._key == "scale":
			knob.grab_focus()
	await _press("ui_left")
	await _wait(0.4)
	_expect(is_equal_approx(Settings.get_value("scale"), before - 0.05) and Settings.get_value("preset") == "custom", "left lowers the resolution, quality says custom")
	await _shot("keyboard")
	Settings.set_value("preset", "high")
	Settings.set_value("language", "pt_BR")
	_expect(TranslationServer.get_locale() == "pt_BR", "language applies at once")
	Settings.set_value("language", "pt_BR" if "--portuguese" in OS.get_cmdline_user_args() else "en")

## How long the graphics chip needs for one picture of the world.
func _time(preset: String) -> void:
	var view := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var all: Array[float] = []
	for i in 40:
		await RenderingServer.frame_post_draw
		all.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	all.sort()
	print("TIME  %s: %.1f ms on the graphics chip" % [preset, all[20]])

func _expect(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	failures += int(not ok)

func _press(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _shot(file: String) -> void:
	if not file.begins_with("play") and file != "wave":
		MenuAudit.report(get_tree().root, file)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + _tag + ".png"))
