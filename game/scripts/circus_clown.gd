extends CircusFoe
## Roly-Poly: a clown with a weight in his foot, so he never falls over. He leans back as far as he can and then bowls along
## a marked lane. If nobody was in the way he rocks to and fro for a while, and that is when to hit him.

const FAR := 5.4
const WIDE := 1.7
const WAIT := 0.85
const DASH := 0.34

func on_show(what: String, d: Array) -> void:
	match what:
		"lean": parts.lean(d[0], DASH)
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 9.0)
	if to.length() < FAR and _ask_turn():
		_bowl(to)
		return Vector3.ZERO
	if to.length() > 4.2:
		return _walk(to, data.speed, delta)
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around - to.normalized() * maxf(3.0 - to.length(), 0.0) * 2.0, data.speed * 0.6, delta)

func _bowl(to: Vector3) -> void:
	var way := HauntedKit.free_way(self, to.normalized() * (to.length() + 1.4), FAR)
	var from := global_position
	var yaw := atan2(to.x, to.z)
	var length := way.length() + 0.7
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("lane", from, yaw, length, WIDE, WAIT)
	_tell("lean", [WAIT])
	_cry("foe_windup")
	_start_plan([
		[WAIT, func():
			_tell("ghost", [true])
			_show_state(State.ATTACK)
			_motion = way / DASH
			if _hurt_lane(from, yaw, length, WIDE, damage, 6.0) == 0:
				_plan[-1] = [WAIT + DASH + 0.15, func():
					_show_state(State.STAGGER)
					_tell("dizzy", [1.2])
					_plan = [[WAIT + DASH + 1.35, func(): _end_turn(randf_range(0.4, 1.0))]]]],
		[WAIT + DASH, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])],
		[WAIT + DASH + 0.4, func(): _end_turn(randf_range(0.7, 1.3))],
	])
