extends Enemy
## Wind-up Skeleton: weak alone. A crowd surrounds you, and two at a time step in to swing.

const REACH := 2.3
const ARC := 100.0
const WINDUP := 0.6

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta)
	if _attacking == 0 and to.length() < 6.0:
		_ask_turn()
	if to.length() > 7.0:
		_attacking = 0         # it got away: let someone closer have the turn
	if _attacking != 0:
		if to.length() < 1.7:
			_swing(to)
			return Vector3.ZERO
		return _walk(to, data.speed * 1.15, delta)
	# Waiting for a turn: rush in, then shuffle around the player at a safe distance.
	if to.length() > 4.2:
		return _walk(to, data.speed, delta)
	var around := to.cross(Vector3.UP).normalized() * _side
	var too_close := maxf(3.7 - to.length(), 0.0)
	return _walk(around - to.normalized() * too_close * 3.0, data.speed * (0.4 + 0.3 * minf(too_close, 1.0)), delta)

func _swing(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("fan", global_position, yaw, REACH, ARC, WINDUP)
	_tell("strike", ["1H_Melee_Attack_Chop", WINDUP, 0.5, 0.58])
	_cry("foe_windup")
	_start_plan([
		[WINDUP, func():
			_show_state(State.ATTACK)
			_hurt_fan(yaw, REACH, ARC, damage, 5.0)],
		[WINDUP + 0.55, func(): _end_turn(randf_range(0.9, 1.7))],
	])
