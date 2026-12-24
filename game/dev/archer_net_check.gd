extends Node
## Development only: an Archer who is a guest, over a bad line, with a real second process.
##   LIMIT=60 tools/run --headless res://dev/archer_net_check.tscn -- --autopilot=none --port=41700 [--good]

const BAD_PORT := 7
const SHOTS := 8

var failures := 0
var seen := {}               ## what this PC sees of the other one

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func until(test: Callable, limit := 20.0) -> void:
	var end := Time.get_ticks_msec() + limit * 1000
	while not test.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("archer", "Robin")
	if "--role=guest" in OS.get_cmdline_user_args():
		_guest()
		return
	Net.host()
	await wait(0.5)
	var args := ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), scene_file_path, "--", "--autopilot=none", "--port=%d" % Net.PORT, "--role=guest"]
	if "--good" in OS.get_cmdline_user_args():
		args.append("--good")
	var pid := OS.create_process(OS.get_executable_path(), args)
	await until(func(): return Net.players.size() == 2)
	Net.start_mission(0)
	await until(func(): return Net.world and Net.world.players.size() == 2)
	await wait(3.0)
	var w := Net.world
	var id: int = w.players.keys().filter(func(i): return i != 1).front()
	for e: Enemy in w.enemies.values():
		w._remove_enemy(e.id)
	w.mission.set_physics_process(false)
	var guest: Player = w.players[id]
	var foe: Enemy = w.spawn_enemy("minion", w.sheets[id].pos + Vector3(0, 0, 5.0))
	foe.hp = 9000.0
	foe.max_hp = 9000.0
	foe.set_physics_process(false)
	var tells := 0
	var golden := {}
	var had := false
	var end: float = w.now() + 40.0
	while w.now() < end and w.sheets.has(id) and not (w.tally.of(id, "perfect") >= SHOTS and seen.has("skill") and w.sheets[id].perk.has("band_again")):
		await get_tree().process_frame
		var tell := guest.get_children().any(func(n): return n is ChargeTell)
		if tell and not had:
			tells += 1
		had = tell
		for shot: Shot in w._shots.values():
			if shot._look == "dart_gold": golden[shot.get_instance_id()] = true
			if shot._look == "dart" and w._shots.size() >= 5: seen.skill = true
	ok(tells >= 5, "the host sees the guest draw (%d times)" % tells)
	ok(w.tally.of(id, "perfect") >= SHOTS * 0.75, "%d golden shots hit, %d flew, of %d let go in time" % [w.tally.of(id, "perfect"), golden.size(), SHOTS])
	ok(golden.size() > 0 and seen.has("skill"), "golden darts and the fan are seen here")
	ok(w.sheets[id].perk.has("band_again"), "the guest's dodge leaves a rubber band")
	OS.kill(pid)
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

func _guest() -> void:
	if not "--good" in OS.get_cmdline_user_args():
		var line := BadLine.new()
		add_child(line)
		line.open(Net.PORT + BAD_PORT, Net.PORT)
		Net.PORT += BAD_PORT
	Net.my_name = "Guest"
	Net.join("127.0.0.1")
	await until(func(): return Net.world and Net.world.local_player() and not Net.world.enemies.is_empty(), 40.0)
	await wait(5.0)
	var me: Player = Net.world.local_player() if Net.world else null
	if me:
		me.aim_override = Vector3(0, 0, 5)
		for i in SHOTS:
			await _draw(Charge.drawn(me.haste()) + 0.09)
		await _draw(Charge.full("bow", me.haste()) + 0.1)
		await Autopilot.tap("dodge")
	await wait(20.0)
	get_tree().quit()

func _draw(seconds: float) -> void:
	Autopilot.hold("attack", true)
	await until(func(): return Net.world.local_player().charge.time >= seconds, 4.0)
	Autopilot.hold("attack", false)
	print("[guest] let go at %.2f, golden is %.2f to %.2f" % [Net.world.local_player().charge.time, Charge.drawn(Net.world.local_player().haste()), Charge.drawn(Net.world.local_player().haste()) + 0.2])
	await wait(0.4)
