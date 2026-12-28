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
	world.mission.queue_free()
	world.mission = Quiet.new()
	world.mission.plan = world.realm.plan
	for part: Node in [world.mission.goals, world.mission.spots, world.mission.surprises, world.mission.hands]:
		part.set("mission", world.mission)
		part.set("world", world)
	world.add_child(world.mission)
	_build_floor()
	Engine.time_scale = float(_option("pace", "10"))
	Engine.max_fps = 0
	Engine.max_physics_steps_per_frame = 30
	await _all()
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

## --only=fair: just the moves nobody who leaves may be hit by. --times=9 --pace=3 (times real speed)
func _option(which: String, normal: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % which):
			return arg.get_slice("=", 1)
	return normal

func _all() -> void:
	if _option("only", "") == "close":
		await _close_up()
		return
	if _option("only", "") == "fair":
		await _fair_boss()
		return
	for kind: String in world.realm.plan.world.kinds.values():
		await _hits_a_standing_player(kind)
		await _misses_a_moving_player(kind)
	await _nobody_falls()
	await _close_up()
	await _boss()
	await _fair_boss()

## Whoever stands right beside a boss sees bolts and waves for a moment before they hurt.
func _close_up() -> void:
	await _reset()
	var pace := Engine.time_scale
	Engine.time_scale = 1.0
	for thing in ["wave", "volley", "bats", "notes"]:
		var all := PackedFloat32Array(range(24).map(func(i): return i * TAU / 24))
		var node: Node3D = {"wave": func(): return FoeWave.new(10.0, 8.5, 5.0), "volley": func(): return FoeVolley.new(-5, all, 6.0, 3.0, 5.0),
			"bats": func(): return HauntedBats.new(-5, all, 6.0, 3.0, 5.0, 0.3), "notes": func(): return FrozenNotes.new(-5, all, 5.0, 3.0, 5.0)}[thing].call()
		me().hp = me().max_hp
		me().global_position = CENTER + Vector3(1.9, 0.1, 0)
		for i in 60: await get_tree().physics_frame      # what hurt before no longer protects
		var had := me().hp
		me().global_position = CENTER + Vector3(1.9, 0.1, 0)
		FoeFx.add(world, 0, node, CENTER)
		var seen := 0.0
		while me().hp >= had and seen < 3.0:
			await get_tree().physics_frame
			seen += 1.0 / Engine.physics_ticks_per_second
		check(seen >= 0.28 and seen < 1.2, "%s: 1.9 m away it hurts after %.2f s" % [thing, seen])
		if is_instance_valid(node): node.queue_free()
	Engine.time_scale = pace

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
	sheet().merge({"hp": sheet().stats.max_hp, "down": false, "safe_until": 0.0, "own": 0.0, "own_max": 0.0}, true)      # its own shield would hide a hit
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
	boss.arena = RADIUS         # the floor here
	world.host_strike(boss, 500.0, 1, Vector3.ZERO)
	check(boss.hp == boss.max_hp, "boss can't be hurt while he arrives")
	var moves := {}
	var farthest := [0.0]
	var angle := [0.0]
	_walk = func(delta: float):
		angle[0] += delta * 0.5
		farthest[0] = maxf(farthest[0], ((boss.global_position - CENTER) * Vector3(1, 0, 1)).length())
		return CENTER + Vector3(sin(angle[0]), 0, cos(angle[0])) * 8.0 * Vector3(1, 0, 1) - me().global_position * Vector3(1, 0, 1)
	var last: int = boss.marks.size()
	for phase in last + 1:
		var ready := await until(func(): return not is_instance_valid(boss) or (BossFinale.step(boss) == phase and not boss._safe), 8.0)
		check(ready and is_instance_valid(boss), "boss reaches phase %d" % (phase + 1))
		if failures and not is_instance_valid(boss):
			_walk = Callable()
			return
		var start := _time
		var size: int = boss.data.get("moves", boss.MOVES)[phase].size()
		check(await until(func():
			moves[boss.state] = true
			return boss._next >= size and boss._plan.is_empty(), 80.0), "he plays all %d moves in %d s" % [size, _time - start])
		world.host_strike(boss, 1e6, 1, Vector3.ZERO)
		if phase < last:
			check(boss.hp > 0.0 and boss._safe, "one huge hit only ends the phase")
	check(boss.is_dead(), "boss dies")
	check(farthest[0] < RADIUS - 1.0, "he stays in the arena (%.1f m out)" % farthest[0])
	_walk = Callable()
	var id: int = boss.id
	check(await until(func(): return not world.enemies.has(id), 9.0), "and is cleaned up")
	check(world.living_enemies() == 0, "his helpers break with him")

