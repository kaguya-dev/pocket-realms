extends CircusFoe
## Extra Salty: a box of popcorn on two legs. It keeps away, rattles, and lobs three hot kernels one after the other to where you
## are walking; each pops on its mark. Then it is empty for a moment and has to shake itself.

const NEAR := 5.0
const FAR := 9.5
const POP := 1.55
const FLY := 1.05
const EVERY := 0.42

func on_show(what: String, d: Array) -> void:
	match what:
		"rattle": parts.rattle(d[0])
		"kernel":
			parts.spit()
			_throw("corn", global_position + Vector3.UP * 1.5, d[0], d[1], 1.3)
		"empty": parts.empty(d[0])
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 8.0)
	if to.length() > FAR:
		return _walk(to, data.speed, delta)
	if _ask_turn():
		_serve()
		return Vector3.ZERO
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around + to.normalized() * clampf(to.length() - NEAR - 1.0, -1.5, 0.8), data.speed * 0.8, delta)

func _serve() -> void:
	_show_state(State.WINDUP)
	_tell("rattle", [0.4 + EVERY * 2.0])
	_cry("foe_windup")
	var steps := []
	for i in 3:
		steps.append([0.35 + i * EVERY, _kernel])
	steps.append([0.35 + EVERY * 2.0 + FLY + 0.2, func():
		_show_state(State.STAGGER)
		_tell("empty", [1.2])])
	steps.append([0.35 + EVERY * 2.0 + FLY + 1.5, func(): _end_turn(randf_range(1.0, 1.8))])
	_start_plan(steps)

func _kernel() -> void:
	_choose_target()
	if _target.is_empty():
		return
	var to := _to_target()
	visual.rotation.y = atan2(to.x, to.z)
	var spot := global_position + HauntedKit.free_way(self, to, FAR + 3.0)
	_mark("circle", spot, 0.0, POP, 0.0, FLY)
	_tell("kernel", [spot, FLY])
	_plan.append([_clock + FLY, func():
		Net.world_event.rpc("boom", [spot, POP, "land"])
		world.host_hurt_area(spot, POP, damage * 0.75, 5.0)])
	_plan.sort_custom(func(a, b): return a[0] < b[0])
