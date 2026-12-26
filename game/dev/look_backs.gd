extends Node
## Development only, headless: gives pieces that are packed already their second sides, sorts and presses them, see CraftBacks and
## LookParts.press(). dev/look_craft does it by itself.   --only=worn: one of the two files   --dir=/abs: put them there
func _ready() -> void:
	for file: String in ["worn", "things"]:
		if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=") and a != "--only=" + file): continue
		var path := "res://assets/craft/%s.res" % file
		if ResourceLoader.exists("res://dev/look_%s.res" % file): path = "res://dev/look_%s.res" % file        # laid there to start from
		var all: LookParts = load(path)
		if all.pressed: continue
		var names: Array = all.models.keys().filter(func(n): return not CraftBacks.done(all.models[n]))
		if names:
			var told := []
			told.resize(names.size())
			var task := WorkerThreadPool.add_group_task(func(i): told[i] = CraftBacks.give(names[i], all.models[names[i]]), names.size())
			while not WorkerThreadPool.is_group_task_completed(task): await get_tree().process_frame
			WorkerThreadPool.wait_for_group_task_completion(task)
			print("BACKS %s: %d of %d triangles" % [file, told.reduce(func(sum, t): return sum + t[1], 0), told.reduce(func(sum, t): return sum + t[0], 0)])
		for name: String in all.models:
			CraftBacks.sort(all.models[name])
			all.press(name, all.models[name])
		all.models = {}
		var into := path
		for arg in OS.get_cmdline_user_args(): if arg.begins_with("--dir="): into = arg.trim_prefix("--dir=") + "/" + file + ".res"
		print(error_string(ResourceSaver.save(all, into)), " ", FileAccess.get_file_as_bytes(into).size() / 1024, " KB")
	get_tree().quit()
