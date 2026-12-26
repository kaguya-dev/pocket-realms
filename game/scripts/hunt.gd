class_name Hunt
extends RefCounted
## Host only: in a party, now and then one of the quick or throwing toys goes for the player who has it easiest,
## past the one in front. Everybody sees it a moment before: it stops, shouts, and a ring closes around its prey.
## The others can answer: a blow from anybody but the prey makes it turn on them (see World.host_strike).
## Every world has such toys: "r" and "d" of its "kinds".

const WARNS := 1.1          ## seconds it stands and shouts
const LASTS := 9.0          ## then it gives up
const HASTE := 1.25         ## on the way to its prey
const HELD := 5.0           ## seconds it stays with whoever turned it
const CALM := 10.0          ## seconds without a blow that count as completely calm

var world: Node
var _foes := {}             ## enemy id -> {prey, from, until}; a held one has "held"
var _next := 0.0            ## when the next one may start
var began := 0              ## for the tests: how many hunts, and how many were turned away
var turned := 0

func _hunting() -> Array: return _foes.values().filter(func(h): return not h.has("held"))

func tick() -> void:
	for id in _foes.keys():
		var prey: int = _foes[id].prey
		if not world.enemies.has(id) or world.enemies[id].is_dead() or world.now() > _foes[id].until or not world.sheets.has(prey) or world.sheets[prey].down:
			_foes.erase(id)
	if world.now() < _next or world.sheets.size() < 2 or Balance.by(Balance.HUNTERS) < 1 or world.mission.films.holding() or world.mission.scenes.on != "":
		return
	_next = world.now() + 1.0
	if _hunting().size() >= int(Balance.by(Balance.HUNTERS)):
		return
	var prey := _calmest()
	var foe := _hunter(prey)
	if foe == null:
		return
	_next = world.now() + Balance.by(Balance.HUNT_EVERY) * randf_range(0.8, 1.2)
	_foes[foe.id] = {"prey": prey, "from": world.now() + WARNS, "until": world.now() + WARNS + LASTS}
	began += 1
	foe._attacking = 0
	foe._rest = maxf(foe._rest, WARNS)
	foe._tell("hunt", [prey, WARNS])

## Who has it easiest: no blow for a while, nobody near, plenty of health. 0 if everybody is busy or prey already.
func _calmest() -> int:
	var best := 0
	var most := 0.9
	for id in world.sheets:
		var s: Dictionary = world.sheets[id]
		if s.down or s.hp < s.stats.max_hp * 0.35 or _hunting().any(func(h): return h.prey == id):
			continue
		var near := 12.0
		for foe: Enemy in world.enemies.values():
			if not foe.is_dead():
				near = minf(near, foe.global_position.distance_to(s.pos))
		var calm: float = minf(world.now() - s.hit_at, CALM) / CALM + near / 12.0 + 0.5 * s.hp / s.stats.max_hp
		if calm > most:
			most = calm
			best = id
	return best

func _hunter(prey: int) -> Enemy:
	var best: Enemy = null
	if prey == 0:
		return best
	var kinds: Dictionary = world.realm.plan.world.kinds
	for foe: Enemy in world.enemies.values():
		if foe.is_dead() or not foe.kind in [kinds.r, kinds.d] or not foe._plan.is_empty() or _foes.has(foe.id) or foe._target.is_empty():
			continue
		var far: float = foe.global_position.distance_to(world.sheets[prey].pos)
		if far > 4.0 and far < 22.0 and (best == null or far < best.global_position.distance_to(world.sheets[prey].pos)):
			best = foe
	return best

## Whom this enemy must go for, or 0 if it may choose by itself.
func prey_of(foe: Enemy) -> int: return _foes[foe.id].prey if _foes.has(foe.id) else 0

func waits(foe: Enemy) -> bool: return _foes.has(foe.id) and world.now() < _foes[foe.id].from

func pace(foe: Enemy) -> float: return HASTE if _foes.has(foe.id) and not _foes[foe.id].has("held") else 1.0

## A blow from somebody else, close by: now it is after them.
func struck(foe: Enemy, by: int) -> void:
	if not _foes.has(foe.id) or _foes[foe.id].prey == by or _foes[foe.id].has("held") or world.sheets[by].pos.distance_to(foe.global_position) > 6.0:
		return
	turned += 1
	_foes[foe.id] = {"prey": by, "from": 0.0, "until": world.now() + HELD, "held": true}
	foe._attacking = 0
	foe._tell("hunt_off", [by])

# --- Everyone ---

static func show_on(foe: Enemy, d: Array) -> void:
	var world: Node = foe.world
	foe.visual.squash(-1.0)
	var high: float = 2.6 * float(foe.look.size)
	Fx.pop_text(world, world.bent(foe.global_position) + Vector3.UP * high, "You there!", Color("ff7a45"), 84)
	var prey: Player = world.players.get(d[0])
	if prey:
		Fx.ring(world, prey.global_position, 2.2, Color("ff7a45"))
		if prey.is_local:
			Fx.pop_text(world, world.bent(prey.global_position) + Vector3.UP * 0.6, "Watch out!", Color("ffc53d"), 84)

static func show_off(foe: Enemy, d: Array) -> void:
	foe.visual.squash(1.2)
	Fx.pop_text(foe.world, foe.world.bent(foe.global_position) + Vector3.UP * 2.4 * float(foe.look.size), "Hey!", Color("9fe8e0"), 72)
