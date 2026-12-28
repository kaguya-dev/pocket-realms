class_name BotSense
extends RefCounted
## What somebody without eyes knows about trouble: which warnings they have noticed, when they understood them,
## which way out they take and what is about to touch them. The bots and the test players (dev/balance_check,
## dev/sim_player_check) share it. `how`: {react: [middle, spread] in seconds, sees: share noticed at all}.

var world: Node
var how := {"react": [0.5, 0.15], "sees": 0.8}
var room := 0.0                ## metres a warning seems larger than it is, for the careful
var seen := {}                 ## thing -> it has been reacted to
var _due := {}                 ## warning -> when it is understood

func _init(the_world: Node, the_way := {}) -> void:
	world = the_world
	how.merge(the_way, true)

func things() -> Array: return world.get_tree().get_nodes_in_group("foe_things")

## The warning that belongs to a thing, or null.
static func mark_of(node: Node) -> FoeMark:
	if node is FoeMarble:
		return node._mark if is_instance_valid(node._mark) else null
	return node as FoeMark

func _covers(mark: FoeMark, pos: Vector3) -> bool:
	if room <= 0.0:
		return Diary.covers(mark, pos)
	var p := mark.to_local(pos) * Vector3(1, 0, 1)
	match mark._shape:
		"circle": return p.length() < mark._a + room
		"fan": return p.length() < mark._a + room and absf(rad_to_deg(atan2(p.x, p.z))) < mark._b / 2.0 + rad_to_deg(room / maxf(p.length(), 0.8))
		"lane": return p.z > -room and p.z < mark._a + room and absf(p.x) < mark._b / 2.0 + room
	return false

## Like a person: a warning is noticed or not, understood a moment after it appears or after stepping on
## it, and then left at once. Zero: nothing to leave.
func way_out(at: Vector3) -> Vector3:
	var now: float = world.now()
	for node: Node in things():
		var mark := mark_of(node)
		if mark == null:
			if node is FutureBlock and not node._landed and node.covers(at) and knows(node, now):
				return inward(at, at - node.global_position)
			if node is DesertGlare and node.is_hot() and ((at - node.global_position) * Vector3(1, 0, 1)).length() < DesertGlare.RADIUS + 1.0 and knows(node, now):
				return inward(at, at - node.global_position)
			if node is CircusGold and node.covers(at) and knows(node, now):       # the only good places are the ones that are left
				return inward(at, node.refuge(at) - at)
			continue
		if mark._done or not _covers(mark, at) or not knows(mark, now):
			continue
		var p := mark.to_local(at) * Vector3(1, 0, 1)
		match mark._shape:
			"circle": return inward(at, at - mark.global_position)
			"fan": return inward(at, at - mark.global_position if mark._b < 200.0 else mark.global_position - at)
			"lane": return inward(at, mark.global_basis.x * (1.0 if p.x >= 0.0 else -1.0))
	return Vector3.ZERO

func knows(node: Node, now: float) -> bool:
	var id := node.get_instance_id()
	if not _due.has(id):
		_due[id] = now + maxf(randfn(how.react[0], how.react[1]), 0.18) if randf() < how.sees else INF
	return now >= _due[id]

## Would a step there lead onto a warning? Only for those already understood.
func is_warned(at: Vector3) -> bool:
	for node: Node in things():
		var mark := mark_of(node)
		if mark and not mark._done and _covers(mark, at) and world.now() >= _due.get(mark.get_instance_id(), INF):
			return true
		if node is CircusGold and node.covers(at) and world.now() >= _due.get(node.get_instance_id(), INF):
			return true
	return false

## "Not one step!" Whoever has understood it stands where they are.
func holds_still() -> bool: return things().any(func(node): return node is CircusStill and node.is_on() and knows(node, world.now()))

## Never over the edge.
func inward(at: Vector3, way: Vector3) -> Vector3:
	way = (way * Vector3(1, 0, 1)).normalized()
	if way == Vector3.ZERO:
		way = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var plan: LevelPlan = world.realm.plan
	var room: int = world.mission.state.at
	if not plan.inside(room, at + way * 2.0, 0.6):
		way = (way + (plan.islands[room].center - at).normalized() * 1.5).normalized()
	return way

## Something without a mark is about to touch it. True once for each thing.
func sudden(at: Vector3) -> bool:
	for node: Node in things():
		var id := node.get_instance_id()
		if seen.has(id):
			continue
		var from: Vector3 = (at - node.global_position) * Vector3(1, 0, 1) if node is Node3D else Vector3.INF
		var near := false
		if node is FoeWave:
			near = from.length() - node._radius < 1.3 and from.length() > node._radius
		elif node is FoeVolley:
			near = range(node._angles.size()).any(func(i): return not node._gone.has(i) and (from - node._offset(i)).length() < 1.5)
		elif node is FutureSweep and node._age > node._warn:
			for beam: Node3D in node._beams:
				var p := from.rotated(Vector3.UP, -beam.get_parent().global_rotation.y)
				near = near or p.z > 0.0 and absf(p.x) < 1.4
			if near:
				seen[id] = true
				world.get_tree().create_timer(1.2).timeout.connect(func(): seen.erase(id))      # it comes round again
				return true
		if near:
			seen[id] = true
			return true
	for shot: Shot in world._shots.values():
		if shot.is_foes() and not seen.has(shot.get_instance_id()) and shot.global_position.distance_to(at + Vector3.UP) < 1.8:
			seen[shot.get_instance_id()] = true
			return true
	return false
