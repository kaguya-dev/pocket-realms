extends Node
## Development only: which pieces a toy can wear or hold still come from the old set (LookParts), and what is in the handmade things.
##   LIMIT=60 tools/run --headless res://dev/old_list.tscn -- --autopilot=none --port=N
func _ready() -> void:
	var by := {}
	for name: String in LookParts.all().models:
		if not LookParts.handmade().models.has(name):
			by.get_or_add(name.get_slice("_", 0), []).append(name)
	for kind: String in by:
		print("OLD %s: %s" % [kind, ", ".join(by[kind])])
	print("THINGS ", " ".join(CraftThings.all().models.keys().filter(func(n): return n.get_slice("_", 0) in ["pet", "prop", "toy", "lobby", "tic", "shop", "coin", "ride", "boss"])))
	print("NEW %d worn pieces" % LookParts.handmade().models.size())
	get_tree().quit()
