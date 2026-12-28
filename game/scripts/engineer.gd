class_name Engineer
extends Node
## What the Engineer builds: a turret, a wall of springs and an oil post. They are gadgets only this class can
## carry ("class" in data/abilities.json), so keys, fingers, steps and prices are those of every gadget.
## One piece stands at a time, two from level 15; one more folds up the oldest. A piece stands for its time, and
## only when it is gone does the wait for the next one begin. Hitting it with a wrench winds it up for a moment.
## The host runs the rules and tells about a piece when it comes, goes or is wound up, never in between;
## everybody shows an EngineerPiece.

const SECOND := 15           ## from this level on two stand
const REACH := 4.0           ## how far away you can put one down
const LEASH := 30.0          ## further from its owner than this it folds up
const NEAR := 5.0            ## what counts as near a piece
const WOUND := 4.0           ## seconds a piece stays wound up,
const AGAIN := 4.0           ## and then can't be wound up for as long
const FASTER := 1.6          ## what a wound-up post and wall do more; a turret has a number of its own
const EARLY := 0.93          ## packets don't arrive perfectly evenly
const FLIGHT := 20.0         ## how fast a cork flies

var world: Node
var pieces := {}             ## everybody: number -> EngineerPiece
var _built := {}             ## host: number -> {no, id, slot, kind, pos, yaw, until, n, might, next, wound, rest, shots, met}
var _oiled := {}             ## host: toy -> when it may get oil again, so two posts don't add up
var _next := 1

# --- Numbers ----------------------------------------------------------------------------------

static func is_piece(gadget: String) -> bool: return GameData.abilities()[gadget].has("stands")

## Whether a toy of this class may carry this gadget.
static func may_carry(cls: String, gadget: String) -> bool: return GameData.abilities()[gadget].get("class", cls) == cls

static func most(level: int) -> int: return 2 if level >= SECOND else 1

## What perks and paths do to everything this toy builds, for Stats: how strong, and how many seconds longer.
static func strength(loadout: Dictionary) -> float:
	return 1.0 + 0.08 * int(loadout.talents.get("fine_tuning", 0)) + (0.2 if _has_path(loadout, "foreman") else 0.0)

static func longer(loadout: Dictionary) -> float:
	return 1.0 * int(loadout.talents.get("built_to_last", 0)) + (4.0 if _has_path(loadout, "master_builder") else 0.0)

static func _has_path(loadout: Dictionary, rule: String) -> bool: return Stats.specs(loadout).any(func(s): return s.get("rule", "") == rule)

## A cork grows with the level as the arrows of a bow do, or a turret would mean nothing later on.
static func might(stats: Dictionary) -> float: return Stats.might(stats, "phys") * (1.0 + stats.focus * 0.5) * stats.get("building", 1.0)

## Seconds this gadget stands for this player; 0 for everything that isn't built.
static func stands(gadget: String, n: Dictionary, stats: Dictionary) -> float:
	return n.stands + stats.get("standing", 0.0) if is_piece(gadget) else 0.0

# --- Host: building ------------------------------------------------------------------------------

func build(id: int, slot: int, gadget: String, n: Dictionary, wait: float, pos: Vector3, yaw: float, aim: Vector3) -> void:
	var s: Dictionary = world.sheets[id]
	for old in _of(id).filter(func(p): return p.slot == slot):
		_fold(old, "more")
	var mine := _of(id)
	while mine.size() >= most(s.level):
		_fold(mine.pop_front(), "more")
	var long := stands(gadget, n, s.stats)
	var spot := _spot(id, pos, aim)
	if aim.length() > 0.1:
		yaw = atan2(aim.x, aim.z)
	var piece := {"no": _next, "id": id, "slot": slot, "kind": gadget, "pos": spot, "yaw": yaw, "until": world.now() + long, "n": n, "wait": wait,
		"next": world.now() + 0.5, "wound": 0.0, "rest": 0.0, "shots": 0, "met": {}}
	_built[_next] = piece
	_next += 1
	s.ready_at[slot] = world.now() + long + wait * EARLY
	world.tally.add(id, "built")
	Net.world_event.rpc("eng_put", _words(piece))
	if n.get("first", 0) > 0:
		_oil(piece, n.first)

