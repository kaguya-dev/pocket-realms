extends Node
## Development only: loads every script once, so a mistake in one that is seldom used shows at once.
##   LIMIT=60 tools/run --headless res://dev/parse_check.tscn -- --autopilot=none
func _ready() -> void:
	var bad := 0
	for folder in ["res://scripts/", "res://dev/"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				var made: GDScript = load(folder + file)
				if made == null or not made.can_instantiate():
					bad += 1
					print("BAD ", folder + file)
	print("PARSE CHECK %s" % ("PASS" if bad == 0 else "FAIL %d" % bad))
	get_tree().quit(1 if bad else 0)
