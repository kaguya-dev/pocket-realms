extends Node
## Development only: turns what tools/craft/pack_rides.py prepared into assets/craft/rides/.   --from=/abs/rides.raw

func _ready() -> void:
	var from := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="): from = arg.get_slice("=", 1)
	var file := FileAccess.open(from, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(file.get_buffer(file.get_32()).get_string_from_utf8())
	var start := file.get_position()
	var rides := {}
	for piece: String in head.models:
		var raw := {}
		for key: String in head.models[piece]:
			var spot: Array = head.models[piece][key]
			file.seek(start + int(spot[0]))
			raw[key] = file.get_buffer(int(spot[1]))
		var id := piece.get_slice("_", 1)
		if not rides.has(id):
			rides[id] = MapCraft.new()
		rides[id].meshes[piece] = _mesh(raw)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MapCraft.FOLDER))
	var error := OK
	for id: String in rides:
		error = maxi(error, ResourceSaver.save(rides[id], MapCraft.FOLDER + id + ".res", ResourceSaver.FLAG_COMPRESS))
		print("packed %s: %d pieces, %d KB" % [id, rides[id].meshes.size(), FileAccess.get_file_as_bytes(MapCraft.FOLDER + id + ".res").size() / 1024])
	get_tree().quit(error)

## The layout craft.gdshader and craft_ink.gdshader read; lighter versions for the view of the whole bench.
func _mesh(raw: Dictionary) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = raw.v.to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = raw.n.to_vector3_array()
	arrays[Mesh.ARRAY_INDEX] = raw.i.to_int32_array()
	var whole := ImporterMesh.new()
	whole.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	whole.generate_lods(45.0, 60.0, [])
	var lighter := {}
	for k in whole.get_surface_lod_count(0):
		lighter[whole.get_surface_lod_size(0, k)] = whole.get_surface_lod_indices(0, k)
	arrays[Mesh.ARRAY_TANGENT] = raw.o.to_float32_array()
	arrays[Mesh.ARRAY_COLOR] = raw.c.to_color_array()
	arrays[Mesh.ARRAY_CUSTOM0] = raw.v.to_float32_array()
	arrays[Mesh.ARRAY_CUSTOM1] = raw.k
	arrays[Mesh.ARRAY_TEX_UV] = raw.s.to_vector2_array()
	var none := PackedVector2Array()      # no picture of its own
	none.resize(arrays[Mesh.ARRAY_VERTEX].size())
	arrays[Mesh.ARRAY_TEX_UV2] = none
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lighter,
		Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA8_SNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	return out
