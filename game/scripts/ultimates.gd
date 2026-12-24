class_name Ultimates
extends Node
## The five class ultimates. The host runs the rules; everyone shows UltFx.

const CHARGE := 700.0        ## damage dealt for a full charge at level 1
const FORT := 4.5
const CONCERT := 7.0

var world: Node
var _forts: Array = []       ## host: [{pos, until}]

func host_use(id: int, pos: Vector3, aim: Vector3) -> void:
	if not world.sheets.has(id) or world.over:
		return
	var s: Dictionary = world.sheets[id]
	if s.down or s.ult < 1.0 or pos.distance_to(s.pos) > 4.0:
		return
	s.ult = 0.0
	s.ult_rest = world.now() + 8.0      # an ultimate doesn't charge the next one
	aim = (aim * Vector3(1, 0, 1)).limit_length(13.0)
	Net.world_event.rpc("ult", [id, s["class"], pos, aim])
	var might: float = (1.0 + (s.stats.power + s.stats[world.own_type(id)]) * 0.7 + s.stats.focus * 0.7) * (1.0 + 0.12 * (world.level - 1))
	match s["class"]:
		"guard": _fortress(id, pos)
		"brawler": _unsprung(id, 55.0 * might)
		"tinker": _fireworks(id, pos + aim, 42.0 * might)
		"puppet": s.puppets_until = world.now() + 8.0
		"maker": _concert(id)

func charge(id: int, amount: float) -> void:
	var s: Dictionary = world.sheets[id]
	if not s.down and amount > 0.0 and world.now() > s.ult_rest:
		s.ult = minf(s.ult + amount * (1.0 + s.stats.ult) / (CHARGE * (1.0 + 0.16 * (world.level - 1))), 1.0)

## Multiplies damage taken at this spot: a fortress stops most of it.
func taken(pos: Vector3) -> float:
	return 0.25 if _forts.any(func(f): return f.pos.distance_to(pos) < FORT) else 1.0

func _physics_process(_delta: float) -> void:
	if _forts.is_empty() or not Net.is_host():
		return
	_forts = _forts.filter(func(f): return world.now() < f.until)
	for fort in _forts:
		for shot: Shot in world._shots.values():
			if shot.is_foes() and ((shot.global_position - fort.pos) * Vector3(1, 0, 1)).length() < FORT:
				shot.host_stop()
		for enemy: Enemy in world.enemies.values():
			var out: Vector3 = (enemy.global_position - fort.pos) * Vector3(1, 0, 1)
			if not enemy.is_dead() and enemy.data.knockback > 0.0 and out.length() < FORT + enemy.body_radius:
				enemy.velocity = (out.normalized() if out.length() > 0.1 else Vector3.RIGHT) * 9.0
				enemy._stun = 0.2

func _fortress(id: int, pos: Vector3) -> void:
	_forts.append({"pos": pos, "until": world.now() + 8.0})
	world.host_blast(pos, FORT, 20.0, id, 14.0)
	for other in world.sheets:
		if world.sheets[other].pos.distance_to(pos) < FORT:
			world.sheets[other].shield = maxf(world.sheets[other].shield, 40.0)

func _unsprung(id: int, amount: float) -> void:
	var last: Enemy = null
	for i in 7:
		if not world.sheets.has(id) or world.over:
			return
		var s: Dictionary = world.sheets[id]
		var best: Enemy = null
		for enemy: Enemy in world.enemies.values():
			var far: float = enemy.global_position.distance_to(s.pos)
			if not enemy.is_dead() and far < 10.0 and enemy != last and (best == null or far < best.global_position.distance_to(s.pos)):
				best = enemy
		if best == null:
			best = last if last and is_instance_valid(last) and not last.is_dead() else null
		if best == null and i > 0:
			return
		var spot: Vector3 = best.global_position if best else s.pos
		if best and best.body_radius > 1.0:      # land beside giants, not inside them
			spot += (s.pos - spot).normalized() * best.body_radius
		s.safe_until = world.now() + 0.9
		Net.world_event.rpc("ult_bounce", [id, spot, 0.3])
		await get_tree().create_timer(0.31).timeout
		if world.sheets.has(id):
			world.host_blast(spot, 2.8, amount, id, 9.0)
			Net.world_event.rpc("boom", [spot, 2.8, "land"])
		last = best

func _fireworks(id: int, center: Vector3, amount: float) -> void:
	for i in 14:
		await get_tree().create_timer(0.2).timeout
		if world.over:
			return
		# Half of them look for an enemy near the spot, the rest fall anywhere in it.
		var spot := center + Vector3(sqrt(randf()) * 4.5, 0, 0).rotated(Vector3.UP, randf() * TAU)
		if i % 2 == 0:
			var near: Array = world.enemies.values().filter(func(e): return not e.is_dead() and e.global_position.distance_to(center) < 6.5)
			if not near.is_empty():
				spot = near.pick_random().global_position
		world.spawn_shot({"from": Vector3(spot.x, 13.0, spot.z), "dir": Vector3.ZERO, "speed": 0.0, "life": 0.45, "lob": 0.01, "radius": 0.0,
			"damage": amount, "team": "player", "owner": id, "push": 9.0, "heavy": true, "look": "rocket", "splash": 2.7})

func _concert(id: int) -> void:
	for other in world.sheets:
		if world.sheets[other].down:
			world.host_help_up(other, 0.5)
	for i in 16:
		if not world.sheets.has(id) or world.over:
			return
		for other in world.sheets:
			var s: Dictionary = world.sheets[other]
			if not s.down and s.pos.distance_to(world.sheets[id].pos) < CONCERT:
				s.concert_until = world.now() + 0.8
				world.host_heal(other, s.stats.max_hp * 0.035, i % 4 == 0, id)
		await get_tree().create_timer(0.5).timeout

## Shadow copies repeat what the puppet player lands.
func echo(id: int, enemy: Enemy, amount: float, push: Vector3) -> void:
	if world.now() >= world.sheets[id].puppets_until:
		return
	for i in 2:
		await get_tree().create_timer(0.12).timeout
		if is_instance_valid(enemy) and world.sheets.has(id):
			world.host_strike(enemy, amount * 0.45, id, push * 0.3, false, false, true, "magic")

# --- Everyone ------------------------------------------------------------------------

func on_event(kind: String, d: Array) -> void:
	match kind:
		"ult":
			if world.players.has(d[0]):
				Sound.play("ult_" + {"maker": "music"}.get(d[1], d[1]), d[2])
				UltFx.show(world, world.players[d[0]], d[1], d[2], d[3])
		"ult_bounce":
			if world.players.has(d[0]):
				world.players[d[0]].bounce_to(d[1], d[2])
		"ult_arc": UltFx.arc(world, d[0], d[1])
