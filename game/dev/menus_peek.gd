extends Node
## Development only: photographs the opening logo, the credits, the key picker, the way between two screens
## and the warnings with patterns.
##   LIMIT=50 tools/peek res://dev/menus_peek.tscn -- --autopilot=none --logo --port=44650 --dir=/abs/dir
##   [--only=logo,credits,keys,travel,warnings] [--portuguese] [--large] [--touch --phone]

var _dir := "/tmp"
var _only := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		elif arg.begins_with("--only="): _only = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await get_tree().scene_changed
	if _has("logo"):
		for at in [0.35, 0.45, 0.45, 0.5, 0.6]:
			await _wait(at)
			await _shot("logo_%d" % (Time.get_ticks_msec() / 100))
	await _wait(3.2)
	var menu: Node = get_tree().current_scene
	if menu._shelf:
		menu._shelf.done.emit()
		await _wait(0.6)
	await _shot("title")
	if _has("credits"):
		await _credits(menu)
	if _has("keys"):
		await _keys(menu)
	Net.host()
	if _has("travel"):
		await _wait(0.2)
		await _shot("travel_closing")
	await _wait(2.0)
	await _shot("lobby")
	if _has("travel") or _has("warnings"):
		await _travel()
	if _has("warnings"):
		await _warnings()
	get_tree().quit()

func _has(what: String) -> bool: return _only == "" or what in _only.split(",")

func _credits(menu: Node) -> void:
	menu._open_about()
	await _wait(0.6)
	var sign: AboutPopup = menu._popup
	for tab in AboutPopup.TABS:
		sign._tabs.chosen = tab[0]
		sign.show_page(tab[0])
		await _wait(0.3)
		await _shot("credits_" + tab[0])
	sign._read("Lilita One", FileAccess.get_file_as_string(AboutPopup.WORKS[2][4][0]))
	await _wait(0.3)
	await _shot("credits_reading")
	sign.close()
	await _wait(0.3)

func _keys(menu: Node) -> void:
	menu._open_settings()
	await _wait(0.5)
	var sign: SettingsPopup = menu._popup
	for page in SettingsPopup.TABS:
		sign.show_page(page[0])
		await _wait(0.3)
		await _shot("settings_" + page[0])
		sign._scroll.scroll_vertical = 9999
		await _wait(0.2)
		await _shot("settings_" + page[0] + "_end")
	if not InputMode.is_touch():
		sign.show_page("controls")
		sign._open_over(KeyAsk.new("dodge", "desk"))
		await _wait(0.5)
		await _shot("keys_ask")
		sign._over._offer_trade("key:81")
		await _wait(0.4)
		await _shot("keys_trade")
		sign._over._take("key:81")
		await _wait(0.4)
		await _shot("keys_changed")
		Settings.set_value("keys", KeyMap.clean({}))
	sign.close()
	await _wait(0.3)

func _travel() -> void:
	Net.start_mission(1)
	await _wait(0.15)
	await _shot("travel_half")
	await get_tree().scene_changed
	await _shot("travel_loading")
	await _wait(0.6)
	await _shot("travel_opening")
	await _wait(1.0)
	await _shot("travel_open")

func _warnings() -> void:
	var world := Net.world
	world.mission._running = false
	for foe in world.enemies.values(): foe.gone = true
	world.sheets[1].safe_until = 1e9
	await _wait(3.0)
	for on in [false, true]:
		Settings.set_value("patterns", on)
		var at: Vector3 = world.local_player().global_position * Vector3(1, 0, 1)
		FoeFx.add(world, 0, FoeMark.new("circle", 2.4, 0.0, 3.0), at + Vector3(-4, 0, 1))
		FoeFx.add(world, 0, FoeMark.new("fan", 4.0, 90.0, 3.0), at + Vector3(1, 0, -5), 0.4)
		FoeFx.add(world, 0, FoeMark.new("lane", 6.0, 2.2, 3.0), at + Vector3(2, 0, 2), 1.2)
		Net.world_event.rpc("foe_wave", [0, at + Vector3(-1, 0, -1), 7.0, 2.0, 0.0])
		await _wait(1.5)
		await _shot("warnings_%s" % ("patterns" if on else "plain"))
		await _wait(2.2)

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _shot(file: String) -> void:
	if file.begins_with("credits") or file.begins_with("settings") or file.begins_with("keys") or file in ["title", "lobby"]:
		MenuAudit.report(get_tree().root, file)
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))
