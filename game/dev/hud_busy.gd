extends Node
## Development only: the busiest moments of a mission, with everything that can happen in them made to
## happen the way the game does it. Saves a picture of each and says how much is on the screen.
##   SIZE=1366x768 tools/peek res://dev/hud_busy.tscn -- --autopilot=none --port=N --portuguese --dir=/abs [--moments=wave,boss] [--name=before_] [--cost] [--show=calm]
## On a phone: SIZE=2400x1080 and --phone --touch
var dir := ""
var called := ""
var moments := ["start", "wave", "event", "friend", "loot", "calm", "coin", "map", "join", "boss", "down"]
var world: Node
var alone := true            ## false: another scene calls play()
var me: Player

func _ready() -> void:
	if not alone: return
	var cost := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
		elif arg.begins_with("--name="): called = arg.get_slice("=", 1)
		elif arg.begins_with("--moments="): moments = Array(arg.get_slice("=", 1).split(","))
		elif arg.begins_with("--show="): Settings._data.hud_show = arg.get_slice("=", 1)
		elif arg.begins_with("--place="): (load("res://scripts/hud.gd") as Script).set("tray_place", arg.get_slice("=", 1))
		elif arg == "--cost": cost = true
	await get_tree().process_frame
	get_tree().current_scene = null
	await open(self)
	if "--pad" in OS.get_cmdline_user_args():
		var press := InputEventJoypadButton.new()
		press.pressed = true
		press.button_index = JOY_BUTTON_RIGHT_STICK
		Input.parse_input_event(press)
	for moment: String in moments:
		await play(moment)
		await shot(moment)
		if cost and moment in ["wave", "calm", "boss"]: await measure(moment)
	print("HUD BUSY DONE")
	get_tree().quit()

## A party of six in a real mission.
func open(by: Node) -> void:
	Settings._data.scenes = "off"
	Profile.data.wins = 0
	Net.my_name = "Ana Fernandes"
	Net.host()
	await wait(0.6)
	seed(11)
	Mission.wanted = {"lock": "chest", "helper": false}
	Net.start_mission(1)
	while Net.world == null or Net.world.local_player() == null: await by.get_tree().process_frame
	world = Net.world
	await wait(1.0)
	for i in 5:
		var info: Dictionary = Net.players[1].duplicate(true)
		info.name = ["Maximiliana WW", "Rui", "Bartholomew Gw", "Bia", "Wilhelminnaaaa"][i]
		info.slot = i + 1
		info.loadout["class"] = ["puppet", "tinker", "engineer", "guard", "archer"][i]
		info.loadout.look.top = ["rogue", "mage", "barbarian", "knight", "mage"][i]
		info.loadout.look.hat = ["none", "mage", "barbarian", "none", "mage"][i]
		Net.players[i + 2] = info
	Net.players_changed.emit()
	me = world.local_player()
	world.mission._running = false
	for id: int in world.sheets:
		world.sheets[id].stats = world.sheets[id].stats.duplicate()
		world.sheets[id].stats.max_hp = [260.0, 115.0, 200.0, 100.0, 180.0, 140.0][id - 1]
		world.sheets[id].hp = world.sheets[id].stats.max_hp
		world.sheets[id].safe_until = 1e12
	Profile.data.consumables = {"oil_can": 3, "firecracker": 9, "candy": 0, "spare_key": 1}
	Profile.data.xp = 38
	world.mission.state.goals = [{"id": "crates", "have": 1, "need": 5, "done": false, "lost": false, "gems": 0}, {"id": "edge", "have": 0, "need": 1, "done": false, "lost": false, "gems": 1}]
	stand(0)

## The party around an island's middle.
func stand(island: int) -> void:
	var info: Dictionary = world.realm.plan.islands[island]
	for id: int in world.sheets:
		var at: Vector3 = info.center + Vector3([0.0, -3.2, 3.0, -1.6, 1.8, 4.6][id - 1], 0.1, [0.0, 1.0, 0.6, 2.8, -2.2, 3.0][id - 1])
		world.sheets[id].pos = at
		world.players[id].global_position = at
	world.camera.snap()

