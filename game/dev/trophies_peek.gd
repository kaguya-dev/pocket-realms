extends Node3D
## Development only: the bosses of one world as trophies, plain and golden, and what each one costs.
##   tools/peek res://dev/trophies_peek.tscn -- --autopilot=none --port=53800 --world=library --out=/abs/dir/file.png

func _ready() -> void:
	var out := ""
	var where := "forest"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.get_slice("=", 1)
		elif arg.begins_with("--world="): where = arg.get_slice("=", 1)
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("6d4a5c")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("cfc0e0")
	air.ambient_light_energy = 0.6
	var sky := WorldEnvironment.new()
	sky.environment = air
	add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 28.0
	cam.position = Vector3(0, 0.95, 5.0)
	add_child(cam)
	cam.look_at(Vector3(0, 0.82, 0))
	await get_tree().process_frame
	var bosses := GameData.bosses(where)
	for i in bosses.size():
		for gold in 2:
			var node := TrophyFigure.node(bosses[i], gold == 1)
			node.position = Vector3((i - (bosses.size() - 1) / 2.0) * 0.95, 0.9 * (1 - gold), 0)
			add_child(node)
		print("%s: %d triangles" % [bosses[i], TrophyFigure.of(bosses[i]).surface_get_array_index_len(0) / 3])
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
