extends DesertFoe
## Sand Turret: Sir Sandalot turns his bucket over and leaves one of these. It never moves, throws a
## slow ball of sand now and then, and crumbles by itself after a while.

const STAYS := 15.0
const WINDUP := 0.9
const SPEED := 6.0

var _left := STAYS

func _init() -> void:
	body_radius = 0.7

func on_show(what: String, d: Array) -> void:
	match what:
		"load": parts.load_up(d[0])
		"ball": DesertKit.wrap(world, d[0], DesertTowerLook.ball(), 0.8)
		_: super(what, d)

## Hits don't push it or stop it; it breaks quickly enough.
func _flinch(_push: Vector3) -> void: pass

func _host_think(delta: float) -> Vector3:
	_left -= delta
	if _left <= 0.0:
		_host_die()
		return Vector3.ZERO
	return super(delta)

func _host_move(delta: float) -> Vector3:
	_face(_to_target(), delta, 4.0)
	if _rest <= 0.0:
		_show_state(State.WINDUP)
		_tell("load", [WINDUP])
		_start_plan([[WINDUP, _throw], [WINDUP + 0.4, _end_turn.bind(randf_range(1.8, 2.6))]])
		return Vector3.ZERO
	return _stay()

func _throw() -> void:
	_show_state(State.ATTACK)
	_choose_target()
	if _target.is_empty():
		return
	var dir := _to_target().normalized()
	world.spawn_shot({"from": global_position + Vector3.UP * 1.2 + dir * 0.7, "dir": dir, "speed": SPEED, "life": 2.0, "radius": 0.35,
		"damage": damage, "team": "foe", "look": "acorn", "push": 4.0})
	_tell("ball", [world._next_shot - 1])
