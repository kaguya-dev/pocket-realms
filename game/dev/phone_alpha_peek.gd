extends "res://dev/touch_peek.gd"
## Development only: the first ten minutes of the private test version with fingers only: a bot, the map, a mission, the
## second press of a gadget, "Something odd here", the three questions, the way to the play data.
##   SIZE=2400x1080 LIMIT=110 tools/far tools/peek res://dev/phone_alpha_peek.tscn -- --autopilot=none --port=25710 --touch --phone --safe=90,0,60,0 --dir=/abs/dir [--portuguese]

const FILE := "user://phone_alpha_peek.prdata"

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
	if "--portuguese" in OS.get_cmdline_user_args(): Settings.set_value("language", "pt_BR")
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("archer", "Flecha")
	Profile.data.level = 6
	Profile.data.abilities = ["leap", "bomb"]
	for build in Profile.data.builds: build.abilities = ["leap", "bomb"]
	Profile.account.characters[Profile.account.current] = Profile.data
	Settings.set_value("news_seen", UpdateFilm.version())
	Telemetry.set_alpha(true)
	Telemetry._forced = FILE
	Telemetry._obey()
	Net.host()
	await wait(3.5)
	var lobby: Node = get_tree().current_scene
	await _bot(lobby)
	await _map(lobby)
	await _fight()
	await _data()
	Telemetry._close("quit")
	DirAccess.remove_absolute(FILE)
	print("TOUCH CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _on(what: Control) -> Vector2: return what.get_global_rect().get_center()

func _button(in_: Node, words: String) -> Button:
	for b: Button in in_.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text == words or b.get("words") == words):
			return b
	for b: Button in in_.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and tr(words) in [b.text, b.get("words")]: return b
	print("INFO  buttons there: ", in_.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return [b.text, b.get("words")]))
	return null

func _bot(lobby: Node) -> void:
	var seats: BotSeats = lobby.find_children("*", "BotSeats", true, false)[0]
	var free: Array = seats._signs.filter(func(b): return b.is_visible_in_tree())
	check(free.size() > 0, "signs for bots are there (%d)" % free.size())
	print("INFO  a sign is %s, a finger %.0f" % [free[0].size, Handheld.finger(get_window())])
	await shot("lobby")
	await tap(_on(free[0]))
	await wait(0.8)
	check(lobby._popup is BotPicker, "a tap on the sign asks which bot")
	MenuAudit.report(lobby._popup, "bot picker")
	await shot("picker")
	var yes := _button(lobby._popup, "Bring it")
	check(yes != null and get_viewport().get_visible_rect().encloses(yes.get_global_rect()), "its button is on the screen")
	await tap(_on(yes))
	await wait(1.5)
	check(Bots.ids().size() == 1, "a tap brings the bot")
	await shot("bot")

func _map(lobby: Node) -> void:
	await tap(_on(lobby._pages.play.map_button()))
	await wait(2.5)
	var map: Node = lobby.map
	if map.is_showing():      # the first look at new worlds ends with a tap
		await tap(Vector2(300, 300))
		await wait(1.0)
	check(map.is_open, "a tap opens the map")
	await shot("map")
	var eye = map.eye
	var before: Vector3 = eye.pan
	var at := Vector2(420, 330)
	press(0, at)
	for i in 10:
		drag(0, at - Vector2(16.0 * i, 0))
		await get_tree().process_frame
	lift(0)
	await wait(0.5)
	check(before.distance_to(eye.pan) > 0.3, "one finger drags the map (%.2f m)" % before.distance_to(eye.pan))
	check(lobby.world_id == "forest", "and chooses nothing")
	await shot("map_dragged")
	for way: float in [1.0, -1.0]:
		var wide: float = eye.wide
		press(0, at - Vector2(90 - 60 * way, 0))
		press(1, at + Vector2(90 - 60 * way, 0))
		for i in 12:
			var d: float = 90.0 - 60.0 * way + 10.0 * way * i
			drag(0, at - Vector2(d, 0))
			drag(1, at + Vector2(d, 0))
			await get_tree().process_frame
		lift(1)
		lift(0)
		await wait(0.5)
		check(eye.wide < wide - 0.05 if way > 0 else eye.wide > wide + 0.05, "two fingers %s (%.2f to %.2f)" % ["apart go closer" if way > 0 else "together go further", wide, eye.wide])
		check(lobby.world_id == "forest" and map._fingers.is_empty(), "and choose nothing")
		await shot("map_near" if way > 0 else "map_far")
	var go: Button = lobby._pages.play._go if lobby._pages.play.folded else lobby._pages.play._big
	check(go.is_visible_in_tree() and get_viewport().get_visible_rect().encloses(go.get_global_rect()), "the start is on the screen")
	await tap(_on(go))
	await wait(1.0)
	if Net.phase != "mission" and go.is_visible_in_tree(): await tap(_on(go))      # "Start anyway"
	for i in 60:
		if Telemetry._running: break
		await wait(0.5)
	check(Telemetry._running, "a tap starts the mission")

