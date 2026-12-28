extends CircusFoe
## Encore: a poodle that jumps through everything. She circles you, crouches, and leaps onto a marked spot; then she does it
## again, because nobody stops at one. After the second leap she waits for applause.

const FAR := 7.0
const LAND := [1.75, 1.5]
const WAIT := [0.95, 0.9]
const FLY := 0.42

func on_show(what: String, d: Array) -> void:
	match what:
		"leap": parts.leap(d[0], FLY)
		"bow": parts.bow(d[0])
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 10.0)
	if to.length() > 7.0:
		return _walk(to, data.speed, delta)
	if to.length() > 1.8 and _ask_turn():
		_cry("foe_windup")
		_start_plan([[0.0, _aim.bind(0.0, 0)]])
		return Vector3.ZERO
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around + to.normalized() * (to.length() - 5.0) * 0.5, data.speed * 0.8, delta)

func _aim(now: float, number: int) -> void:
	_choose_target()
	if _target.is_empty():
		_drop_plan()
		return
	var to := _to_target()
	var wait: float = WAIT[number]
	var wide: float = LAND[number]
	var way := HauntedKit.free_way(self, to, FAR)
	var spot := global_position + way
	visual.rotation.y = atan2(to.x, to.z)
	_show_state(State.WINDUP)
	_mark("circle", spot, 0.0, wide, 0.0, wait)
	_tell("leap", [wait - FLY])
	var land := now + wait
	_plan = [
		[land - FLY, func():
			_tell("ghost", [true])
			_motion = way / FLY],
		[land, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [spot, wide, "land"])
			world.host_hurt_area(spot, wide, damage * (1.0 if number == 0 else 0.8), 6.0)],
		[land + 0.2, _aim.bind(land + 0.2, 1)] if number == 0 else [land + 0.25, func():
			_show_state(State.STAGGER)
			_tell("bow", [1.5])],
	]
	if number == 1:
		_plan.append([land + 1.8, func(): _end_turn(randf_range(0.6, 1.3))])
