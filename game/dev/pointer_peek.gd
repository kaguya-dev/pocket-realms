extends Node
## Development only: moves the real mouse of the nested screen (xdotool) and photographs the game's pointer.
##   tools/peek res://dev/pointer_peek.tscn -- --autopilot=none --port=25700 --dir=/abs/dir --only=menu|lobby|results|sword|staff|art [--world=haunted]

var _dir := "/tmp"
var _only := "menu"
var failures := 0
var _goal := Vector2.ZERO       ## where the pointer should be, in game coordinates

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): _only = arg.get_slice("=", 1)
	if not OS.get_environment("DISPLAY") in [":77", ":78", ":79", ":80"]:
		print("FAIL  only runs on the nested screen of tools/peek")
		get_tree().quit(1)
		return
	await get_tree().process_frame
	get_tree().current_scene = null
	await call("_" + _only)
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

func _art() -> void:
	var back := HBoxContainer.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	for color in [UiKit.CREAM, Color("6fae4a"), Color("8a6a80"), Color("120c1e")]:
		var strip := ColorRect.new()
		strip.color = color
		strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		back.add_child(strip)
	for col in 4:
		for row in 6:
			var art := PointerArt.new()
			art.show_kind(["arrow", "hand", "palm", "fist", "aim", "calm"][row], GameData.SLOT_COLORS[col])
			for big in [1.0, 2.4]:
				var one := art if big == 1.0 else art.duplicate() as PointerArt
				one.show_kind(art.kind, art.tint)
				one.position = Vector2(col * 320 + (60 if big == 1.0 else 180), 50 + row * 116)
				one.scale = Vector2.ONE * big
				add_child(one)
	await _wait(0.5)
	await _shot("art")

func _menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await _wait(2.5)
	await _to(Vector2(640, 200))
	await _look("arrow", "menu")
	_expect(Input.mouse_mode == Input.MOUSE_MODE_HIDDEN, "the system pointer is hidden inside the window")
	var menu: Node = get_tree().current_scene
	menu._open_settings()
	await _wait(0.6)
	var sign: SettingsPopup = menu._popup
	sign._scroll.scroll_vertical = 9999
	await _wait(0.2)
	var row := sign._page.get_children().filter(func(r): return r.get_child(-1) is SettingsPopup.Picker and r.get_child(-1)._key == "pointer_size")[0] as Control
	await _to(row.get_child(-1).get_global_rect().end - Vector2(20, 20))
	await _look("hand", "settings")
	await _click()
	_expect(Settings.get_value("pointer_size") == "large", "a real click on the arrow picks Large")
	await _look("hand", "settings_large")
	Settings.set_value("pointer_size", "small")
	await _look("hand", "settings_small")
	Settings.set_value("pointer_size", "normal")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_LEFT_STICK
	pad.pressed = true
	await _wait(0.5)
	Input.parse_input_event(pad)
	await _wait(0.2)
	_expect(not Pointer.art.visible, "a gamepad hides it (pad=%s, mouse %d ms ago)" % [HudKeycap.pad, Time.get_ticks_msec() - Pointer._moved_at])
	await _to(Vector2(600, 300))
	_expect(Pointer.art.visible, "moving the mouse brings it back")
	get_tree().root.propagate_notification(NOTIFICATION_WM_MOUSE_EXIT)
	await _wait(0.1)
	_expect(Pointer.art.visible, "a desktop that takes its pointer away doesn't take ours")
	var windows := []
	OS.execute("xdotool", ["getwindowfocus"], windows)
	var root := []
	OS.execute("xdotool", ["search", "--maxdepth", "0", ""], root)
	await _tool(["windowfocus", root[0].strip_edges().get_slice("\n", 0)])
	await _wait(0.3)
	_expect(not get_window().has_focus() and not Pointer.art.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "losing the focus gives the system pointer back")
	await _tool(["windowfocus", windows[0].strip_edges()])
	await _wait(0.3)
	_expect(Pointer.art.visible, "getting the focus back brings ours")
	get_window().size = Vector2i(900, 500)
	await _wait(0.4)
	await _to(Vector2(400, 200))
	await _look("", "resized")
	DisplayServer.window_set_position(Vector2i.ZERO)
	await _wait(0.2)
	await _tool(["mousemove", "300", "480"])
	await _tool(["mousemove", "300", "600"])
	await _wait(0.4)
	print("INFO  outside the window: visible=%s mode=%d" % [Pointer.art.visible, Input.mouse_mode])

