class_name Ultimates
extends Node
## Three ultimates per class, by id (data/classes.json). The host runs the rules; everyone shows UltFx.

const CHARGE := 700.0        ## damage dealt for a full charge at level 1
const FORT := 4.5
const CONCERT := 7.0
const MAGNET := 10.0
const CURTAIN := 9.0
const STRINGS := 8.0
const COIL := 8.5
const PARADE := 13.0         ## how far the soldiers march
const TRACK := 26.0          ## how long the train's way is
## Seconds in which hits of an ultimate leave only small stars, so they don't bury what it looks like.
const CALM := {"guard": 0.4, "guard_parade": 2.4, "guard_magnet": 1.4, "brawler": 3.0, "brawler_top": 6.2, "brawler_punch": 0.8, "tinker": 3.6,
	"tinker_train": 2.2, "tinker_coil": 9.3, "puppet_curtain": 1.8, "puppet_strings": 0.5, "archer": 2.0, "archer_pegs": 6.0}

var world: Node
var archer := ArcherUlts.new()
var _forts: Array = []       ## host: [{pos, until}]
var _calm := {}              ## everyone: player id -> until when their hits leave only small stars

func host_use(id: int, pos: Vector3, aim: Vector3) -> void:
	if not world.sheets.has(id) or world.over:
		return
	var s: Dictionary = world.sheets[id]
	if s.down or s.ult < 1.0 or pos.distance_to(s.pos) > 4.0:
		return
	s.ult = 0.0
	world.perks.late.used_ult(id)
	s.ult_rest = world.now() + 8.0      # an ultimate doesn't charge the next one
	aim = (aim * Vector3(1, 0, 1)).limit_length(13.0)
	Net.world_event.rpc("ult", [id, s.ult_id, pos, aim])
	var might := might_of(id)
	var ahead := aim.normalized() if aim.length() > 0.1 else LevelPlan.toward(s.yaw)
	match s.ult_id:
		"guard": _fortress(id, pos)
		"guard_parade": _sweep(id, pos, ahead, PARADE, 1.7, 3.2, 62.0 * might, 14.0, 0.35)
		"guard_magnet": _magnet(id, pos, 85.0 * might)
		"brawler": _unsprung(id, 55.0 * might)
		"brawler_top": _top(id, 17.0 * might)
		"brawler_punch": _punch(id, pos, ahead, 170.0 * might)
		"tinker": _fireworks(id, pos + aim, 42.0 * might)
		"tinker_train": _sweep(id, track(pos, ahead) - ahead * TRACK * 0.5, ahead, TRACK, 1.3, 2.4, 115.0 * might, 18.0, 0.55)
		"tinker_coil": _coil(id, pos + aim.limit_length(8.0), 27.0 * might)
		"puppet": s.puppets_until = world.now() + 8.0
		"puppet_curtain": _curtain(id, 120.0 * might)
		"puppet_strings":
			world.host_blast(pos, STRINGS, 25.0 * might, id, 0.0)
			tie(pos, STRINGS, 4.0)
		"maker": _concert(id)
		"maker_march": _march(id)
		"maker_lullaby": _lullaby(id, pos)
		"archer", "archer_target", "archer_pegs": archer.use(id, s.ult_id, pos, aim, ahead, might)
	world.combos.host_note(id, "guard" if s.ult_id == "guard" else world.own_type(id), pos, s.ult_id != "brawler_top", true)

## The middle of the train's way. It begins just ahead of you, so it never runs over your own toy.
static func track(pos: Vector3, ahead: Vector3) -> Vector3: return pos + ahead * (TRACK * 0.5 + 1.6)

## How strong this player's ultimates are.
func might_of(id: int) -> float:
	var s: Dictionary = world.sheets[id]
	return (1.0 + (s.stats.power + s.stats[world.own_type(id)]) * 0.7 + s.stats.focus * 0.7) * (1.0 + 0.12 * (world.level - 1))

func charge(id: int, amount: float) -> void:
	var s: Dictionary = world.sheets[id]
	if not s.down and amount > 0.0 and world.now() > s.ult_rest:
		s.ult = minf(s.ult + amount * (1.0 + s.stats.ult) * world.perks.late.charging(id) / (CHARGE * (1.0 + 0.16 * (world.level - 1))), 1.0)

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

