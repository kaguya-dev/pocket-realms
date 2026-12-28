extends Node
## Development only: fakes HUD states and saves a picture. --state=icons|perks|play|belt|hunt|map|wait|boss|down|help|emotes|win|lose|guest|pause|shield --out=/abs.png [--long] [--hard]: Hardcore
var state := "play"
var out := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--state="): state = arg.get_slice("=", 1)
		elif arg.begins_with("--out="): out = arg.get_slice("=", 1)
		elif arg == "--long":       # stands in for a wordier language
			ProjectSettings.set_setting("internationalization/pseudolocalization/expansion_ratio", 0.3)
			TranslationServer.pseudolocalization_enabled = true
			TranslationServer.reload_pseudolocalization()
	await get_tree().process_frame
	if state in ["icons", "perks"]:
		if state == "icons": _icons()
		else: _perks()
		await wait(1.5)
		await shot()
	else:
		get_tree().current_scene = null
		await _mission()
	get_tree().quit()

func _mission() -> void:
	Net.my_name = "Ana Fernandes"
	Net.host()
	await wait(0.6)
	Net.start_mission(1, "forest", "", "--hard" in OS.get_cmdline_user_args())
	await wait(1.0)
	var world := Net.world
	if not state in ["solo", "belt"]:
		for i in 3:
			var info: Dictionary = Net.players[1].duplicate(true)
			info.name = ["Maximiliana WW", "Rui", "Bartholomew Gw"][i]
			info.slot = i + 1
			info.loadout["class"] = ["puppet", "tinker", "engineer"][i]
			info.loadout.look.top = ["rogue", "mage", "barbarian"][i]
			info.loadout.look.hat = ["none", "mage", "barbarian"][i]
			Net.players[i + 2] = info
		Net.players_changed.emit()
		for id in world.sheets:
			world.sheets[id].stats = world.sheets[id].stats.duplicate()
			world.sheets[id].stats.max_hp = [300.0, 115.0, 300.0, 100.0][id - 1]
			world.sheets[id].hp = [228.0, 70.0, 260.0, 33.0][id - 1]
			world.sheets[id].safe_until = 1e9
			if id > 1:
				world.players[id].position = Vector3(2.0 * id - 6.0, 0.1, 1.0)
				world.sheets[id].pos = world.players[id].position
	var me: Player = world.local_player()
	world.hud.map_source = _fake_map.bind(world)
	world.sheets[1].ult = 0.62
	if world.sheets.has(3): world.sheets[3].ult = 1.0
	world.mission.state.merge({"text": "Wind the three big springs", "boss": -1, "stage": 1, "stages": 4, "goal": Vector3(60, 0, -20)}, true)
	Profile.data.consumables = {"oil_can": 3, "firecracker": 9, "candy": 0, "spare_key": 1}
	Profile.data.xp = 38
	if state == "hunt":      # one shouts at the player at the back, then somebody turns it
		world.mission.set_physics_process(false)
		for foe in world.enemies.values(): foe.gone = true
		await wait(4.0)
		var foe: Enemy = world.spawn_enemy("rogue", me.global_position + Vector3(3.5, 0, -2.5))
		foe.set_physics_process(false)
		await wait(1.0)
		foe._tell("hunt", [3, 1.1])
		await wait(0.25)
		await shot("_early")
		await wait(1.0)
		foe._tell("hunt", [1, 1.1])
		await wait(0.25)
		await shot("_you")
		await wait(1.0)
		foe._tell("hunt_off", [1])
		await wait(0.25)
		await shot()
		return
	if state == "shield":      # full, broken, growing back, and no cans left
		world.mission.set_physics_process(false)
		world.sheets[1].hp = 300.0
		for id in world.sheets: world.sheets[id].merge(OwnShield.fresh(world.sheets[id].stats.max_hp), true)
		world.sheets[3].hp = 300.0
		await wait(4.0)
		await shot("_full")
		world.sheets[1].hp = 228.0
		for id in world.sheets: world.sheets[id].merge({"own": 0.0, "own_at": world.now()}, true)
		world.sheets[2].own = 20.0
		world.sheets[1].cans = 0
		await wait(1.0)
		await shot("_broken")
		await wait(4.3)
		world.sheets[1].shield = 45.0
		await wait(0.2)
		await shot()
		return
	if state == "belt":      # everything resting, then one asked too early
		Profile.data.consumables.candy = 2
		await wait(4.0)
		me.belt_wait = {"oil_can": [24.4, 25.0], "firecracker": [2.6, 8.0], "candy": [16.0, 30.0], "spare_key": [89.0, 90.0]}
		await wait(0.4)
		await shot("_early")
		me._use_consumable("oil_can", "belt_1")
		await wait(0.12)
		await shot()
		return
	if state in ["win", "lose", "guest"]:
		for i in (17 if state == "guest" else 9 if state == "win" else 2):
			Profile.collect({"gold": 23, "xp": 14, "items": [Loot.make(GameData.items().keys()[(i * 5) % 19], i % 4, 3)], "consumables": [GameData.BELT[i % 4]]})
		if state == "win":      # as if the bag had been full
			for item in Profile.run.items.slice(0, 2): Profile._give_up(item)
		if state == "guest": Net.active = false; world.hud.show_results(true)
		else: Net.finish_mission(state == "win")
		await wait(1.6)
		await shot("_early")
		await wait(6.0)
		await shot()
		return
	if state == "pause":
		await wait(1.0)
		world.hud.toggle_pause()
		await wait(0.8)
		await shot()
		return
	if state == "boss":
		var boss: Enemy = world.spawn_enemy("boss", Vector3(-2, 0, -3))
		world.mission.state.merge({"text": "Stop the Grand Winder", "boss": boss.id, "stage": 3, "stages": 4}, true)
		await wait(2.0)
		world.host_strike(boss, boss.max_hp * 0.2, 1, Vector3.ZERO)
		await wait(0.3)
		await shot("_early")
		await wait(4.5)
		world.host_strike(boss, boss.max_hp * 0.25, 1, Vector3.ZERO)
		await wait(0.3)
		await shot()
		return
	world.mission._running = false
	for foe in world.enemies.values(): foe.gone = true
	if state in ["map", "wait"]:
		var plan: LevelPlan = world.realm.plan
		var next: Vector3 = plan.islands[2].center
		world.sheets[1].ult = 1.0
		for id in world.sheets:
			var at: Vector3 = (next if id != 3 else plan.islands[1].center) + Vector3(id * 1.5 - 3, 0.1, 2)
			world.sheets[id].pos = at
			world.players[id].position = at
		world.camera.snap()
		if state == "wait": 
			await wait(1.0)
			world.mission.state.waiting = {"here": 3, "need": 4}
			world.mission.state.text = "Waiting for everyone: 3 of 4 here"
		await wait(5.5)
		if state == "map":
			var key := InputEventKey.new()
			key.physical_keycode = KEY_M
			key.pressed = true
			Input.parse_input_event(key)
			await wait(1.0)
		await shot()
		return
	if state in ["down", "help"]:
		var who := 1 if state == "down" else 3
		world.sheets[who].down = true
		world.sheets[who].hp = 0.0
		world.sheets[4].down = true
		world.sheets[4].hp = 0.0
		world.sheets[4].pos = Vector3(-30, 0, 20)
		world.players[4].position = Vector3(-30, 0, 20)
		world.sheets[2].pos = Vector3(30, 0, 0)
		if state == "down":
			world.sheets[3].pos = Vector3(30, 0, 0)
		await wait(1.6)
		await shot()
		if "--hard" in OS.get_cmdline_user_args():
			await wait(7.0)
			await shot("_later")
		return
	if state == "emotes":
		for id in world.players:
			Net.show_emote(id, [1, 0, 6, 2][id - 1])
		world.hud.emotes.show_wheel()
		world.hud.emotes.chosen = 1
		world.hud.emotes._from = world.hud.emotes.get_local_mouse_position()
		await wait(0.9)
		await shot("_early")
		world.hud.emotes.close()
		await wait(0.8)
		await shot()
		return
	if state == "pad":
		var press := InputEventJoypadButton.new()
		press.pressed = true
		press.button_index = JOY_BUTTON_LEFT_STICK
		Input.parse_input_event(press)
	world.sheets[1].shield = 45.0
	world.sheets[1].candy_until = 1e9
	world.sheets[1].overwind_until = 1e9
	world.sheets[1].perk.shared_spring = 1e9
	world.sheets[1].puppets_until = 1e9
	await wait(1.2)
	Profile.collect({"gold": 134, "xp": 14, "items": [Loot.make("ruler_greatsword", 3, 3), Loot.make("lucky_coin", 1, 2)], "consumables": ["candy"]})
	me.ability_wait[0] = 6.5
	await wait(2.0)
	world.hud.toast("Bartholomew Gw needs winding up!")
	await wait(0.4)
	await shot("_early")
	await wait(4.0)
	await shot()

