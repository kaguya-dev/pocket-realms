extends Node
## Development only: what a frame costs at the start, in a big fight and at the boss, for each picture preset.
##   SIZE=1920x1080 LIMIT=110 tools/peek res://dev/cost_check.tscn -- --autopilot=none --port=N --world=haunted [--phone --touch --rendering-method mobile] [--hard=0..4] [--out=/abs/dir] [--bare: everything a second time without what fills the space behind the islands]
## Prints the middle value of many frames. Counts are exact; times depend on what else the PC is doing.
const PRESETS := ["low", "medium", "high"]
var _out := ""
var _hard := 1               ## --hard=4: seven fights on wide islands
var _ticks: Array[float] = []        ## the same for every _physics_process()
var _scripts := 0.0          ## how long every _process() of the last frame took together, in ms

## Runs before or after every other node.
class Edge extends Node:
	var act: Callable
	func _process(_delta: float) -> void: act.call()

class Tick extends Edge:
	func _process(_delta: float) -> void: pass
	func _physics_process(_delta: float) -> void: act.call()

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): _out = arg.get_slice("=", 1)
		if arg.begins_with("--hard="): _hard = int(arg.get_slice("=", 1))
	var from := [0]
	for edge in [[-1000000, func(): from[0] = Time.get_ticks_usec()], [1000000, func(): _scripts = (Time.get_ticks_usec() - from[0]) / 1000.0]]:
		var node := Edge.new()
		node.process_priority = edge[0]
		node.process_mode = PROCESS_MODE_ALWAYS
		node.act = edge[1]
		add_child(node)
	for edge in [[-1000000, func(): from[0] = Time.get_ticks_usec()], [1000000, func(): _ticks.append((Time.get_ticks_usec() - from[0]) / 1000.0)]]:
		var node := Tick.new()
		node.process_physics_priority = edge[0]
		node.process_mode = PROCESS_MODE_ALWAYS
		node.act = edge[1]
		add_child(node)
	var began := Time.get_ticks_msec()
	await get_tree().process_frame
	get_tree().current_scene = null
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(2.5)
	await measure("title", ["low"])
	began = Time.get_ticks_msec()
	Net.host()
	while get_tree().current_scene == null or get_tree().current_scene.name == "Menu": await get_tree().process_frame
	print("LOAD lobby %d ms" % (Time.get_ticks_msec() - began))
	await wait(2.0)
	await measure("lobby", PRESETS)
	began = Time.get_ticks_msec()
	seed(11)
	Net.start_mission(_hard)
	while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
	print("LOAD mission %d ms, memory %d MB, highest %d MB" % [Time.get_ticks_msec() - began, _mb(OS.get_static_memory_usage()), _mb(OS.get_static_memory_peak_usage())])
	var world: Node = Net.world
	await wait(4.0)
	world.mission._running = false
	for sheet in world.sheets.values(): sheet.safe_until = 1e12
	await measure("start", PRESETS)
	var me: Player = world.local_player()
	var kinds: Dictionary = world.realm.plan.world.kinds
	for i in 12:
		var kind: String = kinds.values()[i % kinds.size()]
		var foe: Enemy = world.spawn_enemy(kind, me.global_position + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12.0) * 4.0)
		foe.max_hp = 1e7
		foe.hp = 1e7
	await wait(2.0)
	await measure("fight", PRESETS)
	for foe in world.enemies.values(): foe.gone = true
	var arena: Dictionary = {}
	for island in world.realm.plan.islands:
		if island.kind == "arena" or island.kind == "boss": me.global_position = island.center + Vector3(0, 0.3, 4)
	world.camera.snap()
	world.spawn_enemy(world.realm.plan.world.boss, me.global_position + Vector3(-4, 0, -4))
	await wait(5.0)
	await measure("boss", PRESETS)
	print("MEMORY end %d MB, highest %d MB, nodes %d" % [_mb(OS.get_static_memory_usage()), _mb(OS.get_static_memory_peak_usage()), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	get_tree().quit()

func measure(place: String, presets: Array) -> void:
	for preset in presets:
		Settings.set_value("preset", preset)
		await _measure(place, preset)
		var back: Node3D = Net.world.realm.sky.backdrop if Net.world and "--bare" in OS.get_cmdline_user_args() else null
		if back:
			back.visible = false
			await _measure(place, preset + "-")
			back.visible = true

func _measure(place: String, preset: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await wait(0.5)
	_ticks.clear()
	var rows := {}
	var view := get_viewport().get_viewport_rid()
	for i in 60:
		await RenderingServer.frame_post_draw
		var now := {"gpu": RenderingServer.viewport_get_measured_render_time_gpu(view),
			"draw_cpu": RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(),
			"script": _scripts}
		for part in [["seen", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE], ["shadow", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW], ["flat", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS]]:
			now[part[0]] = RenderingServer.viewport_get_render_info(view, part[1], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			now[part[0] + "_ktris"] = RenderingServer.viewport_get_render_info(view, part[1], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000.0
		for key in now:
			if not rows.has(key): rows[key] = []
			rows[key].append(now[key])
	var text := "COST %-6s %-6s" % [place, preset]
	for key in rows:
		rows[key].sort()
		text += " %s=%s" % [key, snappedf(rows[key][30], 0.01 if key == "script" else 0.1)]
	_ticks.sort()
	if _ticks: text += " tick=%.2f" % _ticks[_ticks.size() / 2]
	text += " gpu_best=%.1f" % rows.gpu[3]
	print(text, " vram=%d" % _mb(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)))
	if _out: get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, place, preset])

func _mb(bytes: float) -> int: return roundi(bytes / 1048576.0)
func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
