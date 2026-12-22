extends Enemy
## Snip: circles just out of reach, then dashes along a line you can see. Afterwards it has
## to catch its breath, and that is when to hit it.

const WINDUP := 0.65
const DASH := 8.0
const DASH_TIME := 0.3
const WIDTH := 1.5

var _hurt := {}

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 14.0)
	if to.length() > 7.0:
		return _walk(to, data.speed, delta)
	if to.length() > 3.0 and _ask_turn():
		_dash(to)
		return Vector3.ZERO
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around + to.normalized() * (to.length() - 5.0) * 0.5, data.speed * 0.8, delta)

func _dash(to: Vector3) -> void:
	var dir := to.normalized()
	var yaw := atan2(dir.x, dir.z)
	var length := _free_length(dir)
	visual.rotation.y = yaw
	_hurt = {}
	_show_state(State.WINDUP)
	_mark("lane", global_position, yaw, length, WIDTH, WINDUP)
	_tell("strike", ["Dualwield_Melee_Attack_Stab", WINDUP + 0.1, 0.2, 0.3])
	_cry("foe_windup")
	var rest := WINDUP + DASH_TIME
	_start_plan([
		[WINDUP, func():
			_show_state(State.ATTACK)
			_tell("ghost", [true])
			_motion = dir * maxf(length - 0.5, 0.0) / DASH_TIME],
		[rest, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])
			_tell("dizzy", [1.3])
			_show_state(State.STAGGER)],
		[rest + 1.3, func(): _end_turn(randf_range(1.0, 2.0))],
	])

## How far it can dash without running into a tree or off the island.
func _free_length(dir: Vector3) -> float:
	var length := 1.0
	while length < DASH and _ground_at(global_position + dir * (length + 0.6)):
		length += 0.5
	var from := global_position + Vector3.UP * 0.8
	var wall := _ray(from, from + dir * length)
	return length if wall.is_empty() else maxf(from.distance_to(wall.position) - body_radius, 0.5)

func _physics_process(delta: float) -> void:
	super(delta)
	if not Net.is_host() or state != State.ATTACK:
		return
	for t in world.host_targets():
		if not _hurt.has(t.id) and ((t.pos - global_position) * Vector3(1, 0, 1)).length() < WIDTH * 0.5 + 0.25:
			_hurt[t.id] = true
			world.host_hurt_player(t.id, damage, global_position, 6.0)
