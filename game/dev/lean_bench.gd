extends "res://dev/sim_player_check.gd"
## Development only: one fight without end, in which parts of the game are switched off and on again in turn,
## to see what a frame is made of.  tools/run --headless --fixed-fps 60 res://dev/lean_bench.tscn -- --autopilot= --port=N
const TURN := 240
var _was := {}

func _one_mission() -> void:
	var where := _choose()
	Net.start_mission(where[1], where[0])
	while Net.world == null or Net.world.local_player() == null or Net.world.realm == null:
		await get_tree().process_frame
	_world = Net.world
	_me = _world.local_player()
	_ult_at = -1.0
	await _run(1500)
	NodeCount.say(get_tree().root)
	var parts := {"nothing": func(_off): pass,
		"hud drawn": func(off): _world.hud.visible = not off,
		"hud whole": func(off): _world.hud.visible = not off; _world.hud.process_mode = PROCESS_MODE_DISABLED if off else PROCESS_MODE_INHERIT,
		"render loop": func(off): RenderingServer.render_loop_enabled = not off,
		"scenery": func(off): _world.realm.process_mode = PROCESS_MODE_DISABLED if off else PROCESS_MODE_INHERIT,
		"visuals": func(off): for v in _all("CharacterVisual"): v.process_mode = PROCESS_MODE_DISABLED if off else PROCESS_MODE_INHERIT,
		"animations": func(off): for a in get_tree().root.find_children("*", "AnimationPlayer", true, false): a.active = not off,
		"particles": func(off): for a in get_tree().root.find_children("*", "CPUParticles3D", true, false): a.set_process_internal(not off),
		"3D physics": func(off): PhysicsServer3D.set_active(not off),
		"3D hidden": func(off): _world.visible = not off}
	var got := {}
	for round in 3:
		for part: String in parts:
			for off in [true, false]:
				parts[part].call(off)
				await _run(20)
				var began := Lean.busy()
				await _run(TURN)
				got.get_or_add(part, [[], []])[int(off)].append((Lean.busy() - began) / TURN)
	for part in got:
		var on: Array = got[part][0]; on.sort()
		var off: Array = got[part][1]; off.sort()
		print("PART %-12s on %.2f ms  off %.2f ms  saves %.2f" % [part, on[1], off[1], on[1] - off[1]])
	get_tree().quit()

func _all(kind: String) -> Array:
	return get_tree().root.find_children("*", "", true, false).filter(func(n): return n.get_script() and n.get_script().get_global_name() == kind)

func _run(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
		_world.sheets[1].hp = _me.max_hp
		_world.sheets[1].safe_until = 1e9
		if not _world.over:
			_live(get_physics_process_delta_time())