## The real level with invented progress: two rooms beaten, one open, the rest ahead.
func _fake_map(world: Node) -> Dictionary:
	var plan: LevelPlan = world.realm.plan
	var out := {"rooms": [], "bridges": [], "chests": [], "goal": plan.islands[2].center}
	for i in plan.islands.size():
		var island: Dictionary = plan.islands[i]
		var outline := PackedVector2Array()
		for a in 24:
			var p := island.center + LevelPlan.rim(island, a * TAU / 24.0) as Vector3
			outline.append(Vector2(p.x, p.z))
		var status := "beaten" if i == 0 else "here" if i == 1 else "open" if i == 2 else "locked" if i == 3 or island.kind == "side" else "unknown"
		out.rooms.append({"center": island.center, "outline": outline, "kind": island.kind, "name": island.name, "status": status})
	for bridge in plan.bridges:
		out.bridges.append({"from": bridge.from, "to": bridge.to, "open": maxi(bridge.a, bridge.b) <= 2})
	for chest in plan.chests.slice(0, 2):
		out.chests.append({"pos": chest.pos, "opened": out.chests.is_empty()})
	return out

func _perks() -> void:
	var back := ColorRect.new()
	back.color = UiKit.CREAM
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var col := VBoxContainer.new()
	col.position = Vector2(16, 10)
	add_child(col)
	for cls in GameData.classes():
		var row := HBoxContainer.new()
		col.add_child(row)
		row.add_child(IconView.new("class", cls, 96))
		row.add_child(IconView.new("ultimate", cls, 104))
		for big in [96, 48]:
			for id in GameData.classes()[cls].perks: row.add_child(IconView.new("perk", id, big))
	var row := HBoxContainer.new()
	col.add_child(row)
	for big in [96, 48]:
		for id in Stats.SHARED.keys() + ["not_a_perk"]: row.add_child(IconView.new("perk", id, big))

func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func shot(suffix := "") -> void:
	if state in ["win", "lose", "guest", "pause", "map"]:
		MenuAudit.report(get_tree().root, state + suffix)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.replace(".png", suffix + ".png"))

func _icons() -> void:
	var back := ColorRect.new()
	back.color = UiKit.CREAM
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var col := VBoxContainer.new()
	col.position = Vector2(16, 10)
	add_child(col)
	for r in 4:
		var row := HBoxContainer.new()
		col.add_child(row)
		for id in GameData.items():
			row.add_child(IconView.new("item", id, 56, r))
	for big in [56, 110]:
		var row := HBoxContainer.new()
		col.add_child(row)
		for id in GameData.abilities(): row.add_child(IconView.new("ability", id, big))
		row.add_child(IconView.new("gold", "", big))
		for id in GameData.consumables(): row.add_child(IconView.new("consumable", id, big))
	for chunk in [GameData.items().keys().slice(0, 9), GameData.items().keys().slice(9)]:
		var row := HBoxContainer.new()
		col.add_child(row)
		for i in chunk.size(): row.add_child(IconView.new("item", chunk[i], 110, i % 4))
