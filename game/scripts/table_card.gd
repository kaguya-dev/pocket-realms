extends DesertFoe
## Card Shark: circles you, turns its edge to you and shoots along a marked lane. Then the same way
## back, a little faster. Afterwards it is stuck in the board and has to pull itself out.

const FAR := 8.0
const WIDE := 1.5
const AIM := 0.9
const BACK := 0.75
const DASH := 0.28

func on_show(what: String, d: Array) -> void:
	match what:
		"aim": parts.aim(d[0])
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 10.0)
	if to.length() > 7.0:
		return _walk(to, data.speed, delta)
	if to.length() > 1.5 and _ask_turn():
		_show_state(State.WINDUP)
		_cry("foe_windup")
		_start_plan([[0.0, _aim.bind(0.0, 0)]])
		return Vector3.ZERO
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around + to.normalized() * (to.length() - 5.0) * 0.5, data.speed * 0.75, delta)

func _aim(now: float, number: int) -> void:
	_choose_target()
	if _target.is_empty():
		_drop_plan()
		return
	var to := _to_target()
	var wait := AIM if number == 0 else BACK
	# Always past you, so it matters where you go and not how far.
	var way := HauntedKit.free_way(self, to.normalized() * (to.length() + 2.5), FAR)
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	var from := global_position
	var length := way.length() + 0.6
	_mark("lane", from, yaw, length, WIDE, wait)
	_tell("aim", [wait])
	_plan = [
		[now + wait, func():
			_show_state(State.ATTACK)
			_tell("ghost", [true])
			_motion = way / DASH
			_hurt_lane(from, yaw, length, WIDE, damage if number == 0 else damage * 0.8, 5.0)],
		[now + wait + DASH, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])],
		[now + wait + DASH + 0.25, _aim.bind(now + wait + DASH + 0.25, 1)] if number == 0 else [now + wait + DASH + 0.2, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.3])],
	]
	if number == 1:
		_plan.append([now + wait + DASH + 1.5, func(): _end_turn(randf_range(0.6, 1.3))])
