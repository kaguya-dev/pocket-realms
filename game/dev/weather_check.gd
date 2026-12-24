extends Node
## Development only: the event of a world comes, does what it says, looks like something, and leaves no trace.
##   tools/run --headless res://dev/weather_check.tscn -- --autopilot=none --port=40400 --world=frozen
##   tools/peek ... --dir=/abs/folder also saves pictures: before, during, after

var failures := 0
var _args := {"world": "frozen", "dir": ""}

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func shot(called: String) -> void:
	if _args.dir:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_args.dir, _args.world, called])

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data.wins = 3
	Mission.wanted = {"weather": 1, "surprise": "golden", "surprise_at": 9, "helper": false}
	Net.host()
	await wait(0.5)
	Net.start_mission(0, _args.world)
	while Net.world == null or not Net.world.mission._running or not Net.world.local_player():
		await get_tree().process_frame
	await wait(2.5)
	var w: Node = Net.world
	var m: Mission = w.mission
	var info: Dictionary = Weather.all()[Weather.of_world(_args.world)]
	m.set_physics_process(false)
	var before := _light(w)
	ok(Weather.current() == "" and Weather.value("foes") == 1.0 and Weather.push(Weather.blows()) == 1.0, "clear at the start")
	await shot("1_before")
	m.weather.host_island_cleared(1)
	await wait(0.2)
	ok(Weather.current() == Weather.of_world(_args.world), "it comes after the first island")
	for what in ["heroes", "foes", "gold", "xp", "gadgets"]:
		ok(is_equal_approx(Weather.value(what), info.get(what, 1.0)), "%s: x%.2f" % [what, Weather.value(what)])
	if info.has("wind"):
		ok(Weather.push(Weather.blows()) > 1.1 and Weather.push(-Weather.blows()) < 0.9, "the wind helps one way only")
	for i in 5:
		w.spawn_enemy(m.plan.world.kinds.values()[i % m.plan.world.kinds.size()], w.local_player().global_position + Vector3(3 - i * 1.5, 0, -4))
	await wait(3.2)
	await shot("2_during")
	m.weather.host_island_cleared(2)
	ok(Weather.current() != "", "it stays for a second island")
	m.weather.host_island_cleared(3)
	ok(Weather.current() == "", "and then it is over")
	await wait(3.2)
	var after := _light(w)
	ok(before == after, "the light is back as it was")
	ok(m.weather.get_child_count() == 0, "nothing is left behind")
	await shot("3_after")
	Mission.wanted = {}
	print("WEATHER CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _light(w: Node) -> Array:
	var out := []
	for light: DirectionalLight3D in w.realm.find_children("*", "DirectionalLight3D", true, false):
		out += [snappedf(light.light_energy, 0.001), light.light_color.to_html()]
	for node: WorldEnvironment in w.realm.find_children("*", "WorldEnvironment", true, false):
		out += [snappedf(node.environment.ambient_light_energy, 0.001), node.environment.fog_density if node.environment.fog_enabled else 0.0]
	return out
