class_name Eggs
extends Node3D
## The small jokes that stand about in every world, see data/eggs.json. Every PC works out from the seed
## where they are. The host decides when one is found; `mission.state.eggs` tells those who come later.
## Between fights only, and nothing ever waits for them.

const NEAR := 14.0             ## everybody this close to a find gets the sticker, too
const HIT_AGAIN := 0.3         ## seconds before the same swing may count once more
const HOP := 1.3               ## how long the walking box takes for a few steps

var mission: Mission
var world: Node
var all: Array = []            ## what stands where: the lines of eggs.json with pos, yaw and island
var props: Array[EggProp] = []
var _look := 0.0
var _things := 0               ## how many items this mission has brought, when we last looked

# Host only.
var _since := {}               ## egg -> seconds somebody has stood still beside it
var _rolls := {}               ## [egg, player] -> true while that roll goes on
var _hit := {}                 ## egg -> when it was last hit
var _wait := 2.0               ## until the box may walk again

static func info() -> Dictionary: return GameData.eggs()

func _ready() -> void:
	all = lay(mission.plan, Mission.wanted.get("eggs_of", str(Net.mission.world)), int(Net.mission.seed), Mission.wanted.get("eggs", false))
	for egg in all:
		var prop := EggProp.new(egg, world)
		props.append(prop)
		add_child(prop)
		if egg.size > 0.0:
			var island: Dictionary = mission.plan.islands[egg.island]
			island.solids.append(Vector3(egg.pos.x - island.center.x, egg.pos.z - island.center.z, egg.size))
	Net.emoted.connect(_on_emoted)

# --- Where they are ---------------------------------------------------------------------------

## Uses a dice cup of its own, so the level itself stays as it was.
static func lay(plan: LevelPlan, world_id: String, the_seed: int, every := false) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = the_seed * 31 + 7
	var out := []
	for egg: Dictionary in info().worlds.get(world_id, []) + info().anywhere:
		if rng.randf() >= egg.get("chance", 1.0) and not every:
			continue
		var spot := _place(plan, egg, rng, out)
		if spot:
			out.append(egg.merged(spot))
	return out

static func _place(plan: LevelPlan, egg: Dictionary, rng: RandomNumberGenerator, others: Array) -> Dictionary:
	for where: String in [egg.where, "open"]:
		for number: float in egg.on:
			if number > plan.fights: continue      # short missions end earlier
			var island: Dictionary = plan.islands[int(number)]
			var taken := others.filter(func(o): return o.island == int(number)).map(func(o): return o.pos - island.center)
			var at := _spot(plan, island, where, egg.get("room", egg.size) + 0.3, rng, taken)
			if at != Vector3.INF:
				return {"island": int(number), "pos": island.center + at, "yaw": GameCamera.YAW + rng.randf_range(-0.25, 0.25)}
	return {}

## A free place on one island: right beside the "path", hidden "behind" the landmark, or anywhere "open".
static func _spot(plan: LevelPlan, island: Dictionary, where: String, room: float, rng: RandomNumberGenerator, taken: Array) -> Vector3:
	var best := Vector3.INF
	var best_way := INF
	var mark: Vector3 = island.get("mark", Vector3.INF)
	if where == "behind" and mark == Vector3.INF:
		return best
	for i in 220:
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.2, 0.86))
		if where == "behind":
			p = mark + mark.normalized().rotated(Vector3.UP, rng.randf_range(-1.2, 1.2)) * (plan.world.landmarks[island.landmark].size + room + rng.randf_range(0.0, 1.0))
		if LevelPlan.depth(island, p) < room + 0.5 or not LevelPlan.is_clear(island, p, room, where != "behind"):
			continue
		if taken.any(func(q): return q.distance_to(p) < room + 2.5) or (island.bushes.map(func(b): return b.pos) + island.pinwheels).any(func(b): return b.distance_to(p) < room + 0.4):
			continue
		if where != "path":
			return p
		# Close to the path, and better above it than below: there it hides nobody.
		var way := LevelPlan.path_distance(island, p) - p.dot(LevelPlan.toward(LevelPlan.UP)) * 0.15
		if way < best_way:
			best_way = way
			best = p
	return best

# --- Everyone ---------------------------------------------------------------------------------

