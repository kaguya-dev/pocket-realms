extends "res://scripts/foe_mage.gd"
## Rattlecup: keeps its distance and throws its dice. Either three at once, onto circles around you with
## room in between, or two that roll straight at you. It rattles before it throws.

const DIE := 1.55
const APART := 3.5
const PAINTS := [TableKit.IVORY, TableKit.SKY, TableKit.BRASS]

var _parts: TableCupLook
var _age := randf() * 9.0
var _speed := 0.0

func _build_visual() -> void:
	super()
	_parts = TableCupLook.new(visual)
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
		"rattle": _parts.rattle(d[0])
		"dice":
			for i in d[1]:
				DesertKit.wrap(world, d[0] + i, TableKit.small_die(PAINTS[i % 3]), d[2])
		"ghost":
			super(what, d)
			if not d[0]:
				_parts.rest()
		_: super(what, d)

func _cast(to: Vector3) -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	visual.rotation.y = atan2(to.x, to.z)
	_tell("rattle", [WINDUP])
	if _lob_next:
		_start_plan([[WINDUP, _roll], [WINDUP + 0.45, _roll], [WINDUP + 1.3, func(): _end_turn(randf_range(1.0, 1.7))]])
	else:
		_start_plan([[WINDUP, _throw], [WINDUP + 1.2, func(): _end_turn(randf_range(1.0, 1.7))]])
	_lob_next = not _lob_next

func _roll() -> void:
	_show_state(State.ATTACK)
	_choose_target()
	if _target.is_empty():
		return
	var dir := _to_target().normalized()
	visual.rotation.y = atan2(dir.x, dir.z)
	world.spawn_shot({"from": global_position + Vector3.UP * 0.8, "dir": dir, "speed": SPEED, "life": 1.9, "radius": 0.35, "damage": damage * 0.8, "team": "foe", "look": "thorn", "push": 4.0})
	_tell("dice", [world._next_shot - 1, 1, 1.0])
	_cry("foe_shoot")

## One onto you, two beside you, in a triangle that turns every time.
func _throw() -> void:
	_show_state(State.ATTACK)
	_choose_target()
	if _target.is_empty():
		return
	var middle: Vector3 = _target.pos * Vector3(1, 0, 1)
	var turn := randf() * TAU
	var first: int = world._next_shot
	for i in 3:
		var spot := middle if i == 0 else middle + Vector3(sin(turn + i * 2.1), 0, cos(turn + i * 2.1)) * APART
		var time := FLIGHT + 0.15 * i
		var to := (spot - global_position) * Vector3(1, 0, 1)
		# Owner 0: once they fly, breaking the cup no longer takes the marks away.
		Net.world_event.rpc("foe_mark", [0, "circle", spot, 0.0, DIE, 0.0, time])
		world.spawn_shot({"from": global_position + Vector3.UP * 1.4, "dir": to.normalized(), "speed": to.length() / time, "life": time, "radius": 0.0,
			"lob": 4.5, "splash": DIE, "damage": damage, "team": "foe", "look": "thorn", "push": 4.0})
	_tell("dice", [first, 3, 1.35])
	_cry("foe_shoot")
