extends Enemy
## The chest that bites: hops after you, opens wide and snaps. When you keep away it leaps at you.

const REACH := 2.5
const ARC := 110.0
const BITE := 0.75             ## seconds of warning
const JUMP := 5.6              ## from how far it leaps
const LAND := 1.7              ## and how wide it lands
const FLIGHT := 0.8

var toy: MimicLook
var _seen := Vector3.INF
var _speed := 0.0

func _build_visual() -> void:
	visual.setup(data.scene, [], Color(look.key))
	visual.scale = Vector3.ONE * float(look.size)
	toy = MimicLook.new(visual)
	toy.pop_up()

func _process(delta: float) -> void:
	super(delta)
	var here := global_position * Vector3(1, 0, 1)
	if _seen.is_finite() and delta > 0.0:
		_speed = lerpf(_speed, minf(here.distance_to(_seen) / delta, 9.0), 1.0 - exp(-10.0 * delta))
	_seen = here
	toy.move(delta, _speed if state != State.DEAD else 0.0)

func _show_death() -> void:
	collision_layer = 0
	toy.fall()
	visual.key.visible = false
	Sound.play("chest_open", global_position)
	Fx.star(world, world.bent(global_position) + Vector3.UP, 4.0, UiKit.GOLD)
	Fx.dust(world, global_position + Vector3.UP * 0.4, Color("a9603a"), 18, 0.4)

func on_show(what: String, d: Array) -> void:
	match what:
		"bite": toy.pose("bite", d[0])
		"leap": toy.pose("leap", d[0])
		_: super(what, d)

# --- Host ---

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta)
	if _attacking == 0:
		_ask_turn()
	if _attacking != 0 and to.length() < 1.9:
		_bite(to)
		return Vector3.ZERO
	if _attacking != 0 and to.length() > 3.4 and to.length() < JUMP:
		_leap(to)
		return Vector3.ZERO
	return _walk(to, data.speed, delta) if _attacking != 0 or to.length() > 3.2 else _settle(delta)

func _bite(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("fan", global_position, yaw, REACH, ARC, BITE)
	_tell("bite", [BITE])
	_start_plan([
		[BITE, func():
			_show_state(State.ATTACK)
			_hurt_fan(yaw, REACH, ARC, damage, 7.0)],
		[BITE + 0.7, func(): _end_turn(randf_range(1.0, 1.6))],
	])

func _leap(to: Vector3) -> void:
	var spot: Vector3 = global_position + to.limit_length(JUMP)
	if not _ground_at(spot):
		_end_turn(0.8)
		return
	visual.rotation.y = atan2(to.x, to.z)
	_show_state(State.WINDUP)
	_mark("circle", spot, 0.0, LAND, 0.0, FLIGHT)
	_tell("leap", [FLIGHT])
	_start_plan([
		[0.25, func():
			_tell("ghost", [true])
			_motion = to.limit_length(JUMP) / (FLIGHT - 0.25)],
		[FLIGHT, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])
			_show_state(State.ATTACK)
			world.host_hurt_area(spot * Vector3(1, 0, 1), LAND, damage, 6.0)],
		[FLIGHT + 0.8, func(): _end_turn(randf_range(1.2, 2.0))],
	])
