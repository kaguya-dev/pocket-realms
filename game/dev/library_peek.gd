extends "res://dev/desert_peek.gd"
## Development only: pictures of The Whispering Stacks' islands, enemies, boss, pop-up book and stopped clock.
##   tools/peek res://dev/library_peek.tscn -- --autopilot=none --port=N --world=library --out=/abs/dir --what=all|look|marks|close|play|boss|twist|clock|globe|masters|small|relative (--kind=l_blotch) [--moves=spade,roll,squares,recruit,clock,crumble,die]
## What a guest sees: --what=host headless and --what=guest in a window, both on the same --port.

## Every island as the game shows it.
func _look() -> void:
	for island in world.realm.plan.islands:
		await _stand(island.center + Vector3(0, 0.1, 1.5))
		await shot("look_%d_%s" % [island.index, island.kind])

func _stand(at: Vector3) -> void:
	world.local_player().global_position = at
	world.camera.snap()
	await wait(0.7)

## All landmarks side by side, wherever the level has put them or not.
func _marks() -> void:
	world.hud.visible = false
	var me: Player = world.local_player()
	me.visible = false
	me.set_physics_process(false)
	world.set_physics_process(false)
	var stage := Vector3(400, 0, 0)
	var cam := Camera3D.new()
	cam.fov = 34.0
	world.add_child(cam)
	cam.make_current()
	var scripts: Dictionary = world.realm.plan.world.scripts
	var dressing: LevelDressing = load(scripts.craft if LookParts.crafted and scripts.has("craft") else scripts.dressing).new(world.realm, 5)
	for id: String in world.realm.plan.world.landmarks:
		LevelKit.new().lathe([[7.0, -0.4, LibraryKit.TEAL], [7.0, 0.0, LibraryKit.TEAL], [0.0, 0.0, LibraryKit.TEAL]], 24).node(world, stage)
		dressing.call("_mark_" + id, stage)
		me.global_position = stage        # the world curves away from it
		cam.global_position = stage + LevelPlan.toward(GameCamera.YAW) * 14.0 + Vector3.UP * 9.0
		cam.look_at(stage + Vector3.UP * 2.0)
		await wait(0.4)
		await shot("mark_" + id)
		stage.x += 40.0

func _twist() -> void:
	var twist: Node = world.twist
	for i in 3:                         # they only stand there, so that nothing covers the book
		var foe: Enemy = world.spawn_enemy("l_worm", home + Vector3(i * 2 - 2, 0.1, -3.5))
		foe.set_physics_process(false)
		foe.state = Enemy.State.WALK
	await wait(1.5)
	twist._wait = 0.0
	await wait(0.1)
	for i in 4:
		await wait(0.5)
		await shot("book_%d" % i)
	world.local_player().global_position = twist._spot + Vector3(1.4, 0.1, 1.6)
	for i in 6:
		await wait(0.3)
		await shot("open_%d" % i)
	world.local_player().global_position = twist._spot - twist._way() * 5.0 + Vector3.UP * 0.1
	await wait(0.5)
	world.local_player().global_position = twist._spot - twist._way() * LibraryPopup.TAB + Vector3.UP * 0.1
	for i in 9:
		await wait(0.3)
		await shot("shut_%d" % i)

func _host() -> void:
	for sheet in world.sheets.values(): sheet.safe_until = INF
	for kind in world.realm.plan.world.kinds.values():
		world.spawn_enemy(kind, home + Vector3(randf_range(-6, 6), 0.1, -4))
	await wait(6.0)
	for foe in world.enemies.values(): world.host_strike(foe, 1e6, 1, Vector3.ZERO)
	await wait(1.5)
	var boss = world.spawn_enemy(world.realm.plan.world.boss, home)
	await wait(4.2)
	for move in ["roll", "squares", "clock"]:
		boss.phase = 1
		boss._drop_plan()
		boss._rest = 1e6
		boss._choose_target()
		boss.call("_do_" + move)
		await wait(6.0)
	boss._drop_plan()
	boss._safe = false
	boss.phase = 2
	boss.host_damage(1e6, Vector3.ZERO)
	await wait(6.5)

