extends FutureFoe
## Big Lifty: a forklift, and hits don't stop it. Up close the forks crash down on a wide strip;
## from afar it drives straight at you. Miss, and it is stuck and dizzy for a while.

const WINDUP := 1.05
const LONG := 4.2
const WIDE := 2.7
const DRIVE := 9.0
const DRIVE_SPEED := 10.0
const DRIVE_WIDE := 2.3

func _init() -> void:
	body_radius = 0.8

func _flinch(push: Vector3) -> void:
	if _plan.is_empty() and push.length() > 9.0:      # only heavy blows move it, and never mid-move
		super(push)

func show_hit() -> void:
	visual.flash()
	visual.squash(0.4)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 4.0)
	if to.length() < 3.4 and _ask_turn():
		_slam(to)
		return Vector3.ZERO
	if to.length() > 4.0 and to.length() < 8.0:
		if _ask_turn():
			_drive(to)
			return Vector3.ZERO
		return _walk(to, data.speed * 0.4, delta)       # creeps closer until it may drive
	return _walk(to, data.speed, delta) if to.length() > 2.6 else _settle(delta)

func _slam(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("lane", global_position, yaw, LONG, WIDE, WINDUP)
	_tell("pose", ["lift", WINDUP])
	_cry("foe_windup")
	_start_plan([[WINDUP, func():
		_show_state(State.ATTACK)
		Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1) + Vector3(sin(yaw), 0, cos(yaw)) * 2.6, WIDE * 0.7, "land"])
		_after(_hurt_lane(global_position, yaw, LONG, WIDE, damage, 11.0) == 0, WINDUP)]])

func _drive(to: Vector3) -> void:
	var dir := to.normalized()
	var length := _free_way(dir, DRIVE)
	var stop := WINDUP + maxf(length - 1.0, 0.0) / DRIVE_SPEED
	visual.rotation.y = atan2(dir.x, dir.z)
	_hurt = {}
	_show_state(State.WINDUP)
	_mark("lane", global_position, visual.rotation.y, length, DRIVE_WIDE, WINDUP)
	_tell("pose", ["rev", WINDUP])
	_cry("foe_windup")
	_start_plan([
		[WINDUP, func():
			_show_state(State.ATTACK)
			_tell("ghost", [true])
			_motion = dir * DRIVE_SPEED],
		[stop, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])
			_after(_hurt.is_empty(), stop)],
	])

func _after(missed: bool, now: float) -> void:
	if missed:
		_plan = [[now + 0.4, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.8])], [now + 2.2, _back_to_work]]
	else:
		_plan = [[now + 0.8, _back_to_work]]

func _back_to_work() -> void:
	_tell("pose", ["rest", 0.4])
	_end_turn(randf_range(0.9, 1.6))

func _physics_process(delta: float) -> void:
	super(delta)
	if Net.is_host() and state == State.ATTACK and _motion != Vector3.ZERO:
		_hurt_touched(DRIVE_WIDE * 0.5 + 0.2, damage * 0.9, 13.0)
