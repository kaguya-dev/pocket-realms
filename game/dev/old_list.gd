extends Node
## Development only: what still has no handmade shape: pieces a toy wears (LookParts), and shapes the scripts ask HauntedKit.once(),
## Inked.put() or Fx._once() for by a plain name. Names put together while playing are not found.
##   LIMIT=60 tools/run --headless res://dev/old_list.tscn -- --autopilot=none --port=N
func _ready() -> void:
	for name: String in LookParts.all().models:
		if not LookParts.handmade().models.has(name):
			print("OLD worn ", name)
	var ask := RegEx.create_from_string("(HauntedKit\\.once|Inked\\.put|_once)\\([^\"\\n]*\"([a-z_/0-9]+)\"")
	for file in DirAccess.get_files_at("res://scripts/"):
		if not file.ends_with(".gd"): continue
		var old := []
		for hit in ask.search_all(FileAccess.get_file_as_string("res://scripts/" + file)):
			var key := hit.get_string(2)
			if not CraftThings.has("toy_" + key) and not key in old: old.append(key)
		if old: print("OLD %s: %s" % [file, " ".join(old)])
	get_tree().quit()
