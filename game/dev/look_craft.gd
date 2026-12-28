extends Node
## Development only: packs what tools/craft/pack.py prepared into assets/craft/.   --from=/abs/folder

const FOLDER := "res://assets/craft/"

func _ready() -> void:
	var from := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="): from = arg.get_slice("=", 1)
	var error := OK
	var add := "--add" in OS.get_cmdline_user_args()      # only new things, the rest stays
	for file: String in ["worn", "things"]:
		error = maxi(error, _pack(from.path_join(file + ".raw"), FOLDER + file + ".res", add))
	get_tree().quit(error)

func _pack(from: String, into: String, add := false) -> int:
	var file := FileAccess.open(from, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(file.get_buffer(file.get_32()).get_string_from_utf8())
	if add and head.models.is_empty(): return OK
	var start := file.get_position()
	var out := LookParts.new()
	out.bones = PackedStringArray(head.bones)
	if add: out = (load(into) as LookParts).duplicate()
	for part: String in head.models:
		var model := {}
		for key: String in head.models[part]:
			var spot: Array = head.models[part][key]
			file.seek(start + int(spot[0]))
			var raw := file.get_buffer(int(spot[1]))
			match key:
				"v", "n": model[key] = raw.to_vector3_array()
				"s", "p": model[key] = raw.to_vector2_array()
				"c": model[key] = raw.to_color_array()
				"k": model[key] = raw
				"b", "i": model[key] = raw.to_int32_array()
				"w", "o": model[key] = raw.to_float32_array()
		LookParts.simplify(model, CraftThings.FAR if part.begins_with("scene_") else LookParts.FAR)
		CraftBacks.give(part, model)
		CraftBacks.sort(model)
		out.press(part, model)
	var error := ResourceSaver.save(out, into)
	print("packed %d pieces into %s: %s, %d KB" % [out.pressed.size(), into.get_file(), error_string(error), FileAccess.get_file_as_bytes(into).size() / 1024])
	return error
