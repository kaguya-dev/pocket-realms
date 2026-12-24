extends Node
## Development only: writes drawings as polygons, so they can be looked at without a window.
##   LIMIT=40 tools/run --headless res://dev/build_art.tscn -- --autopilot=none --out=/abs/file.json

func _ready() -> void:
	var out := {}
	var ids := []
	for cls in GameData.classes():
		var kind: Dictionary = GameData.classes()[cls]
		ids.append_array(kind.ultimates.keys().map(func(id): return "ultimate_" + id))
		for at in kind.specs:
			ids.append_array(kind.specs[at].keys().map(func(id): return "path_" + id))
	ids.append_array(Stats.SHARED.keys().map(func(id): return "perk_" + id))
	ids.append_array(Stats.NAMES.map(HudPathArt.of_stat))
	for id in ids:
		out[id] = HudIconArt.parts(id).map(func(p): return [Array(p[0]).map(func(v): return [v.x, v.y]), p[1].to_html()])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			FileAccess.open(arg.get_slice("=", 1), FileAccess.WRITE).store_string(JSON.stringify(out))
	print("ART ", out.size())
	get_tree().quit()
