class_name SkillMoves
extends RefCounted
## Host only: decides what a swing or shot really is, so nobody gets a big move or a perfect shot without
## having held on for it, and carries the big moves out. What they look like is in SkillFx.

const SLACK := 0.12          ## messages never arrive perfectly evenly
const LANE_TIME := 0.26      ## how long blades and dashes take for their way

var world: Node

## Somebody starts winding up, or gives up.
func host_charge(id: int, on: bool) -> void:
	if not world.sheets.has(id) or world.over:
		return
	var s: Dictionary = world.sheets[id]
	on = on and not s.down
	if on == is_finite(s.charge_since):
		return
	s.charge_since = maxf(world.now(), s.next_attack) if on else INF
	s.erase("charge_shots")
	Net.world_event.rpc("charge", [id, on])

func forget(id: int) -> void:
	world.sheets[id].charge_since = INF

## The move behind `step`: [step, move]. Asking for more than was earned gets the plain one.
func host_move(id: int, step: int) -> Array:
	var s: Dictionary = world.sheets[id]
	var moves: Array = world.players[id].moves
	var kind: String = world.players[id].weapon
	var haste: float = world._haste(s)
	var held: float = world.now() - s.charge_since if is_finite(s.charge_since) else 0.0
	if Charge.is_bow(kind):
		Telemetry.host_drew(id, held)
	if step == Charge.SKILL or Charge.is_bow(kind):      # others may go on winding up between two blows
		s.charge_since = INF
	elif is_finite(s.charge_since):
		s.charge_shots = true
	if step == Charge.SKILL:
		if held >= Charge.full(kind, haste) * (2.0 if s.has("charge_shots") else 1.0) - SLACK:
			Telemetry.host_did(id, "big move")
			return [step, Charge.skill(kind)]
		step = 0
	step = clampi(step, 0, moves.size() - 1)
	if not Charge.is_bow(kind):
		return [step, moves[step]]
	if step == Charge.PERFECT and world.archers.take_snap(id):
		return [step, moves[step]]
	if step == Charge.PERFECT and not Charge.is_perfect(held, haste, SLACK):
		step = 0
	var move: Dictionary = moves[step].duplicate()
	move.damage *= Charge.strength(held, haste)
	return [step, move]

func host_shoot(id: int, step: int, move: Dictionary, facing: Vector3, amount: float, type: String) -> void:
	var s: Dictionary = world.sheets[id]
	var shot := {"from": s.pos + Vector3.UP * 1.05 + facing * 0.8, "dir": facing, "speed": move.bolt, "life": move.range * (1.0 + s.stats.range) / move.bolt, "radius": 0.55,
		"damage": amount, "team": "player", "owner": id, "push": move.knockback, "heavy": step == Charge.PERFECT, "look": "dart", "type": type}
	if step == Charge.PERFECT:
		shot.look = "dart_gold"
		shot.pierce = 2 if world.perks.has(id, "skewer") else 0
		shot.landed = world.archers.landed.bind(id, amount)
	shot.damage *= world.archers.gate(id, facing)
	world.archers.shot(id, step)
	shot.note = Telemetry.arrow(id, step == Charge.PERFECT, s.perk.row, s.pos)
	world.spawn_shot(shot)
	if step == Charge.PERFECT and s.perk.row % 5 == 0 and world.perks.path(id, "finale"):
		var fan := Charge.skill("bow")
		host_do(id, "bow", fan, facing, fan.damage * Stats.might(s.stats, type), type, "finale")
	if world.perks.path(id, "double_nock"):
		await world.get_tree().create_timer(0.09, false).timeout
		if world.sheets.has(id) and not world.over:
			world.spawn_shot(shot.merged({"damage": shot.damage * 0.3, "look": "dart", "source": "double nock", "note": {}, "landed": Callable(), "from": shot.from - facing * 0.2}, true))

