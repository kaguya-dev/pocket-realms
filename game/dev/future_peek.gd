extends Node
## Development only: pictures of everything that fights in Neon Skyworks.
##   tools/peek res://dev/future_peek.tscn -- --autopilot=none --port=N --world=future --out=/abs/dir --part=close
## Parts: close (portraits), fight (each foe attacking), pads, crowd (what twelve foes cost
## to draw), end, boss0, boss1, boss2 (its phases;
## add --from=3 to skip the first three moves).

class Quiet extends Mission:
	func host_start() -> void: pass
	func _process(_delta: float) -> void: pass
	func _physics_process(_delta: float) -> void: pass
	func host_enemy_died(_enemy: Enemy) -> void: pass

var world: Node
var _out := ""
var _from := 0

func _ready() -> void:
	var part := "close"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): _out = arg.get_slice("=", 1)
		if arg.begins_with("--from="): _from = int(arg.get_slice("=", 1))
		if arg.begins_with("--part="): part = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await wait(0.4)
	Net.mission = {"seed": 3, "difficulty": 0, "world": "future"}
	Net.phase = "mission"
	Net._enter_phase()
	while Net.world == null:
		await get_tree().process_frame
	world = Net.world
	world.mission._running = false
	world.mission.queue_free()
	world.mission = Quiet.new()
	world.add_child(world.mission)
	await wait(2.0)
	world.sheets[1].safe_until = INF
	var plan: LevelPlan = world.realm.plan
	var arena: Vector3 = plan.islands[plan.arena].center
	match part:
		"close": await _close(plan.islands[1].center)
		"fight": await _fight(arena)
		"pads": await _pads()
		"crowd": await _crowd(arena)
		"end":
			var boss := await _boss(arena, 2)
			world.host_strike(boss, 1e6, 1, Vector3.ZERO)
			for i in 6:
				await wait(0.7)
				await shot("end_%d" % i)
		_: await _phase(arena, int(part.right(1)))
	get_tree().quit()

func _put(at: Vector3) -> void:
	world.local_player().global_position = at + Vector3.UP * 0.1
	world.local_player().velocity = Vector3.ZERO
	world.camera.snap()
	world.camera._still = 0.0

func _close(at: Vector3) -> void:
	_put(at + Vector3(0, 0, 6))
	await wait(0.5)
	world.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 32
	world.add_child(cam)
	for kind: String in ["f_bot", "f_scoot", "f_drone", "f_fork", "f_boss"]:
		var big := 2.6 if kind == "f_boss" else 1.0
		var foe: Enemy = world.spawn_enemy(kind, at)
		foe.set_physics_process(false)
		await wait(2.2 if big > 1.0 else 1.0)
		for view in [["front", 0.55], ["side", 1.7], ["back", 3.7]]:
			foe.visual.rotation.y = 0.0
			cam.global_position = at + Vector3(sin(view[1]), 0.45, cos(view[1])) * 7.0 * big + Vector3.UP * big
			cam.look_at(at + Vector3.UP * 1.05 * big)
			cam.make_current()
			await wait(0.15)
			await shot("close_%s_%s" % [kind, view[0]])
		world._remove_enemy(foe.id)
		await wait(0.2)

func _fight(at: Vector3) -> void:
	for kind: String in ["f_fork", "f_bot", "f_scoot", "f_drone"].slice(_from):
		_put(at)
		for i in (3 if kind != "f_fork" else 1):
			world.spawn_enemy(kind, at + Vector3(6.5, 0.1, 0).rotated(Vector3.UP, 2.6 + i * 1.1))
		var foe: Enemy = world.enemies.values().front()
		var end := Time.get_ticks_msec() + 9000
		var n := 0
		var last := Enemy.State.IDLE
		while Time.get_ticks_msec() < end and n < 6:
			await get_tree().process_frame
			if foe.state != last:
				last = foe.state
				if last != Enemy.State.WALK and last != Enemy.State.IDLE:
					await wait({Enemy.State.WINDUP: 0.4, Enemy.State.ATTACK: 0.06}.get(last, 0.3))
					await shot("fight_%s_%d_%s" % [kind, n, Enemy.State.keys()[last]])
					n += 1
		for other in world.enemies.values():
			world.host_strike(other, 1e6, 1, Vector3.ZERO)
		await wait(0.4)
		await shot("fight_%s_dead" % kind)
		await wait(1.6)

func _crowd(at: Vector3) -> void:
	_put(at)
	await wait(0.8)
	for kinds: Array in [[], ["minion", "rogue", "mage", "warrior"], ["f_bot", "f_scoot", "f_drone", "f_fork"]]:
		if kinds:
			for i in 12:
				var foe: Enemy = world.spawn_enemy(kinds[i % 4], at + Vector3(4.5, 0.1, 0).rotated(Vector3.UP, i * TAU / 12))
				foe.set_physics_process(false)
		await wait(1.5)
		print("crowd ", kinds, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		await shot("crowd_%s" % (kinds[0] if kinds else "none"))
		for foe in world.enemies.values():
			world._remove_enemy(foe.id)

func _pads() -> void:
	var n := 0
	for pad in world.twist._pads:
		print("pad ", pad.position)
		if n < 4:
			_put(pad.position + Vector3(3, 0, 0))
			await wait(0.5)
			await shot("pad_%d" % n)
			n += 1
	_put(world.twist._pads[0].position)
	Input.action_press("move_down")
	await wait(0.35)
	print("speed on a pad: ", world.local_player().velocity.length(), " of ", world.local_player().SPEED)
	await shot("pad_run")
	Input.action_release("move_down")
	await wait(2.8)
	print("speed bonus afterwards: ", world.twist._given)

func _boss(at: Vector3, phase: int) -> Enemy:
	_put(at + Vector3(0, 0, 7).rotated(Vector3.UP, GameCamera.YAW))
	var boss: Enemy = world.spawn_enemy("f_boss", at)
	world.mission.state.boss = boss.id
	await wait(1.1)
	if phase == 0:
		await shot("boss_arrives")
	while boss.phase < phase or boss._safe:
		await wait(0.1)
		if not boss._safe and boss.phase < phase:
			world.host_strike(boss, 1e6, 1, Vector3.ZERO)
			await wait(0.5)
			await shot("boss_phase%d" % boss.phase)
	return boss

func _phase(at: Vector3, phase: int) -> void:
	var boss := await _boss(at, phase)
	boss._next = _from
	var seen := {}
	var end := Time.get_ticks_msec() + 34000
	var n := 0
	while Time.get_ticks_msec() < end and boss._next <= boss.MOVES[phase].size() and boss.phase == phase:
		await wait(0.62)
		var move: String = boss.MOVES[phase][clampi(boss._next - 1, 0, boss.MOVES[phase].size() - 1)]
		seen[move] = seen.get(move, 0) + 1
		if seen[move] <= 7:
			await shot("boss%d_%d_%02d_%s" % [phase, _from, n, move])
			n += 1

func shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file + ".png"))

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
