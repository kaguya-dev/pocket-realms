extends FutureFoe
## Zipwheel: a scooter on one wheel. It zigzags: one marked dash, a quick turn, and a second one
## at where you are now. Then it is dizzy, and that is when to hit it.

const WINDUP := 0.65
const TURN := 0.6
const LEG := 7.0
const LEG_TIME := 0.32
const WIDTH := 1.4

var _legs := 0

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 14.0)
	if to.length() > 7.0:
		return _walk(to, data.speed, delta)
	if to.length() > 2.5 and _ask_turn():
		_legs = 2
		_aim(WINDUP)
		return Vector3.ZERO
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around + to.normalized() * (to.length() - 5.0) * 0.5, data.speed * 0.85, delta)

func _aim(windup: float) -> void:
	_choose_target()
	var dir := visual.basis.z if _target.is_empty() else _to_target().normalized()
	var yaw := atan2(dir.x, dir.z)
	var length := _free_way(dir, LEG)
	visual.rotation.y = yaw
	_hurt = {}
	_legs -= 1
	_show_state(State.WINDUP)
	_mark("lane", global_position, yaw, length, WIDTH, windup)
	_tell("pose", ["rev", windup])
	_cry("foe_windup")
	_start_plan([
		[windup, func():
			_show_state(State.ATTACK)
			_tell("ghost", [true])
			_motion = dir * maxf(length - 0.5, 0.0) / LEG_TIME],
		[windup + LEG_TIME, _brake],
	])

func _brake() -> void:
	_motion = Vector3.ZERO
	_tell("ghost", [false])
	if _legs > 0 and not _target.is_empty():
		_aim(TURN)
		return
	_show_state(State.STAGGER)
	_tell("dizzy", [1.5])
	_start_plan([[1.5, func(): _end_turn(randf_range(1.0, 1.8))]])

func _physics_process(delta: float) -> void:
	super(delta)
	if Net.is_host() and state == State.ATTACK:
		_hurt_touched(WIDTH * 0.5 + 0.25, damage, 6.0)
