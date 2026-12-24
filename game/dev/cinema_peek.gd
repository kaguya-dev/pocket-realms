extends Node
## Development only: a short film in a mission: bars, a card, a line, skipping, and the game's camera back afterwards.
##   tools/peek res://dev/cinema_peek.tscn -- --autopilot=none --port=40100 --dir=/abs/folder

var failures := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func shot(called: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--dir=") + "/" + called + ".png")

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await wait(0.8)
	Net.start_mission(0)
	while Net.world == null or not Net.world.local_player():
		await get_tree().process_frame
	await wait(2.0)
	var world: Node = Net.world
	var at: Vector3 = world.local_player().global_position
	var came := [0]
	Engine.time_scale = 0.25            # films keep their own time
	var film := Cinema.play(world, [
		{"from": [at + Vector3(6, 5, 9), at + Vector3.UP, 40.0], "to": [at + Vector3(2.5, 2, 5), at + Vector3.UP * 1.4, 32.0], "time": 1.4, "card": ["The Grand Winder", "He never stops"]},
		{"time": 1.4, "say": ["Tic", "Oh. You're back."], "do": func(): came[0] += 1}])
	var started := Time.get_ticks_msec()
	film.done.connect(func(skipped): came.append(skipped))
	await wait(1.0)
	await shot("card")
	await wait(1.2)
	await shot("line")
	while came.size() < 2 and Time.get_ticks_msec() - started < 8000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	var took := Time.get_ticks_msec() - started
	ok(came == [1, false] and took > 2300 and took < 4500, "a film plays through in its own time (%d ms)" % took)
	ok(get_viewport().get_camera_3d() == world.camera and not Cinema.is_on(), "the game has its camera back")
	film = Cinema.play(world, [{"time": 30.0}])
	film.done.connect(func(skipped): came.append(skipped))
	await wait(0.9)
	var press := InputEventAction.new()
	press.action = "attack"
	press.pressed = true
	Input.parse_input_event(press)
	await wait(0.3)
	ok(came.size() == 3 and came[2] == true, "a press skips it")
	await wait(0.6)
	ok(not is_instance_valid(film), "and nothing is left behind")
	print("CINEMA %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(failures)
