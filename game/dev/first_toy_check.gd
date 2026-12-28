extends Node
## Development only: the very first start, to level 1. The first toy is made, then the prologue is played with the real
## keys, a real gamepad's buttons or real fingers, then the first mission begins.
##   LIMIT=330 tools/run --headless res://dev/first_toy_check.tscn -- --autopilot=none --port=N --by=keys|pad|touch [--touch] [--dir=/abs/dir] [--watch]
## --watch: the films run to their end instead of being skipped. With --by=touch also --touch.

const KEYS := {"up": KEY_W, "left": KEY_A, "down": KEY_S, "right": KEY_D, "dodge": KEY_SPACE, "ability_1": KEY_Q, "ultimate": KEY_R}
const PADS := {"attack": JOY_BUTTON_X, "dodge": JOY_BUTTON_A, "ability_1": JOY_BUTTON_Y, "ultimate": JOY_BUTTON_RIGHT_SHOULDER}

var _dir := ""
var _by := "keys"
var _bad := 0
var _held := {}
var _thumb := false
var _thumb_at := Vector2.ZERO

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--by="): _by = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Story.forced = true
	Profile.account.characters.fill(null)
	Profile.account.scenes = []
	Profile.account.medals = {}
	Settings.set_value("learned", [])
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	_expect(await _until(func(): return _shelf() != null and _shelf()._create != null, 70.0), "the first toy is made")
	_expect(not Cinema.is_on() and not Story.seen("opening"), "before any story")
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
	await _to_level_one()
	print("FIRST TOY DONE %s failures=%d" % [_by, _bad])
	get_tree().quit(1 if _bad else 0)

# --- The evening, and what comes after it -------------------------------------------------------------------------

func pro() -> Prologue: return Net.world.mission as Prologue if Net.world and Prologue.on() else null
func step() -> String: return pro().state.pro.step if pro() else ""
func me() -> Player: return Net.world.local_player()
func done(what: String) -> bool: return Net.world.tally.of(1, what) >= 1.0

func _to_level_one() -> void:
	Net.host()
	_expect(await _until(func(): return get_tree().current_scene and get_tree().current_scene.name == "Lobby", 30.0), "the workshop")
	await _wait(0.5)
	get_tree().current_scene.start()
	_expect(await _until(func(): return pro() != null and me() != null, 30.0), "the shop comes before the forest")
	await _film("open")
	if _by == "pad":
		_button(JOY_BUTTON_DPAD_UP, true)
		_button(JOY_BUTTON_DPAD_UP, false)
	await _wait(0.4)
	_expect({"keys": InputMode.is_mouse(), "pad": InputMode.is_pad(), "touch": InputMode.is_touch()}[_by], "played by %s" % _by)
	_expect(await _until(func(): return step() == "walk" and pro()._sign != null and pro()._sign._here >= 1.0, 5.0), "it asks for a walk")
	_expect((pro()._sign._key != null) == (_by != "touch"), "with the right button")
	_expect(pro()._sign._verb.text == PrologueSign.ASKS.walk[3 if _by == "touch" else 2], "and the right words")
	_expect(Net.world.hud.belt.all(func(slot): return not slot.visible) and not Net.world.hud._right.is_visible_in_tree(), "nothing else is on the display")
	for i in Prologue.SPRINGS.size():
		await _walk_to(func(): return PrologueSet.spot(Prologue.SPRINGS[i]), func(): return step() != "walk" or i in pro().state.pro.springs, 12.0)
	_expect(await _until(func(): return step() == "hit", 3.0), "walked: all springs are back")
	await _fight(func(): return step() != "hit", 60.0)
	_expect(await _until(func(): return step() == "roll", 3.0), "hit")
	await _wait(1.4)
	await _press("dodge")
	_expect(await _until(func(): return done("rolls") and step() == "gadget", 12.0), "rolled")
	await _wait(1.6)
	await _press("ability_1")
	_expect(await _until(func(): return done("gadgets"), 3.0), "used a gadget")
	await _fight(func(): return step() != "gadget", 60.0)
	_expect(await _until(func(): return step() == "ult" and me().ult >= 1.0, 5.0), "the ultimate is wound up")
	await _wait(1.4)
	await _press("ultimate")
	_expect(await _until(func(): return done("ults"), 3.0), "and let go")
	await _fight(func(): return step() != "ult", 60.0)
	_expect(await _until(func(): return step() == "shield", 5.0), "the clock misses a beat")
	await _walk_to(func(): return PrologueSet.spot(Vector3(0, 0, 8.4)), func(): return false, 6.0, 0.7)
	_expect(await _until(func(): return step() == "friend", 14.0), "stepped back, and the shield returned")
	await _walk_to(func(): return PrologueSet.spot(PrologueSet.FRIEND), func(): return not pro().state.pro.down, 12.0, 1.7)
	_expect(await _until(func(): return not pro().state.pro.down, 7.0), "wound somebody up")
	await _film("stop")
	_expect(await _until(func(): return step() == "count", 5.0), "he is there")
	await _fight(func(): return not pro() or step() != "count", 130.0)
	await _film("key")
	await _film("end")
	_expect(await _until(func(): return Net.world != null and not Prologue.on() and Net.phase == "mission" and me() != null, 45.0), "level 1: the first mission")
	_expect(int(Net.players[1].loadout.level) == 1 and Net.mission.world == "forest", "in the forest, with one's own things")
	await _wait(1.0)

