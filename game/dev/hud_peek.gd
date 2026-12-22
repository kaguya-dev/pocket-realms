extends Node
## Development only: fakes HUD states and saves a picture. --state=icons|play|boss|down|win|lose|pause --out=/abs.png
var state := "play"
var out := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--state="): state = arg.get_slice("=", 1)
		elif arg.begins_with("--out="): out = arg.get_slice("=", 1)
	await get_tree().process_frame
	if state == "icons":
		_icons()
		await wait(1.5)
		await shot()
	else:
		get_tree().current_scene = null
		await _mission()
	get_tree().quit()

func _mission() -> void:
	Net.my_name = "Enzo Mendonca"
	Profile.data.look = {"head": 0, "body": 0, "legs": 0, "hat": 0, "cape": 0, "dye": 3, "key": 0}
	Net.host()
	await wait(0.6)
	Net.start_mission(1)
	await wait(1.0)
	var world := Net.world
	if state != "solo":
		for i in 3:
			var info: Dictionary = Net.players[1].duplicate(true)
			info.name = ["Maximiliana WW", "Rui", "Bartholomew Gw"][i]
			info.slot = i + 1
			info.loadout.look = {"head": 3 - i, "body": 3 - i, "legs": i, "hat": 3 - i, "cape": 3 - i, "dye": i, "key": i}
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
	world.mission.state = {"text": "Wind the three big springs", "boss": -1, "stage": 1, "stages": 4, "goal": Vector3(60, 0, -20)}
	Profile.data.consumables = {"oil_can": 3, "firecracker": 9, "candy": 0, "spare_key": 1}
	Profile.data.xp = 38
	if state in ["win", "lose", "guest"]:
		for i in (17 if state == "guest" else 9 if state == "win" else 2):
			Profile.collect({"gold": 23, "xp": 14, "items": [Loot.make(GameData.items().keys()[(i * 5) % 19], i % 4, 3)], "consumables": [GameData.BELT[i % 4]]})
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
		world.mission.state = {"text": "Stop the Grand Winder", "boss": boss.id, "stage": 3, "stages": 4}
		await wait(2.0)
		world.host_strike(boss, boss.max_hp * 0.2, 1, Vector3.ZERO)
		await wait(0.3)
		await shot("_early")
		await wait(4.5)
		world.host_strike(boss, boss.max_hp * 0.25, 1, Vector3.ZERO)
		await wait(0.3)
		await shot()
		return
	for foe in world.enemies.values(): foe.gone = true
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
		return
	if state == "pad":
		var press := InputEventJoypadButton.new()
		press.pressed = true
		press.button_index = JOY_BUTTON_LEFT_STICK
		Input.parse_input_event(press)
	world.sheets[1].shield = 45.0
	world.sheets[1].candy_until = 1e9
	world.sheets[1].overwind_until = 1e9
	await wait(1.2)
	Profile.collect({"gold": 134, "xp": 14, "items": [Loot.make("ruler_greatsword", 3, 3), Loot.make("lucky_coin", 1, 2)], "consumables": ["candy"]})
	me.ability_wait[0] = 6.5
	await wait(2.0)
	world.hud.toast("Bartholomew Gw needs winding up!")
	await wait(0.4)
	await shot("_early")
	await wait(4.0)
	await shot()

func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func shot(suffix := "") -> void:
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
