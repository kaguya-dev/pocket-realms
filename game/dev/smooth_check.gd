extends Node
## Development only: plays a real mission in a window and lists every frame that took too long,
## with what was happening. Start it with tools/smooth, which runs it on an empty shader cache and
## then again on the filled one, far away from your real save.
## Only the game's own work counts: scripts, physics and preparing the picture. Waiting for the
## graphics chip and copying the picture into the test window say more about the test than the game.

const SLOW := 25.0          ## milliseconds
const SPIKE := 1.8          ## a freeze also takes this many times longer than the frames around it
const COUNTERS := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH,
	Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
## The Grand Winder's. Newer bosses list their own moves in MOVES.
const BOSS_MOVES := ["slam", "rows", "charge", "marbles", "summon", "spiral", "hop", "rings", "run_down"]

var _doing := "start"
var _new_nodes := {}         ## what entered the tree since the last frame -> how many
var _before := 0
var _drawing := 0
var _waited := 0.0           ## the whole time from starting to draw until the picture was handed over
var _draw_ms := 0.0          ## the part of it that was work
var _chip: Array[float] = []
var _pipelines := 0
var _rows: Array = []        ## [doing, ms, drawing ms, pipelines, new nodes]
var _frames: Array[float] = []       ## every frame of real play, for the averages
var _recent: Array[float] = []
var _guard := false          ## keeps the test player alive

func _ready() -> void:
	process_priority = -100
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().node_added.connect(_on_node_added)
	RenderingServer.frame_pre_draw.connect(func(): _drawing = Time.get_ticks_usec())
	var view := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	RenderingServer.frame_post_draw.connect(func():
		_waited = (Time.get_ticks_usec() - _drawing) / 1000.0
		_draw_ms = RenderingServer.get_frame_setup_time_cpu() + RenderingServer.viewport_get_measured_render_time_cpu(view)
		_chip.append(RenderingServer.viewport_get_measured_render_time_gpu(view)))
	await _lobby()
	await _mission()
	_report()
	get_tree().quit()

func _on_node_added(node: Node) -> void:
	var script: Script = node.get_script()
	var called := script.resource_path.get_file().get_basename() if script and script.resource_path != "" else node.get_class()
	_new_nodes[called] = _new_nodes.get(called, 0) + 1

func _process(_delta: float) -> void:
	# The same pace as the owner's screen, whatever window this runs in.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 144
	if not "--full" in OS.get_cmdline_user_args():
		# Little work for the graphics chip, so that what is left of a slow frame is a real hitch.
		get_tree().root.scaling_3d_scale = 0.5
		get_tree().root.msaa_3d = Viewport.MSAA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
	var now := Time.get_ticks_usec()
	var ms := (now - _before) / 1000.0 - _waited + _draw_ms
	var made := 0
	for counter in COUNTERS:
		made += int(Performance.get_monitor(counter))
	if _before > 0:
		var place := _covered() + _doing
		if not place.begins_with("(") and Net.world:
			_frames.append(ms)
		if ms > SLOW:
			_rows.append([place, ms, _draw_ms, made - _pipelines, _new_nodes.duplicate(), ms > _usual() * SPIKE])
		_recent.append(ms)
		if _recent.size() > 40:
			_recent.pop_front()
	_pipelines = made
	_before = now
	_new_nodes.clear()
	if _guard and Net.world and Net.world.sheets.has(1):
		Net.world.sheets[1].hp = maxf(Net.world.sheets[1].hp, Net.world.sheets[1].stats.max_hp * 0.6)

func _usual() -> float:
	var sorted := _recent.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2] if sorted else SLOW

## Freezes before the picture opens don't hurt anyone.
func _covered() -> String:
	if Net.phase == "mission" and Net.world == null:
		return "(loading) "
	for scene in [Net.world, get_tree().current_scene, get_tree().root]:
		if scene:
			for layer in scene.get_children():
				if layer is GlobeIris:
					if layer._opening <= 0.0:
						return "(loading) "
				elif layer is CanvasLayer and layer.layer == 50:
					var open: Variant = layer.get_child(0).material.get_shader_parameter("open")
					if not open is float or open <= 0.01:
						return "(loading) "
	return ""

