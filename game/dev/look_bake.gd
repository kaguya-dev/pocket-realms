extends Node
## Development only: packs what tools/looks/bake.py sculpted into assets/looks/parts.res, or --into= another file there.

const FOLDER := "res://assets/looks/"

func _ready() -> void:
	var into := "parts.res"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--into="): into = arg.get_slice("=", 1)
	var file := FileAccess.open(FOLDER + "parts.raw", FileAccess.READ)
	var head: Dictionary = JSON.parse_string(file.get_buffer(file.get_32()).get_string_from_utf8())
	var start := file.get_position()
	var out := LookParts.new()
	if "--add" in OS.get_cmdline_user_args():
		out = load(FOLDER + into)
	out.bones = PackedStringArray(head.bones)
	for part: String in head.models:
		var model := {}
		for key: String in head.models[part]:
			var spot: Array = head.models[part][key]
			file.seek(start + int(spot[0]))
			var raw := file.get_buffer(int(spot[1]))
			match key:
				"v", "n": model[key] = raw.to_vector3_array()
				"s", "l": model[key] = raw.to_vector2_array()
				"c": model[key] = raw.to_color_array()
				"b", "i": model[key] = raw.to_int32_array()
				"w", "o": model[key] = raw.to_float32_array()
		_simplify(model)
		out.models[part] = model
	var error := ResourceSaver.save(out, FOLDER + into, ResourceSaver.FLAG_COMPRESS)
	print("packed %d parts: %s" % [out.models.size(), error_string(error)])
	get_tree().quit(maxi(error, _save_rig() if into == "parts.res" else 0))

## Two lighter triangle lists over the same points, for toys far from the camera.
func _simplify(model: Dictionary) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = model.v
	arrays[Mesh.ARRAY_NORMAL] = model.n
	arrays[Mesh.ARRAY_INDEX] = model.i
	var mesh := ImporterMesh.new()
	mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.generate_lods(45.0, 60.0, [])
	for level in LookParts.FAR.size():
		var best: PackedInt32Array = model.i
		for k in mesh.get_surface_lod_count(0):
			var fewer := mesh.get_surface_lod_indices(0, k)
			if mesh.get_surface_lod_size(0, k) <= LookParts.FAR[level] and fewer.size() < best.size():
				best = fewer
		model["i%d" % (level + 1)] = best

## The shared skeleton with its animations, without anybody's clothes.
func _save_rig() -> int:
	var rig: Node = load("res://assets/heroes/Knight.glb").instantiate()
	for node in rig.find_children("*", "MeshInstance3D", true, false) + rig.find_children("*", "BoneAttachment3D", true, false):
		node.free()
	rig.scene_file_path = ""
	var scene := PackedScene.new()
	scene.pack(rig)
	rig.free()
	return ResourceSaver.save(scene, FOLDER + "rig.scn", ResourceSaver.FLAG_COMPRESS)
