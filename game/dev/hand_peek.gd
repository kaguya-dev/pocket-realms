extends Node
## Development only: somebody who thinks slowly plays the real game from the title screen, with real keys and
## a real mouse. The whole game stands still until the next moves arrive, and answers with one picture.
##   LIMIT=5400 tools/peek --fixed-fps 30 res://dev/hand_peek.tscn -- --autopilot= --port=N --dir=/abs/dir --diary=/abs/dir/diary.jsonl [--portuguese] [--class=tinker --level=8]
##   tools/sim/hand /abs/dir "hold w,d 0.8; click 480 300"     one turn; see there for all moves
## Pictures are 960x540, and so are the places of the pointer.

const WIDE := 960.0
const LONGEST := 4.0           ## seconds one turn may take

var _dir := ""
var _turn := 0

func _ready() -> void:
	var cls := ""
	var level := 1
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--dir="): _dir = value
		elif arg.begins_with("--class="): cls = value
		elif arg.begins_with("--level="): level = int(value)
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--portuguese" in OS.get_cmdline_user_args():
		Settings.set_value("language", "pt_BR")
	if cls == "":
		Profile.account.characters[0] = null
	else:
		Profile.data = Profile.fresh(cls, "Pip")
		Profile.data.level = level
		Profile.account.characters[0] = Profile.data
	Profile.account.scenes = []
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await _pass(3.0)
	while true:
		await _show()
		for move in _next_moves():
			await _do(move)

## Stops everything until somebody has decided.
func _next_moves() -> PackedStringArray:
	var file := _dir + "/in_%d.txt" % _turn
	while not FileAccess.file_exists(file):
		OS.delay_msec(20)
	return FileAccess.get_file_as_string(file).strip_edges().split(";", false)

func _show() -> void:
	await RenderingServer.frame_post_draw
	_turn += 1
	var picture := get_viewport().get_texture().get_image()
	picture.resize(int(WIDE), int(WIDE * picture.get_height() / picture.get_width()), Image.INTERPOLATE_LANCZOS)
	picture.save_jpg(_dir + "/view_%d.jpg" % _turn, 0.82)
	FileAccess.open(_dir + "/ready_%d" % _turn, FileAccess.WRITE).store_string("ok")

func _pass(seconds: float) -> void:
	for i in maxi(roundi(seconds * 30.0), 1):
		await get_tree().process_frame

func _do(move: String) -> void:
	var words := move.strip_edges().split(" ", false)
	if words.is_empty():
		return
	match words[0].to_lower():
		"wait": await _pass(minf(float(words[1]) if words.size() > 1 else 1.0, LONGEST))
		"point": if words.size() > 2: await _point(Vector2(float(words[1]), float(words[2])))
		"click", "rclick":
			if words.size() > 2:
				await _point(Vector2(float(words[1]), float(words[2])))
			var button := MOUSE_BUTTON_RIGHT if words[0].to_lower() == "rclick" else MOUSE_BUTTON_LEFT
			_mouse(button, true)
			await _pass(0.07)
			_mouse(button, false)
			await _pass(0.1)
		"tap":
			for name in words.slice(1):
				_press(name, true)
				await _pass(0.07)
				_press(name, false)
				await _pass(0.07)
		"hold":
			var names := words[1].split(",", false) if words.size() > 1 else PackedStringArray()
			for name in names: _press(name, true)
			await _pass(minf(float(words[2]) if words.size() > 2 else 0.5, LONGEST))
			for name in names: _press(name, false)
			await _pass(0.04)
		"type":
			for letter in move.strip_edges().substr(5):
				_key(OS.find_keycode_from_string(letter.to_upper()), true, letter.unicode_at(0))
				_key(OS.find_keycode_from_string(letter.to_upper()), false)
				await _pass(0.04)
		_: print("HAND what is '%s'?" % move)

func _point(at: Vector2) -> void:
	var place := at * get_window().size.x / WIDE
	Input.warp_mouse(place)
	var e := InputEventMouseMotion.new()
	e.position = place
	e.global_position = place
	Input.parse_input_event(e)
	await _pass(0.07)

func _mouse(button: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	e.position = get_window().get_mouse_position()
	e.global_position = e.position
	e.button_mask = (1 << (button - 1)) as MouseButtonMask if down else 0 as MouseButtonMask
	Input.parse_input_event(e)

func _press(name: String, down: bool) -> void:
	match name.to_lower():
		"mouse": _mouse(MOUSE_BUTTON_LEFT, down)
		"rmouse": _mouse(MOUSE_BUTTON_RIGHT, down)
		"esc": _key(KEY_ESCAPE, down)
		_: _key(OS.find_keycode_from_string(name.capitalize()), down)

func _key(code: Key, down: bool, letter := 0) -> void:
	if code == KEY_NONE and letter == 0:
		return
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.unicode = letter
	e.pressed = down
	Input.parse_input_event(e)
