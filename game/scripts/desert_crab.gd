extends DesertFoe
## Bucket Crab: weak alone, comes in crowds. It scuttles around you sideways, darts in and snaps
## with both claws. Then it hides under its bucket for a moment, and that is when to hit it.

const REACH := 2.5
const ARC := 120.0
const DART := 0.35
const WINDUP := 0.85
const HIDE := 1.0

func on_show(what: String, d: Array) -> void:
	match what:
		"claws": parts.raise(d[0])
		"snap":
			parts.snap()
			Fx.slash(self, d[0], REACH * 1.05, ARC, false, 0.0, false)
		"hide": parts.hide(d[0])
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 11.0)
	if to.length() < 5.6 and _ask_turn():
		_dart(to)
		return Vector3.ZERO
	if to.length() > 5.2:
		return _walk(to, data.speed, delta)
	# Crabs go round you, never straight at you.
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around - to.normalized() * maxf(3.8 - to.length(), 0.0) * 2.0, data.speed * 0.7, delta)

func _dart(to: Vector3) -> void:
	var way := HauntedKit.free_way(self, to, maxf(to.length() - 1.6, 0.0)) if to.length() > 1.7 else Vector3.ZERO
	_show_state(State.WALK)
	_tell("ghost", [true])
	_start_plan([
		[0.01, func(): _motion = way / DART],
		[DART, _threaten],
		[DART + WINDUP, _snap],
		[DART + WINDUP + 0.25, func():
			_show_state(State.STAGGER)
			_tell("hide", [HIDE])],
		[DART + WINDUP + 0.25 + HIDE, func(): _end_turn(randf_range(0.8, 1.7))],
	])

func _threaten() -> void:
	_motion = Vector3.ZERO
	_tell("ghost", [false])
	_choose_target()
	if not _target.is_empty():
		var to := _to_target()
		visual.rotation.y = atan2(to.x, to.z)
	_show_state(State.WINDUP)
	_mark("fan", global_position, visual.rotation.y, REACH, ARC, WINDUP)
	_tell("claws", [WINDUP])
	_cry("foe_windup")

func _snap() -> void:
	_show_state(State.ATTACK)
	_tell("snap", [visual.rotation.y])
	_hurt_fan(visual.rotation.y, REACH, ARC, damage, 5.0)
