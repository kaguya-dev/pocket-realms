class_name EngineerUlts
extends RefCounted
## Host only: the Engineer's three ultimates. What everybody sees is in UltEngineer.

const WALK := 8.0            ## seconds in the walker
const STEP := 0.55           ## between two of its steps
const STOMP := 3.4
const LINE := 8.0
const GUNS := 5
const APART := 1.15          ## metres between two of the little turrets
const AHEAD := 2.2           ## how far before you the belt stands
const EVERY := 0.32
const SEES := 13.0
const THROW := 9.0           ## how far away the crane can work
const WIDE := 6.5            ## from how far it pulls
const LIFTS := 0.55          ## when it begins to pull, and when it lets go
const DROPS := 1.8
const HIGH := 3.4
const HEAP := 4.6

var world: Node

func use(id: int, ult: String, pos: Vector3, aim: Vector3, ahead: Vector3, might: float) -> void:
	match ult:
		"engineer": _walker(id, 21.0 * might)
		"engineer_line": _line(id, pos, ahead, 17.0 * might)
		"engineer_crane": _crane(id, crane_spot(world.players[id], pos, aim), 150.0 * might)

func _wait(seconds: float) -> void: await world.get_tree().create_timer(seconds, false).timeout

func _gone(id: int) -> bool: return world.over or not world.sheets.has(id)

func _walker(id: int, amount: float) -> void:
	var s: Dictionary = world.sheets[id]
	s.shield = maxf(s.shield, 40.0)
	s.perk.walker = world.now() + WALK
	for i in int(WALK / STEP) - 1:
		await _wait(STEP)
		if _gone(id) or s.down:
			s.perk.walker = 0.0
			return
		world.host_blast(s.pos, STOMP, amount, id, 7.0)

func in_walker(id: int) -> bool: return world.now() < world.sheets[id].perk.get("walker", 0.0)

## Where the little turret number `i` stands. The same on every PC.
static func gun_at(pos: Vector3, ahead: Vector3, i: int) -> Vector3:
	return pos + ahead * AHEAD + ahead.cross(Vector3.UP) * (i - (GUNS - 1) / 2.0) * APART

func _line(id: int, pos: Vector3, ahead: Vector3, amount: float) -> void:
	await _wait(0.8)
	for i in int((LINE - 0.8) / EVERY):
		if _gone(id):
			return
		var from := gun_at(pos, ahead, i * 2 % GUNS)      # 0, 2, 4, 1, 3
		var foes: Array = world.gadgets._near(from, SEES)
		if not foes.is_empty():
			foes.sort_custom(func(a, b): return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
			var dir: Vector3 = ((foes[i % mini(foes.size(), 3)].global_position - from) * Vector3(1, 0, 1)).normalized()
			world.spawn_shot({"from": from + Vector3.UP * 0.9 + dir * 0.4, "dir": dir, "speed": Engineer.FLIGHT, "life": (SEES + 1.0) / Engineer.FLIGHT, "radius": 0.55, "damage": amount, "team": "player",
				"owner": id, "push": 4.0, "look": "cork", "source": "assembly line", "type": "phys"})
		await _wait(EVERY)

## Never over the edge: what it drops should land on the floor. The same on every PC.
static func crane_spot(me: Player, pos: Vector3, aim: Vector3) -> Vector3:
	aim = aim.limit_length(THROW)
	for i in 6:
		var spot := pos + aim * (1.0 - i / 6.0)
		if [Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK].all(func(off): return me._ground_at(spot + off * 1.4)):
			return spot
	return pos

func _crane(id: int, spot: Vector3, amount: float) -> void:
	await _wait(LIFTS)
	var up: float = world.now() + DROPS - LIFTS
	var held := {}
	while world.now() < up and not _gone(id):
		for enemy: Enemy in world.enemies.values():
			if enemy.is_dead() or enemy.data.knockback <= 0.0:
				continue
			var off: Vector3 = (enemy.global_position - spot) * Vector3(1, 0, 1)
			if not held.has(enemy.id):
				if off.length() > WIDE + enemy.body_radius:
					continue
				held[enemy.id] = Vector3(sin(held.size() * 2.4), 0, cos(held.size() * 2.4)) * minf(0.5 * sqrt(held.size()), 1.6)
				enemy._drop_plan()
				enemy._show_state(Enemy.State.STAGGER)
			var to: Vector3 = spot + held[enemy.id] + Vector3.UP * (HIGH - 0.4 * (enemy.id % 3)) - enemy.global_position
			enemy.velocity = (to * 5.0).limit_length(15.0) + Vector3.UP * 0.5
			enemy._stun = 0.4
		await world.get_tree().physics_frame
	if _gone(id):
		return
	for enemy: Enemy in world.enemies.values():
		if held.has(enemy.id) and not enemy.is_dead():
			enemy.velocity = Vector3.DOWN * 16.0
	await _wait(0.2)
	if _gone(id):
		return
	world.host_blast(spot, HEAP, amount, id, 5.0)
	for enemy: Enemy in world.enemies.values():
		if held.has(enemy.id):
			world.gadgets.stun(enemy, 1.3)
