extends "res://dev/table_peek.gd"
## Development only: pictures of the Wind-Up Circus' islands, enemies, stars, presents and stopped clock.
##   tools/peek res://dev/circus_peek.tscn -- --autopilot=none --port=N --world=circus --out=/abs/dir/ --what=look|marks|close|masters|crowd|things|rules|play|boss|twist|clock|globe [--kinds=c_twins] [--moves=juggle,bounce] [--rung=3] [--pt]

func _names() -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kinds="): return Array(arg.get_slice("=", 1).split(","))
	return world.realm.plan.world.kinds.values() + Progress.rungs("circus")

func _close() -> void:
	world.hud.visible = false
	world.local_player().global_position = home + Vector3(0, 0.1, 9)
	var cam := Camera3D.new()
	cam.fov = 30.0
	world.add_child(cam)
	for kind: String in _names():
		var foe: Enemy = world.spawn_enemy(kind, home + Vector3(0, 0.1, 0))
		var tall: float = foe.look.size
		foe.set_physics_process(false)
		await wait(5.5 if tall > 1.5 else 1.2)
		foe.visual.show()
		for turn: float in [0.4, 2.6]:
			foe.visual.rotation.y = 0.0
			if tall > 1.5: foe._deep = 0.0
			cam.global_position = foe.global_position + Vector3(sin(turn), 0.42, cos(turn)) * (17.0 if tall > 1.5 else 6.0 * tall) + Vector3.UP * tall
			cam.look_at(foe.global_position + Vector3.UP * (3.0 if tall > 1.5 else 1.0 * tall))
			cam.make_current()
			await wait(0.15)
			await shot("close_%s_%d" % [kind, int(turn)])
		foe.gone = true
		world._remove_enemy(foe.id)
		await wait(0.2)

## Each star in the great ring, playing its moves.
func _masters() -> void:
	home = world.realm.plan.boss_spot
	world.local_player().global_position = home + Vector3(3, 0.1, 6)
	world.camera.snap()
	for sheet in world.sheets.values(): sheet.safe_until = INF
	for kind: String in _names().filter(func(k): return k in Progress.rungs("circus")):
		var boss: Enemy = world.spawn_enemy(kind, home)
		await wait(4.6)
		for move: String in moves if moves else boss.data.fair:
			if not boss.has_method("_do_" + move): continue
			boss.phase = 1
			boss._drop_plan()
			boss._rest = 1e6
			boss._choose_target()
			boss.call("_do_" + move)
			for n in 7:
				await wait(0.55)
				await shot("%s_%s_%d" % [kind, move, n])
				if boss._plan.is_empty(): break
			boss._drop_plan()
			await wait(0.6)
		boss.gone = true
		world._remove_enemy(boss.id)
		await wait(0.3)

## The audience from near, in three moods.
func _crowd() -> void:
	world.hud.visible = false
	var plan: LevelPlan = world.realm.plan
	var cam := Camera3D.new()
	cam.fov = 40.0
	world.add_child(cam)
	for island: Dictionary in plan.islands.filter(func(i): return i.kind in ["fight", "arena"]).slice(-2):
		var places := CircusStand.places(plan, island)
		if places.is_empty(): continue
		var at := CircusStand._spot(island, places[0])
		world.local_player().global_position = island.center + Vector3.UP * 0.1
		cam.global_position = at - LevelPlan.toward(places[0]) * 10.0 + Vector3.UP * 5.0
		cam.look_at(at + Vector3.UP * 1.0)
		cam.make_current()
		for mood: float in [0.0, 1.0, -1.0]:
			CircusStand.feel(mood)
			await wait(0.5)
			await shot("crowd_%s_%d" % [island.kind, int(mood)])

func _twist() -> void:
	for kind in ["c_clown", "c_clown", "c_poodle", "c_mime"]:
		world.spawn_enemy(kind, home + Vector3(randf_range(-4, 4), 0.1, randf_range(-4, 1)))
	for mood: float in [0.8, -0.8]:
		await wait(1.5)
		world.twist.mood = mood
		world.twist._wait = 0.0
		for i in 7:
			await wait(0.4)
			await shot("twist_%s_%d" % ["present" if mood > 0.0 else "tomato", i])

## The ride, the pet and the three small finds, from near.
func _things() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var stage := Vector3(400, 0, 0)
	var cam := Camera3D.new()
	cam.fov = 30.0
	world.add_child(cam)
	cam.make_current()
	var ride := MapRide.new("parade")
	ride.scale = Vector3.ONE
	var pet := PetLook.new("hatter")
	var list := [["ride", ride, 16.0, 1.8], ["pet", pet, 3.4, 0.45]]
	for kind: String in EggCircus.KINDS:
		list.append([kind, EggProp.new({"kind": kind, "pos": Vector3.ZERO, "yaw": 0.0, "size": 0.0}, world), 7.0, 0.7])
	for one: Array in list:
		LevelKit.new().lathe([[9.0, -0.4, Color("4f9486")], [9.0, 0.0, Color("4f9486")], [0.0, 0.0, Color("4f9486")]], 24).node(world, stage)
		world.add_child(one[1])
		one[1].position = stage
		world.local_player().global_position = stage
		for turn: float in [0.6, 2.5]:
			cam.global_position = stage + LevelPlan.toward(turn) * one[2] + Vector3.UP * one[2] * 0.45
			cam.look_at(stage + Vector3.UP * one[3])
			for i in 20:
				if one[1] is PetLook: one[1].animate(0.02)
				await get_tree().process_frame
			await shot("thing_%s_%d" % [one[0], int(turn)])
		stage.x += 40.0
