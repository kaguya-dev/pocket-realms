class_name MissionWaves
extends RefCounted
## Host only: which toys come in a wave, when and where they appear, and what happens to those that get lost.
## Mission decides which island is fought on; this fills it and says so when the last toy has fallen.

## By difficulty: the chance that a small foe becomes a cleverer one, and champions per wave.
const TOUGHER := [0.0, 0.0, 0.15, 0.25, 0.35]
const CHAMPIONS := [0.0, 0.0, 0.6, 1.0, 1.6]

var mission: Mission
var world: Node:
	get: return mission.world
var foes := {}                ## id -> true: this fight's enemies
var guards := {}              ## the same for the treasure island
var queue: Array = []         ## still to appear in this wave: [kind, mark (see Champion), the corner its group comes from]
var _spawn_wait := 0.0
var _between := 0.0           ## pause before the next wave
var _still := {}              ## id -> [position, health, seconds without change]

func _init(of: Mission) -> void: mission = of

## Every tick of the mission, before anything looks at who is left.
func forget_lost() -> void:
	_forget_lost(foes)
	_forget_lost(guards)

# --- Waves ---

func next_wave(pause: float) -> void:
	mission.state.wave += 1
	_between = pause
	queue = wave_kinds(mission.plan.islands[mission.state.fight].waves[mission.state.wave - 1])
	var gold := mission.surprises.host_golden(queue)
	if gold >= 0:
		queue[gold][1] = Champion.GOLDEN
	_share_corners()
	mission._say("Beat the toys! Wave %d of %d", [mission.state.wave, mission.state.waves])
	Net.world_event.rpc("mission_wave", [mission.state.wave, mission.state.waves])

## Bigger parties face more small foes. From the third difficulty on some of them turn into tougher
## ones, and champions lead them. Returns [kind, mark] for each.
func wave_kinds(letters: String) -> Array:
	var kinds := []
	for c in letters:
		kinds.append(mission.plan.world.kinds[c])
	var big := Balance.big(world.party().x)
	var extra := roundi(kinds.size() * (GameData.for_party("crowd", world.party().x, world.party().y) - 1.0 + Balance.BIG_CROWD * big))
	for i in extra:
		kinds.append(mission.plan.world.kinds.r if i % 3 == 2 and Rungs.has(mission.plan.recipe, "r") else mission.plan.world.kinds.m)
	kinds = Modifiers.thin(kinds)
	var hard := int(Net.mission.difficulty)
	for i in kinds.size():
		if kinds[i] == mission.plan.world.kinds.m and randf() < TOUGHER[hard] + Balance.BIG_TOUGHER * big:
			var clever := ["r", "d"].filter(func(c): return Rungs.has(mission.plan.recipe, c))
			if clever:
				kinds[i] = mission.plan.world.kinds[clever[i % clever.size()]]
	mix_in(kinds)
	var out := kinds.map(func(kind): return [kind, Champion.NONE])
	var many: float = CHAMPIONS[hard] + float(mission.plan.recipe.get("champions", 0.0))
	var champions: int = floori(many) + (1 if randf() < fmod(many, 1.0) else 0)
	for i in mini(champions, out.size()):
		out[i * 2 % out.size()][1] = Mission.wanted.get("champion", randi_range(Champion.QUICK, Champion.MENDER))
	return out

## A world may have a fifth kind ("t"). It comes in place of every other thrower and every fourth runner.
func mix_in(kinds: Array) -> void:
	if not mission.plan.world.kinds.has("t") or not Rungs.has(mission.plan.recipe, "t"):
		return
	var seen := {mission.plan.world.kinds.d: 1, mission.plan.world.kinds.r: 1}
	for i in kinds.size():
		if seen.has(kinds[i]):
			var kind: String = kinds[i]
			seen[kind] += 1
			if seen[kind] % (2 if kind == mission.plan.world.kinds.d else 4) == 1:
				kinds[i] = mission.plan.world.kinds.t

## Splits the wave into groups that land in different corners of the island, so trouble comes from more than one side.
func _share_corners() -> void:
	var hearts := []
	for i in clampi(queue.size() / 3, 1, Balance.by(Balance.CORNERS)):
		hearts.append(_corner(mission.state.fight, hearts))
	for i in queue.size():
		queue[i].append(hearts[i % hearts.size()])
	queue.sort_custom(func(a, b): return hearts.find(a[2]) < hearts.find(b[2]))

## A spot with room around it, as far from the players and the other groups as there is.
func _corner(island: int, others: Array) -> Vector3:
	var info: Dictionary = mission.plan.islands[island]
	var away: Array = others + world.host_targets().map(func(t): return t.pos)
	var best: Vector3 = info.center
	var most := -INF
	for i in 24:
		var p := LevelPlan.rim(info, randf() * TAU, randf_range(0.55, 0.8))
		if not LevelPlan.is_clear(info, p, 0.75):
			continue
		var room: float = away.reduce(func(least, q): return minf(least, q.distance_to(info.center + p)), 18.0) + randf() * 3.0
		if room > most:
			most = room
			best = info.center + p
	return best

