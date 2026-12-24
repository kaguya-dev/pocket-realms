extends Node
## Development only: a newcomer's first quarter of an hour, with a real mouse and keys, photographed.
##   tools/peek res://dev/first_steps_peek.tscn -- --autopilot=none --port=25410 --dir=/abs/dir [--portuguese]
## Every press looks for the words on the button, so it also proves that what we say is on the screen.

var _dir := "/tmp"
var _step := 0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.account.characters[0] = null
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await _shot("class", 2.0)
	await _click(tr("Spark Tinker"))
	await _click(tr("Be a %s") % tr("Spark Tinker"))
	await _shot("look")
	await _click(tr("Bring it to life"))
	await _shot("no_name")
	for letter in "Pip":
		await _key(OS.find_keycode_from_string(letter), letter.unicode_at(0))
	await _click(tr("Bring it to life"))
	await _shot("menu", 1.6)
	_expect(Profile.has_character() and Profile.data.name == "Pip", "a toy called Pip")
	await _click(tr("Play"))
	await _shot("lobby", 1.8)
	_expect(get_tree().current_scene.difficulty == 0, "a new toy starts gently")
	await _click(tr("Start"))
	await _shot("mission", 3.0)
	Profile.collect({"gold": 60, "xp": 150, "items": [Loot.make("crayon_staff", 1, 2), Loot.make("lucky_coin", 0, 1)], "consumables": ["candy"]})
	Net.finish_mission("--win" in OS.get_cmdline_user_args())
	await _shot("results", 7.0)
	await _click(tr("Back to the lobby"))
	await _shot("back", 1.8)
	var lobby: Node = get_tree().current_scene
	_expect(lobby._popup == null, "nothing is told twice")
	await _click(tr("Gear"))
	await _shot("gear")
	if Profile.equipped("weapon").id != "crayon_staff":
		await _click(tr("Equip"))
	_expect(Profile.equipped("weapon").id == "crayon_staff", "two presses put the better thing on")
	await _shot("equipped")
	await _click(tr("Build"))
	await _shot("build")
	var points := Profile.talent_points_free()
	await _click("", lobby._pages.build.tree.nodes.values()[0])
	_expect(points > 0 and Profile.talent_points_free() == points - 1, "one press spends a point")
	await _shot("perk")
	await _click(tr("Play"))
	await _click("", lobby._pages.play.map_button())
	await _wait(0.6)
	lobby.map.press("haunted")
	await _shot("world", 1.5)
	await _click(tr("Start"))
	await _wait(3.0)
	_expect(Net.phase == "mission" and Net.mission.world == "haunted", "on the way again, somewhere else")
	await _shot("again")
	get_tree().quit()

func _expect(ok: bool, what: String) -> void: print("PASS  " if ok else "FAIL  ", what)

## Presses the button with these words, where a finger or a mouse would.
func _click(words: String, button: Control = null) -> void:
	if button == null:
		button = _find(get_tree().root, words)
	if button == null:
		_expect(false, "there is a button \"%s\"" % words)
		return
	var at := button.get_global_transform_with_canvas() * (button.size / 2)
	at = get_viewport().get_screen_transform() * at
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	await get_tree().process_frame
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
	await _wait(0.5)

func _find(node: Node, words: String) -> Control:
	if node is CanvasItem and not node.is_visible_in_tree():
		return null
	for i in range(node.get_child_count() - 1, -1, -1):      # what lies on top first
		var found := _find(node.get_child(i), words)
		if found:
			return found
	if not (node is Label or node is Button) or tr(node.text) != words:
		return null
	while node and not node is Button:
		node = node.get_parent()
	return node

func _key(code: Key, letter: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = letter
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _shot(file: String, after := 0.8) -> void:
	await _wait(after)
	_step += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join("step%02d_%s.png" % [_step, file]))
