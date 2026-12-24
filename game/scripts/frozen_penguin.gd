extends FrozenFoe
## Tin Penguin: weak alone, comes in crowds. It waddles up, flops on its belly and shoots along a
## lane. Then it needs a moment to get back on its feet.

const NEAR := 5.4
const PAST := 1.6                ## slides this far past you
const LONGEST := 7.0
const WIDE := 1.35
const LEAST := 0.9               ## seconds of warning, or a little more until the next beat
const SLIDE := 0.38

var _flap := 0.0

func _process(delta: float) -> void:
	super(delta)
	if state == State.DEAD:
		return
	_flap += delta * (9.0 if state == State.WALK else 2.0)
	parts.flap(sin(_flap) * (0.35 if state == State.WALK else 0.1))

func on_show(what: String, d: Array) -> void:
	if what != "slide":
		super(what, d)
		return
	parts.flop(d[0], SLIDE)
	await get_tree().create_timer(d[0]).timeout
	if state != State.DEAD:
		Fx.dust(world, global_position, FrozenKit.SNOW, 8, 0.35)

func _show_death() -> void:
	super()
	parts.fall()

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta)
	if to.length() < NEAR and to.length() > 0.5 and _ask_turn():
		var length := _free_from(global_position, to.normalized(), minf(to.length() + PAST, LONGEST))
		if length > 1.5:
			_slide(to.normalized(), length)
			return Vector3.ZERO
		_attacking = 0
	if to.length() > 4.4:
		return _walk(to, data.speed, delta)
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around - to.normalized() * maxf(3.4 - to.length(), 0.0) * 2.0, data.speed * 0.5, delta)

func _slide(dir: Vector3, length: float) -> void:
	var hit := _on_beat(LEAST)
	var yaw := atan2(dir.x, dir.z)
	var from := global_position
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("lane", from, yaw, length + 0.6, WIDE, hit)
	_tell("slide", [hit])
	_cry("foe_windup")
	_start_plan([
		[hit, func():
			_show_state(State.ATTACK)
			_tell("ghost", [true])
			_motion = dir * length / SLIDE
			_hurt_lane(from, yaw, length + 0.6, WIDE, damage, 6.0)],
		[hit + SLIDE, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])
			_show_state(State.STAGGER)],
		[hit + SLIDE + 0.95, func():
			_tell("rest")
			_end_turn(randf_range(0.9, 1.8))],
	])
