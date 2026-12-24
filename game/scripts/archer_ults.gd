class_name ArcherUlts
extends RefCounted
## Host only: the Elastic Archer's three ultimates.

const WIND := 0.45           ## the big plunger is pulled back for this long
const FLIGHT := 0.75
const FLY := 17.0
const WIDE := 3.0
const STICK := 3.4           ## how far around it everybody sticks
const HELD := 3.0
const THROW := 9.0           ## how far away the pegs can be
const BOARD := 4.6
const BOUNCING := 6.0
const MARKED := 1.4
const MARK_TIME := 10.0
const MARK_FROM := 16.0
const SPLINTER := 5.0

var world: Node
var _marks := {}             ## enemy id -> [until, who hung it there]

func use(id: int, ult: String, pos: Vector3, aim: Vector3, ahead: Vector3, might: float) -> void:
	match ult:
		"archer": _plunger(id, pos, ahead, might)
		"archer_target": _hang(id, pos, 60.0 * might, MARK_TIME)
		"archer_pegs": _pegs(id, pos + aim.limit_length(THROW), 15.0 * might)

func _plunger(id: int, pos: Vector3, dir: Vector3, might: float) -> void:
	await world.get_tree().create_timer(WIND).timeout
	var caught := {}
	var time := 0.0
	var at := pos
	while time < FLIGHT and not world.over and world.sheets.has(id):
		await world.get_tree().physics_frame
		time += world.get_physics_process_delta_time()
		var next: Vector3 = pos + dir * FLY * minf(time / FLIGHT, 1.0)
		if not _floor_at(next + dir * 1.5):
			break
		at = next
		var giant := false
		for enemy: Enemy in world.enemies.values():
			var off: Vector3 = (enemy.global_position - at) * Vector3(1, 0, 1)
			if enemy.is_dead() or absf(off.dot(dir.cross(Vector3.UP))) > WIDE / 2.0 + enemy.body_radius or absf(off.dot(dir)) > 1.6 + enemy.body_radius:
				continue
			if not caught.has(enemy.id):
				caught[enemy.id] = true
				world.host_strike(enemy, 70.0 * might, id, Vector3.ZERO, true)
			if enemy.data.knockback > 0.0:
				enemy.velocity = dir * FLY / FLIGHT * 1.05 - dir.cross(Vector3.UP) * off.dot(dir.cross(Vector3.UP)) * 6.0
				enemy._stun = 0.25
			else:
				giant = true      # too big to push: it sticks right there
		if giant:
			break
	if world.over or not world.sheets.has(id):
		return
	Net.world_event.rpc("archer_stop", [at])
	world.host_blast(at, STICK, 60.0 * might, id, 0.0)
	world.ults.tie(at, STICK, HELD)

func _floor_at(pos: Vector3) -> bool:
	return world.local_player() == null or world.local_player()._ground_at(pos)

## On the strongest one near, or on somebody else when that one falls.
func _hang(id: int, pos: Vector3, amount: float, seconds: float) -> void:
	var best: Enemy = null
	for enemy: Enemy in world.enemies.values():
		if not enemy.is_dead() and not _marks.has(enemy.id) and enemy.global_position.distance_to(pos) < MARK_FROM and (best == null or enemy.hp > best.hp):
			best = enemy
	if best == null:
		return
	_marks[best.id] = [world.now() + seconds, id]
	Net.world_event.rpc("archer_mark", [best.id, seconds])
	if amount > 0.0:
		world.host_strike(best, amount, id, Vector3.ZERO, true)

func marked(enemy: Enemy) -> float:
	return MARKED if _marks.has(enemy.id) and world.now() < _marks[enemy.id][0] else 1.0

## Somebody hit an enemy: some of it flies on from a target to those around it.
func hit(enemy: Enemy, amount: float, killed: bool) -> void:
	if marked(enemy) == 1.0:
		return
	var mark: Array = _marks[enemy.id]
	var left: float = mark[0] - world.now()
	var many := 0
	for other: Enemy in world.enemies.values():
		if other != enemy and not other.is_dead() and many < 4 and other.global_position.distance_to(enemy.global_position) < SPLINTER + other.body_radius:
			many += 1
			Net.world_event.rpc("archer_splinter", [enemy.global_position, other.global_position])
			world.host_strike(other, amount * 0.35, mark[1], Vector3.ZERO, false, false, true)
	if killed:
		_marks.erase(enemy.id)
		if left > 0.8:
			_hang(mark[1], enemy.global_position, 0.0, left)

func _pegs(id: int, center: Vector3, amount: float) -> void:
	await world.get_tree().create_timer(0.35).timeout
	var end: float = world.now() + BOUNCING - 0.4
	while world.now() < end and not world.over and world.sheets.has(id):
		for enemy: Enemy in world.enemies.values():
			var off: Vector3 = (enemy.global_position - center) * Vector3(1, 0, 1)
			if enemy.is_dead() or off.length() > BOARD + enemy.body_radius or absf(enemy.global_position.y - center.y) > 2.0:
				continue
			world.host_strike(enemy, amount, id, Vector3.ZERO)
			if enemy.data.knockback > 0.0 and not enemy.is_dead():
				var way := -off.normalized() if off.length() > 1.0 else LevelPlan.toward(randf() * TAU)
				enemy.velocity = way.rotated(Vector3.UP, randf_range(-0.7, 0.7)) * 10.0
				enemy._stun = 0.35
		await world.get_tree().create_timer(0.45).timeout
