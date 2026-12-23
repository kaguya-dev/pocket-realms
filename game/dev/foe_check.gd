extends Node
## Development only: a headless check of enemies and boss, on its own round floor far from the
## level. tools/run --headless res://dev/foe_check.tscn -- --autopilot=
## (left empty: a throwaway profile, but no 55 second limit, because time runs fast here)

const CENTER := Vector3(500, 0, 0)
const RADIUS := 14.0
const RUN := 6.8

var world: Node
var failures := 0
var _walk := Callable()     ## where the test player goes next: func(delta) -> Vector3
var _time := 0.0

## A mission that never ends by itself.
class Quiet extends Mission:
	func host_start() -> void: pass
	func _process(_delta: float) -> void: pass
	func _physics_process(_delta: float) -> void: pass
	func host_enemy_died(_enemy: Enemy) -> void: pass

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await get_tree().create_timer(0.3).timeout
	Net.start_mission(0)
	await get_tree().create_timer(0.5).timeout
	world = Net.world
	world.mission = Quiet.new()
	world.add_child(world.mission)
	_build_floor()
	Engine.time_scale = 10.0
	Engine.max_fps = 0
	Engine.max_physics_steps_per_frame = 30
	for kind: String in world.realm.plan.world.kinds.values():
		await _hits_a_standing_player(kind)
		await _misses_a_moving_player(kind)
	await _nobody_falls()
	await _boss()
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

func check(ok: bool, what: String) -> void:
	print("%s  %s   [%d s played]" % ["PASS" if ok else "FAIL", what, _time])
	failures += int(not ok)

func _build_floor() -> void:
	for spot in [[CENTER + Vector3.DOWN, RADIUS, 2.0], [CENTER + Vector3(6, 2, 3), 0.5, 4.0], [CENTER + Vector3(-5, 2, -5), 0.5, 4.0]]:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var tub := CylinderMesh.new()
		tub.top_radius = spot[1]
		tub.bottom_radius = spot[1]
		tub.height = spot[2]
		shape.shape = tub.create_convex_shape()
		body.add_child(shape)
		body.position = spot[0]
		world.add_child(body)

func _physics_process(delta: float) -> void:
	_time += delta
	if world and _walk.is_valid():
		me().global_position += _walk.call(delta)

func me() -> Player: return world.local_player()
func sheet() -> Dictionary: return world.sheets[1]

func until(condition: Callable, limit: float) -> bool:
	var end := _time + limit
	while _time < end:
		if condition.call():
			return true
		await get_tree().physics_frame
	return false

func _reset(at := CENTER) -> void:
	_walk = Callable()
	for enemy in world.enemies.values():
		enemy.gone = true
	me().global_position = at + Vector3.UP * 0.1
	me().velocity = Vector3.ZERO
	await until(func(): return world.enemies.is_empty() and get_tree().get_nodes_in_group("foe_things").is_empty() and world._shots.is_empty(), 6.0)
	sheet().merge({"hp": sheet().stats.max_hp, "down": false, "safe_until": 0.0}, true)
	await until(func(): return false, 0.3)

func _hits_a_standing_player(kind: String) -> void:
	await _reset()
	world.spawn_enemy(kind, CENTER + Vector3(7, 0, 0))
	check(await until(func(): return sheet().hp < sheet().stats.max_hp, 15.0), "%s hurts a player who stands still" % kind)

## Runs out of marks and sidesteps bolts at normal speed, without ever rolling.
func _misses_a_moving_player(kind: String) -> void:
	await _reset()
	world.spawn_enemy(kind, CENTER + Vector3(7, 0, 0))
	var attacks := [0]
	var seen := {}
	_walk = func(delta: float):
		for node in get_tree().get_nodes_in_group("foe_things"):
			if not seen.has(node.get_instance_id()):
				seen[node.get_instance_id()] = true
				attacks[0] += 1
		var step := _evade() * RUN * delta
		var out := (me().global_position + step - CENTER) * Vector3(1, 0, 1)
		return step if out.length() < RADIUS - 1.5 else -out.normalized() * RUN * delta
	await until(func(): return attacks[0] >= 3, 30.0)
	await until(func(): return false, 2.0)
	check(attacks[0] >= 3 and sheet().hp >= sheet().stats.max_hp, "%s misses a player who leaves (%d marks, %d hp lost)" % [kind, attacks[0], sheet().stats.max_hp - sheet().hp])

