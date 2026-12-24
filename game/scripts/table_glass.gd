extends DesertFoe
## Minute Minder: comes close, plants its feet and lets its sand run. When the time is up a big circle
## bursts around it. One hit in time stops the clock; so does walking away.

const REACH := 4.4
const TIME := 2.3

func on_show(what: String, d: Array) -> void:
	match what:
		"run": parts.run_down(d[0])
		"up":
			Fx.ring(world, d[0], REACH, TableGlassLook.SAND)
			Fx.dust(world, d[0], TableGlassLook.SAND, 16, 0.6)
		"turn": parts.turn_over()
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta)
	if to.length() < 2.9 and _ask_turn():
		_count_down()
		return Vector3.ZERO
	if to.length() > 2.6 and _rest <= 0.4:
		return _walk(to, data.speed * 1.15, delta)
	return _walk(to.cross(Vector3.UP) * _side - to * maxf(4.6 - to.length(), 0.0), data.speed * 0.6, delta)

func _count_down() -> void:
	_show_state(State.WINDUP)
	_mark("circle", global_position, 0.0, REACH, 0.0, TIME)
	_tell("run", [TIME])
	_cry("foe_windup")
	_start_plan([
		[TIME, func():
			_show_state(State.ATTACK)
			_tell("up", [global_position])
			world.host_hurt_area(global_position, REACH, damage, 8.0)],
		[TIME + 0.4, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.4])],
		[TIME + 1.8, func():
			_show_state(State.IDLE)
			_tell("turn")],
		[TIME + 2.4, func(): _end_turn(randf_range(1.0, 1.8))],
	])