func _words(p: Dictionary) -> Array:
	return [p.no, p.id, p.slot, p.kind, p.pos, p.yaw, p.until - world.now(), {"turret": p.n.get("range", 0.0), "spring_wall": p.n.get("wide", 0.0), "oil_post": p.n.get("radius", 0.0)}[p.kind], maxf(p.wound - world.now(), 0.0)]

## Those of one player, the oldest first.
func _of(id: int) -> Array: return _built.values().filter(func(p): return p.id == id)

## As far ahead as asked, but with floor all around and nothing in between.
func _spot(id: int, pos: Vector3, aim: Vector3) -> Vector3:
	var me: Player = world.players[id]
	var dir := aim.normalized() if aim.length() > 0.1 else LevelPlan.toward(world.sheets[id].yaw)
	var far := clampf(aim.length(), 1.5, REACH)
	var from := pos + Vector3.UP * 0.6
	var wall: Dictionary = me.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * (far + 0.6), 1))
	if wall:
		far = minf(far, from.distance_to(wall.position) - 0.6)
	while far > 0.8:
		var spot := pos + dir * far
		if [Vector3.ZERO, dir * 0.7, dir.cross(Vector3.UP) * 0.7, dir.cross(Vector3.UP) * -0.7].all(func(off): return me._ground_at(spot + off)):
			return spot
		far -= 0.6
	return pos

## why: "time", "more" (another took its place), "wreck" (its owner fell or is gone, or the room is over).
func _fold(p: Dictionary, why: String) -> void:
	_built.erase(p.no)
	if world.sheets.has(p.id):
		var s: Dictionary = world.sheets[p.id]
		s.ready_at[p.slot] = minf(s.ready_at[p.slot], world.now() + p.wait * EARLY)
		if why != "wreck":
			if world.perks.has(p.id, "spare_parts"):
				_strike_around(p, p.pos, 3.0, 24.0 * Gadgets.power(s.stats) * s.stats.building, 10.0)
				Net.world_event.rpc("boom", [p.pos, 3.0, "land"])
			if world.perks.path(p.id, "scrap_plate"):
				for id in _friends(p.pos, NEAR):
					world.host_shield(id, 14.0 + 0.5 * s.level, true, p.id, "perk")
	Net.world_event.rpc("eng_gone", [p.no, why, p.wait])

## A room is over, or somebody dropped out: nothing of it stays behind.
func fold_all(id := 0) -> void:
	for p: Dictionary in _built.values():
		if id in [0, p.id]:
			_fold(p, "wreck")

## Somebody who has just come in sees what stands.
func host_greet(id: int) -> void:
	if id != 1:
		for p: Dictionary in _built.values():
			Net.world_event.rpc_id(id, "eng_put", _words(p))

# --- Host: winding up --------------------------------------------------------------------------------

## A wrench swung here winds up every piece it meets, whoever built it.
func struck(id: int, pos: Vector3, facing: Vector3, reach: float, arc: float) -> void:
	for p: Dictionary in _built.values():
		var to: Vector3 = (p.pos - pos) * Vector3(1, 0, 1)
		if to.length() < reach + 0.7 and (to.length() < 1.2 or rad_to_deg(facing.angle_to(to)) <= arc / 2.0 + 10.0):
			_wind(id, p)

func can_wind(p: Dictionary) -> bool: return world.now() >= p.rest

func _wind(id: int, p: Dictionary) -> void:
	if not can_wind(p):
		return
	var long := WOUND + (2.0 if world.perks.path(p.id, "mainspring") else 0.0)
	p.wound = world.now() + long
	p.rest = p.wound + AGAIN
	p.next = minf(p.next, world.now() + 0.2)
	world.tally.add(id, "wound")
	Net.world_event.rpc("eng_wound", [p.no, id, long])
	if world.perks.path(id, "shared_spring"):
		world.sheets[id].perk.shared_spring = world.now() + WOUND
	if world.perks.has(id, "quick_hands"):
		for slot in 2:
			if not stands_at(id, slot) and world.sheets[id].ready_at[slot] > world.now():
				world.perks.late._wind(id, slot, 2.0)

func _is_wound(p: Dictionary) -> bool: return world.now() < p.wound

