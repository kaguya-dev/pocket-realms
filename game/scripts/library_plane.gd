extends DesertFoe
## Paper Squadron: a leader and its three wingmen. It keeps away and sends them one after the other: each
## swoops along a marked lane that goes right through where you stand, from another side every time.
## Three misses in a row and the leader forgets how to fly for a moment.

const NEAR := 4.5
const FAR := 8.5
const REACH := 3.4               ## a lane begins and ends so far from you
const WIDE := 1.3
const WAIT := 1.0
const EVERY := 0.5
const SIDES := [-0.9, 0.9, 0.0]  ## where they come from, seen from the leader

var _hits := 0

func on_show(what: String, d: Array) -> void:
	match what:
		"swoop": parts.swoop(d[0], d[1], d[2], d[3], d[4])
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 8.0)
	if to.length() > FAR:
		return _walk(to, data.speed, delta)
	if _sky_is_free() and _ask_turn():
		_send()
		return Vector3.ZERO
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around + to.normalized() * clampf(to.length() - NEAR - 1.0, -1.5, 1.0), data.speed * 0.7, delta)

## One squadron at a time, two in a big party. Three of them drew a dozen lanes over each other.
func _sky_is_free() -> bool:
	var flying: int = world.enemies.values().filter(func(e): return e != self and e.kind == kind and not e.is_dead() and not e._plan.is_empty()).size()
	return flying < (2 if world.sheets.size() >= 4 else 1)

func _send() -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	_hits = 0
	var steps := []
	for i in 3:
		steps.append([i * EVERY, _aim.bind(i)])
	steps.append([2 * EVERY + WAIT + 0.4, func():
		if _hits > 0:
			_plan = [[2 * EVERY + WAIT + 0.7, func(): _end_turn(randf_range(1.0, 1.7))]]
			return
		_show_state(State.STAGGER)
		_tell("dizzy", [1.4])
		_plan = [[2 * EVERY + WAIT + 1.8, func(): _end_turn(randf_range(0.8, 1.5))]]])
	_start_plan(steps)

func _aim(number: int) -> void:
	_choose_target()
	if _target.is_empty():
		return
	var to := _to_target()
	visual.rotation.y = atan2(to.x, to.z)
	var yaw: float = visual.rotation.y + SIDES[number] * _side
	var middle: Vector3 = _target.pos * Vector3(1, 0, 1)
	var before := _open_way(middle, -LevelPlan.toward(yaw))
	var from := middle - LevelPlan.toward(yaw) * before
	var length := before + _open_way(middle, LevelPlan.toward(yaw))
	_mark("lane", from, yaw, length, WIDE, WAIT)
	_tell("swoop", [number, from, yaw, length, WAIT])
	_plan.append([number * EVERY + WAIT, func():
		_show_state(State.ATTACK)
		_hits += _hurt_lane(from, yaw, length, WIDE, damage * 0.8, 5.0)])
	_plan.sort_custom(func(a, b): return a[0] < b[0])

## Marks lie on the island, never beside it.
func _open_way(from: Vector3, dir: Vector3) -> float:
	var far := 0.8
	while far < REACH and _ground_at(from + dir * (far + 0.4)):
		far += 0.4
	return minf(far, REACH)