func foes(many: int, tough := 1e6) -> void:
	var kinds: Array = world.realm.plan.world.kinds.values()
	for i in many:
		var foe: Enemy = world.spawn_enemy(kinds[i % kinds.size()], me.global_position + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / many + 0.4) * (3.4 + 1.5 * (i % 3)))
		foe.max_hp = tough
		foe.hp = tough

func hits(rounds := 3) -> void:
	for round in rounds:
		for foe: Enemy in world.enemies.values():
			for id: int in [1, 2 + randi() % 5]:
				world.host_strike(foe, randf_range(8, 40), id, Vector3.ZERO, randf() < 0.2)
		await wait(0.16)

func clear_foes() -> void:
	for foe: Enemy in world.enemies.values(): foe.gone = true
	await wait(0.3)

func fall(id: int, away := Vector3.ZERO) -> void:
	world.sheets[id].down = true
	world.sheets[id].hp = 0.0
	if away != Vector3.ZERO:
		world.sheets[id].pos = me.global_position + away
		world.players[id].global_position = me.global_position + away
	await wait(0.15)
	world._player_event("down", world.players[id], ["down"])

func rise() -> void:
	for id: int in world.sheets:
		world.sheets[id].down = false
		world.sheets[id].hp = world.sheets[id].stats.max_hp

func play(moment: String) -> void:
	var mission: Mission = world.mission
	var state: Dictionary = mission.state
	match moment:
		"start":
			await wait(1.6)
		"wave":
			stand(1)
			state.merge({"text": tr("Beat the toys! Wave %d of %d") % [2, 3], "stage": 1, "goal": null, "wave": 2, "waves": 3, "fight": 1, "next": 1}, true)
			mission.on_event("mission_wave", [2, 3])
			foes(9)
			world.hud.explain("firecracker")
			world.hud.close_call(me.global_position + Vector3.UP * 2)
			me.ability_wait[0] = 6.5
			world.sheets[1].ult = 0.62
			world.sheets[1].hp = 171.0
			world.sheets[2].hp = 40.0
			world.sheets[3].ult = 1.0
			await wait(0.7)
			await hits()
		"event":
			await wait(0.6)
			world.hud.toast(tr("It's raining toys! Catch them!"))
			world.hud.toast(tr(Weather.all().values()[0].name) + "!")
			world.hud.toast(tr(Weather.all().values()[0].text))
			world._show_loot(me.global_position, {"gold": 34, "xp": 4, "items": [Loot.make("lucky_coin", 1, 2)], "consumables": ["oil_can"]})
			await wait(0.8)
			await hits()
		"friend":
			await fall(4, Vector3(2.6, 0, 1.5))
			await fall(5, Vector3(-26, 0, -6))
			world.sheets[4].revive = 0.4
			await wait(0.5)
			await hits()
		"loot":
			rise()
			await clear_foes()
			state.merge({"text": tr("On to %s") % tr(world.realm.plan.islands[2].name), "stage": 2, "goal": world.realm.plan.islands[2].center, "fight": -1, "next": 2, "wave": 0, "visited": [0, 1]}, true)
			state.closed = state.closed.filter(func(g): return world.realm.plan.gates[g].island != 1)
			mission.on_event("mission_clear", [1])
			state.goals[0].merge({"have": 5, "done": true}, true)
			if world.hud.has_method("goal_done"): world.hud.goal_done(Goals.words(state.goals[0]))
			else: world.hud.toast(tr("Goal done: %s") % Goals.words(state.goals[0]))
			world.show_gems(1)
			world._show_loot(me.global_position, {"gold": 134, "xp": 14, "items": [Loot.make("ruler_greatsword", 3, 3), Loot.make("lucky_coin", 1, 2), Loot.make("ruler_greatsword", 2, 3)], "consumables": ["candy", "oil_can"]})
			Profile.levelled_up.emit(4)
			await wait(3.4)
		"calm":
			await wait(14.0)
		"coin":
			world.sheets[1].pos = mission.spots.view(mission.state.spots.find_custom(func(one): return one.kind != "stall")).stand_at()
			me.global_position = world.sheets[1].pos + Vector3.UP * 0.1
			state.waiting = {"here": 3, "need": 6}
			mission._write_text()
			await wait(1.0)
		"map":
			state.waiting = null
			mission._write_text()
			world.hud._toggle_map(true)
			await wait(1.2)
		"join":
			world.hud._toggle_map(false)
			state.waiting = null
			state.fight = 1
			stand(1)
			mission._write_text()
			state.text = tr("Beat the toys! Wave %d of %d") % [2, 3]
			foes(7)
			for id: int in world.sheets: world.sheets[id].ult = 1.0
			await wait(1.0)
			world.finisher.call_now = {"by": 3, "in": [3, 2], "until": world.now() + 6.0}
			await wait(0.6)
			await hits(2)
		"boss":
			world.finisher.call_now = {}
			await clear_foes()
			stand(world.realm.plan.arena)
			for id: int in world.sheets: world.sheets[id].ult = 0.4 + 0.1 * id
			var boss: Enemy = world.spawn_enemy(world.realm.plan.world.boss, me.global_position + Vector3(-2, 0, -5))
			state.merge({"text": tr("Defeat %s") % tr(boss.data.name), "boss": boss.id, "stage": 4, "goal": null}, true)
			await wait(1.4)
			world.hud.toast(tr("The clock strikes! Stand between the hands."))
			await fall(6, Vector3(5, 0, 2.5))
			await fall(3, Vector3(24, 0, 9))
			world.sheets[1].hp = 66.0
			me.ability_wait[0] = 4.2
			me.ability_wait[1] = 9.0
			await wait(0.5)
			world.host_strike(boss, boss.max_hp * 0.12, 1, Vector3.ZERO, true)
			await hits(2)
		"down":
			rise()
			await wait(0.3)
			await fall(1)
			await wait(1.0)