# --- Host: what they do ---------------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if not Net.is_host() or _built.is_empty():
		return
	for p: Dictionary in _built.values():
		if world.over or not world.sheets.has(p.id) or world.sheets[p.id].down or world.sheets[p.id].pos.distance_to(p.pos) > LEASH:
			_fold(p, "wreck")
		elif world.now() > p.until:
			_fold(p, "time")
		elif world.now() >= p.next:
			match p.kind:
				"turret": _shoot(p)
				"spring_wall": _boing(p)
				"oil_post": _pour(p)

func _near(pos: Vector3, radius: float) -> Array: return world.gadgets._near(pos, radius)

func _friends(pos: Vector3, radius: float) -> Array:
	return world.sheets.keys().filter(func(id): return not world.sheets[id].down and world.sheets[id].pos.distance_to(pos) < radius)

func _shoot(p: Dictionary) -> void:
	var n: Dictionary = p.n
	var foes := _near(p.pos, n.range)
	if foes.is_empty():
		p.next = world.now() + 0.2
		return
	foes.sort_custom(func(a, b): return a.global_position.distance_squared_to(p.pos) < b.global_position.distance_squared_to(p.pos))
	p.next = world.now() + n.every / (n.fast if _is_wound(p) else 1.0)
	for i in int(n.corks):
		p.shots += 1
		var dir: Vector3 = ((foes[i % foes.size()].global_position - p.pos) * Vector3(1, 0, 1)).normalized()
		if i >= foes.size():
			dir = dir.rotated(Vector3.UP, 0.12)
		var thick: bool = n.nth > 0 and p.shots % int(n.nth) == 0
		var amount: float = n.cork * might(world.sheets[p.id].stats)
		world.spawn_shot({"from": p.pos + Vector3.UP * 1.05 + dir * 0.7, "dir": dir, "speed": FLIGHT, "life": (n.range + 1.5) / FLIGHT, "radius": 0.55, "damage": amount, "team": "player",
			"owner": p.id, "push": 9.0 if thick else 2.0, "look": "cork", "source": "turret", "type": "phys", "landed": _landed.bind(p, amount, n.daze if thick else 0.0)})

func _landed(enemy: Enemy, p: Dictionary, amount: float, daze: float) -> void:
	if enemy.is_dead():
		world.tally.add(p.id, "built_kills")
	world.gadgets.stun(enemy, daze)
	if p.n.splash > 0.0:
		Net.world_event.rpc("eng_pop", [enemy.global_position, p.n.splash])
		_strike_around(p, enemy.global_position, p.n.splash, amount * 0.6, 2.0, enemy)

func _strike_around(p: Dictionary, pos: Vector3, radius: float, amount: float, push: float, but: Enemy = null) -> void:
	for enemy: Enemy in _near(pos, radius):
		if enemy != but:
			_strike(p, enemy, amount, ((enemy.global_position - pos) * Vector3(1, 0, 1)).normalized() * push)

func _strike(p: Dictionary, enemy: Enemy, amount: float, push: Vector3) -> void:
	world.host_strike(enemy, amount, p.id, push, false, false, true, "phys")
	if enemy.is_dead():
		world.tally.add(p.id, "built_kills")

## Is this spot on the springs of the wall? A thing may be as thick as `body`.
static func touches(p: Dictionary, at: Vector3, body: float) -> bool:
	var off: Vector3 = (at - p.pos) * Vector3(1, 0, 1)
	var ahead := LevelPlan.toward(p.yaw)
	return absf(off.dot(ahead)) < 0.45 + body and absf(off.dot(ahead.cross(Vector3.UP))) < p.n.wide / 2.0 + body * 0.6

