class_name NodeCount
extends RefCounted
## Development only: which kinds of nodes work every frame, to see what a frame is made of.
static func say(root: Node) -> void:
	var kinds := {}
	for node in root.find_children("*", "", true, false):
		var tags := ""
		if node.is_processing(): tags += "P"
		if node.is_physics_processing(): tags += "F"
		if node.is_processing_internal(): tags += "p"
		if node.is_physics_processing_internal(): tags += "f"
		var key := "%s %s" % [node.get_script().resource_path.get_file() if node.get_script() else node.get_class(), tags]
		kinds[key] = kinds.get(key, 0) + 1
	var keys := kinds.keys()
	keys.sort_custom(func(a, b): return kinds[a] > kinds[b])
	print("NODES ", keys.slice(0, 60).map(func(k): return "%s x%d" % [k, kinds[k]]))
