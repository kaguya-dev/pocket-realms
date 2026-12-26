extends Node
## Development only: how long the frames are when the Look page is opened for the first time and its shelves after it.
##   tools/peek res://dev/open_peek.tscn -- --autopilot=none --port=N

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Net.host()
	await get_tree().create_timer(5.0).timeout
	var lobby: Node = get_tree().current_scene
	await _time("nothing", func(): pass)
	await _time("look", func(): lobby.open_page("look"))
	var editor: Node = lobby._pages.look._editor
	for part in ["hat", "back", "horns"]:
		await _time(part, func():
			if editor.has_method("open_group"):
				editor.open_group("clothes" if part == "hat" else "extras")
			editor.open_part(part))
	get_tree().quit()

func _time(what: String, act: Callable) -> void:
	var frames := []
	var last := Time.get_ticks_usec()
	var until := last + 2000000
	act.call()
	var ready_at := -1
	while last < until:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		var studio := LookPhotos.open()
		if ready_at < 0 and frames.size() > 5 and studio._waiting.is_empty():
			ready_at = int((now - until + 2000000) / 1000.0)
	frames.sort()
	print("OPEN %s: longest %s ms, usual %.1f, pictures after %d ms" % [what, frames.slice(-4).map(func(f): return snappedf(f, 0.1)), frames[frames.size() / 2], ready_at])
