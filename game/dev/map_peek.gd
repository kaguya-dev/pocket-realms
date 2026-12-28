extends Node
## Development only: pictures of the map in the lobby, and how long its frames take.
##   tools/peek res://dev/map_peek.tscn -- --autopilot=none --port=42720 --dir=/abs/folder [--party=4] [--portuguese] [--large] [--locked] [--guest] [--only=all]

var folder := ""
var party := 4
var _slow: Array = []
var _before := 0
var _frames: Array = []
var _doing := ""

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, called])
	_before = 0

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _before and _doing:
		_frames.append(now - _before)
		if now - _before > _frames.slice(-60).reduce(func(a, b): return a + b, 0) / mini(_frames.size(), 60) + 12000:
			_slow.append("%s %.0f ms" % [_doing, (now - _before) / 1000.0])
	_before = now

func _draws(where: String) -> void:
	print("DRAWS on the %s: %d, %d thousand triangles, %.1f ms of scripts" % [where, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])

## The average of a second: how long the graphics chip and the processor need for the picture.
func _cost(where: String) -> void:
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for i in 20:
		await get_tree().process_frame
	var sums := [0.0, 0.0, 0.0, 0.0]
	var many := 0
	var until := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < until:
		var began := Time.get_ticks_usec()
		await get_tree().process_frame
		sums[0] += (Time.get_ticks_usec() - began) / 1000.0
		sums[1] += RenderingServer.viewport_get_measured_render_time_gpu(view)
		sums[2] += RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
		sums[3] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		many += 1
	print("COST %-10s frame %.1f ms, graphics %.2f ms, drawing on the processor %.2f ms, scripts %.2f ms, %d draws, %d thousand triangles" % [where, sums[0] / many, sums[1] / many, sums[2] / many, sums[3] / many,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])

## What the draws are spent on: everything is hidden once, and the difference counted. True on a busy PC, too.
func _count(map: WorldMap) -> void:
	var draws := func() -> Array:
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		return [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000]
	var groups := {"ways": map._ways, "party": [map.party], "stops": map._stops.values(), "land": map.find_children("*", "", false, false).filter(func(n): return n is MapLand), "room": [map.room], "life": [map.life], "stage": map.lobby.stage.get_children().filter(func(n): return n is Node3D and n != map and not n is Camera3D), "signs": [map._sheet]}
	var all: Array = await draws.call()
	print("COUNT %.2f all %s" % [map.eye.wide, all])
	for called in groups:
		var seen: Array = groups[called].filter(func(n): return n.visible)
		for n in seen: n.visible = false
		var now: Array = await draws.call()
		for n in seen: n.visible = true
		print("COUNT %.2f %s: %d draws, %d thousand triangles, %d nodes" % [map.eye.wide, called, all[0] - now[0], all[1] - now[1], seen.reduce(func(a, n): return a + n.find_children("*", "GeometryInstance3D", true, false).size(), 0)])
	if map.eye.wide == 1.0:
		for id in map._stops:
			var realm: Node3D = Globes._get_one(id).realm
			var parts := realm.find_children("*", "GeometryInstance3D", true, false).filter(func(p): return p.is_visible_in_tree())
			var paints := {}
			var kinds := {}
			for part in parts:
				kinds[part.get_class()] = kinds.get(part.get_class(), 0) + 1
				var mesh: Mesh = part.mesh if part is MeshInstance3D else part.multimesh.mesh if part is MultiMeshInstance3D and part.multimesh else null
				if mesh:
					for i in mesh.get_surface_count():
						var m: Material = part.get_active_material(i) if part is MeshInstance3D else part.material_override if part.material_override else mesh.surface_get_material(i)
						paints[m] = true
			print("COUNT globe %s: %s, %d materials, %d of them toy" % [id, kinds, paints.size(), paints.keys().filter(func(m): return m is ShaderMaterial and m.shader == Toy.TOY).size()])

## What the graphics chip spends its time on: every thing is hidden once. Only true while nothing else runs.
func _split(map: WorldMap, where: String) -> void:
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var chip := func() -> float:
		for i in 6: await get_tree().process_frame
		var all := []
		for i in 24:
			await get_tree().process_frame
			all.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		all.sort()
		return all[12]
	var things := {"signs": map._sheet, "party": map.party}
	for parent in [map.room, map.life, map.land, map]:
		for n in parent.get_children():
			if (n is GeometryInstance3D or n is Node3D and parent == map or n is Light3D) and n.visible and not n in [map.room, map.life, map.land, map.party]:
				things["%s/%d %s%s" % [parent.get_script().get_global_name(), n.get_index(), n.get_class(), " " + n.world_id if n is MapStop else ""]] = n
	var whole: float = await chip.call()
	print("SPLIT %s whole %.2f ms" % [where, whole])
	var out := []
	for called in things:
		things[called].visible = false
		out.append([whole - await chip.call(), called])
		things[called].visible = true
	out.sort_custom(func(a, b): return a[0] > b[0])
	print("SPLIT %s after %.2f ms; %s" % [where, await chip.call(), out.slice(0, 16).map(func(o): return "%s %.2f" % [o[1], o[0]])])

