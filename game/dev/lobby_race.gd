extends Node
## Development only: what a frame of the lobby costs the graphics card, page by page.
##   SIZE=1920x1080 LIMIT=100 tools/peek res://dev/lobby_race.tscn -- --autopilot=none --port=N --hour=15 [--lobby=old] [--large --rendering-method mobile]

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.my_name = "Mabel"
	Net.host()
	await get_tree().create_timer(1.6).timeout
	var lobby: Node = get_tree().current_scene
	var view := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for page in ["play", "look", "shop", "mirror"]:
		if page == "mirror":
			lobby._pages.shop.stall.go_to_mirror(true)
		else:
			lobby.open_page(page)
		await get_tree().create_timer(2.5).timeout
		var gpu := []
		for i in 240:
			await RenderingServer.frame_post_draw
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		gpu.sort()
		var count := func(kind: int, what: int) -> int: return RenderingServer.viewport_get_render_info(view, kind, what)
		print("RACE %s %-7s gpu middle %.2f p95 %.2f ms | draws %d +shadow %d | ktris %.0f +shadow %.0f" % ["old" if "--lobby=old" in OS.get_cmdline_user_args() else "new", page, gpu[120], gpu[228],
			count.call(0, 2), count.call(1, 2), count.call(0, 1) / 1000.0, count.call(1, 1) / 1000.0])
	get_tree().quit()