## Some bosses list moves in FAIR: whoever walks off the marks must never be hit by those.
func _fair_boss() -> void:
	var kind: String = world.realm.plan.world.boss
	if not "FAIR" in Toy.kept(GameData.enemies()[kind].script):
		return
	for phase in 3:
		await _reset(CENTER + Vector3(0, 0, 7))
		var boss = world.spawn_enemy(kind, CENTER)
		boss.arena = RADIUS
		await until(func(): return not boss._safe, 6.0)
		sheet().merge({"hp": sheet().stats.max_hp, "down": false, "safe_until": 0.0, "own": 0.0, "own_max": 0.0}, true)      # its own shield would hide a hit
		boss.phase = phase
		for move: String in boss.data.get("fair", boss.FAIR):
			for again in int(_option("times", "3")):
				boss._drop_plan()
				boss._rest = 1e6
				await until(func(): return get_tree().get_nodes_in_group("foe_things").is_empty(), 5.0)
				me().global_position = CENTER + Vector3(0, 0.1, 6).rotated(Vector3.UP, randf() * TAU)
				await until(func(): return false, 0.2)
				sheet().hp = sheet().stats.max_hp
				_walk = _leave_marks
				_trail.clear()
				boss._choose_target()
				boss.call("_do_" + move)
				await until(func(): return boss._plan.is_empty(), 20.0)
				_walk = Callable()
				if sheet().hp < sheet().stats.max_hp:
					print("      %s" % "\n      ".join(_trail))
				check(sheet().hp >= sheet().stats.max_hp, "phase %d: %s misses a player who leaves (%d hp lost)" % [phase + 1, move, sheet().stats.max_hp - sheet().hp])

## Walks to the nearest spot that no mark covers. Shockwaves are for rolling through, so they go.
## What happened in the half second before a hit, for whoever wonders why.
var _trail: PackedStringArray = []
var _was_hp := 0.0
func _note(marks: int, step: Vector3) -> void:
	var boss: Enemy = world.enemies.values()[0]
	var hit: bool = sheet().hp < _was_hp
	_was_hp = sheet().hp
	if not hit and _trail.size() > 0 and _trail[-1].begins_with("HIT"):
		return
	_trail.append("%s%.2f at %s step %.2f, boss %.1f m off, %d marks: %s" % ["HIT " if hit else "", _time, me().global_position.snappedf(0.01), step.length(), boss.global_position.distance_to(me().global_position), marks,
		get_tree().get_nodes_in_group("foe_things").filter(func(n): return n is FoeMark).map(func(n): return "%s %.1f m off, %.2f of %.2f%s" % [n._shape, (n.global_position - me().global_position).length(), n._age, n._time, " done" if n._done else ""])])
	if _trail.size() > 14:
		_trail.remove_at(0)

func _leave_marks(delta: float) -> Vector3:
	var step := _way_out(delta)
	_note(0, step)
	return step

func _way_out(delta: float) -> Vector3:
	var marks := []
	for node in get_tree().get_nodes_in_group("foe_things"):
		if node is FoeWave:
			node.queue_free()
		elif node is FoeMark and (not node._done or node._age >= node._time):      # the blow may come a moment after it is full
			marks.append(_covers.bind(node))
		elif node.has_method("covers"):      # floors that are in danger all over, but for a few places
			marks.append(node.covers)
	var here := (me().global_position - CENTER) * Vector3(1, 0, 1)
	for far in range(0, 19):
		for i in 24:
			var spot := here + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 24) * far * 0.5
			if spot.length() < RADIUS - 0.7 and marks.all(func(m): return not m.call(CENTER + spot)) and (far == 0 or _is_way_free(here, spot)):
				return (spot - here).limit_length(RUN * delta)
	return Vector3.ZERO

const PILLARS := [Vector3(6, 0, 3), Vector3(-5, 0, -5)]

## Nobody walks through a boss or a pillar. Whoever stands close to one may still walk away from it, and a boss
## under the floor or in the air is in nobody's way.
func _is_way_free(from: Vector3, to: Vector3) -> bool:
	var round := PILLARS.map(func(at): return [at, 0.5 + 0.5])
	for foe: Enemy in world.enemies.values():
		if foe.body_radius >= 1.0 and foe.collision_layer != 0:
			round.append([(foe.global_position - CENTER) * Vector3(1, 0, 1), foe.body_radius + 0.55])
	return round.all(func(one): return Geometry3D.get_closest_point_to_segment(one[0], from, to).distance_to(one[0]) > minf(one[1], one[0].distance_to(from) - 0.05))

func _covers(at: Vector3, mark: FoeMark) -> bool:
	var local: Vector3 = mark.global_transform.affine_inverse() * at * Vector3(1, 0, 1)
	match mark._shape:
		"lane": return absf(local.x) < mark._b * 0.5 + 0.5 and local.z > -0.6 and local.z < mark._a + 0.6
		"fan": return local.length() < mark._a + 0.5 and (local.length() < 0.8 or absf(atan2(local.x, local.z)) < deg_to_rad(mark._b) * 0.5 + 0.2)
	return local.length() < mark._a + 0.5