func is_done(index: int) -> bool: return index in mission.state.eggs.done

## For somebody who comes later: what was found is already open.
func show_state() -> void:
	var now: Dictionary = mission.state.eggs
	for i in props.size():
		if i in now.done or i in now.awake:
			props[i].finish(true)
		if now.at.has(i):
			props[i].position = now.at[i]

## d: [number, what happens, more]
func on_event(d: Array) -> void:
	if d[0] < 0 or d[0] >= props.size():
		return
	var now: Dictionary = mission.state.eggs
	var prop := props[d[0]]
	match d[1]:
		"step": prop.step(d[2])
		"go":
			now.at[d[0]] = d[2]
			prop.go(d[2], HOP)
		"wake":
			now.awake.append(d[0])
			prop.finish(false)
		"roll": prop.roll(d[2])
		"sing": prop.sing()
		"done":
			if not is_done(d[0]):
				now.done.append(d[0])
			if not d[0] in now.awake:
				prop.finish(false)
			_give(all[d[0]].id, d[2])

func _give(id: String, at: Vector3) -> void:
	if near(at):
		Stickers.find(id)

## Is the player of this PC close enough to share what happens there?
func near(at: Vector3, reach := NEAR) -> bool:
	var me: Player = world.local_player()
	return me != null and ((me.global_position - at) * Vector3(1, 0, 1)).length() < reach

func quiet() -> bool: return mission.state.fight == -1 and not world.over and mission.scenes.on == "" and not mission.films.holding()

## The easy ones only want to be passed. And who comes late may still look at what others found.
func _look_around() -> void:
	if not quiet() or world.now() < 3.0:
		return
	for i in all.size():
		if (all[i].needs == "near" or is_done(i)) and near(props[i].global_position, all[i].reach + (0.0 if all[i].needs == "near" else 1.0)):
			Stickers.find(all[i].id)

## Something went off. Whoever strolls away from it without looking gets dark glasses.
func bang(at: Vector3) -> void:
	for player: Player in world.players.values():
		var off := (player.global_position - at) * Vector3(1, 0, 1)
		var ahead := player.visual.global_basis.z.normalized()
		if off.length() > 1.5 and off.length() < 10.0 and player.visual.waddle > 0.5 and ahead.dot(off.normalized()) > 0.6:
			Shades.put_on(player.visual)
			_give("r_walk", player.global_position)

# --- Host -------------------------------------------------------------------------------------

func _tell(index: int, what: String, more: Variant = null) -> void:
	Net.world_event.rpc("mission_egg", [index, what, more])

func _physics_process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_look_around()
		if Profile.run.items.size() != _things:
			_things = Profile.run.items.size()
			Stickers.note_things()
	if not Net.is_host() or not quiet():
		return
	for i in all.size():
		if all[i].needs == "touch":
			_watch_touch(i)
		elif is_done(i):
			continue
		elif all[i].needs == "wait":
			_watch_still(i, delta)
		elif all[i].needs == "roll":
			_watch_rolls(i)
		if all[i].kind == "box" and not is_done(i):
			_walk_box(i, delta)

func _beside(index: int, pos: Vector3, more := 0.0) -> bool:
	return ((pos - props[index].global_position) * Vector3(1, 0, 1)).length() < all[index].reach + more and pos.y > -1.0

func _watch_touch(i: int) -> void:
	var sings: bool = all[i].kind == "stage"
	if is_done(i) and not sings or i in mission.state.eggs.awake or not world.host_targets().any(func(t): return _beside(i, t.pos)):
		_since.erase(i)
		return
	if _since.has(i):      # it starts once each time somebody steps up
		return
	_since[i] = 0.0
	match all[i].kind:
		"stage":
			if not props[i].singing():
				_tell(i, "sing")
				if not is_done(i):
					_done(i)
		"biter":
			_tell(i, "wake")
			mission._in(0.45, func(): world.spawn_enemy(all[i].beat, props[i].global_position + Vector3.UP * 0.1))
		"die": _roll_die(i)
		_: _done(i)

func _watch_still(i: int, delta: float) -> void:
	var still: bool = world.people().any(func(id): return not world.sheets[id].down and world.sheets[id].state == Player.State.IDLE and _beside(i, world.sheets[id].pos))
	var before: float = _since.get(i, 0.0)
	_since[i] = before + delta if still else 0.0
	if int(_since[i]) > int(before):
		_step(i, int(_since[i]))