func _evade() -> Vector3:
	var at := me().global_position
	for shot in world._shots.values():
		var to: Vector3 = (at - shot.global_position) * Vector3(1, 0, 1)
		if to.length() < 6.0 and shot._lob == 0.0 and to.dot(shot._dir) > 0.0:
			var side: Vector3 = shot._dir.cross(Vector3.UP)
			return side * (1.0 if side.dot(to) >= 0.0 else -1.0)
	for node in get_tree().get_nodes_in_group("foe_things"):
		if not node is FoeMark or node._done:
			continue
		var local: Vector3 = node.global_transform.affine_inverse() * at
		if node._shape == "circle" and local.length() < node._a + 0.6:
			return (local * Vector3(1, 0, 1) + Vector3(0.01, 0, 0)).normalized()
		if node._shape == "fan" and local.length() < node._a + 0.6:
			return (node.global_basis * local * Vector3(1, 0, 1)).normalized()
		if node._shape == "lane" and absf(local.x) < node._b * 0.5 + 0.8 and local.z > -1.0:
			return node.global_basis.x.normalized() * (1.0 if local.x >= 0.0 else -1.0)
	return Vector3.ZERO

func _nobody_falls() -> void:
	await _reset()
	sheet().safe_until = INF
	for i in 12:
		world.spawn_enemy(world.realm.plan.world.kinds.values()[i % 4], CENTER + Vector3(5, 0, 0).rotated(Vector3.UP, i * TAU / 12))
	var angle := [0.0]
	_walk = func(delta: float):
		angle[0] += delta * RUN / 12.5
		return CENTER + Vector3(sin(angle[0]), 0, cos(angle[0])) * 12.5 * Vector3(1, 0, 1) - me().global_position * Vector3(1, 0, 1)
	var stacked := [0]
	await until(func():
		for a in world.enemies.values():
			for b in world.enemies.values():
				stacked[0] += int(a.id < b.id and a.global_position.distance_to(b.global_position) < 0.5)
		return false, 25.0)
	var standing: Array = world.enemies.values().filter(func(e): return e.global_position.y > -0.5 and not e.is_dead())
	# A rare slip is fine: the mission counts a fallen toy as beaten.
	check(standing.size() >= 11, "12 enemies chase along the edge, %d still on the island" % standing.size())
	check(stacked[0] < 60, "they don't stack (%d overlaps)" % stacked[0])

func _boss() -> void:
	await _reset(CENTER + Vector3(0, 0, 8))
	sheet().safe_until = INF
	var boss = world.spawn_enemy(world.realm.plan.world.boss, CENTER)
	world.host_strike(boss, 500.0, 1, Vector3.ZERO)
	check(boss.hp == boss.max_hp, "boss can't be hurt while he arrives")
	var moves := {}
	var farthest := [0.0]
	var angle := [0.0]
	_walk = func(delta: float):
		angle[0] += delta * 0.5
		farthest[0] = maxf(farthest[0], ((boss.global_position - CENTER) * Vector3(1, 0, 1)).length())
		return CENTER + Vector3(sin(angle[0]), 0, cos(angle[0])) * 8.0 * Vector3(1, 0, 1) - me().global_position * Vector3(1, 0, 1)
	for phase in 3:
		var ready := await until(func(): return not is_instance_valid(boss) or (boss.phase == phase and not boss._safe), 8.0)
		check(ready and is_instance_valid(boss), "boss reaches phase %d" % (phase + 1))
		if failures and not is_instance_valid(boss):
			_walk = Callable()
			return
		var start := _time
		var size: int = boss.MOVES[phase].size()
		check(await until(func():
			moves[boss.state] = true
			return boss._next >= size and boss._plan.is_empty(), 80.0), "he plays all %d moves in %d s" % [size, _time - start])
		world.host_strike(boss, 1e6, 1, Vector3.ZERO)
		if phase < 2:
			check(boss.hp > 0.0 and boss._safe, "one huge hit only ends the phase")
	check(boss.is_dead(), "boss dies")
	check(farthest[0] < RADIUS - 1.0, "he stays in the arena (%.1f m out)" % farthest[0])
	_walk = Callable()
	var id: int = boss.id
	check(await until(func(): return not world.enemies.has(id), 9.0), "and is cleaned up")
	check(world.living_enemies() == 0, "his helpers break with him")
