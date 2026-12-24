extends Node
## Development only: a guest behind a slow connection has close calls. Two processes and tools/sim/slow_line.py:
##   slow_line.py P+50 P 30 &   roll_net_check.tscn -- --autopilot= --port=P --role=host &   the same with --port=P+50 --role=guest
## The host puts warnings under the guest, who rolls when their own screen says it is time.

const TRIES := [[0.2, true], [0.2, true], [0.23, true], [0.45, false], [0.6, false], [0.2, true]]      ## seconds left on the guest's screen, close call?
var _role := ""
var _calls := 0

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="): _role = arg.get_slice("=", 1)
	Profile.data = Profile.fresh("guard")
	if _role == "host": await _host()
	else: await _guest()
	get_tree().quit()

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _host() -> void:
	Net.host()
	while Net.players.size() < 2: await wait(0.1)
	await wait(1.0)
	Net.start_mission(0)
	while Net.world == null: await wait(0.1)
	var w := Net.world
	await wait(4.0)
	w.mission.set_physics_process(false)
	w.mission.set_process(false)
	for e: Enemy in w.enemies.values(): w._remove_enemy(e.id)
	var id: int = Net.players.keys().filter(func(k): return k != 1)[0]
	var s: Dictionary = w.sheets[id]
	var bad := 0
	for one in TRIES:
		await wait(2.6)
		s.hp = s.stats.max_hp
		s.perk.close_call = 0.0
		var spot: Vector3 = s.pos
		Net.world_event.rpc("foe_mark", [0, "circle", spot, 0.0, 1.6, 0.0, 1.0])
		await wait(1.0)
		w.host_hurt_area(spot, 1.6, 10.0, 0.0)
		await wait(0.35)
		var had: bool = s.perk.close_call > 0.0
		var good: bool = had == one[1] and s.hp == s.stats.max_hp
		bad += int(not good)
		print("%s  rolling with %.2f s left: %s, %d hp lost, %d ms there and back" % ["PASS" if good else "FAIL", one[0], "close call" if had else "no close call", s.stats.max_hp - s.hp, w.close_calls.late(id) * 1000.0])
	print("ROLL NET CHECK %s" % ("PASS" if bad == 0 else "FAIL"))

func _guest() -> void:
	await wait(1.0)
	Net.join("127.0.0.1")
	while Net.world == null or Net.world.local_player() == null: await wait(0.1)
	var home: Vector3 = Net.world.realm.plan.islands[0].center + Vector3.UP * 0.2
	for one in TRIES:
		Net.world.local_player().global_position = home      # in the open again
		var mark: FoeMark = null
		while mark == null:
			await get_tree().physics_frame
			for m: FoeMark in get_tree().get_nodes_in_group("foe_marks"):
				if m.left() > 0.0: mark = m
		while is_instance_valid(mark) and mark.left() > one[0]: await get_tree().physics_frame
		Input.action_press("dodge")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("dodge")
		await wait(1.0)
	await wait(2.0)
