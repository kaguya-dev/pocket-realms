extends DesertFoe
## Wigglesnake: dives into the sand and runs at you as a moving heap. It bursts out on a circle you
## can see and bites straight ahead at once. Then it has a knot in its tail for a moment.

const BURST := 1.6
const DIVE := 0.4
const RUN := 0.95                ## seconds under the sand
const FAR := 7.0
const COIL := 0.7
const LONG := 4.4
const WIDE := 1.4

var _spot := Vector3.ZERO
var _yaw := 0.0

func on_show(what: String, d: Array) -> void:
	match what:
		"dive": parts.dive(d[0])
		"burst":
			parts.surface()
			Fx.ring(world, d[0], BURST, DesertKit.SAND.lightened(0.2))
			Fx.dust(world, d[0], DesertKit.SAND, 14, 0.5)
		"coil": parts.coil(d[0])
		"bite": parts.bite(LONG)
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 10.0)
	if to.length() > 7.5:
		return _walk(to, data.speed, delta)
	if to.length() > 1.5 and _ask_turn():
		_dive()
		return Vector3.ZERO
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around + to.normalized() * (to.length() - 5.2) * 0.5, data.speed * 0.75, delta)

func _dive() -> void:
	_show_state(State.WINDUP)
	_tell("dive", [DIVE])
	_cry("foe_windup")
	_start_plan([
		[DIVE, _run_under],
		[DIVE + RUN, _burst],
		[DIVE + RUN + 0.3, _aim],
		[DIVE + RUN + 0.3 + COIL, _bite],
		[DIVE + RUN + 0.6 + COIL, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.4])],
		[DIVE + RUN + 2.0 + COIL, func(): _end_turn(randf_range(1.0, 2.0))],
	])

func _run_under() -> void:
	_choose_target()
	if _target.is_empty():
		_drop_plan()
		return
	var way := HauntedKit.free_way(self, _to_target(), FAR)
	_spot = global_position + way
	_mark("circle", _spot, 0.0, BURST, 0.0, RUN)
	_tell("ghost", [true])
	_motion = way / RUN

func _burst() -> void:
	_motion = Vector3.ZERO
	_show_state(State.ATTACK)
	_tell("burst", [_spot])
	_tell("ghost", [false])
	world.host_hurt_area(_spot, BURST, damage, 6.0)

func _aim() -> void:
	_choose_target()
	if not _target.is_empty():
		var to := _to_target()
		visual.rotation.y = atan2(to.x, to.z)
	_yaw = visual.rotation.y
	_show_state(State.WINDUP)
	_mark("lane", global_position, _yaw, LONG, WIDE, COIL)
	_tell("coil", [COIL])

func _bite() -> void:
	_show_state(State.ATTACK)
	_tell("bite")
	_hurt_lane(global_position, _yaw, LONG, WIDE, damage * 0.8, 5.0)
