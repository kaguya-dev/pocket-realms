extends "res://dev/desert_peek.gd"
## Development only: pictures of Dicey Heights' islands, enemies, boss, giant die and stopped clock.
##   tools/peek res://dev/table_peek.tscn -- --autopilot=none --port=N --world=table --out=/abs/dir --what=look|marks|close|play|boss|twist|clock|globe [--moves=spade,roll,squares,recruit,clock,crumble,die]
## What a guest sees: --what=host headless and --what=guest in a window, both on the same --port.

func _ready() -> void:
	if "--old" in OS.get_cmdline_user_args(): LookParts.crafted = false
	if "--pt" in OS.get_cmdline_user_args(): TranslationServer.set_locale("pt_BR")
	await super()

## For the sheet: every island, every landmark, everybody from near.
func _sheet() -> void:
	await _look()
	var hud: bool = world.hud.visible
	await _close()
	world.hud.visible = hud
	await _marks()

## The four masters as they really stand, walk and hit, from near.
func _masters() -> void:
	world.hud.visible = false
	home = world.realm.plan.boss_spot
	world.local_player().global_position = home + Vector3(0, 0.1, 6)
	var cam := Camera3D.new()
	cam.fov = 34.0
	world.add_child(cam)
	for kind: String in ["t_baron", "t_domino", "t_shuffle", "t_dragon"]:
		var boss: Enemy = world.spawn_enemy(kind, home)
		for i in 4:
			await wait(6.5 if i == 0 else 1.6)
			cam.global_position = boss.global_position + Vector3(sin(boss.visual.global_rotation.y + 0.45), 0.42, cos(boss.visual.global_rotation.y + 0.45)) * 13.0 + Vector3.UP * 2.0
			cam.look_at(boss.global_position + Vector3.UP * 2.6)
			cam.make_current()
			await wait(0.1)
			await shot("master_%s_%d" % [kind, i])
		boss.gone = true
		world._remove_enemy(boss.id)
		await wait(0.3)

## Squares that turn over and a stroke of wet paint, as the game shows them.
func _floor() -> void:
	world.hud.visible = false
	var middle: Vector3 = world.realm.plan.boss_spot
	await _stand(middle + Vector3(0, 0.1, 3))
	var spots := []
	for x in 3:
		for z in 3:
			if (x + z) % 2 == 0: spots.append(TableFlip.square_at(middle, middle + Vector3(x - 1, 0, z - 1) * TableFlip.SIZE))
	var flip := TableFlip.new(spots.map(func(s): return Vector3(s.x, middle.y, s.z)), 1.0)
	world.add_child(flip)
	for k in 3:
		var stroke := TablePaint.new(9.0, 1.9, 0.1, 9.0, 0.0, k)
		world.add_child(stroke)
		stroke.global_position = Vector3(middle.x, middle.y, middle.z) + Vector3(-10.5 + k * 1.2, 0, -5.0 + k * 3.4)
		stroke.rotation.y = 0.9
	for i in 14:
		await wait(0.05 if i else 0.3)
		await shot("floor_%d" % i)

## Everybody by themselves, from near, in front and behind.
func _close() -> void:
	world.hud.visible = false
	world.local_player().global_position = home + Vector3(0, 0.1, 9)
	var cam := Camera3D.new()
	cam.fov = 30.0
	world.add_child(cam)
	for kind: String in world.realm.plan.world.kinds.values() + ["t_baron", "t_domino", "t_shuffle", "t_dragon"]:
		var foe: Enemy = world.spawn_enemy(kind, home + Vector3(0, 0.1, 0))
		var tall: float = foe.look.size
		foe.set_physics_process(false)
		await wait(5.5 if tall > 1.5 else 1.2)
		foe.visual.show()
		if tall > 1.5: foe.visual.position = Vector3.ZERO
		var far := 17.0 if tall > 1.5 else 6.0 * tall
		for turn: float in ([0.4, 0.4, 2.6] if tall > 1.5 else [0.4, 2.6]):      # a boss needs a moment to come down
			foe.visual.rotation.y = 0.0
			if tall > 1.5:
				for tween in get_tree().get_processed_tweens(): tween.kill()      # Baron and Dominic hang in the air until their fight begins
				foe.visual.position = Vector3.ZERO
				if "_deep" in foe: foe._deep = 0.0
			cam.global_position = foe.global_position + Vector3(sin(turn), 0.42, cos(turn)) * far + Vector3.UP * tall
			cam.look_at(foe.global_position + Vector3.UP * (3.2 if tall > 1.5 else 1.0 * tall))
			cam.make_current()
			await wait(0.15)
			await shot("close_%s_%d" % [kind, int(turn)])
		foe.gone = true
		world._remove_enemy(foe.id)
		await wait(0.2)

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
	var dressing: LevelDressing = LevelDressing.of(world.realm.plan.world).new(world.realm, 5)
	for id: String in world.realm.plan.world.landmarks:
		LevelKit.new().lathe([[7.0, -0.4, TableKit.FELT], [7.0, 0.0, TableKit.FELT], [0.0, 0.0, TableKit.FELT]], 24).node(world, stage)
		dressing.call("_mark_" + id, stage)
		me.global_position = stage        # the world curves away from it
		cam.global_position = stage + LevelPlan.toward(GameCamera.YAW) * 14.0 + Vector3.UP * 9.0
		cam.look_at(stage + Vector3.UP * 2.0)
		await wait(0.4)
		await shot("mark_" + id)
		stage.x += 40.0

func _twist() -> void:
	for kind in ["t_pawn", "t_pawn", "t_card", "t_book"]:
		world.spawn_enemy(kind, home + Vector3(randf_range(-4, 4), 0.1, randf_range(-4, 1)))
	await wait(1.5)
	world.twist._wait = 0.0
	await wait(0.3)
	world.twist._number = 2
	for i in 5:
		await wait(0.45)
		await shot("die_%d" % i)
	world.local_player().global_position = world.twist._spots[0] + Vector3(1.2, 0.1, 0.4) if world.twist._spots else home
	for i in 3:
		await wait(0.35)
		await shot("kick_%d" % i)
	world.local_player().global_position = home + Vector3(0, 0.1, 5)
	world.twist._number = 2
	world.twist._due = 0.0
	for i in 7:
		await wait(0.35)
		await shot("flip_%d" % i)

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
