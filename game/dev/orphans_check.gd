extends Node
## Development only: nodes that are made and never put into the tree, and whose variable holds them. Such nodes stay in
## memory for good when their holder goes.
##   LIMIT=60 tools/run --headless res://dev/orphans_check.tscn -- --autopilot= --port=N

var _bad := 0

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	while get_tree().current_scene == null:
		await get_tree().process_frame
	await get_tree().create_timer(1.5).timeout
	_look("lobby")
	Net.start_mission(0)
	while Net.world == null or Net.world.local_player() == null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	_look("mission")
	Net.return_to_lobby()
	await get_tree().create_timer(3.0).timeout
	Net.start_prologue()
	while Net.world == null or Net.world.local_player() == null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	_look("prologue")
	Net.return_to_lobby()
	await get_tree().create_timer(3.0).timeout
	_look("lobby again")
	print("ORPHANS CHECK %s" % ("FAIL" if _bad else "PASS"))
	get_tree().quit(1 if _bad else 0)

func _look(where: String) -> void:
	var holders := {}
	for node in get_tree().root.find_children("*", "", true, false):
		if node.get_script():
			for p in node.get_property_list():
				if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
					var value: Variant = node.get(p.name)
					if typeof(value) == TYPE_OBJECT and is_instance_valid(value) and value is Node:
						holders[value.get_instance_id()] = "%s.%s" % [node.get_script().resource_path.get_file(), p.name]
	var all := Node.get_orphan_node_ids().filter(func(id): return instance_from_id(id).get_parent() == null)
	print("%s: %d nodes outside the tree" % [where, all.size()])
	for id in all:
		print("   %s held by %s" % [instance_from_id(id).get_class(), holders.get(id, "nobody")])
	if where == "lobby again":
		_bad = all.filter(func(id): return not holders.has(id)).size()
