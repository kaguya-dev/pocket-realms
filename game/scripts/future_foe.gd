class_name FutureFoe
extends Enemy
## What the toys of Neon Skyworks share: a body built in code and moves along marked lanes.

var toy: FutureToy
var _speed := 0.0            ## how fast it really moves, on every PC
var _seen := Vector3.INF
var _hurt := {}              ## players already hit by this dash

func _build_visual() -> void:
	super()
	toy = load(data.dress).new(visual)
	toy.pop_up()

func _process(delta: float) -> void:
	super(delta)
	var here := global_position * Vector3(1, 0, 1)
	if _seen.is_finite() and delta > 0.0:
		_speed = lerpf(_speed, minf(here.distance_to(_seen) / delta, 20.0), 1.0 - exp(-10.0 * delta))
	_seen = here
	if state != State.DEAD:
		toy.move(delta, _speed)

func _show_state(new_state: int) -> void:
	if state == new_state:
		return
	super(new_state)
	visual.waddle *= toy.waddles
	toy.mood(state)

func _show_death() -> void:
	super()
	toy.fall()

func on_show(what: String, d: Array) -> void:
	match what:
		"pose": toy.pose(d[0], d[1])
		"beam": FoeFx.add(world, id, FutureBeam.new(d[2], d[3], d[4]), d[0], d[1])
		_: super(what, d)

# --- Host ---

## How far it can go this way without hitting a tree or leaving the island.
func _free_way(dir: Vector3, most: float) -> float:
	var length := 1.0
	while length < most and _ground_at(global_position + dir * (length + 0.6)):
		length += 0.5
	return minf(length, _open_way(global_position, dir, most))

## How far a laser reaches before something solid stops it.
func _open_way(from: Vector3, dir: Vector3, most: float) -> float:
	from += Vector3.UP * 0.8
	var wall := _ray(from, from + dir * most)
	return most if wall.is_empty() else maxf(from.distance_to(wall.position) - body_radius, 0.5)

## Hurts everyone standing in a "lane" mark. Returns how many.
func _hurt_lane(from: Vector3, yaw: float, length: float, width: float, amount: float, push: float) -> int:
	var hit := 0
	for t in world.host_targets():
		var to: Vector3 = ((t.pos - from) * Vector3(1, 0, 1)).rotated(Vector3.UP, -yaw)
		if absf(to.x) < width / 2.0 + 0.1 and to.z > -0.2 and to.z < length + 0.1 and absf(t.pos.y - from.y) < 2.5:
			world.host_hurt_player(t.id, amount, t.pos - Vector3(signf(to.x + 0.01), 0, 0).rotated(Vector3.UP, yaw), push)
			hit += 1
	return hit

## Hurts everyone it touches while dashing, once each. Looks along the whole way since the last
## step, so it can't jump past anyone when the game stutters.
func _hurt_touched(reach: float, amount: float, push: float) -> void:
	var was := global_position - get_position_delta()
	for t in world.host_targets():
		var near := Geometry3D.get_closest_point_to_segment(t.pos, was, global_position)
		if not _hurt.has(t.id) and ((t.pos - near) * Vector3(1, 0, 1)).length() < reach:
			_hurt[t.id] = true
			world.host_hurt_player(t.id, amount, global_position, push)
