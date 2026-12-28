extends "res://scripts/foe_brute.gd"
## The Great Bruno: big, slow and proud. Up close he slams his barbell down in front of him, and it rolls on along a lane until it
## has had enough. From further away he only throws it. Without it he has to rest his arms.

const BLOW := 2.7
const FRONT := 2.3
const ROLL := 7.5
const WIDE := 2.3
const WAIT := 1.25
const LATER := 0.7               ## until it rolls on

var _parts: CircusStrongLook
var _age := randf() * 9.0
var _speed := 0.0
var _throw_wait := 1.5

func _build_visual() -> void:
	super()
	_parts = CircusStrongLook.new(visual, 0.034)
	_parts.toy.scale = Vector3.ONE * 0.05
	create_tween().tween_property(_parts.toy, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	super(delta)
	visual.waddle = 0.0
	if state != State.DEAD:
		_age += delta
		_speed = lerpf(_speed, 2.5 if state == State.WALK else 0.0, 1.0 - exp(-10.0 * delta))
		_parts.move(_age, _speed, delta, state == State.STAGGER)

func _show_death() -> void:
	super()
	_parts.fall()

func show_hit() -> void:
	super()
	_parts.hit()

func on_show(what: String, d: Array) -> void:
	match what:
		"lift": _parts.lift(d[0])
		"roll":
			_parts.let_go()
			FoeFx.add(world, id, CircusRoller.new(d[2], 0.55), d[0], d[1])
		"again": _parts.pick_up()
		"ghost":
			super(what, d)
			if not d[0]: _parts.rest()
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	_throw_wait = maxf(_throw_wait - delta, 0.0)
	var to := _to_target()
	if _throw_wait <= 0.0 and to.length() > 4.5 and to.length() < 9.0 and _ask_turn():
		_throw_wait = randf_range(4.5, 7.0)
		_slam(to)
		return Vector3.ZERO
	return super(delta)

## Instead of the brute's axe.
func _slam(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	var way := LevelPlan.toward(yaw)
	var spot := global_position + way * FRONT
	var length := HauntedKit.free_way(self, way * (FRONT + ROLL), FRONT + ROLL).length() - FRONT
	_show_state(State.WINDUP)
	_mark("circle", spot, 0.0, BLOW, 0.0, WAIT)
	if length > 1.5:
		_mark("lane", spot, yaw, length, WIDE, WAIT + LATER)
	_tell("lift", [WAIT])
	_cry("foe_windup")
	_start_plan([
		[WAIT, func():
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [spot, BLOW, "boss_slam"])
			world.host_hurt_area(spot, BLOW, damage, 10.0)],
		[WAIT + LATER, func():
			_tell("roll", [spot, yaw, maxf(length, 0.5)])
			if length > 1.5:
				BossBits.hurt_lane(world, spot, yaw, length, WIDE, damage * 0.7, 8.0)],
		[WAIT + LATER + 0.4, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.7])],
		[WAIT + LATER + 2.2, func():
			_tell("again")
			_stand_up()],
	])
