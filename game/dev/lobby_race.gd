extends Node
## Development only: what a frame of the lobby costs the graphics card, page by page. Drawn at twice the size, so the card
## runs at full speed and small differences show.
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
	get_tree().root.scaling_3d_scale = 2.0
	for page in (["look"] if "--split" in OS.get_cmdline_user_args() else ["play", "look", "shop", "mirror"]):
		if page == "mirror":
			lobby._pages.shop.stall.go_to_mirror(true)
		else:
			lobby.open_page(page)
		await get_tree().create_timer(2.5).timeout
		for cut in (CUTS if "--split" in OS.get_cmdline_user_args() else [""]):
			await _measure(lobby, view, page, cut)
	get_tree().quit()

## --split: the same picture without one thing at a time.
const CUTS := ["", "stands", "stands plain", "small things", "room", "toys", "same"]

func _measure(lobby: Node, view: RID, page: String, cut: String) -> void:
	var back := []
	for mesh: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false) if cut else []:
		var path := str(mesh.get_path())
		var pieces := str(CraftThings._meshes.find_key(mesh.mesh)) + str(CraftLobby._plain.find_key(mesh.mesh))
		var stand := "lobby_stand" in pieces
		if cut == "stands plain" and stand and not "thread" in pieces:
			back.append([mesh, "mesh", mesh.mesh])
			back.append([mesh, "material_override", mesh.material_override])
			mesh.mesh = CraftLobby.plain(["prop_lobby_stand"])
			mesh.material_override = null
		elif cut == "stands" and stand or cut == "small things" and "prop_" in pieces and not stand \
				or cut == "room" and "scene_lobby" in pieces or cut == "toys" and "Skeleton" in path:
			if mesh.visible:
				back.append([mesh, "visible", true])
				mesh.visible = false
	for i in 40: await RenderingServer.frame_post_draw
	if true:
		var gpu := []
		for i in 240:
			await RenderingServer.frame_post_draw
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		gpu.sort()
		var count := func(kind: int, what: int) -> int: return RenderingServer.viewport_get_render_info(view, kind, what)
		print("RACE %s %-7s %-12s gpu middle %.2f p95 %.2f ms | draws %d +shadow %d | ktris %.0f +shadow %.0f" % [_side(), page, cut, gpu[120], gpu[228],
			count.call(0, 2), count.call(1, 2), count.call(0, 1) / 1000.0, count.call(1, 1) / 1000.0])
	for one in back: one[0].set(one[1], one[2])

func _side() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lobby="): return arg.get_slice("=", 1)
	return "new"
