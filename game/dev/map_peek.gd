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
	if has("--locked"):
		Profile._path = "user://map_peek.json"
		Profile.account.beaten = {"forest": 5}
		Profile.account.secrets = ["forest", "haunted"]
	for i in party - 1:
		var info: Dictionary = Net.players[1].duplicate(true)
		info.name = ["Bartholomew Gw", "Rui", "Max", "Leo", "Ivy"][i]
		info.slot = i + 1
		info.loadout["class"] = ["brawler", "tinker", "puppet", "maker", "guard"][i]
		info.loadout.look.top = ["barbarian", "mage", "rogue", "knight", "mage"][i]
		info.loadout.look.hat = ["barbarian", "mage", "none", "knight", "none"][i]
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
	_doing = "opening"
	lobby.open_map()      # maybe before it is built
	while not lobby.map.is_open:
		await wait(0.1)
	await wait(1.2)
	_doing = "standing"
	await wait(0.4)
	_draws("map")
	await shot("1_forest")
	var map: WorldMap = lobby.map
	_doing = "walking"
	map.step(Vector2.RIGHT)
	await wait(0.6)
	await shot("2_walk")
	map.step(Vector2.RIGHT)
	await wait(2.0)
	map.show_point(1, "haunted")
	await wait(0.3)
	await shot("3_fork")
	if has("--locked"):
		map.press("frozen")
		await wait(0.6)
		await shot("4_locked")
		lobby._popup.close()
		map._pan = Vector2(9, 0)
		await wait(1.2)
		await shot("5_far")
		lobby.close_map()
		Profile.account.beaten = {"forest": 5, "haunted": 1, "future": 1}
		lobby.open_map()
		for i in 5:
			await wait(0.42)
			await shot("6_opens_%d" % i)
	else:
		for id in GameData.WORLDS.slice(3):
			map.press(id)
			await wait(2.2)
			await shot("4_" + id)
	_doing = "closing"
	lobby.close_map()
	await wait(0.8)
	_doing = ""
	await shot("7_back")
	print("LONG FRAMES (more than 12 ms over the usual %d): %s" % [_frames.reduce(func(a, b): return a + b, 0) / _frames.size() / 1000, _slow])
	get_tree().quit()
