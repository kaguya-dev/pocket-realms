extends Node
## Development only: plays with fingers. Real touch events, checked results, and pictures.
##   SIZE=2400x1080 LIMIT=90 tools/peek res://dev/touch_peek.tscn -- --autopilot=none --port=25700 --touch --dir=/abs/dir [--safe=90,0,60,0] [--menus | --round]

var _dir := "/tmp"
var failures := 0
var _where := {}          # finger -> last position, in interface units

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data.level = 6
	if "--menus" in OS.get_cmdline_user_args(): await _menus()
	elif "--round" in OS.get_cmdline_user_args(): await _round()
	else: await _mission()
	print("TOUCH CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _mission() -> void:
	Net.my_name = "Ana"
	Profile.data.abilities = ["bomb", "leap"]
	for build in Profile.data.builds: build.abilities = ["bomb", "leap"]
	var wand: String = GameData.items().keys().filter(func(id): return GameData.items()[id].get("moves") == "wand")[0]
	var item: Dictionary = Loot.make(wand, 1, 3)
	Profile.data.bag.append(item)
	for build in Profile.data.builds: build.equip.weapon = item.uid
	Profile.data.consumables = {"oil_can": 3, "firecracker": 9, "candy": 2, "spare_key": 1}
	Net.host()
	await wait(0.6)
	Net.start_mission(1)
	await wait(3.0)
	var world := Net.world
	var me: Player = world.local_player()
	var hud: Hud = world.hud
	check(InputMode.is_touch(), "touch mode is on")
	check(hud._touch != null and me.moves[0].has("bolt"), "touch controls exist, holding a wand")
	check(get_tree().get_nodes_in_group("input_mode").all(func(n): return not n is HudKeycap or not n.is_visible_in_tree()), "no key names on the screen")
	world.mission._running = false
	for foe in world.enemies.values(): foe.gone = true
	world.sheets[1].safe_until = 1e12
	await wait(2.0)
	await shot("start")
	_overlaps(hud, "at the start")
	var touch: TouchControls = hud._touch
	await _emotes(hud, me, touch)
	await _three_fingers(world, me, touch)
	await _aiming(world, me, touch)
	await _gadgets(world, me, touch)
	await _rest(world, me, hud, touch)

## The button in the corner opens the wheel, a tap on a face shows it, and walking ends it.
func _emotes(hud: Hud, me: Player, touch: TouchControls) -> void:
	press(0, touch.spot("emote"))
	await wait(0.1)
	lift(0)
	await wait(0.4)
	check(hud.emotes.open, "a tap opens the emotes")
	await shot("emotes")
	press(0, hud.emotes.get_global_transform() * hud.emotes.place(8))
	await wait(0.1)
	lift(0)
	await wait(0.6)
	check(not hud.emotes.open and me.visual.emote != null and me.visual.emote.id == "sleep", "a tap on a face shows it")
	press(0, Vector2(200, touch.size.y - 200))
	drag(0, Vector2(200, touch.size.y - 280))
	await wait(0.6)
	check(me.visual.emote == null, "walking off ends it")
	lift(0)
	await wait(0.4)

## Joystick, attack held and dodge, all down at once.
func _three_fingers(world: Node, me: Player, touch: TouchControls) -> void:
	var start := me.global_position
	var left := Vector2(200, touch.size.y - 200)
	press(0, left)
	drag(0, left + Vector2(0, 41))
	await wait(0.1)
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	check(absf(stick.length() - 0.5) < 0.08 and stick.y > 0.4, "half a push walks at half speed (%.2f)" % stick.length())
	drag(0, left + Vector2(0, 82))
	await wait(0.25)
	check(me.global_position.distance_to(start) > 0.4, "the joystick walks")
	press(1, touch.spot("attack"))
	await wait(0.2)
	var steps := {}
	for i in 40:
		steps[me._combo_step] = true
		await wait(0.04)
	check(steps.size() >= 2, "holding attack keeps attacking (%d different moves)" % steps.size())
	press(2, touch.spot("dodge"))
	var dodged := false
	for i in 25:
		dodged = dodged or me.state == Player.State.DODGE
		if i == 5: await shot("three_fingers")
		await get_tree().process_frame
	check(dodged, "dodge works with two other fingers down")
	check(Input.is_action_pressed("attack") and Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.9, "the other two fingers still count")
	lift(2)
	lift(1)
	await wait(0.3)
	check(not Input.is_action_pressed("attack"), "letting go stops the attack")
	lift(0)
	await wait(0.1)
	check(Input.get_vector("move_left", "move_right", "move_up", "move_down") == Vector2.ZERO, "letting go stops walking")
	check(not Input.is_action_pressed("dodge"), "dodge is not stuck")
	await wait(1.0)

func _aiming(world: Node, me: Player, touch: TouchControls) -> void:
	var foe: Enemy = world.spawn_enemy("minion", me.global_position + Vector3(-5, 0, 0))
	foe.max_hp = 1e6
	foe.hp = 1e6
	foe.set_physics_process(false)
	me.visual.rotation.y = PI / 2.0
	await wait(0.6)
	press(0, touch.spot("attack"))
	await wait(0.5)
	lift(0)
	var to := (foe.global_position - me.global_position).normalized()
	check(me.visual.basis.z.normalized().dot(to) > 0.97, "a held attack turns to the nearest enemy")
	await wait(0.8)
	press(0, touch.spot("attack"))
	for i in 8:
		drag(0, touch.spot("attack") + Vector2(0, -14.0 * i))
		await get_tree().process_frame
	await wait(0.6)
	var up := Vector3(0, 0, -1).rotated(Vector3.UP, GameCamera.YAW)
	check(me.visual.basis.z.normalized().dot(up) > 0.99, "dragging the attack button up shoots up the screen")
	await shot("aim_attack")
	lift(0)
	await wait(0.8)
	foe.gone = true

func _gadgets(world: Node, me: Player, touch: TouchControls) -> void:
	var at := touch.spot("ability_1")
	press(0, at)
	await wait(0.1)
	check(me.ability_wait[0] == 0.0, "an aimed gadget waits for the finger")
	drag(0, at + Vector2(-60, 0))
	drag(0, at + Vector2(-130, 0))
	await wait(0.2)
	await shot("aim_gadget")
	drag(0, at + Vector2(-3, 0))
	lift(0)
	await wait(0.15)
	check(me.ability_wait[0] == 0.0, "dragging back calls it off")
	press(0, at)
	drag(0, at + Vector2(-130, 0))
	await wait(0.1)
	lift(0)
	await wait(0.15)
	var left := Vector3(-1, 0, 0).rotated(Vector3.UP, GameCamera.YAW)
	check(me.ability_wait[0] > 0.0 and me.visual.basis.z.normalized().dot(left) > 0.98, "letting go throws it to the left")
	await wait(1.2)
	press(0, touch.spot("ability_2"))
	lift(0)
	await wait(0.15)
	check(me.ability_wait[1] > 0.0, "a tap leaps")
	await wait(1.0)
	var candy := Profile.count("candy")
	press(0, touch.spot("belt_%d" % (GameData.BELT.find("candy") + 1)))
	lift(0)
	await wait(0.4)
	check(Profile.count("candy") == candy - 1, "a tap on the belt uses it")
	me.ult = 1.0
	world.sheets[1].ult = 1.0
	await wait(0.2)
	press(0, touch.spot("ultimate"))
	lift(0)
	await wait(0.4)
	check(world.sheets[1].ult < 1.0, "the ultimate goes off")

func _rest(world: Node, me: Player, hud: Hud, touch: TouchControls) -> void:
	await wait(1.0)
	var busy := me._combo_step
	press(0, Vector2(touch.size.x * 0.6, touch.size.y * 0.45))
	await wait(0.2)
	lift(0)
	check(me._attack_time <= 0.0 and busy == me._combo_step, "a finger on the open field doesn't attack")
	var peek: Node = load("res://dev/hud_peek.gd").new()
	hud.map_source = peek._fake_map.bind(world)
	await wait(0.7)
	press(0, touch.spot("map"))
	lift(0)
	await wait(0.8)
	check(hud.big.unrolled, "a tap on the compass opens the map")
	await shot("map")
	press(0, hud.big.get_global_rect().get_center())
	lift(0)
	await wait(0.5)
	check(not hud.big.unrolled, "a tap on the map closes it")
	for i in 5:
		var info: Dictionary = Net.players[1].duplicate(true)
		info.name = ["Maximiliana WW", "Rui", "Bartholomew Gw", "Bia", "Wilhelminnaaaa"][i]
		info.slot = i + 1
		Net.players[i + 2] = info
	Net.players_changed.emit()
	world.spawn_enemy("boss", me.global_position + Vector3(-4, 0, -4))
	world.mission.state.merge({"text": "Stop the Grand Winder", "boss": world._next_enemy - 1, "stage": 3, "stages": 4}, true)
	Profile.collect({"gold": 134, "xp": 14, "items": [Loot.make("ruler_greatsword", 3, 3), Loot.make("lucky_coin", 1, 2)], "consumables": ["candy"]})
	await wait(2.4)
	hud.toast("Bartholomew Gw needs winding up!")
	await wait(0.4)
	await shot("full_party")
	_overlaps(hud, "with a full party and a boss")
	world.sheets[1].down = true
	world.sheets[1].hp = 0.0
	await wait(1.0)
	await shot("down")
	check(hud._down._note.get_global_rect().end.y < hud._touch.spot("belt_1").y - hud._touch.radius("belt_1"), "the note leaves the Spare Key free")
	for id in range(2, 7): Net.players.erase(id)      # the key only works alone
	Net.players_changed.emit()
	await wait(0.3)
	press(0, touch.spot("belt_%d" % (GameData.BELT.find("spare_key") + 1)))
	lift(0)
	await wait(0.6)
	check(not me.is_down(), "a tap on the Spare Key gets you up")
	press(1, Vector2(200, touch.size.y - 200))
	drag(1, Vector2(280, touch.size.y - 200))
	press(0, touch.spot("pause"))
	lift(0)
	await wait(0.7)
	check(hud.pause_menu.visible and not Input.is_action_pressed("move_right"), "pause opens and lets go of the joystick")
	lift(1)
	await shot("pause")
	Controls.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(0.4)
	check(not hud.pause_menu.visible, "Android's back closes the pause menu")
	Controls.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(0.6)
	await tap(hud.pause_menu._resume.get_global_rect().get_center())
	await wait(0.4)
	check(not hud.pause_menu.visible, "menu buttons listen to a finger")
	await _switching(hud)

## A gamepad and back: the HUD follows.
func _switching(hud: Hud) -> void:
	InputMode._forced = false
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_LEFT_STICK
	pad.pressed = true
	Input.parse_input_event(pad)
	await wait(0.4)
	check(InputMode.is_pad() and hud._touch == null and hud.gadgets[0].get_parent() == hud._tray and hud.gadgets[0].scale == Vector2.ONE, "a gamepad brings the normal layout back")
	await shot("back_to_pad")
	press(0, Vector2(300, 300))
	lift(0)
	await wait(0.4)
	check(InputMode.is_touch() and hud._touch != null, "a finger brings touch back")
	await shot("back_to_touch")
	Settings.set_value("preset", "low")
	await wait(0.6)
	await shot("low")

func _menus() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(3.0)
	var menu: Node = get_tree().current_scene
	if menu._shelf:
		await shot("shelf")
		menu._shelf.queue_free()
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
		await wait(2.0)
		menu = get_tree().current_scene
	await shot("menu")
	MenuAudit.report(menu, "title")
	menu._open_settings()
	await wait(0.6)
	var sign: SettingsPopup = menu._popup
	sign.show_page("picture")
	await wait(0.3)
	var from: Vector2 = sign._page.get_child(3).get_global_rect().get_center()
	press(0, from)
	for i in 12:
		drag(0, from - Vector2(0, 12.0 * i))
		await get_tree().process_frame
	lift(0)
	check(sign._scroll.scroll_vertical > 60, "dragging scrolls the settings (%d)" % sign._scroll.scroll_vertical)
	await shot("settings_scrolled")
	Controls.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(0.4)
	check(not is_instance_valid(sign), "back closes the settings")
	menu.show_join(true)
	menu.show_address(true)
	await wait(0.6)
	var lift_by: float = _touch_menus().lift_for(menu._ip_box, 380.0)
	check(menu._ip_box.get_global_rect().end.y - lift_by <= menu._root.size.y - 380.0, "a text field can rise above the keyboard (by %d)" % lift_by)
	await _typing(menu, "address")
	MenuAudit.report(menu, "address")
	await shot("address")
	menu._step_back()
	await wait(0.4)
	MenuAudit.report(menu, "parties")
	menu._step_back()
	menu.open_shelf()
	await wait(1.5)
	menu._shelf._open_create(0, null)
	await wait(1.0)
	menu._shelf._create._next()
	await wait(0.8)
	await _typing(menu._shelf, "a new toy's name")
	await shot("create")
	menu._shelf.queue_free()
	for i in 50:
		Profile.data.bag.append(Loot.make(GameData.items().keys()[i % 19], i % 4, 3))
	Net.host()
	await wait(2.5)
	var lobby: Node = get_tree().current_scene
	await shot("lobby")
	for page in ["gear", "build"]:
		await tap(lobby._tags[page].get_global_rect().get_center())
		await wait(0.8)
		check(lobby.page == page, "a tap opens " + page)
		await shot("lobby_" + page)
		if page == "gear": await _bag(lobby)
		else: await _typing(lobby, "a build's name")
	Net.leave()

## With --keyboard=500 every field that takes letters must stay in sight.
func _typing(where: Node, what: String) -> void:
	var tall := Handheld.keyboard(get_window())
	for field: LineEdit in where.find_children("*", "LineEdit", true, false):
		if tall == 0.0 or not field.is_visible_in_tree():
			continue
		field.grab_focus()
		await wait(0.4)
		var end := (field.get_global_transform_with_canvas() * Vector2(0, field.size.y)).y
		check(end <= get_viewport().get_visible_rect().size.y - tall, "%s stays above the keyboard" % what)
		await shot("typing_" + what.replace(" ", "_").replace("'", ""))
		field.release_focus()
		await wait(0.2)

## Title, workshop, mission, results, workshop, title, with taps only; and a phone left alone rests.
func _round() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(2.0)
	print("INFO  the title is there %d ms after the start, 2000 of them this test's" % Time.get_ticks_msec())
	var menu: Node = get_tree().current_scene
	Settings.set_background(false)      # the nested screen never gives the window its focus
	Settings._untouched = 4.5
	await wait(1.0)
	check(Engine.max_fps == Settings.RESTING_FPS, "a phone nobody touches rests in the menu")
	await tap(menu._join_button.get_global_rect().get_center())
	await wait(0.5)
	check(Engine.max_fps != Settings.RESTING_FPS and menu._join_page.visible, "a tap wakes it and opens the parties")
	menu._step_back()
	await wait(0.3)
	Net.host()
	await wait(2.5)
	for go_home in [false, true]:
		var lobby: Node = get_tree().current_scene
		if not go_home:
			await tap(lobby._pages.play.map_button().get_global_rect().get_center())
			await wait(0.8)
			await shot("map")
			check(lobby.map.is_open, "a tap opens the map")
			print("INFO  the globe is at %s of %s, showing around: %s" % [lobby.map.on_screen("haunted"), get_viewport().get_visible_rect().size, lobby.map.is_showing()])
			await tap(lobby.map.on_screen("haunted"))
			await wait(1.8)
			check(lobby.world_id == "haunted", "a tap on a globe goes there")
			MenuAudit.report(lobby._main, "map")
			await tap(lobby.map.on_screen("forest"))
			await wait(1.8)
			check(lobby.world_id == "forest", "and back")
		await tap(lobby._pages.play._big.get_global_rect().get_center())
		await wait(5.0)
		check(Net.phase == "mission" and Net.world != null, "a tap starts the mission")
		if Net.world == null: return
		var hud: Hud = Net.world.hud
		Settings._untouched = 99.0
		await wait(0.1)
		check(Engine.max_fps != Settings.RESTING_FPS, "no resting in a mission")
		if go_home:
			await tap(hud._touch.spot("pause"))
			await wait(0.6)
			Controls.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			hud._touch.notification(NOTIFICATION_APPLICATION_PAUSED)
			Controls.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
			check(hud.pause_menu.visible, "the break menu survives a look at another app")
			for step in ["back to the workshop", "yes"]:
				var signs: Array = hud.pause_menu.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
				var popup: Node = hud.pause_menu._popup if is_instance_valid(hud.pause_menu._popup) else null
				await tap((signs[3] if step != "yes" else popup.find_children("*", "Button", true, false)[-1]).get_global_rect().get_center())
				await wait(0.8)
				await shot("leave_" + step.left(3))
			await wait(2.0)
			check(Net.phase == "lobby", "taps lead out of a running mission")
		else:
			Net.finish_mission(true)
			await wait(6.0)
			await shot("results")
			MenuAudit.report(hud._results, "results")
			var out: Control = hud._results.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())[-1]
			await tap(out.get_global_rect().get_center())
			await wait(3.0)
			check(Net.phase == "lobby", "a tap on the results leads to the workshop")