func _boing(p: Dictionary) -> void:
	p.next = world.now() + 0.05
	var n: Dictionary = p.n
	if n.stops > 0:
		for shot: Shot in world._shots.values():
			if shot.is_foes() and touches(p, shot.global_position, 0.15):
				shot.host_stop()
	var ahead := LevelPlan.toward(p.yaw)
	var s: Dictionary = world.sheets[p.id]
	for enemy: Enemy in _near(p.pos, n.wide / 2.0 + 0.6):
		if world.now() < p.met.get(enemy.id, 0.0) or not touches(p, enemy.global_position, enemy.body_radius):
			continue
		p.met[enemy.id] = world.now() + n.again / (FASTER if _is_wound(p) else 1.0)
		var side := signf((enemy.global_position - p.pos).dot(ahead))
		var way := ahead * (side if side != 0.0 else 1.0)
		Net.world_event.rpc("eng_boing", [p.no])
		_strike(p, enemy, n.boing * Gadgets.power(s.stats) * s.stats.building, way * n.push)
		if not enemy.is_dead() and Gadgets.is_small(enemy):
			enemy._drop_plan()
			enemy.velocity = way * n.push * 0.8 + Vector3.UP * 4.0
			enemy._stun = maxf(enemy._stun, 0.35)
			world.gadgets.stun(enemy, n.daze)

func _pour(p: Dictionary) -> void:
	p.next = world.now() + 1.0
	_oil(p, p.n.fills * world.sheets[p.id].stats.building * (FASTER if _is_wound(p) else 1.0))
	if p.n.slip > 0.0:
		for enemy: Enemy in _near(p.pos, p.n.radius):
			if not p.met.has(enemy.id) and enemy.is_on_floor() and Gadgets.is_small(enemy):
				p.met[enemy.id] = true
				world.gadgets.stun(enemy, p.n.slip)

## `part` is in hundredths of everybody's own shield. Never health, never more than the shield holds, and only from one post at a time.
func _oil(p: Dictionary, part: float) -> void:
	for id in _friends(p.pos, p.n.radius):
		if world.now() >= _oiled.get(id, 0.0):
			_oiled[id] = world.now() + 0.9
			world.host_shield(id, world.sheets[id].own_max * part / 100.0, false, p.id, "oil_post")

# --- Host: what perks ask -----------------------------------------------------------------------------------

## Added to the damage this player deals.
func dealt(id: int) -> float:
	if _built.is_empty():
		return 0.0
	var out := 0.0
	var points: int = world.perks.points(id, "elbow_grease")
	if points > 0 and _of(id).any(func(p): return p.pos.distance_to(world.sheets[id].pos) < NEAR):
		out += 0.05 * points
	if world.perks.path(id, "full_steam") and _of(id).any(_is_wound):
		out += 0.2
	return out

## Multiplies the damage this player takes.
func taken(id: int) -> float:
	return 0.9 if _built.values().any(func(p): return p.pos.distance_to(world.sheets[id].pos) < NEAR and world.perks.path(p.id, "safety_first")) else 1.0

# --- Everybody ------------------------------------------------------------------------------------------------

## Whether what this player built with this gadget still stands. Its wait hasn't begun, so nothing makes it shorter.
func stands_at(id: int, slot: int) -> bool: return pieces.values().any(func(p): return p.owner_id == id and p.slot == slot)

func on_event(kind: String, d: Array) -> void:
	match kind:
		"eng_put":
			if world.players.has(d[1]) and not pieces.has(d[0]):
				var piece := EngineerPiece.new(world, d)
				pieces[d[0]] = piece
				world.add_child(piece)
		"eng_gone":
			if pieces.has(d[0]):
				var piece: EngineerPiece = pieces[d[0]]
				pieces.erase(d[0])
				if world.players.has(piece.owner_id):
					world.players[piece.owner_id].ability_wait[piece.slot] = minf(world.players[piece.owner_id].ability_wait[piece.slot], d[2])
				piece.go(d[1])
		"eng_wound":
			if pieces.has(d[0]):
				pieces[d[0]].wind(d[1], d[2])
		"eng_boing":
			if pieces.has(d[0]):
				pieces[d[0]].kick()
		"eng_pop":
			Fx.burst(world, world.bent(d[0]) + Vector3.UP * 0.8, 1.1, UltProp.CREAM)
			Fx.dust(world, d[0], EngineerPiece.CORK, 5, 0.22)

## A cork left a barrel: the turret there turns and jolts.
func shot(from: Vector3, dir: Vector3) -> void:
	for piece: EngineerPiece in pieces.values():
		if piece.kind == "turret" and piece.position.distance_to(from) < 2.0:
			piece.fire(dir)
			return
