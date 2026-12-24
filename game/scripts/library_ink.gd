extends "res://scripts/foe_mage.gd"
## Blotty: keeps its distance and flicks ink. One blob for where you are and one for where you would like to
## go; both leave a puddle that sticks to your feet, and to everybody else's.

const DROP := 1.6
const PUDDLE := 1.75
const BESIDE := 3.6

var _parts: LibraryInkLook
var _age := randf() * 9.0
var _speed := 0.0

func _build_visual() -> void:
	super()
	_parts = LibraryInkLook.new(visual)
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
		"dip": _parts.dip(d[0])
		"ink":
			for i in d[1].size():
				DesertKit.wrap(world, d[0] + i, LibraryInkLook.drop(), 1.5)
				var blot := LibraryBlot.new(PUDDLE, d[1][i][1])
				blot.position = d[1][i][0]
				world.add_child(blot)
		"ghost":
			super(what, d)
			if not d[0]:
				_parts.rest()
		_: super(what, d)

func _cast(to: Vector3) -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	visual.rotation.y = atan2(to.x, to.z)
	_tell("dip", [WINDUP])
	_start_plan([[WINDUP, _flick], [WINDUP + 1.2, func(): _end_turn(randf_range(1.6, 2.4))]])

func _flick() -> void:
	_show_state(State.ATTACK)
	_choose_target()
	if _target.is_empty():
		return
	var middle: Vector3 = _target.pos * Vector3(1, 0, 1)
	var beside := middle + _to_target().normalized().cross(Vector3.UP) * _side * BESIDE
	_side = -_side
	var first: int = world._next_shot
	var spots := []
	for spot: Vector3 in [middle, beside]:
		if not _ground_at(spot):
			continue
		var time := FLIGHT + 0.2 * spots.size()
		var to := (spot - global_position) * Vector3(1, 0, 1)
		# Owner 0: once they fly, breaking the bottle no longer takes the marks away.
		Net.world_event.rpc("foe_mark", [0, "circle", spot, 0.0, DROP, 0.0, time])
		world.spawn_shot({"from": global_position + Vector3.UP * 1.5, "dir": to.normalized(), "speed": to.length() / time, "life": time, "radius": 0.0,
			"lob": 4.5, "splash": DROP, "damage": damage, "team": "foe", "look": "thorn", "push": 3.0})
		spots.append([spot, time])
	_tell("ink", [first, spots])
	_cry("foe_shoot")