func _report() -> void:
	var seen := _rows.filter(func(r): return not r[0].begins_with("("))
	for r in _rows:
		if not r[5]:
			continue
		var nodes: Array = r[4].keys()
		nodes.sort_custom(func(a, b): return r[4][a] > r[4][b])
		print("FREEZE %6.1f ms (drawing %6.1f, %3d pipelines)  %-28s %s" % [r[1], r[2], r[3], r[0], ", ".join(nodes.slice(0, 6).map(func(n): return "%s x%d" % [n, r[4][n]]))])
	_frames.sort()
	var freezes := seen.filter(func(r): return r[5])
	var worst := func(list: Array) -> float: return list.reduce(func(m, r): return maxf(m, r[1]), 0.0)
	for part in [["in the mission", true], ["in the menus", false]]:
		var here := freezes.filter(func(r): return r[0].begins_with("game: ") == part[1])
		print("SUMMARY %s: %d freezes, worst %.0f ms; %d of them in the scripts, worst %.0f ms" % [part[0], here.size(), worst.call(here), here.filter(_scripts).size(), here.filter(_scripts).reduce(func(m, r): return maxf(m, r[1] - r[2]), 0.0)])
	print("SUMMARY while loading: worst %.0f ms" % worst.call(_rows.filter(func(r): return r[0].begins_with("("))))
	_chip.sort()
	print("SUMMARY the graphics chip: usual %.1f ms, slowest 1%% from %.1f ms" % [_chip[_chip.size() / 2], _chip[int(_chip.size() * 0.99)]])
	print("SUMMARY every mission frame: %d frames, usual %.1f ms, slowest 1%% from %.1f ms, %d over %d ms" % [_frames.size(), _frames[_frames.size() / 2],
		_frames[int(_frames.size() * 0.99)], _frames.filter(func(f): return f > SLOW).size(), SLOW])

func _scripts(row: Array) -> bool: return row[1] - row[2] > SLOW

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func me() -> Player: return Net.world.local_player()

func _lobby() -> void:
	_doing = "menu"
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await _wait(2.0)
	_doing = "lobby"
	Net.host()
	await _wait(1.5)
	for page in ["gear", "build", "look", "shop", "play"]:
		_doing = "lobby " + page
		get_tree().current_scene.open_page(page)
		await _wait(0.8)

func _mission() -> void:
	_doing = "game: first look"
	seed(11)
	Net.start_mission(1)
	while Net.world == null or me() == null:
		await get_tree().process_frame
	_guard = true
	await _wait(2.5)
	_doing = "game: first fight"
	Autopilot.follow_goal()
	await _wait(1.5)
	await Autopilot.fight(9.0)
	await _kinds()
	await _twist()
	await _gadgets()
	await _loot()
	await _reach_boss()
	await _boss()
	_doing = "game: results"
	while not Net.world.over:
		await get_tree().process_frame
	await _wait(9.0)
	_doing = "back to the lobby"
	_guard = false
	Net.return_to_lobby()
	await _wait(2.0)

func _strike_all() -> void:
	for foe: Enemy in Net.world.enemies.values():
		if not foe.is_dead() and foe.kind != Net.world.realm.plan.world.boss:
			Net.world.host_strike(foe, 9999.0, 1, Vector3.RIGHT)

func _kinds() -> void:
	for letter in ["m", "r", "d", "w"]:
		var kind: String = Net.world.realm.plan.world.kinds[letter]
		_doing = "game: enemy " + kind
		for i in 2:
			Net.world.spawn_enemy(kind, me().global_position + Vector3(4.0, 0.2, i * 2.0 - 1.0))
		await _wait(5.0 if letter == "d" else 3.5)
		_strike_all()
		await _wait(0.4)