func _watch_rolls(i: int) -> void:
	for id in world.people():
		var rolls: bool = world.sheets[id].state == Player.State.DODGE
		if not rolls:
			_rolls.erase([i, id])
		elif not _rolls.has([i, id]) and _beside(i, world.sheets[id].pos):
			_rolls[[i, id]] = true
			_count(i)

## Mission tells of every swing and shot, because crates want to know, too.
func host_hit(pos: Vector3, reach: float, id: int) -> void:
	if not quiet() or world.sheets.has(id) and world.sheets[id].state == Player.State.DODGE:
		return
	for i in all.size():
		if all[i].needs == "hit" and not is_done(i) and world.now() - _hit.get(i, -9.0) > HIT_AGAIN \
				and ((props[i].global_position - pos) * Vector3(1, 0, 1)).length() < reach + all[i].size * 0.6:
			_hit[i] = world.now()
			_count(i)

func _count(i: int) -> void:
	mission.state.eggs.steps[i] = mission.state.eggs.steps.get(i, 0) + 1
	_step(i, mission.state.eggs.steps[i])

func _step(i: int, by: int) -> void:
	if by >= int(all[i].many):
		_done(i)
	else:
		_tell(i, "step", by)

func _on_emoted(id: int, which: int) -> void:
	if not Net.is_host() or not quiet() or not id in world.people():
		return
	for i in all.size():
		if all[i].needs == "emote" and all[i].emote == Emotes.ids()[which] and not is_done(i) and _beside(i, world.sheets[id].pos):
			_done(i)

func _done(i: int, at := Vector3.INF) -> void:
	_tell(i, "done", at if at != Vector3.INF else props[i].global_position)

func host_enemy_died(enemy: Enemy) -> void:
	for i in all.size():
		if all[i].get("beat", "") == enemy.kind and not is_done(i):
			_done(i, enemy.global_position)

## The box follows you, but only while nobody looks its way.
func _walk_box(i: int, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.3
	var here := props[i].global_position
	var seen := false
	var friend := {}
	for s in world.sheets.values():
		var to: Vector3 = (here - s.pos) * Vector3(1, 0, 1)
		if to.length() < 16.0:
			seen = seen or LevelPlan.toward(s.yaw).dot(to.normalized()) > 0.25
			if friend.is_empty() or here.distance_to(s.pos) < here.distance_to(friend.pos):
				friend = s
	if seen or friend.is_empty() or here.distance_to(friend.pos) < 4.0:
		return
	var island: Dictionary = mission.plan.islands[all[i].island]
	var way: Vector3 = ((friend.pos - here) * Vector3(1, 0, 1)).normalized()
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var to := here + way.rotated(Vector3.UP, turn) * 1.8
		var free := func(p: Vector3): return LevelPlan.depth(island, p - island.center) > 1.2 and LevelPlan.is_clear(island, p - island.center, 0.7)
		if free.call(to) and free.call((to + here) / 2.0):
			_wait = HOP + 0.5
			_tell(i, "go", to)
			return

## Twenty sides decide what lies under it.
func _roll_die(i: int) -> void:
	var number: int = Mission.wanted.get("die", randi_range(1, 20))
	_tell(i, "roll", number)
	mission._in(EggProp.ROLL + 0.5, func():
		_done(i)
		world.host_give_loot(props[i].global_position + Vector3.UP * 0.4, func(stats): return drop(number, world.level, stats.gold_find)))

static func drop(number: int, level: int, gold_find: float) -> Dictionary:
	var out := {"gold": roundi(number * 2.0 * (1.0 + gold_find) * (1.0 + 0.2 * (level - 1)) * Modifiers.value("gold")) if number > 1 else 1, "xp": 0, "items": [], "consumables": []}
	if number >= 8:
		out.consumables.append(Loot.consumable())
	if number == 20:
		out.items.append(Loot.make(GameData.items().keys().pick_random(), 3 if randf() < 0.25 else 2, clampi(level, 1, 30)))
	elif number >= 14:
		out.items.append(Loot.item(level, "chest", {}, 0.05 * (number - 13)))
	return out