func shot(moment: String) -> void:
	var all := HudAudit.parts(world)
	var float_ := HudAudit.floating(world)
	print("COUNT %s%s parts=%d words=%d names=%d numbers=%d | %s" % [called, moment, all.size(), HudAudit.words(world.hud), float_.names, float_.numbers, ", ".join(all.keys())])
	for problem: String in HudAudit.problems(world): print("  PROBLEM %s: %s" % [moment, problem])
	if DisplayServer.get_name() == "headless" or dir == "": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [dir, called, moment])

## What the display costs: the same picture with it, without it, and with it again.
func measure(moment: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	# From the first _process() of a frame until everything is redrawn: what the game's own code takes.
	var times := [0, 0.0]
	var first := Edge.new()
	first.process_priority = -1000000
	first.act = func(): times[0] = Time.get_ticks_usec()
	add_child(first)
	var ends := func(): times[1] = (Time.get_ticks_usec() - times[0]) / 1000.0
	RenderingServer.frame_pre_draw.connect(ends)
	var got := {}
	for round in 6:
		var on := round % 2 == 0
		world.hud.visible = on
		world.hud.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		for i in 12: await get_tree().process_frame
		var last := Time.get_ticks_usec()
		for i in 90:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			var row := {"frame": (now - last) / 1000.0, "script": times[1], "calls": RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				"cpu": RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(), "gpu": RenderingServer.viewport_get_measured_render_time_gpu(view)}
			last = now
			for key: String in row: got.get_or_add([key, on], []).append(row[key])
	first.queue_free()
	RenderingServer.frame_pre_draw.disconnect(ends)
	world.hud.visible = true
	world.hud.process_mode = Node.PROCESS_MODE_INHERIT
	var text := "COST %s%s" % [called, moment]
	for key: String in ["calls", "script", "cpu", "gpu"]:
		var mid := [0.0, 0.0]
		for on: bool in [true, false]:
			got[[key, on]].sort()
			mid[0 if on else 1] = got[[key, on]][got[[key, on]].size() / 2]
		text += "  %s %.2f (without %.2f, display %.2f)" % [key, mid[0], mid[1], mid[0] - mid[1]]
	print(text)

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

class Edge extends Node:
	var act: Callable
	func _process(_delta: float) -> void: act.call()
