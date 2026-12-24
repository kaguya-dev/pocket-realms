extends Node
## Development only: plays from the title to the workshop, a mission, its results and back with nothing
## but a gamepad. Something must be lit up at every step, or a player would be lost.
##   LIMIT=90 tools/peek res://dev/pad_peek.tscn -- --autopilot=none --port=25700 --dir=/abs/dir

var _dir := "/tmp"
var failures := 0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(2.5)
	await press(JOY_BUTTON_DPAD_DOWN)
	var menu: Node = get_tree().current_scene
	if menu._shelf:
		await _shelf(menu)
	await _lit("title")
	await _sweep("title", 5)
	await _go_to(func(c): return c is Button and c == menu._join_button)
	await press(JOY_BUTTON_A)
	await _lit("parties near you")
	await press(JOY_BUTTON_B)
	await _lit("title again")
	check(not menu._join_page.visible, "B goes back to the title")
	menu._open_settings()
	await wait(0.6)
	await _lit("settings")
	await _sweep("settings", 6)
	await press(JOY_BUTTON_B)
	await _lit("title after the settings")
	await _go_to(func(c): return c is Button and c != menu._join_button and c.global_position.y < menu._join_button.global_position.y)
	await press(JOY_BUTTON_A)
	await wait(2.5)
	check(Net.active, "the party opens with A")
	var lobby: Node = get_tree().current_scene
	await _lit("workshop")
	for page in ["gear", "build", "look", "shop", "play"]:
		await press(JOY_BUTTON_RIGHT_SHOULDER)
		await wait(0.6)
		await _lit("workshop, page " + str(lobby.page))
	while lobby.page != "play":
		await press(JOY_BUTTON_RIGHT_SHOULDER)
		await wait(0.4)
	await _go_to(func(c): return c == lobby._pages.play.map_button())
	await press(JOY_BUTTON_A)
	await wait(0.6)
	check(lobby.map.is_open, "A opens the map")
	await _lit("map")
	await press(JOY_BUTTON_DPAD_RIGHT)
	await wait(1.6)
	check(lobby.world_id == "haunted", "the d-pad walks there")
	await press(JOY_BUTTON_Y)
	await press(JOY_BUTTON_X)
	await wait(0.5)
	check(lobby._popup is RulePopup, "X opens the house rules")
	await press(JOY_BUTTON_B)
	await wait(0.4)
	await press(JOY_BUTTON_DPAD_LEFT)
	await wait(1.4)
	check(lobby.world_id == "forest" and lobby.map.is_open, "and back again")
	await press(JOY_BUTTON_B)
	await wait(0.5)
	check(not lobby.map.is_open and lobby._popup == null, "B leads back to the bench")
	await _go_to(func(c): return c == lobby._pages.play._big)
	await press(JOY_BUTTON_A)
	await wait(5.0)
	check(Net.phase == "mission" and Net.world != null, "the mission starts with A")
	if Net.world == null:
		Net.start_mission(1)
		await wait(4.0)
	await _mission()
	print("PAD CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _shelf(menu: Node) -> void:
	await _lit("shelf")
	menu._shelf.queue_free()
	menu._shelf = null
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(2.0)

func _mission() -> void:
	var world := Net.world
	world.mission._running = false
	var me: Player = world.local_player()
	var from := me.global_position
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	Input.parse_input_event(stick)
	await wait(0.5)
	stick = stick.duplicate()
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	check(me.global_position.distance_to(from) > 0.5, "the stick walks")
	await press(JOY_BUTTON_BACK)
	await wait(0.6)
	check(world.hud.big.unrolled, "Back opens the map")
	await press(JOY_BUTTON_START)
	await wait(0.5)
	check(not world.hud.big.unrolled, "Start closes it")
	await press(JOY_BUTTON_START)
	await wait(0.5)
	check(world.hud.pause_menu.visible, "Start pauses")
	await _lit("pause")
	await _sweep("pause", 5)
	await _go_to(func(c): return c == world.hud.pause_menu._resume)
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	await wait(0.6)
	check(is_instance_valid(world.hud.pause_menu._popup), "settings open from the pause menu")
	await _lit("settings in the mission")
	await press(JOY_BUTTON_B)
	await wait(0.4)
	await _lit("pause after the settings")
	await press(JOY_BUTTON_START)
	await wait(0.4)
	check(not world.hud.pause_menu.visible and me.controls_enabled, "Start goes on playing")
	Net.finish_mission(true)
	await wait(6.0)
	await _lit("results")
	await _sweep("results", 4)
	await _go_to(func(c): return c == world.hud._results._first)      # the sweep may end on the camera
	for i in 6:
		if Net.phase != "mission": break
		await press(JOY_BUTTON_A)
		await wait(1.5)
		if is_instance_valid(world) and is_instance_valid(world.hud._results) and is_instance_valid(world.hud._results._popup):
			await press(JOY_BUTTON_B)
	check(Net.phase == "lobby", "A leads back to the workshop")
	await wait(1.5)
	await _lit("workshop after a mission")

## The focused control exists and can be seen.
func _lit(where: String) -> void:
	await wait(0.2)
	var on := get_viewport().gui_get_focus_owner()
	var seen := on != null and on.is_visible_in_tree() and get_viewport().get_visible_rect().intersects(on.get_global_rect()) and on.has_focus(true)
	check(seen, "%s: %s is lit up" % [where, _name_of(on)])
	await shot(where.replace(" ", "_").replace(",", ""))

## Walks around with the D-pad; the light must never go out.
func _sweep(where: String, steps: int) -> void:
	for button in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT]:
		for i in steps:
			await press(button)
			var on := get_viewport().gui_get_focus_owner()
			if on == null or not on.is_visible_in_tree():
				check(false, "%s: the light went out" % where)
				return

## Presses the D-pad until the wanted control is focused.
func _go_to(wanted: Callable) -> void:
	for button in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP]:
		for i in 6:
			if wanted.call(get_viewport().gui_get_focus_owner()):
				return
			await press(button)
	check(false, "a button can be reached (stuck on %s)" % _name_of(get_viewport().gui_get_focus_owner()))

func _name_of(on: Control) -> String:
	return "nothing" if on == null else str(on.get("text")) if on.get("text") else on.tooltip_text if on.tooltip_text else str(on.name)

func press(button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame

func check(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	failures += int(not ok)

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))