func _film(page: String) -> void:
	_expect(await _until(func(): return step() == page and Cinema.is_on(), 20.0), "the picture '%s'" % page)
	if "--watch" in OS.get_cmdline_user_args():
		await _until(func(): return not Cinema.is_on(), 32.0)
		return
	await _wait(0.8)
	_steer(Vector2.ZERO)
	_hold_attack(true)
	await _until(func(): return not Cinema.is_on(), 3.0)
	_hold_attack(false)
	_expect(not Cinema.is_on() or step() != page, "holding a button passes it")

func _walk_to(where: Callable, stop: Callable, limit: float, near := 0.8) -> void:
	var end := Time.get_ticks_msec() + limit * 1000.0
	while Time.get_ticks_msec() < end and pro() and not stop.call():
		var to: Vector3 = (where.call() - me().global_position) * Vector3(1, 0, 1)
		if to.length() < near:
			break
		_steer_to(to)
		await get_tree().physics_frame
	_steer(Vector2.ZERO)

func _steer_to(to: Vector3) -> void:
	var on_screen := to.rotated(Vector3.UP, -GameCamera.YAW).normalized()
	_steer(Vector2(on_screen.x, on_screen.z))

func _fight(until: Callable, limit: float) -> void:
	var end := Time.get_ticks_msec() + limit * 1000.0
	while Time.get_ticks_msec() < end and not until.call():
		var foe := Autopilot.nearest_foe() if Net.world and me() else null
		if foe:
			var to: Vector3 = (foe.global_position - me().global_position) * Vector3(1, 0, 1)
			_steer_to(to)
			if to.length() < 2.4 + foe.body_radius:
				me().aim_override = to
				_hold_attack(true)
				await _wait(0.06)
				_hold_attack(false)
		await _wait(0.05)
	_steer(Vector2.ZERO)

# --- Devices --------------------------------------------------------------------------------------------------------------

func _press(what: String) -> void:
	match _by:
		"keys": _key(KEYS[what], true)
		"pad": _button(PADS[what], true)
		"touch": _finger(1, Net.world.hud._touch.spot(what), true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	match _by:
		"keys": _key(KEYS[what], false)
		"pad": _button(PADS[what], false)
		"touch": _finger(1, Net.world.hud._touch.spot(what), false)
	await get_tree().physics_frame

func _hold_attack(on: bool) -> void:
	match _by:
		"keys":
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = on
			e.position = get_viewport().get_visible_rect().size * 0.5
			Input.parse_input_event(e)
		"pad": _button(JOY_BUTTON_X, on)
		"touch": _finger(1, Net.world.hud._touch.spot("attack") if Net.world and Net.world.hud._touch and not Cinema.is_on() else get_viewport().get_visible_rect().size * 0.5, on)

func _steer(way: Vector2) -> void:
	match _by:
		"keys":
			for one in [["left", way.x < -0.38], ["right", way.x > 0.38], ["up", way.y < -0.38], ["down", way.y > 0.38]]:
				if _held.get(one[0], false) != one[1]:
					_held[one[0]] = one[1]
					_key(KEYS[one[0]], one[1])
		"pad":
			for one in [[JOY_AXIS_LEFT_X, way.x], [JOY_AXIS_LEFT_Y, way.y]]:
				var e := InputEventJoypadMotion.new()
				e.axis = one[0]
				e.axis_value = one[1]
				Input.parse_input_event(e)
		"touch":
			var home := Vector2(200, get_viewport().get_visible_rect().size.y - 200)
			if way == Vector2.ZERO:
				if _thumb:
					_finger(0, _thumb_at, false)
				_thumb = false
				return
			if not _thumb:
				_thumb = true
				_finger(0, home, true)
			_thumb_at = home + way * 80.0
			var e := InputEventScreenDrag.new()
			e.index = 0
			e.position = _thumb_at * Handheld.units(get_window())
			Input.parse_input_event(e)

func _key(code: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = on
	Input.parse_input_event(e)

func _button(which: JoyButton, on: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = which
	e.pressed = on
	Input.parse_input_event(e)

func _finger(which: int, at: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = which
	e.pressed = on
	e.position = at * Handheld.units(get_window())
	Input.parse_input_event(e)

# --- Looking -----------------------------------------------------------------------------------------------------------------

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
