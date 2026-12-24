extends "res://scripts/foe_brute.gd"
## Sir Volume: a knight who lives in an encyclopedia, big and hard to stop. Up close his lance sweeps
## everything in front of him. From further away he slams his book on the floor, and a row of paper spikes
## pops up along a marked lane. Then he has lost his page.

const SWEEP := 4.0
const ARC := 125.0
const ROW := 8.4
const WIDE := 2.4
const WAIT := 1.25

var _parts: LibraryTomeLook
var _row_wait := 1.0
var _age := randf() * 9.0
var _speed := 0.0

func _build_visual() -> void:
	super()
	_parts = LibraryTomeLook.new(visual, 0.034)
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

func on_show(what: String, d: Array) -> void:
	match what:
		"sweep": _parts.sweep(d[0])
		"swept": Fx.slash(self, d[0], SWEEP, ARC, false, 0.0, true)
		"slam": _parts.slam(d[0])
		"spikes": FoeFx.add(world, id, LibrarySpikes.new(ROW, WIDE), d[0], d[1])
		"ghost":
			super(what, d)
			if not d[0]:
				_parts.rest()
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	_row_wait = maxf(_row_wait - delta, 0.0)
	var to := _to_target()
	if _row_wait <= 0.0 and to.length() > 3.4 and to.length() < ROW and _ask_turn():
		_row_wait = randf_range(4.0, 6.5)
		_pop_up(to)
		return Vector3.ZERO
	return super(delta)

## Instead of the brute's axe.
func _slam(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("fan", global_position, yaw, SWEEP, ARC, WINDUP)
	_tell("sweep", [WINDUP])
	_cry("foe_windup")
	_start_plan([[WINDUP, func():
		_show_state(State.ATTACK)
		_tell("swept", [yaw])
		_rest_after(WINDUP, _hurt_fan(yaw, SWEEP, ARC, damage, 10.0) == 0)]])

func _pop_up(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	var from := global_position + to.normalized() * 0.9
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("lane", from, yaw, ROW, WIDE, WAIT)
	_tell("slam", [WAIT])
	_cry("foe_windup")
	_start_plan([[WAIT, func():
		_show_state(State.ATTACK)
		_tell("spikes", [from * Vector3(1, 0, 1), yaw])
		_cry("tile_flip")
		BossBits.hurt_lane(world, from, yaw, ROW, WIDE, damage * 0.85, 8.0)
		_rest_after(WAIT, true)]])

func _rest_after(now: float, missed: bool) -> void:
	if missed:
		_plan = [[now + 0.45, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.6])], [now + 2.05, _stand_up]]
	else:
		_plan = [[now + 0.8, _stand_up]]
