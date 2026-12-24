extends "res://scripts/foe_brute.gd"
## Rocking Camel: big and hard to stop. Up close it rears up and comes down on a circle. From further
## away it rocks after you in three hops, each onto a circle of its own. Then its rockers have worn
## out their swing, and it needs a moment.

const HOP := 2.3
const HOP_FAR := 3.4
const HOP_FLY := 0.4
const FIRST := 1.0
const NEXT := 0.8

var _parts: DesertCamelLook
var _hop_wait := 1.0
var _age := randf() * 9.0
var _spot := Vector3.ZERO

func _build_visual() -> void:
	super()
	_parts = DesertCamelLook.new(visual)
	_parts.toy.scale = Vector3.ONE * 0.05
	create_tween().tween_property(_parts.toy, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	super(delta)
	visual.waddle = 0.0
	if state != State.DEAD:
		_age += delta
		_parts.move(_age, state == State.WALK, state == State.STAGGER, delta)

func _show_death() -> void:
	super()
	_parts.fall()

func on_show(what: String, d: Array) -> void:
	match what:
		"strike": _parts.rear(d[1])
		"hop": _parts.hop(d[0], HOP_FLY)
		"ghost":
			super(what, d)
			if not d[0]:
				_parts.rest()
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	_hop_wait = maxf(_hop_wait - delta, 0.0)
	var to := _to_target()
	if _hop_wait <= 0.0 and to.length() > 3.6 and to.length() < 9.0 and _ask_turn():
		_hop_wait = randf_range(3.5, 6.0)
		_start_plan([[0.0, _aim_hop.bind(0.0, 0)]])
		return Vector3.ZERO
	return super(delta)

func _aim_hop(now: float, number: int) -> void:
	_choose_target()
	if _target.is_empty():
		_drop_plan()
		return
	var to := _to_target()
	var wait := FIRST if number == 0 else NEXT
	var way := HauntedKit.free_way(self, to, HOP_FAR)
	_spot = global_position + way
	visual.rotation.y = atan2(to.x, to.z)
	_show_state(State.WINDUP)
	_mark("circle", _spot, 0.0, HOP, 0.0, wait)
	_tell("hop", [wait - HOP_FLY])
	if number == 0:
		_cry("foe_windup")
	_plan = [
		[now + wait - HOP_FLY, func():
			_tell("ghost", [true])
			_motion = way / HOP_FLY],
		[now + wait, _land_hop.bind(now + wait, number)],
	]

func _land_hop(now: float, number: int) -> void:
	_motion = Vector3.ZERO
	_tell("ghost", [false])
	_show_state(State.ATTACK)
	Net.world_event.rpc("boom", [_spot, HOP, "land"])
	world.host_hurt_area(_spot, HOP, damage * 0.8, 9.0)
	if number < 2:
		_plan = [[now + 0.3, _aim_hop.bind(now + 0.3, number + 1)]]
	else:
		_plan = [[now + 0.45, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.9])], [now + 2.4, _stand_up]]