## `source` names a fan of darts in the play data of private test versions.
func host_do(id: int, kind: String, move: Dictionary, facing: Vector3, amount: float, type: String, source := "bow big move") -> void:
	var from: Vector3 = world.sheets[id].pos
	match kind:
		"sword": _lane(id, from, facing, move, amount, type)
		"heavy": _wave(id, from, facing, move, amount, type)
		"daggers":
			await _lane(id, from, facing, move, amount, type)
			if world.sheets.has(id):
				var back: Vector3 = (world.sheets[id].pos - from - facing * move.range) * Vector3(1, 0, 1)
				_lane(id, from + facing * move.range, back.normalized(), move, amount, type)
		"wrench":
			world.engineer.struck(id, from, facing, move.range, 360.0)
			_sweep(id, func(off: Vector3, wide: float, _part: float) -> bool: return off.length() < move.range + wide, from, amount, Vector3.ZERO, type, move.knockback)
		"cork":
			world.spawn_shot({"from": from + Vector3.UP * 0.9 + facing * 0.9, "dir": facing, "speed": move.bolt, "life": move.range * (1.0 + world.sheets[id].stats.range) / move.bolt, "radius": 1.05,
				"damage": amount, "team": "player", "owner": id, "push": move.knockback, "heavy": true, "look": "cork_big", "type": type, "pierce": 99})
		"wand":
			world.spawn_shot({"from": from + Vector3.UP * 0.8 + facing * 0.9, "dir": facing, "speed": move.bolt, "life": move.range * (1.0 + world.sheets[id].stats.range) / move.bolt, "radius": 1.15,
				"damage": amount, "team": "player", "owner": id, "push": move.knockback, "heavy": true, "look": "spark_ball", "spark": true, "type": type, "pierce": 99})
		"bow":
			amount *= world.archers.gate(id, facing)
			for i in int(move.darts):
				var turn: float = deg_to_rad(move.spread) * (float(i) / (move.darts - 1.0) - 0.5)
				var way := facing.rotated(Vector3.UP, turn)
				world.spawn_shot({"from": from + Vector3.UP * 1.05 + way * 0.7, "dir": way, "speed": move.bolt, "life": move.range * (1.0 + world.sheets[id].stats.range) / move.bolt, "radius": 0.55,
					"damage": amount, "team": "player", "owner": id, "push": move.knockback, "heavy": true, "look": "dart", "source": source, "type": type})

## A handful of corks: whoever stands close gets most of them. Everybody hears of one swing, not of five shots.
func host_fan(id: int, move: Dictionary, facing: Vector3, amount: float, type: String) -> void:
	var from: Vector3 = world.sheets[id].pos
	var reach: float = move.range * (1.0 + world.sheets[id].stats.range)
	for enemy: Enemy in world.enemies.values():
		var to: Vector3 = (enemy.global_position - from) * Vector3(1, 0, 1)
		var far := maxf(to.length() - enemy.body_radius, 0.0)
		var beside := absf(to.dot(facing.cross(Vector3.UP)))
		if enemy.is_dead() or far > reach or absf(enemy.global_position.y - from.y) > 2.0 or to.dot(facing) < -0.3 or beside > 0.5 + enemy.body_radius + far * tan(deg_to_rad(move.arc) / 2.0):
			continue
		_cork(id, enemy, amount * lerpf(1.0, move.far, far / reach), facing * lerpf(move.knockback, 2.0, far / reach), type, far / move.bolt)

func _cork(id: int, enemy: Enemy, amount: float, push: Vector3, type: String, after: float) -> void:
	await world.get_tree().create_timer(after, false).timeout
	if is_instance_valid(enemy) and world.sheets.has(id) and not world.over:
		world.host_strike(enemy, amount, id, push, false, false, false, type)

## Hits everybody in a straight strip once, from here to its end.
func _lane(id: int, from: Vector3, dir: Vector3, move: Dictionary, amount: float, type: String) -> void:
	await _sweep(id, func(off: Vector3, wide: float, part: float) -> bool:
		var along := off.dot(dir)
		return along > -0.6 - wide and along < move.range * part + 0.6 + wide and absf(off.dot(dir.cross(Vector3.UP))) < move.wide / 2.0 + wide,
		from, amount, dir * move.knockback, type)

## The same for a wave that spreads out like a fan.
func _wave(id: int, from: Vector3, dir: Vector3, move: Dictionary, amount: float, type: String) -> void:
	_sweep(id, func(off: Vector3, wide: float, part: float) -> bool:
		return off.length() < move.range * part + wide and (off.length() < 1.2 + wide or rad_to_deg(dir.angle_to(off)) < move.arc / 2.0),
		from, amount, dir * move.knockback, type)

func _sweep(id: int, reaches: Callable, from: Vector3, amount: float, push: Vector3, type: String, outward := 0.0) -> void:
	var hit := {}
	var time := 0.0
	while time < LANE_TIME and not world.over and world.sheets.has(id):
		await world.get_tree().physics_frame
		time += world.get_physics_process_delta_time()
		for enemy: Enemy in world.enemies.values():
			var off: Vector3 = enemy.global_position - from
			if not enemy.is_dead() and not hit.has(enemy.id) and absf(off.y) < 2.0 and reaches.call(off * Vector3(1, 0, 1), enemy.body_radius, minf(time / LANE_TIME, 1.0)):
				hit[enemy.id] = true
				world.host_strike(enemy, amount, id, push + (off * Vector3(1, 0, 1)).normalized() * outward, true, false, false, type)
