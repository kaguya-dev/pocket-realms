extends CircusFoe
## Mister Nobody: says nothing, but builds a wall that nobody can see, right in front of him, and pushes it at you. The mark on the
## floor shows how broad it is. Walk to the side; it only knows forward. Afterwards he leans on it, and it is gone.

const LONG := 8.0
const WIDE := 3.6
const WAIT := 1.25

func on_show(what: String, d: Array) -> void:
	match what:
		"wall":
			parts.feel_it(d[3])
			FoeFx.add(world, id, CircusWall.new(d[2], WIDE, d[3]), d[0], d[1])
		"slip": parts.slip(d[0])
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 8.0)
	if to.length() < 6.8 and _ask_turn():
		_push(to)
		return Vector3.ZERO
	if to.length() > 6.0:
		return _walk(to, data.speed, delta)
	return _walk(to.cross(Vector3.UP).normalized() * _side - to.normalized() * maxf(4.0 - to.length(), 0.0), data.speed * 0.7, delta)

func _push(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	var from := global_position + LevelPlan.toward(yaw) * 0.7
	var length := maxf(HauntedKit.free_way(self, to.normalized() * LONG, LONG).length() - 0.4, 2.4)
	_show_state(State.WINDUP)
	_mark("lane", from, yaw, length, WIDE, WAIT)
	_tell("wall", [from, yaw, length, WAIT])
	_cry("foe_windup")
	_start_plan([
		[WAIT, func():
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [from + LevelPlan.toward(yaw) * length * 0.5, 1.6, "land"])
			_hurt_lane(from, yaw, length, WIDE, damage, 9.0)],
		[WAIT + 0.6, func():
			_show_state(State.STAGGER)
			_tell("slip", [1.5])],
		[WAIT + 2.2, func(): _end_turn(randf_range(1.0, 1.8))],
	])