func _lobby() -> void:
	Net.host()
	await _wait(2.0)
	var lobby: Node = get_tree().current_scene
	await _to(lobby._pages.play._big.get_global_rect().get_center())
	await _look("hand", "lobby_button")
	await _tool(["mousedown", "1"])
	await _wait(0.15)
	await _shot("lobby_pressed")
	await _tool(["mousemove", "5", "300", "mouseup", "1"])
	lobby.open_page("look")
	await _wait(1.2)
	var free := Vector2(300, 400)
	for x in range(100, 1200, 50):
		await _to(Vector2(x, 400))
		if get_viewport().gui_get_hovered_control() == null:
			free = Vector2(x, 400)
			break
	await _look("palm", "lobby_palm")
	var turn: float = lobby.stage._turn
	await _tool(["mousedown", "1"])
	await _to(free + Vector2(40, 10))
	await _look("fist", "lobby_fist")
	_expect(lobby.stage._turn != turn, "dragging still turns the toy")
	await _tool(["mouseup", "1"])

func _results() -> void:
	Net.host()
	await _wait(0.5)
	Net.start_mission(1)
	await _wait(3.0)
	Net.finish_mission(true)
	await _wait(4.0)
	await _to(Vector2(640, 560))
	await _look("", "results")
	_expect(not Pointer.art.kind in ["aim", "calm"], "the results have the menu pointer")

func _sword() -> void: await _mission("tin_sword", "calm")
func _staff() -> void: await _mission("crayon_staff", "aim")

func _mission(weapon: String, kind: String) -> void:
	Net.host()
	await _wait(0.5)
	var item := Loot.make(weapon, 1, 1)
	Profile.data.bag.append(item)
	Profile.equip(item.uid)
	Net.start_mission(1)
	await _wait(3.5)
	var world := Net.world
	for spot in [Vector2(640, 250), Vector2(820, 420), Vector2(1100, 150), Vector2(420, 560)]:
		await _to(spot)
		await _look(kind, "%s_%d" % [weapon, spot.x])
	# Typing, the thing that made the system pointer vanish.
	var from: Vector3 = world.local_player().position
	await _tool(["keydown", "d"])
	for i in 12:
		await _to(Vector2(500 + i * 20, 300 + i * 5))
		if not Pointer.art.visible:
			_expect(false, "stays visible while walking")
	_expect(world.local_player().position.distance_to(from) > 0.5, "D really walks (%.1f m)" % world.local_player().position.distance_to(from))
	await _look(kind, weapon + "_walking")
	await _tool(["keyup", "d", "mousedown", "1"])
	await _shot(weapon + "_click")
	await _tool(["mouseup", "1"])
	world.hud.toggle_pause()
	await _wait(0.6)
	await _look("", weapon + "_pause")
	_expect(not Pointer.art.kind in ["aim", "calm"], "the break menu has the menu pointer")
	world.hud.toggle_pause()
	world.hud._toggle_map(true)
	await _wait(0.8)
	await _look("arrow", weapon + "_map")
	world.hud._toggle_map(false)

func _to(at: Vector2) -> void:
	_goal = at
	var there := get_viewport().get_screen_transform() * at
	# A tiling desktop may make the nested screen narrower than the game, so the window slides to the mouse.
	var slide := Vector2i(mini(0, 300 - int(there.x)), 0)
	if DisplayServer.window_get_position() != slide:
		DisplayServer.window_set_position(slide)
		await _wait(0.15)
	await _tool(["mousemove", str(int(there.x) + slide.x), str(int(there.y))])
	await _wait(0.1)

func _click() -> void:
	await _tool(["click", "1"])
	await _wait(0.3)

func _tool(args: Array) -> void:
	OS.execute("xdotool", PackedStringArray(args))
	await get_tree().process_frame

## The pointer is there, on the mouse, and has the right shape.
func _look(kind: String, file: String) -> void:
	await _wait(0.1)
	await _shot(file)
	var art := Pointer.art
	_expect(art.visible and art.position.distance_to(_goal) < 2.0 and (kind == "" or art.kind == kind), "%s: %s at %s" % [file, art.kind if art.visible else "HIDDEN", art.position])

func _expect(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	failures += int(not ok)

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))