## The world's own trick: a hidden moon with wisps to catch, or arrow pads to run over.
func _twist() -> void:
	var twist: Node = Net.world.twist
	if twist == null:
		return
	_doing = "game: twist"
	if "_wait" in twist and "_spots" in twist:
		twist._wait = 0.0
		await _wait(2.5)
		for spot in twist._spots.duplicate():
			if spot != null:
				me().global_position = spot + Vector3.UP * 0.2
				await _wait(0.5)
	elif "_pads" in twist:
		for pad: Node3D in twist._pads.slice(0, 2):
			me().global_position = pad.global_position + Vector3.UP * 0.2
			await _wait(1.0)
		Autopilot.follow_goal()
		await _wait(0.5)

func _gadgets() -> void:
	var sheet: Dictionary = Net.world.sheets[1]
	sheet.level = 30
	for gadget in GameData.abilities():
		_doing = "game: gadget " + gadget
		sheet.ready_at = [0.0, 0.0]
		Net.players[1].loadout.abilities = [gadget, gadget]
		Net.world.host_ability(1, 0, sheet.pos, 0.0, Vector3(3, 0, 1))
		await _wait(1.1)
	for item in GameData.consumables():
		_doing = "game: using " + item
		sheet.next_item = 0.0
		sheet.item_ready = {}
		sheet.down = item == "spare_key"
		if sheet.down:
			sheet.hp = 0.0
			Net.world_event.rpc("down", [1])
			await _wait(0.3)
		Net.world.host_consumable(1, item, sheet.pos, Vector3(3, 0, 1))
		await _wait(1.0)

func _loot() -> void:
	_doing = "game: loot"
	for rarity in 4:
		Net.world.host_give_loot(me().global_position + Vector3(3, 0, 0), func(_stats):
			return {"gold": 40, "xp": 25, "items": [Loot.make(["plush_armor", "tin_sword", "spark_wand", "crayon_staff"][rarity] if GameData.items().has("plush_armor") else "crayon_staff", rarity, 3)], "consumables": [GameData.consumables().keys()[rarity]]})
		await _wait(1.0)
	await _wait(1.5)

## Hurries to the arena, and opens the chests on the way.
func _reach_boss() -> void:
	var chests := 0
	while int(Net.world.mission.state.boss) == -1:
		var state: Dictionary = Net.world.mission.state
		_doing = "game: on the way"
		_strike_all()
		if state.fight == -1:
			for i in Net.world.realm.plan.chests.size():
				if chests < 2 and not i in state.opened and not i in state.locked:
					chests += 1
					_doing = "game: chest"
					me().global_position = Net.world.realm.plan.chests[i].pos + Vector3(1.4, 0.3, 0)
					await _wait(2.5)
					break
			Autopilot.follow_goal()
		await _wait(0.35)

func _boss() -> void:
	var boss: Enemy = Net.world.enemies[int(Net.world.mission.state.boss)]
	_doing = "game: boss arrives"
	while boss._safe:
		await get_tree().process_frame
	var moves := {}
	for list: Array in ([BOSS_MOVES] if boss.kind == "boss" else boss.data.get("moves", boss.MOVES)):
		for move in list:
			moves[move] = true
	for move: String in moves:
		_doing = "game: boss " + move
		boss._drop_plan()
		if "_spinning" in boss:
			boss._spinning = false
		boss._target = {}
		boss._choose_target()
		if not boss._target.is_empty():
			boss.call("_do_" + move)
		await _wait(6.0 if move == "mirror" else 4.0 if move in ["rows", "marbles", "spiral", "hop", "rings", "scan", "sweep", "blocks", "bats", "web"] else 3.0)
	for i in 2:
		_doing = "game: boss phase %d" % (i + 2)
		boss._drop_plan()
		boss._safe = false
		Net.world.host_strike(boss, 1e6, 1, Vector3.ZERO)
		while boss._safe:
			await get_tree().process_frame
		await _wait(1.0)
	_doing = "game: boss falls"
	boss._safe = false
	Net.world.host_strike(boss, 1e6, 1, Vector3.ZERO)
	await _wait(5.0)
