extends Node
## Development only: settings, keys, credits, tips and the calmer display do what they say.
##   LIMIT=240 tools/run --headless res://dev/menus_check.tscn -- --autopilot= --port=44520
##   without --autopilot= it only checks that settings are written and read again (in the tests' own folder)

var failures := 0

func _ready() -> void:
	await get_tree().process_frame
	if Settings._keep:
		_saving()
		get_tree().quit(1 if failures else 0)
		return
	_settings()
	_keys()
	_about()
	_tips()
	get_tree().current_scene = null
	await _pages()
	await _presses()
	await _mission()
	await _cuts()
	print("MENUS CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func ok(good: bool, what: String) -> void:
	print("PASS  " if good else "FAIL  ", what)
	failures += int(not good)

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

# --- Nothing is cut off --------------------------------------------------------------

## The two screens most people have. cut_check.tscn looks at all of them, and at every state.
func _cuts() -> void:
	var before := [get_window().size, Settings.get_value("ui_size"), TranslationServer.get_locale()]
	var check := CutCheck.new()
	add_child(check)
	check.only = ["menu", "play", "gear", "build", "look", "shop"]
	await check.look_over("1280x720", "normal", "pt_BR")
	await check.look_over("phone", "large", "pt_BR")
	for problem in check.problems:
		ok(false, "%s [%s]" % [problem, check.problems[problem][0]])
	ok(check.seen > 60, "looked for cut things in %d views" % check.seen)
	check.queue_free()
	get_window().size = before[0]
	Settings.set_value("ui_size", before[1])
	TranslationServer.set_locale(before[2])

# --- Settings ------------------------------------------------------------------------

func _settings() -> void:
	var seen := {}
	for page: Array in SettingsPopup.PAGES.values():
		for group: Array in page:
			for option: Array in group[1]:
				ok(not seen.has(option[0]), "%s is on one page only" % option[0])
				seen[option[0]] = true
				if option[3] is String:
					ok(Settings.RANGES.has(option[0]), "%s has a range" % option[0])
					continue
				var before: Variant = Settings.get_value(option[0])
				for choice in option[3]:
					Settings.set_value(option[0], choice[0])
					if not is_same(Settings.get_value(option[0]), choice[0]):
						ok(false, "%s can be %s" % [option[0], choice[0]])
				Settings.set_value(option[0], before)
	Settings.set_value("preset", "high")
	for key in ["shake", "flashes", "numbers", "name_tags", "scenes", "subtitles", "patterns", "hidden_line", "brightness", "menu_sounds", "surroundings", "attack_mode", "aim_help"]:
		ok(seen.has(key), "%s can be changed" % key)
	Settings.set_value("shake", 7.0)
	ok(Settings.get_value("shake") == 1.0, "nonsense is brought back into range")
	Settings.set_value("numbers", "sometimes")
	ok(Settings.get_value("numbers") == "all", "unknown choices are ignored")
	Settings.set_value("brightness", 1.3)
	var env := Environment.new()
	Settings.dress_light(env, DirectionalLight3D.new())
	ok(is_equal_approx(env.adjustment_brightness, 1.3), "brightness reaches the picture")
	Settings.set_value("brightness", 1.0)
	Sound.set_volume("menu_sounds", 0.0)
	ok(AudioServer.is_bus_mute(AudioServer.get_bus_index("Menu")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "menus can be silent while fights are not")
	Sound.set_volume("menu_sounds", 0.9)
	for sound in Sound.MENU + Sound.SURROUNDINGS:
		ok(Sound.SOUNDS.has(sound), "%s is a sound" % sound)
	Settings.set_value("subtitles", "large")
	ok(Settings.subtitle_size(26) > 34, "subtitles grow")
	Settings.set_value("subtitles", "normal")
	var kept: Dictionary = Settings._data.duplicate(true)
	Settings._take({"sfx": 0.2, "keys": {"desk": {"dodge": "key:72"}}, "learned": ["map", 4]})
	ok(Settings.get_value("menu_sounds") == 0.2 and Settings.get_value("surroundings") == 0.2, "whoever turned the sounds down before stays in peace")
	ok(Settings.get_value("keys").desk == {"dodge": "key:72"} and Settings.get_value("learned") == ["map"], "keys come back from the file")
	Settings._take(JSON.parse_string(JSON.stringify(Settings._data)))
	ok(Settings.get_value("keys").desk == {"dodge": "key:72"}, "and survive being written again")
	Settings._take({"sfx": 0.5, "menu_sounds": 0.1, "surroundings": 0.3})
	ok(Settings.get_value("menu_sounds") == 0.1, "own volumes stay as they are")
	Settings._data = kept

func _saving() -> void:
	var before: Dictionary = Settings._data.duplicate(true)
	for pair in [["shake", 0.35], ["patterns", true], ["numbers", "mine"], ["keys", KeyMap.with("dodge", "desk", "key:72")]]:
		Settings.set_value(pair[0], pair[1])
	Settings.save()
	Settings._data = Settings._defaults()
	ok(Settings._load() and Settings.get_value("shake") == 0.35 and Settings.get_value("patterns") and Settings.get_value("numbers") == "mine", "settings come back from the disk")
	ok(Settings.get_value("keys").desk == {"dodge": "key:72"}, "changed keys, too")
	Settings._data = before
	Settings.save()

# --- Keys ----------------------------------------------------------------------------

func press_of(code: String) -> InputEvent:
	var e := KeyMap.to_event(code)
	e.set("pressed", true)
	return e

func _keys() -> void:
	ok(press_of("key:32").is_action_pressed("dodge") and press_of("mouse:2").is_action_pressed("ability_1") and press_of("pad:10").is_action_pressed("ultimate"), "the usual keys work")
	ok(HudKeycap.label("move") == "WASD" and HudKeycap.label("belt") == "1-4" and HudKeycap.label("gadgets") == "Q E", "and look as always")
	ok(KeyMap.label("belt", "pad") == "D-pad" and KeyMap.label("belt_2", "pad") == ">" and KeyMap.label("emote", "pad") == "LB", "on a gamepad, too")
	Settings.set_value("keys", KeyMap.with("dodge", "desk", "key:72"))
	ok(press_of("key:72").is_action_pressed("dodge") and not press_of("key:32").is_action_pressed("dodge"), "a new key replaces the old one at once")
	ok(press_of("pad:0").is_action_pressed("dodge"), "the gamepad keeps its own")
	ok(HudKeycap.label("dodge") == "H" and LevelDressing.sign_words()[1].begins_with("H"), "every picture and the wooden sign show it")
	Settings.set_value("keys", KeyMap.with("dodge", "desk", "key:81"))
	ok(KeyMap.first("dodge", "desk") == "key:81" and KeyMap.first("ability_1", "desk") == "key:72", "two actions trade places")
	Settings.set_value("keys", KeyMap.with("dodge", "desk", "mouse:2"))
	ok(press_of("mouse:2").is_action_pressed("dodge") and not press_of("mouse:2").is_action_pressed("ability_1"), "a spare key makes room")
	Settings.set_value("keys", KeyMap.with("ultimate", "pad", "axis:5"))
	var pull := press_of("axis:5")
	ok(pull.is_action_pressed("ultimate") and KeyMap.label("ultimate", "pad") == "RT" and KeyMap.is_changed("pad"), "a trigger can be a button")
	for bad in ["key:4194305", "pad:0", "mouse:4", "key:", "key:x", "", "axis:1"]:
		ok(not KeyMap.may_use(bad, "desk"), "'%s' is not for the keyboard" % bad)
	ok(not KeyMap.may_use("pad:6", "pad") and KeyMap.may_use("pad:8", "pad"), "Start stays the menu")
	ok(KeyMap.clean({"desk": {"dodge": "key:69"}, "pad": 3, "x": 1}) == {"desk": {}, "pad": {}}, "a file with one key twice is not believed")
	Settings.set_value("keys", KeyMap.without("desk"))
	ok(not KeyMap.is_changed("desk") and KeyMap.is_changed("pad") and press_of("key:32").is_action_pressed("dodge"), "back to the usual keys, one device at a time")
	Settings.set_value("keys", KeyMap.without("pad"))
	ok(not KeyMap.is_changed("pad"), "and the other")

# --- Credits and tips ----------------------------------------------------------------

func _about() -> void:
	var news := AboutPopup.news()
	ok(news.size() > 10 and news[0][0] == "version" and news.filter(func(l): return l[0] == "version").size() == AboutPopup.VERSIONS, "the changelog is read")
	ok(news.all(func(l): return not "**" in l[1]), "without its stars")
	var original := ProjectSettings.globalize_path("res://").path_join("../CHANGELOG.md")
	if FileAccess.file_exists(original):
		ok(FileAccess.get_file_as_string(original) == FileAccess.get_file_as_string(AboutPopup.NEWS), "the packed changelog is the real one")
	for work in AboutPopup.WORKS:
		for file in work[4]:
			ok(FileAccess.file_exists(file), "licence there: " + file.get_file())
	ok(AboutPopup._parts_of_godot().length() > 5000, "Godot's own parts are named")
	Profile.account.last_host = {"ip": "192.168.77.5", "name": "Zebedeu"}
	Net.my_name = "Zebedeu"
	var told := AboutPopup.details()
	ok(AboutPopup.version() in told and "brightness" in told, "details for a bug report")
	ok(not ["Zebedeu", "192.168", "/home", "user://", OS.get_environment("USER") + "/"].any(func(secret): return secret in told), "and nothing about the person")

func _tips() -> void:
	for tip in Tips.all():
		var text := Tips.fill(tip.text)
		ok(not "{" in text and text.length() < 130, "tip: " + text)
		ok(tip.get("for", "") in ["", "touch", "pad", "desk", "keys", "party", "alone"] + Array(GameData.WORLDS) + GameData.classes().keys(), "somebody can see it")
	var told := {}
	for i in 12:
		told[Tips.pick("forest")] = true
	for text: String in Tips.all().map(func(t): return t.text) + SettingsPopup.TABS.map(func(t): return t[1]) + KeyMap.NAMES.values():
		ok(TranslationServer.get_translation_object("pt_BR").get_message(text) != &"", "in Portuguese: " + text)
	ok(told.size() == 12 and not told.has(""), "no tip comes twice in a row")

# --- Pages ---------------------------------------------------------------------------

func _pages() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(0.6)
	var menu: Node = get_tree().current_scene
	menu._open_settings()
	await wait(0.2)
	var sign: SettingsPopup = menu._popup
	for page in SettingsPopup.TABS:
		sign.show_page(page[0])
		await get_tree().process_frame
		ok(sign._page.get_child_count() > 0, "page %s" % page[0])
	sign.show_page("controls")
	ok(sign._page.find_children("*", "", true, false).any(func(knob): return knob is SettingsPopup.Picker and knob._key == "moves_by"), "where leaps go is set beside the keys")
	sign._open_over(KeyAsk.new("dodge", "desk"))
	await wait(0.3)
	Input.parse_input_event(press_of("key:72"))
	await wait(0.2)
	ok(KeyMap.first("dodge", "desk") == "key:72" and is_instance_valid(sign), "press a line, press a key, done")
	var ask := KeyAsk.new("map", "desk")
	sign._open_over(ask)
	await wait(0.3)
	Input.parse_input_event(press_of("key:72"))
	await wait(0.2)
	ok(is_instance_valid(ask) and KeyMap.first("map", "desk") == "key:77" and ask.bar.visible, "a taken key asks first")
	(ask.bar.get_child(1) as Button).pressed.emit()
	await wait(0.2)
	ok(KeyMap.first("map", "desk") == "key:72" and KeyMap.first("dodge", "desk") == "key:77", "then both change")
	ask = KeyAsk.new("map", "desk")
	sign._open_over(ask)
	await wait(0.3)
	Input.parse_input_event(press_of("key:4194305"))
	await wait(0.2)
	ok(not is_instance_valid(ask) and is_instance_valid(sign) and KeyMap.first("map", "desk") == "key:72", "Esc keeps the old key and only closes the question")
	Settings.set_value("keys", KeyMap.clean({}))
	sign.close()
	menu._open_about()
	await wait(0.2)
	for tab in AboutPopup.TABS:
		menu._popup.show_page(tab[0])
		await get_tree().process_frame
		ok(menu._popup._page.get_child_count() > 1, "credits page %s" % tab[0])
	menu._popup.close()

# --- Pressing things that are not buttons --------------------------------------------

func _point(at: Vector2, press := false) -> void:
	for kind in ([0, 1, 2] if press else [0]):
		var event: InputEventMouse = InputEventMouseMotion.new() if kind == 0 else InputEventMouseButton.new()
		if kind > 0:
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = kind == 1
		event.position = get_viewport().get_screen_transform() * at
		event.global_position = event.position
		get_viewport().push_input(event)
	await get_tree().process_frame

func _presses() -> void:
	var menu: Node = get_tree().current_scene
	await wait(0.3)
	var life: Pokes = menu._life
	await _point(life.cam.unproject_position(menu._hero_spot.global_position + Vector3.UP) if Profile.has_character() else life.cam.unproject_position(menu._globe.global_position), true)
	ok(menu._whirl > 0.0 or life._last_sound > 0.0, "the title screen answers a press")
	BuildPeek.dress("engineer", 12)
	Net.host()
	await wait(2.0)
	var lobby: Node = get_tree().current_scene
	lobby.open_page("shop")
	var shop: LobbyShop = lobby._pages.shop
	shop._tabs.chosen = "mirror"
	shop._show_tab("mirror", false)
	await wait(0.6)
	var cell: LobbyMirror.LookCell = shop._mirror._cells[1]
	var middle := cell.get_global_rect().get_center() - Vector2(20, 30)
	await _point(middle)
	await wait(1.0)
	ok(get_viewport().get_embedded_subwindows().size() == 1, "a tooltip shows")
	await _point(middle + Vector2(18, 22))
	await _point(middle + Vector2(20, 24), true)
	ok(shop._mirror._picked == [cell.look.part, cell.look.choice], "a tooltip never swallows a press")
	shop._mirror.let_go()
	for thing in shop.stall.life._things:
		var before: float = shop.stall.life._last_sound
		shop.stall.life._last_sound = -9.0
		var at: Vector2 = shop.stall.cam.unproject_position(thing.node.global_position + Vector3.UP * thing.high)
		ok(shop.stall.life.at(at).get("node") == thing.node and lobby.can_press(at), "at the mirror something answers there: %s" % thing.node.name)
		await _point(at, true)
		shop.stall.life._last_sound = maxf(before, shop.stall.life._last_sound)
	ok(shop.stall.tic.is_busy(), "Tic feels it")
	Net.leave()
	await wait(1.0)

# --- In a mission ----------------------------------------------------------------------

func _mission() -> void:
	Profile.data.wins = 0
	Net.host()
	await wait(0.5)
	Net.start_mission(1)
	await wait(1.5)
	var world := Net.world
	ok(world != null, "the mission is on")
	if world == null:
		return
	world.mission._running = false
	for foe in world.enemies.values():
		foe.gone = true
	world.sheets[1].safe_until = 1e9
	await wait(0.3)
	var me: Player = world.local_player()
	ok(me.find_children("*", "Label3D", true, false).is_empty(), "no name over yourself")
	ok(me.visual.top() > 1.6 and me.visual.top() < 4.0, "the hat ends at %.2f m" % me.visual.top())
	await _numbers(world, me)
	await _help(world)
	_goals(world)
	await _attacking(me)
	_aiming(world, me)

func _numbers(world: Node, me: Player) -> void:
	var foe: Enemy = world.spawn_enemy("minion", me.global_position + Vector3(3, 0, 0))
	var shown := func(): return world.numbers._shown.values().map(func(one): return one.sum)
	for i in 3:
		world.numbers.hit(foe, foe.global_position, 10, 1, false, false, 0.0)
	ok(shown.call() == [30], "quick hits become one number")
	world.numbers.hit(foe, foe.global_position, 5, 7, false, false, 0.0)
	ok(shown.call() == [30, 5], "a friend's stay apart from yours")
	await wait(1.2)
	ok(shown.call().is_empty(), "and leave")
	Settings.set_value("numbers", "mine")
	world.numbers.hit(foe, foe.global_position, 5, 7, false, false, 0.0)
	ok(shown.call().is_empty() and HitNumbers.wanted(1) and not HitNumbers.wanted(7), "only mine")
	Settings.set_value("numbers", "off")
	world.numbers.hit(foe, foe.global_position, 5, 1, false, false, 0.0)
	ok(shown.call().is_empty(), "no numbers at all")
	Settings.set_value("numbers", "all")
	var boss: Enemy = world.spawn_enemy("boss", me.global_position + Vector3(6, 0, 0))
	world.numbers.hit(boss, boss.global_position, 5, 1, true, false, 0.0)
	await get_tree().process_frame
	var label: Label3D = world.numbers._shown.values()[0].label
	ok(((label.global_position - boss.global_position) * Vector3(1, 0, 1)).length() > boss.body_radius, "beside a boss, not on it")
	var tag := NameTag.new(me, "Rui", Color.WHITE, 2.0)
	me.add_child(tag)
	ok(tag._wanted() == 0.0, "names step aside near a boss")
	Settings.set_value("name_tags", "always")
	ok(tag._wanted() == 1.0, "unless you want them always")
	Settings.set_value("name_tags", "calm")
	foe.gone = true
	boss.gone = true
	await wait(0.3)
	ok(tag._wanted() == 1.0, "and are back when it is calm")
	tag.queue_free()
	var before: float = world.camera._shake
	Settings.set_value("shake", 0.0)
	world.camera.shake(0.9)
	ok(world.camera._shake <= before, "no shaking")
	Settings.set_value("shake", 1.0)

func _help(world: Node) -> void:
	var help: HudHelp = world.hud._help
	ok(is_instance_valid(help) and help._rows.size() == HudHelp.LINES.size(), "a newcomer sees every key")
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = "map"
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.1)
	ok(not help._rows.has("map") and "map" in Settings.get_value("learned"), "a used key leaves the list")
	HudHelp.forget("map")
	ok(not "map" in Settings.get_value("learned"), "until it changes")
	help.step(true, 1.0)
	ok(not help.visible, "the note is gone in a fight")
	await wait(0.2)

func _goals(world: Node) -> void:
	var goals: HudGoals = world.hud.goals
	var list := [{"id": "crates", "have": 1, "need": 5, "done": false, "lost": false, "gems": 0}, {"id": "edge", "have": 0, "need": 1, "done": false, "lost": false, "gems": 0}]
	goals.show_goals(list, false)
	goals._open_left = 0.0
	goals.show_goals(list, true)
	ok(goals._col.get_child_count() == 1, "goals fold in a fight")
	list[0].have = 2
	goals.show_goals(list, true)
	ok(goals._col.get_child_count() == 1, "counting doesn't open them")
	list[0].done = true
	goals.show_goals(list, true)
	ok(goals._col.get_child_count() == 2, "a finished goal does")

func _attacking(me: Player) -> void:
	Settings.set_value("attack_mode", "tap")
	for round in 2:
		for down in [true, false]:
			var e := InputEventAction.new()
			e.action = "attack"
			e.pressed = down
			Input.parse_input_event(e)
			await get_tree().physics_frame
		await wait(0.2)
		ok(me._holds_on() == (round == 0), "tap %d %s" % [round + 1, "starts attacking" if round == 0 else "stops it"])
	Settings.set_value("attack_mode", "hold")
	ok(not me._holds_on(), "and nothing goes on by itself")

func _aiming(world: Node, me: Player) -> void:
	var foe: Enemy = world.spawn_enemy("minion", me.global_position + Vector3(4, 0, 0.3))
	var straight := Vector3(4, 0, 0)
	ok(AimHelp.improve(me, "attack", straight) == straight, "a mouse aims alone")
	Settings.set_value("aim_help", "always")
	ok(AimHelp.improve(me, "attack", straight).normalized().dot(Vector3(4, 0, 0.3).normalized()) > 0.9999 or float(me.moves[0].range) < 3.0, "aim help turns a shot to the enemy next to it")
	ok(AimHelp.improve(me, "attack", Vector3(-4, 0, 0)) == Vector3(-4, 0, 0), "never the other way")
	Settings.set_value("aim_help", "pad")
	foe.gone = true
