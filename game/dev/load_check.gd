extends Node
## Development only: how long a mission takes to load, from the start in the lobby to the opening of the iris, and how
## much stands on its islands. Compare only runs from the same PC, one after another.
##   LIMIT=170 tools/peek res://dev/load_check.tscn -- --autopilot=none --port=N --worlds=forest,desert --hard=1,2,4

const SEEDS := [11, 4182, 777]

func _arg(name_: String, normal: String) -> PackedStringArray:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name_): return arg.get_slice("=", 1).split(",")
	return normal.split(",")

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await get_tree().create_timer(2.0).timeout
	for w in _arg("worlds", "forest"):
		for hard in _arg("hard", "1"):
			var took := []
			var built := []
			for the_seed: int in [5] + SEEDS:      # the first fills the caches
				var began := Time.get_ticks_msec()
				Net.mission = Profile.progress.plan_mission(int(hard), w, "", 1.0)
				Net.mission.seed = the_seed
				Net.phase = "mission"
				Net._enter_phase()
				while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
				var world: Node = Net.world
				while not world.get_children().any(func(n): return n is GlobeIris and n._opening >= 0.0): await get_tree().process_frame
				took.append(Time.get_ticks_msec() - began)
				var plan: LevelPlan = world.realm.plan
				if the_seed == SEEDS[0]:
					var fights: Array = plan.islands.filter(func(i): return i.kind == "fight")
					var mean := func(what: Array): return snappedf(fights.reduce(func(sum, i): return sum + what.reduce(func(s, k): return s + i[k].size(), 0), 0.0) / fights.size(), 0.1)
					print("STANDS %s %s: %d islands, a fight island has %s trees, %s bushes, %s other things; %d nodes in the realm" % [w, hard, plan.islands.size(), mean.call(["trees"]), mean.call(["bushes"]), mean.call(["rocks", "fences", "lamps", "pinwheels"]), world.realm.find_children("*", "Node", true, false).size()])
				var worst := []      # frames while the last islands are dressed
				world.realm.dressed.connect(func(_from): worst.append(roundi(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)))
				var dress := []
				var until := Time.get_ticks_msec() + 5000
				var last := Time.get_ticks_usec()
				while Time.get_ticks_msec() < until:
					await get_tree().process_frame
					dress.append((Time.get_ticks_usec() - last) / 1000)
					last = Time.get_ticks_usec()
				dress.sort()
				print("AFTER %s %s: %d islands followed, slowest frames %s ms, middle %d ms" % [w, hard, worst.size(), dress.slice(-6), dress[dress.size() / 2]])
				Net.phase = "lobby"
				Net._enter_phase()
				while Net.world != null: await get_tree().process_frame
				await get_tree().create_timer(1.5).timeout
				var realm := Realm.new()
				add_child(realm)
				began = Time.get_ticks_msec()
				if realm.get_method_list().any(func(m): return m.name == "build" and m.args.size() > 3):
					realm.callv("build", [the_seed, false, w, int(Net.mission.fights), Balance.WIDE[int(hard)]])
				else:
					realm.build(the_seed, false, w)
				built.append(Time.get_ticks_msec() - began)
				realm.free()
				await get_tree().process_frame
			print("LOAD %s %s: whole %s ms, the islands alone %s ms" % [w, hard, took.slice(1), built.slice(1)])
	get_tree().quit()
