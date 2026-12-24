extends DesertFoe
## Pushy Pawn: weak alone, comes in crowds. It crouches, then hops onto the square you stand on.
## Landing next to nobody makes it wobble, and that is when to hit it.

const SQUARE := 2.7
const FAR := 5.0
const WAIT := 0.85
const FLY := 0.35

var _spot := Vector3.ZERO

func on_show(what: String, d: Array) -> void:
	match what:
		"hop": parts.hop(d[0], FLY)
		"land":
			_ghost = false          # without rest(), or it would not bounce
			Fx.dust(world, d[0], TableKit.IVORY, 7, 0.35)
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 9.0)
	if to.length() < FAR + 0.6 and _ask_turn():
		_jump(to)
		return Vector3.ZERO
	if to.length() > 4.4:
		return _walk(to, data.speed, delta)
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around - to.normalized() * maxf(3.2 - to.length(), 0.0) * 2.0, data.speed * 0.6, delta)

func _jump(to: Vector3) -> void:
	var way := HauntedKit.free_way(self, to, FAR)
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	_spot = global_position + way
	var corner := _spot - Vector3(sin(yaw), 0, cos(yaw)) * SQUARE * 0.5
	_show_state(State.WINDUP)
	_mark("lane", corner, yaw, SQUARE, SQUARE, WAIT)
	_tell("hop", [WAIT - FLY])
	_cry("foe_windup")
	_start_plan([
		[WAIT - FLY, func():
			_tell("ghost", [true])
			_motion = way / FLY],
		[WAIT, func():
			_motion = Vector3.ZERO
			_show_state(State.ATTACK)
			_tell("land", [_spot])
			var hit := _hurt_lane(corner, yaw, SQUARE, SQUARE, damage, 6.0)
			if hit == 0:
				_plan = [[WAIT + 0.3, func():
					_show_state(State.STAGGER)
					_tell("dizzy", [1.1])], [WAIT + 1.4, func(): _end_turn(randf_range(0.4, 1.0))]]],
		[WAIT + 0.6, func(): _end_turn(randf_range(0.7, 1.3))],
	])
