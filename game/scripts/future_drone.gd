extends FutureFoe
## Beam Buzzer: hovers at a distance and fires a laser along a marked lane, then a fan of three
## you can stand between. Every shot empties its battery: it sinks to the floor for a moment.

const WINDUP := 0.95
const REACH := 11.0
const WIDTH := 1.3
const SPREAD := 0.5

var _fan_next := false
var _strafe_time := 0.0

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta)
	if to.length() < 4.5 and _rest < 2.0:
		return _walk(-to, data.speed * 1.1, delta)
	if to.length() > 8.5:
		return _walk(to, data.speed, delta)
	if _rest <= 0.0:
		_aim(to)
		return Vector3.ZERO
	_strafe_time -= delta
	if _strafe_time <= 0.0:
		_strafe_time = randf_range(1.0, 2.0)
		_side = -_side
	return _walk(to.cross(Vector3.UP) * _side, data.speed * 0.6, delta)

func _aim(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_tell("pose", ["aim", WINDUP])
	_cry("foe_windup")
	var lanes := []
	for turn: float in [-SPREAD, 0.0, SPREAD] if _fan_next else [0.0]:
		var dir := Vector3(sin(yaw + turn), 0, cos(yaw + turn))
		lanes.append([global_position + dir * 0.7, yaw + turn, _open_way(global_position, dir, REACH) - 0.3])
		_mark("lane", lanes[-1][0], yaw + turn, lanes[-1][2], WIDTH, WINDUP)
	_fan_next = not _fan_next
	_start_plan([
		[WINDUP, _fire.bind(lanes)],
		[WINDUP + 0.35, func():
			_show_state(State.STAGGER)
			_tell("pose", ["sink", 1.4])],
		[WINDUP + 1.75, func(): _end_turn(randf_range(1.2, 2.0))],
	])

func _fire(lanes: Array) -> void:
	_show_state(State.ATTACK)
	_cry("foe_shoot")
	for lane in lanes:
		_tell("beam", [lane[0] * Vector3(1, 0, 1), lane[1], lane[2], WIDTH, FutureBeam.LIFE])
		_hurt_lane(lane[0], lane[1], lane[2], WIDTH, damage, 4.0)