## Everything but the boss, in one turn of the queue.
func _all() -> void:
	await _look()
	world.local_player().global_position = home + Vector3(0, 0.1, 5)
	world.camera.snap()
	await wait(0.4)
	await _twist()
	for foe in world.enemies.values(): world._remove_enemy(foe.id)
	world.twist._wait = 1e6
	world.local_player().global_position = home + Vector3(0, 0.1, 5)
	await _play()
	world.local_player().visible = true
	await _close()
	world.camera.make_current()
	await _marks()

## The four masters from the front, then through the game's own camera.
func _masters() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var cam := Camera3D.new()
	cam.fov = 30.0
	world.add_child(cam)
	for kind in ["l_keeper", "l_blotch", "l_foldington", "l_overdue"]:
		var foe: Enemy = world.spawn_enemy(kind, home + Vector3(0, 0.1, 0))
		foe.set_physics_process(false)
		await wait(3.0)
		foe.visual.show()
		foe.visual.position = Vector3.ZERO
		foe.visual.rotation.y = 0.0
		var count := 0
		for part: MeshInstance3D in foe.visual.find_children("*", "MeshInstance3D", true, false):
			if part.mesh and part.is_visible_in_tree(): count += part.mesh.get_faces().size() / 3
		print("TRIANGLES %s %d" % [kind, count])
		cam.global_position = foe.global_position + Vector3(sin(0.45), 0.55, cos(0.45)) * 15.0
		cam.look_at(foe.global_position + Vector3.UP * 3.3)
		cam.make_current()
		await wait(0.2)
		await shot("master_%s" % kind)
		foe.visual.rotation.y = GameCamera.YAW
		world.camera.make_current()
		world.local_player().global_position = home + LevelPlan.toward(GameCamera.YAW) * 2.0 + Vector3.UP * 0.1
		world.camera.snap()
		await wait(0.4)
		await shot("master_game_%s" % kind)
		foe.gone = true
		world._remove_enemy(foe.id)
		await wait(0.2)

## The flying books, the paper stars and the clock, from near.
func _small() -> void:
	world.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 40.0
	world.add_child(cam)
	cam.make_current()
	for i in 2:
		var book: Node3D = world.realm.sky._butterflies[i][0]
		for k in 2:
			cam.global_position = book.global_position + Vector3(0.6, 1.1, 1.6)
			cam.look_at(book.global_position)
			await wait(0.3)
			await shot("fly_%d_%d" % [i, k])
	await _clock()

## One relative of the Keeper (--kind) doing its --moves, half a second between pictures, and how it falls.
func _relative() -> void:
	var boss = world.spawn_enemy(kind_of_boss, home)
	world.mission.state.boss = boss.id
	await wait(4.0)
	for move in moves:
		boss.phase = 1
		boss._drop_plan()
		boss._rest = 1e6
		boss._choose_target()
		await wait(0.5)
		boss.call("_do_" + move)
		var n := 0
		while not boss._plan.is_empty() and n < 9:
			await wait(0.5)
			await shot("boss_%s_%d" % [move, n])
			n += 1
		boss._drop_plan()
		await wait(0.8)
	boss.phase = 2
	boss._safe = false
	boss.host_damage(1e6, Vector3.ZERO)
	for i in 6:
		await wait(0.7)
		await shot("boss_die_%d" % i)

## The stopped clock from so near that no neighbour stands between.
func _clock() -> void:
	var node: Node3D = world.realm.find_child("StoppedClock", true, false)
	world.hud.visible = false
	world.local_player().visible = false
	world.local_player().global_position = node.global_position + LevelPlan.toward(GameCamera.YAW) * 1.6 + Vector3.UP * 0.1
	var cam := Camera3D.new()
	cam.fov = 60.0
	world.add_child(cam)
	cam.global_position = node.global_position + node.global_basis.z * 1.05 + Vector3.UP * 0.75
	cam.look_at(node.global_position + Vector3.UP * 0.4)
	cam.make_current()
	await wait(0.6)
	await shot("clock_near")