## Drags small enemies toward a spot. Giants stay where they are.
func pull(pos: Vector3, radius: float) -> void:
	for enemy: Enemy in world.enemies.values():
		var to: Vector3 = (pos - enemy.global_position) * Vector3(1, 0, 1)
		if not enemy.is_dead() and enemy.data.knockback > 0.0 and to.length() < radius and to.length() > 1.2:
			enemy.velocity = to.normalized() * minf(to.length() * 4.0, 16.0) + Vector3.UP * enemy.velocity.y
			enemy._stun = 0.25

## Tangles enemies up. Bosses keep moving, but they are easier to hurt for as long.
func tie(pos: Vector3, radius: float, seconds: float) -> void:
	for enemy: Enemy in world.enemies.values():
		if not enemy.is_dead() and enemy.global_position.distance_to(pos) < radius + enemy.body_radius:
			enemy.tied_until = world.now() + seconds
			Net.world_event.rpc("ult_tied", [enemy.id, seconds])

## Lightning from a spot to the nearest few enemies.
func zap(from: Vector3, radius: float, amount: float, id: int, many: int) -> void:
	var near: Array = world.enemies.values().filter(func(e): return not e.is_dead() and e.global_position.distance_to(from) < radius + e.body_radius)
	near.sort_custom(func(a, b): return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	for enemy: Enemy in near.slice(0, many):
		Net.world_event.rpc("ult_arc", [from, enemy.global_position])
		world.host_strike(enemy, amount, id, Vector3.ZERO, false, false, true)

## Something that runs along a straight line and hits everybody in its way once.
func _sweep(id: int, from: Vector3, dir: Vector3, length: float, seconds: float, wide: float, amount: float, push: float, delay: float) -> void:
	await get_tree().create_timer(delay, false).timeout
	var hit := {}
	var time := 0.0
	while time < seconds and not world.over and world.sheets.has(id):
		var front: float = length * time / seconds
		for enemy: Enemy in world.enemies.values():
			var off: Vector3 = (enemy.global_position - from) * Vector3(1, 0, 1)
			var along := off.dot(dir)
			var beside := absf(off.dot(dir.cross(Vector3.UP)))
			if not enemy.is_dead() and not hit.has(enemy.id) and along > -1.0 and along < front + 1.0 and along > front - 4.0 and beside < wide / 2.0 + enemy.body_radius:
				hit[enemy.id] = true
				world.host_strike(enemy, amount, id, dir * push, true)
		await get_tree().physics_frame
		time += get_physics_process_delta_time()

func _magnet(id: int, pos: Vector3, amount: float) -> void:
	world.sheets[id].shield = maxf(world.sheets[id].shield, 50.0)
	for i in 9:
		pull(pos, MAGNET)
		await get_tree().create_timer(0.1, false).timeout
	if world.sheets.has(id) and not world.over:
		world.host_blast(pos, 5.0, amount, id, 15.0)
		Net.world_event.rpc("ult_land", [id, pos, 5.0])

func _top(id: int, amount: float) -> void:
	var s: Dictionary = world.sheets[id]
	s.shield = maxf(s.shield, 50.0)
	for i in 24:
		if not world.sheets.has(id) or s.down or world.over:
			return
		world.host_blast(s.pos, 3.0, amount, id, 5.0)
		await get_tree().create_timer(0.25, false).timeout

func _punch(id: int, pos: Vector3, dir: Vector3, amount: float) -> void:
	await get_tree().create_timer(0.55, false).timeout
	if not world.sheets.has(id) or world.over:
		return
	for enemy: Enemy in world.enemies.values():
		var off: Vector3 = (enemy.global_position - pos) * Vector3(1, 0, 1)
		var along := off.dot(dir)
		if not enemy.is_dead() and along > -0.5 and along < 10.0 + enemy.body_radius and absf(off.dot(dir.cross(Vector3.UP))) < 2.6 + enemy.body_radius:
			world.host_strike(enemy, amount, id, dir * 26.0, true)

func _coil(id: int, pos: Vector3, amount: float) -> void:
	for i in 20:
		await get_tree().create_timer(0.45, false).timeout
		if not world.sheets.has(id) or world.over:
			return
		zap(pos + Vector3.UP * 2.6, COIL, amount, id, 2)

func _curtain(id: int, amount: float) -> void:
	var s: Dictionary = world.sheets[id]
	s.safe_until = world.now() + 1.6
	await get_tree().create_timer(0.5, false).timeout
	if not world.sheets.has(id):
		return
	var near: Array = world.enemies.values().filter(func(e): return not e.is_dead() and e.global_position.distance_to(s.pos) < CURTAIN + e.body_radius)
	var from: Vector3 = s.pos
	for enemy in near:
		if is_instance_valid(enemy) and not enemy.is_dead() and not world.over and world.sheets.has(id):
			Net.world_event.rpc("ult_cut", [id, from, enemy.global_position])
			from = enemy.global_position
			world.host_strike(enemy, amount, id, Vector3.UP * 6.0, true)
			await get_tree().create_timer(minf(0.07, 0.8 / near.size()), false).timeout

func _march(id: int) -> void:
	for i in 20:
		if not world.sheets.has(id) or world.sheets[id].down or world.over:
			return
		for other in world.sheets:
			if world.sheets[other].pos.distance_to(world.sheets[id].pos) < CONCERT:
				world.sheets[other].perk.march = world.now() + 0.8
		await get_tree().create_timer(0.5, false).timeout

func _lullaby(id: int, pos: Vector3) -> void:
	for enemy: Enemy in world.enemies.values():
		if not enemy.is_dead() and enemy.global_position.distance_to(pos) < CURTAIN:
			if enemy.data.knockback > 0.0:
				enemy.asleep_until = world.now() + 5.0
			else:
				enemy.tied_until = world.now() + 3.0      # a boss only gets drowsy
			Net.world_event.rpc("ult_asleep", [enemy.id, 5.0 if enemy.data.knockback > 0.0 else 3.0])
	for other in world.sheets:
		if not world.sheets[other].down and world.sheets[other].pos.distance_to(pos) < CONCERT:
			world.host_shield(other, world.sheets[other].stats.max_hp * 0.2, true, id, "ultimate")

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
		await get_tree().create_timer(0.31, false).timeout
		if world.sheets.has(id):
			world.host_blast(spot, 2.8, amount, id, 9.0)
			Net.world_event.rpc("ult_land", [id, spot, 2.8])
		last = best

func _fireworks(id: int, center: Vector3, amount: float) -> void:
	for i in 14:
		await get_tree().create_timer(0.2, false).timeout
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
				world.host_shield(other, s.stats.max_hp * 0.035, i % 4 == 0, id, "ultimate")
		await get_tree().create_timer(0.5, false).timeout

## Shadow copies repeat what the puppet player lands.
func echo(id: int, enemy: Enemy, amount: float, push: Vector3) -> void:
	if world.now() >= world.sheets[id].puppets_until:
		return
	for i in 2:
		await get_tree().create_timer(0.12, false).timeout
		if is_instance_valid(enemy) and world.sheets.has(id):
			world.host_strike(enemy, amount * 0.45, id, push * 0.3, false, false, true, "magic")

# --- Everyone ------------------------------------------------------------------------

## Whether this player's hits should leave only small stars right now.
func is_calm(id: int) -> bool: return world.now() < _calm.get(id, 0.0)

func calm(id: int, seconds: float) -> void: _calm[id] = world.now() + seconds

func on_event(kind: String, d: Array) -> void:
	match kind:
		"ult":
			if world.players.has(d[0]):
				Sound.play("ult_music" if d[1] == "maker" else "ult_" + d[1], d[2], 1.0 if d[0] == Net.my_id() else 0.5)
				calm(d[0], CALM.get(d[1], 0.0))
				UltCut.play(world, d[0], d[1])
				UltFx.show(world, world.players[d[0]], d[1], d[2], d[3])
		"ult_bounce":
			if world.players.has(d[0]):
				for node in get_tree().get_nodes_in_group("slinky"):
					if node.player == world.players[d[0]]:
						node.jump(d[1], d[2])
				world.players[d[0]].bounce_to(d[1], d[2])
		"ult_land": UltFx.land(world, d[0], d[1], d[2])
		"ult_arc": UltTinker.arc(world, d[0], d[1])
		"ult_ring": FriendMark.ring(world, d[0], d[1], d[2], 0.7)
		"ult_cut": UltPuppet.cut(world, d[0], d[1], d[2])
		"ult_tied", "ult_asleep":
			if world.enemies.has(d[0]):
				UltFx.hold(world, world.enemies[d[0]], kind == "ult_asleep", d[1])
		"ult_combo": world.combos.show_mix(d[0], d[1], d[2], d[3])
		_: world.finisher.on_event(kind, d)
