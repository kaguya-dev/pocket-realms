extends DesertFoe
## Lashmark: a bookmark that has had enough of being closed in. It rears up and cracks like a whip along a
## marked line, twice. If it only hits air both times, it ties itself into a bow.

const FAR := 7.2
const WIDE := 1.4
const AIM := 0.95
const AGAIN := 0.8

var _hits := 0

func on_show(what: String, d: Array) -> void:
	match what:
		"lash": parts.lash(d[0], d[1])
		"bow": parts.tie(d[0])
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 9.0)
	if to.length() > FAR - 1.2:
		return _walk(to, data.speed, delta)
	if _ask_turn():
		_hits = 0
		_show_state(State.WINDUP)
		_cry("foe_windup")
		_start_plan([[0.0, _crack.bind(0.0, 0)]])
		return Vector3.ZERO
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around + to.normalized() * clampf(to.length() - 4.6, -1.0, 1.0), data.speed * 0.7, delta)

func _crack(now: float, number: int) -> void:
	_choose_target()
	if _target.is_empty():
		_drop_plan()
		return
	var to := _to_target()
	var yaw := atan2(to.x, to.z)
	var from := global_position
	var wait := AIM if number == 0 else AGAIN
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("lane", from, yaw, FAR, WIDE, wait)
	_tell("lash", [wait, FAR])
	_plan = [[now + wait, func():
		_show_state(State.ATTACK)
		_hits += _hurt_lane(from, yaw, FAR, WIDE, damage if number == 0 else damage * 0.8, 6.0)]]
	var then := now + wait + 0.4
	if number == 0:
		_plan.append([then, _crack.bind(then, 1)])
	else:
		_plan.append([then, func():
			if _hits == 0:
				_show_state(State.STAGGER)
				_tell("bow", [1.5])
				_tell("dizzy", [1.5])
				_plan = [[then + 1.6, func(): _end_turn(randf_range(0.7, 1.4))]]
			else:
				_end_turn(randf_range(1.0, 1.7))])