func release(delta: float) -> void:
	if queue.is_empty() or mission.state.fight == -1:
		return
	_between -= delta
	_spawn_wait -= delta
	var cap := mini(10 + 2 * world.party().x + ceili(world.party().y / 2.0), 18)
	if _between <= 0.0 and _spawn_wait <= 0.0 and foes.size() < cap:
		_spawn_wait = 0.16
		foes[spawn(queue.pop_front(), mission.state.fight).id] = true

func run() -> void:
	if mission.plan.islands[mission.state.fight].kind != "fight" or not queue.is_empty():
		return
	if mission.state.wave < mission.state.waves:
		# The next wave overlaps the last stragglers, so there is always something to hit.
		if foes.size() <= Balance.by(Balance.NEXT_WAVE):
			next_wave(1.2 if foes.is_empty() else 0.6)
			mission._send()
	elif foes.is_empty() and not mission.rival.host_wants_duel(mission.state.fight):
		mission._clear_island()

# --- One toy at a time ---

func spawn(entry: Array, island: int) -> Enemy:
	var pos := _near_corner(island, entry[2]) if entry.size() > 2 else foe_spot(island)
	Net.world_event.rpc("mission_foe", [pos])
	if entry[1] != Champion.NONE:
		Net.world_event.rpc("mission_foe_special", [entry[1], pos])
	return world.spawn_enemy(entry[0], pos + Vector3.UP * 0.1, {"mark": entry[1]})

## Beside its group, unless a player stands there by now.
func _near_corner(island: int, heart: Vector3) -> Vector3:
	var info: Dictionary = mission.plan.islands[island]
	for i in 12:
		var p: Vector3 = heart - info.center + LevelPlan.toward(randf() * TAU) * randf_range(0.6, 3.4)
		if _may_stand(info, p) and world.host_targets().all(func(t): return t.pos.distance_to(info.center + p) > 5.5):
			return info.center + p
	return foe_spot(island)

static func _may_stand(info: Dictionary, p: Vector3) -> bool:
	return LevelPlan.depth(info, p) >= 2.4 and LevelPlan.is_clear(info, p, 0.75) and not info.exits.any(func(e): return p.distance_to(LevelPlan.rim(info, e.angle)) < 3.6)

## A random spot on solid ground, away from players, the rim, gates and props.
func foe_spot(island: int) -> Vector3:
	var info: Dictionary = mission.plan.islands[island]
	var targets: Array = world.host_targets()
	var best: Vector3 = info.center
	var best_room := -INF
	for i in 40:
		var p := LevelPlan.rim(info, randf() * TAU, sqrt(randf()))
		if not _may_stand(info, p):
			continue
		var room := INF
		for t in targets:
			room = minf(room, t.pos.distance_to(info.center + p))
		if room > 6.5 and room < 13.0:
			return info.center + p
		if minf(room, 13.0) > best_room:
			best_room = minf(room, 13.0)
			best = info.center + p
	return best

## Enemies that vanished without telling us must not hold up a fight.
func _forget_lost(group: Dictionary) -> void:
	for id in group.keys():
		if not world.enemies.has(id) or world.enemies[id].is_dead():
			group.erase(id)

## Moves enemies that have been standing far away, stuck or off the island, back into the fight.
func unstick() -> void:
	var island: int = mission.state.fight
	for id in _still.keys():
		if not foes.has(id):
			_still.erase(id)
	for id in foes:
		var foe: Enemy = world.enemies[id]
		var pos := foe.global_position
		var was: Array = _still.get(id, [pos, foe.hp, 0.0])
		if was[0].distance_to(pos) > 0.6 or was[1] != foe.hp:
			_still[id] = [pos, foe.hp, 0.0]
			continue
		was[2] += Mission.TICK
		_still[id] = was
		var target: Dictionary = world.host_nearest_target(pos)
		var far: bool = target.is_empty() or pos.distance_to(target.pos) > 5.0
		var lost: bool = not mission.plan.inside(island, pos, -0.5)
		if (lost and was[2] > 3.0) or (far and was[2] > (14.0 if foe.kind == mission.plan.world.kinds.d else 7.0)):
			var spot := foe_spot(island)
			Net.world_event.rpc("mission_foe", [spot])
			foe.global_position = spot + Vector3.UP * 0.1
			_still.erase(id)

# --- The treasure island ---

func watch_guards() -> void:
	if mission.plan.side == -1 or (mission.state.guarded and mission.state.locked.is_empty()):
		return
	if not mission.state.guarded:
		if mission.state.fight == -1 and mission._anyone_on(mission.plan.side, 2.6):
			mission.state.guarded = true
			Net.world_event.rpc("mission_guards", [])
			for entry in wave_kinds(mission.plan.islands[mission.plan.side].waves[0]):
				guards[spawn(entry, mission.plan.side).id] = true
	elif guards.is_empty():
		mission.state.locked = []
		mission._send()