func _fight() -> void:
	var world := Net.world
	var hud: Hud = world.hud
	var me: Player = world.local_player()
	world.sheets[1].safe_until = 1e12
	await wait(4.0)
	await shot("mission")
	var touch: TouchControls = hud._touch
	check(touch != null, "touch controls are there")
	press(0, touch.spot("ability_1"))
	lift(0)
	await wait(1.4)
	check(me.ability_wait[0] > 0.0, "a tap uses the first gadget")
	world.gadgets._open(1, 0, "leap", 4.0)      # as the last step of the gadget does
	await wait(0.4)
	await shot("again")
	press(0, touch.spot("ability_1"))
	await wait(0.05)
	lift(0)
	await wait(0.5)
	check(world.sheets[1].perk.open.is_empty(), "the second press goes through while it waits to be ready")
	await wait(1.0)
	await tap(touch.spot("pause"))
	await wait(0.7)
	check(hud.pause_menu.visible, "a tap opens the break menu")
	await shot("pause")
	var card: Rect2 = hud.pause_menu._card.get_global_rect()
	check(get_viewport().get_visible_rect().encloses(card), "all of it is on the screen (%s)" % card)
	MenuAudit.report(hud.pause_menu, "pause")
	var taken: int = Telemetry.alpha.taken
	var odd := _button(hud.pause_menu, "Something odd here")
	check(odd != null, "the menu offers \"Something odd here\"")
	if odd:
		await tap(_on(odd))
		await wait(1.0)
		await shot("noted")
		check(not hud.pause_menu.visible and Telemetry._sum.get("notes", []).size() == 1, "a tap writes the note and goes back to the game %s" % [Telemetry._sum.get("notes")])
		await wait(6.5)
		check(Telemetry.alpha.taken > taken, "with a picture")
	Net.finish_mission(true)
	for i in 40:
		if hud._results and hud._results.find_children("*", "TelemetryQuestions", true, false): break
		await wait(0.5)
	await wait(1.5)
	var asks: TelemetryQuestions = hud._results.find_children("*", "TelemetryQuestions", true, false)[0]
	MenuAudit.report(hud._results, "results")
	for i in 3:
		await shot("question_%d" % (i + 1))
		var r := asks.get_global_rect()
		check(get_viewport().get_visible_rect().encloses(r), "question %d is all on the screen (%s)" % [i + 1, r])
		var answers: Array = asks.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
		check(r.position.x >= Handheld.safe_margins(get_window()).x, "and clear of the notch")
		for other: Button in hud._results.find_children("*", "Button", true, false):
			if other.is_visible_in_tree() and not asks.is_ancestor_of(other) and other.get_global_rect().intersects(r):
				check(false, "question %d lies on \"%s\"" % [i + 1, other.text])
		await tap(_on(answers[1]))
		await wait(0.5)
	print("INFO  answers: ", Telemetry._sum.get("answers", Telemetry._run_part().get("answers")))
	check(asks._at == 3, "three taps answer three questions")

func _data() -> void:
	Net.return_to_lobby()
	await wait(3.0)
	var popup := TelemetryPopup.new()
	get_tree().current_scene.popup(popup)
	await wait(0.8)
	await shot("data")
	MenuAudit.report(popup, "play data")
	for b in popup._out:
		check(not b.disabled and get_viewport().get_visible_rect().encloses(b.get_global_rect()), "\"%s\" is there" % b.words)

func shot(file: String) -> void:      # quicker than PNG, so the clock of a slow PC is not all pictures
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(_dir.path_join(file + ".webp"), true, 0.85)
