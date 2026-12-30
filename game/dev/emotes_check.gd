extends Node
## Development only: emotes reach everybody, end when the toy does something, and can't be abused; and what the worlds sell.
##   tools/run --headless res://dev/emotes_check.tscn -- --autopilot=none --port=43600

var failures := 0
var shown: Array = []

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	_prices()
	Net.emoted.connect(func(id, which): shown.append([id, which]))
	Net.host()
	while get_tree().current_scene == null or not "stage" in get_tree().current_scene:
		await get_tree().process_frame
	await wait(1.0)
	var lobby := get_tree().current_scene
	var toy: CharacterVisual = lobby.stage.toy(0)
	await _wheel(lobby._wheel, "workshop", func(): return lobby.stage.toy(0))
	toy.stop_emote()
	Net.start_mission(0)
	while Net.world == null or not Net.world.local_player():
		await get_tree().process_frame
	await wait(2.5)
	Net.world.mission.set_physics_process(false)
	var me: Player = Net.world.local_player()
	await _wheel(Net.world.hud.emotes, "mission", func(): return me.visual)
	await _stops(me)
	await _host_rules(me)
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

func _prices() -> void:
	var per := {}
	for part in GameData.looks().parts:
		for choice: Array in GameData.looks().parts[part]:
			if choice.size() > 2 and choice[2].has("world"):      # the Pioneers' things belong to none
				per[choice[2].world] = per.get(choice[2].world, 0) + 1
				ok(choice[2].gems >= 6 and choice[2].gems <= 25, "%s costs %d gems" % [choice[1], choice[2].gems])
	ok(per.size() == GameData.WORLDS.size() and per.values().all(func(n): return n >= 5), "at least five things from every world: %s" % per)

func _key(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_G
	e.pressed = down
	Input.parse_input_event(e)

func _wheel(wheel: EmoteWheel, where: String, toy: Callable) -> void:
	shown.clear()
	_key(true)
	await wait(0.4)
	ok(wheel.open, "%s: the key opens the wheel" % where)
	wheel.chosen = 3
	wheel._pointed = false
	wheel._from = wheel.get_local_mouse_position()
	_key(false)
	await wait(0.3)
	ok(not wheel.open and shown == [[1, 3]], "%s: letting go shows the choice %s" % [where, shown])
	ok(toy.call().emote != null and toy.call().emote.id == Emotes.ids()[3], "%s: the toy plays it" % where)
	await wait(0.6)

func _stops(me: Player) -> void:
	var v := me.visual
	for id: String in Emotes.ids():
		v.show_emote(id)
		await wait(0.15)
		ok(v.emote != null and v.emote.id == id and v.anim.current_animation == Emotes.KINDS[id][5], "%s plays" % id)
	for way in ["walk", "dodge", "swing", "hurt", "down"]:
		me._set_state(Player.State.IDLE)
		await wait(0.3)
		v.show_emote("sleep")
		await wait(0.3)
		var began := v.emote != null
		match way:
			"walk": Input.action_press("move_up")
			"dodge": Input.action_press("dodge")
			"swing": me.play_attack(0)
			"hurt": Net.world_event.rpc("hurt", [1, 1])
			"down": v.loop("Lie_Idle")
		await wait(0.4)
		ok(began and v.emote == null, "%s ends it" % way)
		ok(v._held.all(func(h): return h.visible), "%s: the weapon is back in hand" % way)
		if way == "walk":
			ok(me.velocity.length() > 1.0, "and the toy walks at once")
		Input.action_release("move_up")
		Input.action_release("dodge")
		await wait(0.8)
	v.loop("Idle")
	v.show_emote("wave")
	await wait(Emotes.KINDS.wave[1] + 0.5)
	ok(v.emote == null and is_zero_approx(v._body.rotation.y), "it ends by itself")

func _host_rules(_me: Player) -> void:
	await wait(0.8)
	shown.clear()
	for i in 20:
		Net.submit_emote.rpc_id(1, 0)
	ok(shown.size() == 1, "twenty at once count as one")
	await wait(0.8)
	shown.clear()
	for bad in [-1, Emotes.KINDS.size(), 2147483647]:
		Net.submit_emote.rpc_id(1, bad)
	ok(shown.is_empty(), "made-up emotes are refused")
	Net.world.sheets[1].down = true
	Net.submit_emote.rpc_id(1, 0)
	Net.world.sheets[1].down = false
	ok(shown.is_empty(), "a toy that lies on the floor shows none")
