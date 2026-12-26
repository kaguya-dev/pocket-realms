extends Node
## Development only, headless: gives pieces that are packed already their second sides, see CraftBacks. dev/look_craft does it by itself.
func _ready() -> void:
	for file: String in ["worn", "things"]:           # --only=worn: one of them
		if Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--only=") and a != "--only=" + file): continue
		var path := "res://assets/craft/%s.res" % file
		var all: LookParts = load(path)
		var names: Array = all.models.keys().filter(func(n): return not CraftBacks.done(all.models[n]))
		var told := []
		told.resize(names.size())
		var task := WorkerThreadPool.add_group_task(func(i): told[i] = CraftBacks.give(names[i], all.models[names[i]]), names.size())
		while not WorkerThreadPool.is_group_task_completed(task): await get_tree().process_frame
		WorkerThreadPool.wait_for_group_task_completion(task)
		var sum := [0, 0]
		var most := []
		for i in names.size():
			sum[0] += told[i][0]
			sum[1] += told[i][1]
			most.append([told[i][1], told[i][0], names[i]])
		most.sort()
		most.reverse()
		var good := 0
		for m: Dictionary in all.models.values(): good += 1 if (m.v[m.i[2]] - m.v[m.i[0]]).cross(m.v[m.i[1]] - m.v[m.i[0]]).dot(m.n[m.i[0]]) > 0.0 else 0
		print("wound rightly: %d of %d" % [good, all.models.size()])
		print("BACKS %s: %d of %d triangles; most: %s" % [file, sum[1], sum[0], most.slice(0, 40)])
		var into := path
		for arg in OS.get_cmdline_user_args(): if arg.begins_with("--dir="): into = arg.trim_prefix("--dir=") + "/" + file + ".res"
		print(error_string(ResourceSaver.save(all, into, ResourceSaver.FLAG_COMPRESS)), " ", FileAccess.get_file_as_bytes(into).size() / 1024, " KB")
	get_tree().quit()