func _bag(lobby: Node) -> void:
	var scroll: ScrollContainer = lobby._pages.gear._scroll
	var from := scroll.get_global_rect().get_center()
	press(0, from)
	for i in 12:
		drag(0, from - Vector2(0, 10.0 * i))
		await get_tree().process_frame
	lift(0)
	check(scroll.scroll_vertical > 30, "dragging on the items scrolls the bag (%d)" % scroll.scroll_vertical)
	await wait(0.8)
	press(0, scroll.get_global_rect().get_center() + Vector2(8, 0))
	await wait(0.8)
	check(_touch_menus()._tag.visible, "holding a finger still shows the hint")
	await shot("hint")
	lift(0)
	await wait(0.2)
	check(not _touch_menus()._tag.visible, "and lifting it hides the hint")

## Nothing lies on a button, and the signs along the top don't touch each other.
func _overlaps(hud: Hud, when: String) -> void:
	var parts := {"compass": hud.mini.get_global_rect(), "hearts": hud._own._hearts.get_global_rect(), "goal": hud._goal._sign.get_global_rect()}
	if hud.news.is_speaking():
		parts.erase("goal")
		parts.news = hud.news.sign_now().get_global_rect()
	if hud._boss.active:
		parts.boss = Rect2(hud._boss.global_position + Vector2(-hud._boss.long / 2.0, 10), Vector2(hud._boss.long + 50.0, 64))
	for friend: Control in hud._friends.get_children():
		parts["friend %d" % friend.get_index()] = friend.get_global_rect()
	var bad := []
	for a: String in parts:
		for b: String in parts:
			if a < b and parts[a].grow(-3).intersects(parts[b].grow(-3)):
				bad.append(a + " on " + b)
		for button: String in hud._touch._buttons:
			var r := hud._touch.radius(button)
			if button != "map" and (button != "together" or hud.together.visible) and parts[a].grow(r - 4.0).has_point(hud._touch.spot(button)):
				bad.append(a + " on the button " + button)
	check(bad.is_empty(), "nothing overlaps %s %s" % [when, bad])

func _touch_menus() -> TouchMenus:
	return Controls.get_children().filter(func(n): return n is TouchMenus)[0]

# --- Fingers -------------------------------------------------------------------------

func press(finger: int, at: Vector2) -> void:
	_where[finger] = at
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.pressed = true
	e.position = at * Handheld.units(get_window())
	Input.parse_input_event(e)

func drag(finger: int, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = to * Handheld.units(get_window())
	e.relative = (to - _where[finger]) * Handheld.units(get_window())
	_where[finger] = to
	Input.parse_input_event(e)

func lift(finger: int) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = _where[finger] * Handheld.units(get_window())
	Input.parse_input_event(e)

func tap(at: Vector2) -> void:
	press(0, at)
	await get_tree().process_frame
	await get_tree().process_frame
	lift(0)

func check(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	failures += int(not ok)

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))
