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

## Every node by its kind, and what there is more of the second time.
static func kinds(root: Node) -> Dictionary:
	var out := {}
	for node in root.find_children("*", "", true, false):
		var up := node.get_parent()
		var key := "%s in %s" % [node.get_script().resource_path.get_file() if node.get_script() else node.get_class(), up.get_script().resource_path.get_file() if up.get_script() else up.name if not up.name.begins_with("@") else up.get_class()]
		out[key] = out.get(key, 0) + 1
	return out

static func more(before: Dictionary, now: Dictionary) -> String:
	var grown := now.keys().filter(func(k): return now[k] > before.get(k, 0))
	grown.sort_custom(func(a, b): return now[a] - before.get(a, 0) > now[b] - before.get(b, 0))
	return "".join(grown.slice(0, 14).map(func(k): return ", %s +%d" % [k, now[k] - before.get(k, 0)]))
