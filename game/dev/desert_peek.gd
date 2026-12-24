extends "res://dev/haunted_peek.gd"
## Development only: pictures of Sandbox Desert's enemies, its boss, its geysers and its stopped clock.
##   tools/peek res://dev/desert_peek.tscn -- --autopilot=none --port=N --world=desert --out=/abs/dir --what=close|play|blossom|boss|twist|clock|globe [--moves=spade,clods,burrow,storm,glare,towers,crumble,die]
## What a guest sees: --what=host headless and --what=guest in a window, both on the same --port.

const PHASES := {"spade": 1, "burrow": 1, "storm": 1, "glare": 1, "towers": 1, "clods": 0, "crumble": 2}

func _boss() -> void:
	var boss = world.spawn_enemy(world.realm.plan.world.boss, home)
	world.mission.state.boss = boss.id
	for i in 4 if moves.is_empty() else 0:
		await wait(0.65)
		await shot("boss_arrive_%d" % i)
	await wait(1.5 if moves.is_empty() else 4.0)
	for move in moves if moves else ["spade", "clods", "burrow"]:
		if move == "die":
			break
		boss.phase = PHASES.get(move, 1)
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
	if moves and not "die" in moves:
		return
	boss.phase = 0
	boss._safe = false
	boss.host_damage(1e6, Vector3.ZERO)
	await wait(0.7)
	await shot("boss_phase")
	await wait(2.0)
	boss.phase = 2
	boss._safe = false
	boss.host_damage(1e6, Vector3.ZERO)
	for i in 10:
		await wait(0.55)
		await shot("boss_die_%d" % i)

func _twist() -> void:
	for kind in ["d_crab", "d_crab", "d_snake", "d_camel"]:
		world.spawn_enemy(kind, home + Vector3(randf_range(-4, 4), 0.1, randf_range(-4, 1)))
	await wait(1.5)
	world.twist._wait = 0.0
	for i in 9:
		await wait(0.4)
		await shot("twist_%d" % i)

## The other shot of the Pricklepot: the turn after its burrs, too late for `play`.
func _blossom() -> void:
	var foe: Enemy = world.spawn_enemy("d_cactus", home + Vector3(0, 0.1, -2))
	foe._lob_next = true
	for i in 6:
		await wait(0.6)
		await shot("blossom_%d" % i)

func _clock() -> void:
	var node: Node3D = world.realm.find_child("StoppedClock", true, false)
	world.local_player().global_position = node.global_position + LevelPlan.toward(GameCamera.YAW) * 1.6 + Vector3.UP * 0.1
	world.camera.snap()
	await wait(1.0)
	await shot("clock")
	world.local_player().visible = false
	var cam := Camera3D.new()
	cam.fov = 45.0
	world.add_child(cam)
	cam.global_position = node.global_position + Vector3(sin(GameCamera.YAW), 0.9, cos(GameCamera.YAW)) * 2.0
	cam.look_at(node.global_position + Vector3.UP * 0.4)
	cam.make_current()
	await wait(0.2)
	await shot("clock_near")

## The button on the lobby's shelf, waiting and picked, three times as big.
func _globe() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	for i in 2:
		var button := LobbyGlobeButton.new(Autopilot.world_id if Autopilot.world_id else "desert")
		button.chosen = i == 1
		button.size = Vector2(110, 140)
		button.position = Vector2(250 + i * 400, 140)
		button.scale = Vector2.ONE * 3.0
		layer.add_child(button)
	await wait(0.6)
	await shot("globe")

func _host() -> void:
	for sheet in world.sheets.values(): sheet.safe_until = INF
	for kind in world.realm.plan.world.kinds.values():
		world.spawn_enemy(kind, home + Vector3(randf_range(-6, 6), 0.1, -4))
	await wait(6.0)
	for foe in world.enemies.values(): world.host_strike(foe, 1e6, 1, Vector3.ZERO)
	await wait(1.5)
	var boss = world.spawn_enemy(world.realm.plan.world.boss, home)
	await wait(4.2)
	for move in ["burrow", "glare", "crumble"]:
		boss.phase = 1
		boss._drop_plan()
		boss._rest = 1e6
		boss._choose_target()
		boss.call("_do_" + move)
		await wait(5.5)
	boss._drop_plan()
	boss._safe = false
	boss.phase = 2
	boss.host_damage(1e6, Vector3.ZERO)
	await wait(6.5)
