extends Node
## Development only: writes today's sculpted parts as plain arrays, so tools/craft/pack.py can compare with them.
##   tools/run --headless res://dev/look_raw.tscn -- --autopilot=none --port=N --into=/abs/file

func _ready() -> void:
	var into := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--into="): into = arg.get_slice("=", 1)
	var old := LookParts.all()
	var head := {"bones": Array(old.bones), "rest": {}, "models": {}}
	var rig: Node = load("res://assets/looks/rig.scn").instantiate()
	var bones: Skeleton3D = rig.find_child("Skeleton3D", true, false)
	for bone in old.bones:
		var t := bones.get_bone_global_rest(bones.find_bone(bone))
		head.rest[bone] = [t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z]
	rig.free()
	var body := PackedByteArray()
	for part: String in old.models:
		var spots := {}
		for key: String in ["v", "n", "c", "s", "l", "b", "w", "i"]:
			var raw: PackedByteArray = old.models[part][key].to_byte_array()
			spots[key] = [body.size(), raw.size()]
			body.append_array(raw)
		head.models[part] = spots
	var text := JSON.stringify(head).to_utf8_buffer()
	var file := FileAccess.open(into, FileAccess.WRITE)
	file.store_32(text.size())
	file.store_buffer(text)
	file.store_buffer(body)
	get_tree().quit()