func has(what: String) -> bool: return what in OS.get_cmdline_user_args()

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): folder = arg.get_slice("=", 1)
		elif arg.begins_with("--party="): party = int(arg.get_slice("=", 1))
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.my_name = "Ana Fernandes"
	Net.host()
	await wait(3.0)
	Profile.account.beaten = {"forest": 5, "haunted": 3, "future": 1}
	Profile.account.medals = {"boss": 5, "b_drum": 2, "b_pirate": 1, "b_chef": 1, "h_count": 3, "h_moth": 1, "f_boss": 1}
	if not has("--locked"):
		for id in GameData.WORLDS:
			Profile.saw_scene("map_" + id)
	if has("--locked"):
		Profile._path = "user://map_peek.json"
		Profile.account.beaten = {"forest": 5}
		Profile.account.secrets = ["forest", "haunted"]
	for i in party - 1:
		var info: Dictionary = Net.players[1].duplicate(true)
		info.name = ["Bartholomew Gw", "Rui", "Max", "Leo", "Ivy"][i]
		info.slot = i + 1
		info.loadout["class"] = ["brawler", "tinker", "puppet", "engineer", "guard"][i]
		info.loadout.look.top = ["barbarian", "mage", "rogue", "knight", "mage"][i]
		info.loadout.look.hat = ["barbarian", "mage", "none", "knight", "none"][i]
		info.loadout.rides = [["starship", "beetle"], ["batcoach"], ["paperdragon", "sandship"], ["wolfsled"], ["warhorse"]][i]
		info.loadout.look.pet = GameData.looks().parts.pet[1 + i % 3][0]
		Net.players[i + 2] = info
	Net.players_changed.emit()
	while get_tree().current_scene == null or not "map" in get_tree().current_scene:      # a busy PC takes its time
		await wait(0.5)
	await wait(3.0)
	var lobby := get_tree().current_scene
	await wait(2.0)
	_draws("bench")
	await shot("0_bench")
	if has("--cost"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	_doing = "opening"
	lobby.open_map()      # maybe before it is built
	while not lobby.map.is_open:
		await wait(0.1)
	var map: WorldMap = lobby.map
	var play: LobbyPlay = lobby._pages.play
	if has("--split"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		for id in ["haunted", "future"]:
			map.press(id)
			await wait(4.0)
			await _split(map, id)
		get_tree().quit()
		return
	if has("--count"):
		play.fold(true)
		for at in [1.0, 0.42, 0.0]:
			map.eye.wide = at
			await wait(1.6)
			await _count(map)
		get_tree().quit()
		return
	if has("--cost"):
		for id in GameData.WORLDS:
			map.press(id)
			await wait(3.4)
			await _cost(id)
		play.fold(true)
		for at in [["everything", 1.0], ["middle", 0.5], ["closest", 0.0]]:
			map.eye.wide = at[1]
			await wait(1.5)
			await _cost(at[0])
		map.party._process(0.0)
		get_tree().quit()
		return
	await wait(1.6)
	await shot("1_open")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ride="):
			Net.choose_ride(arg.get_slice("=", 1))
	if has("--rides"):
		play.fold(true)
		map.eye.wide = 0.12
		for id in MapRide.PLAIN:
			map.party.ride.show_ride(id)
			await wait(1.3)
			await shot("r_" + id)
		get_tree().quit()
		return
	if has("--quick"):
		play.fold(true)
		for at in [[1.0, "2_whole"], [0.5, "3_middle"], [0.0, "4_close"]]:
			map.eye.wide = at[0]
			await wait(1.6)
			_draws(at[1])
			await shot(at[1])
		get_tree().quit()
		return
	play.fold(true)
	map.eye.wide = 1.0
	await wait(1.6)
	_draws("whole map")
	await shot("2_whole")
	map.eye.wide = 0.45
	await wait(1.0)
	map.step(Vector2.RIGHT)
	for i in 4:
		await wait(0.5)
		await shot("3_ride_%d" % i)
	if has("--locked"):
		map.press("frozen")
		await wait(0.6)
		await shot("4_tells")
		lobby._popup.close()
		play.fold(true)
		map.press("future")
		play.fold(true)
		await wait(2.6)
		map.eye.wide = 0.62
		map.eye.pan = Vector3(5, 0, -2)
		await wait(1.6)
		await shot("5_locked")
		lobby.close_map()
		Profile.account.beaten = {"forest": 5, "haunted": 1, "future": 1}
		lobby.open_map()
		for i in 5:
			await wait(0.42)
			await shot("6_opens_%d" % i)
	else:
		for id in GameData.WORLDS:
			map.press(id)
			play.fold(true)
			map.eye.wide = 0.3
			await wait(3.7)
			await shot("4_" + id)
		map.show_point(1, "library")
		map.eye.wide = 0.0
		await wait(1.6)
		await shot("5_close")
		map.eye.wide = 0.5
		play.fold(false)
		await wait(1.4)
		await shot("6_menu")
		play.choose_ride()
		await wait(0.6)
		await shot("6_rides")
		lobby._popup.close()
	_doing = "closing"
	lobby.close_map()
	await wait(0.8)
	_doing = ""
	await shot("7_back")
	print("LONG FRAMES (more than 12 ms over the usual %d): %s" % [_frames.reduce(func(a, b): return a + b, 0) / _frames.size() / 1000, _slow])
	get_tree().quit()
