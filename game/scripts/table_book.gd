extends "res://scripts/foe_brute.gd"
## Grumpy Rulebook: big and hard to stop. Up close it opens wide and snaps shut on everything in front
## of it. From further away it jumps, and lands flat on its face; then it has to find its page again.

const BITE := 3.9
const JAW := 110.0
const FLOP := 2.9
const JUMP := 6.5
const FLY := 0.5
const WAIT := 1.25

var _parts: TableBookLook
var _flop_wait := 1.0
var _age := randf() * 9.0
var _speed := 0.0

func _build_visual() -> void:
	super()
	_parts = TableBookLook.new(visual, 0.034)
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
		"bite": _parts.bite(d[0])
		"snap": Fx.slash(self, d[0], BITE, JAW, false, 0.0, true)
		"flop": _parts.flop(d[0], FLY)
		"land": _ghost = false          # it stays on its face for a while
		"ghost":
			super(what, d)
			if not d[0]:
				_parts.rest()
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	_flop_wait = maxf(_flop_wait - delta, 0.0)
	var to := _to_target()
	if _flop_wait <= 0.0 and to.length() > 3.6 and to.length() < 8.5 and _ask_turn():
		_flop_wait = randf_range(4.0, 6.5)
		_flop(to)
		return Vector3.ZERO
	return super(delta)

## Instead of the brute's axe.
func _slam(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("fan", global_position, yaw, BITE, JAW, WINDUP)
	_tell("bite", [WINDUP])
	_cry("foe_windup")
	_start_plan([
		[WINDUP, func():
			_show_state(State.ATTACK)
			_tell("snap", [yaw])
			if _hurt_fan(yaw, BITE, JAW, damage, 10.0) == 0:
				_plan = [[WINDUP + 0.45, func():
					_show_state(State.STAGGER)
					_tell("dizzy", [1.6])], [WINDUP + 2.05, _stand_up]]],
		[WINDUP + 0.8, _stand_up],
	])

func _flop(to: Vector3) -> void:
	var way := HauntedKit.free_way(self, to, JUMP)
	var spot := global_position + way
	visual.rotation.y = atan2(to.x, to.z)
	_show_state(State.WINDUP)
	_mark("circle", spot, 0.0, FLOP, 0.0, WAIT)
	_tell("flop", [WAIT - FLY])
	_cry("foe_windup")
	_start_plan([
		[WAIT - FLY, func():
			_tell("ghost", [true])
			_motion = way / FLY],
		[WAIT, func():
			_motion = Vector3.ZERO
			_tell("land")
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [spot, FLOP, "land"])
			world.host_hurt_area(spot, FLOP, damage * 0.85, 10.0)],
		[WAIT + 0.4, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.6])],
		[WAIT + 2.2, _stand_up],
	])
