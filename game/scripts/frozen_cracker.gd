extends FrozenFoe
## Nutcracker: big, wooden and hard to stop. Up close he brings both sticks down on the floor in
## front of him; if he misses, his jaw drops and he is dizzy. From further away he marches at you,
## one stamp on every beat. All his steps are marked before the first.

const REACH := 3.0
const AHEAD := 1.9
const LEAST := 0.9
const STAMP := 1.9
const STRIDE := 2.3
const STEPS_MOST := 4
const STEP_TIME := 0.34

var _march_wait := 1.5

func _init() -> void:
	body_radius = 0.8

func _build_visual() -> void:
	super()
	visual.loop("Idle")

## He is made of wood: he stands up straight while he waits.
func _show_state(new_state: int) -> void:
	super(new_state)
	if new_state == State.IDLE:
		visual.loop("Idle")

## Only heavy blows move him, and never in the middle of a move.
func _flinch(push: Vector3) -> void:
	if _plan.is_empty() and push.length() > 9.0:
		super(push)

func show_hit() -> void:
	visual.flash()
	visual.squash(0.5)

func on_show(what: String, d: Array) -> void:
	match what:
		"stride": parts.stride(d[0], STEP_TIME)
		"gape": parts.gape(d[0])
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	_march_wait = maxf(_march_wait - delta, 0.0)
	var to := _to_target()
	_face(to, delta, 5.0)
	if to.length() < 3.0 and _ask_turn():
		_slam(to)
		return Vector3.ZERO
	if _march_wait <= 0.0 and to.length() > 4.4 and to.length() < 10.0 and _ask_turn():
		if _march(to):
			return Vector3.ZERO
		_attacking = 0
	return _walk(to, data.speed, delta) if to.length() > 2.3 else _settle(delta)

func _slam(to: Vector3) -> void:
	var spot := global_position + to.normalized() * AHEAD
	var hit := _on_beat(LEAST)
	visual.rotation.y = atan2(to.x, to.z)
	_show_state(State.WINDUP)
	_mark("circle", spot, 0.0, REACH, 0.0, hit)
	_tell("strike", ["2H_Melee_Attack_Chop", hit, 0.38, 0.49])
	_cry("foe_windup")
	_start_plan([[hit, _land.bind(spot, hit)]])

func _land(spot: Vector3, at: float) -> void:
	_show_state(State.ATTACK)
	var missed: bool = world.host_targets().all(func(t): return ((t.pos - spot) * Vector3(1, 0, 1)).length() > REACH)
	Net.world_event.rpc("boom", [spot, REACH, "land"])
	world.host_hurt_area(spot, REACH, damage, 11.0)
	if not missed:
		_plan = [[at + 0.8, _stand_up]]
		return
	_plan = [[at + 0.45, func():
		_show_state(State.STAGGER)
		_tell("gape", [1.7])
		_tell("dizzy", [1.7])], [at + 2.15, _stand_up]]

func _march(to: Vector3) -> bool:
	var dir := to.normalized()
	var room := _free_from(global_position, dir, STRIDE * STEPS_MOST)
	var many := mini(ceili((minf(room, to.length() + 1.0)) / STRIDE), int(room / STRIDE))
	if many < 2:
		return false
	_march_wait = randf_range(5.0, 8.0)
	var first := _on_beat(LEAST)
	var from := global_position
	var steps := []
	visual.rotation.y = atan2(dir.x, dir.z)
	_show_state(State.WINDUP)
	_cry("foe_windup")
	for i in many:
		var at := first + i * FrozenBeat.BEAT
		var spot := from + dir * STRIDE * (i + 1)
		_mark("circle", spot, 0.0, STAMP, 0.0, at)
		steps.append([at - STEP_TIME, func():
			_tell("stride", [i])
			_motion = (spot - global_position) * Vector3(1, 0, 1) / STEP_TIME])
		steps.append([at, func():
			_motion = Vector3.ZERO
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [spot, STAMP, "land"])
			world.host_hurt_area(spot, STAMP, damage * 0.75, 8.0)
			for t in world.host_targets():      # it throws you along his way: the next stamp lets you go
				if world.sheets.has(t.id) and ((t.pos - spot) * Vector3(1, 0, 1)).length() <= STAMP:
					world.sheets[t.id].safe_until = maxf(world.sheets[t.id].safe_until, world.now() + FrozenBeat.BEAT + 0.15)])
	steps.append([steps[-1][0] + 1.0, _stand_up])
	_start_plan(steps)
	return true

func _stand_up() -> void:
	_tell("rest")
	_end_turn(randf_range(0.8, 1.6))
