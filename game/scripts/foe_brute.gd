extends Enemy
## Tin Brute: big and slow, and hits don't stop it. Step out of the circle when the axe goes
## up: a missed slam leaves it stuck and dizzy.

const REACH := 3.0
const AHEAD := 2.0
const WINDUP := 1.05

func _init() -> void:
	body_radius = 0.8

func _flinch(push: Vector3) -> void:
	if _plan.is_empty() and push.length() > 9.0:      # only heavy blows move it, and never mid-slam
		super(push)

func show_hit() -> void:
	visual.flash()
	visual.squash(0.5)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 5.0)
	if to.length() < 3.0 and _ask_turn():
		_slam(to)
		return Vector3.ZERO
	return _walk(to, data.speed, delta) if to.length() > 2.3 else _settle(delta)

func _slam(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	var spot := global_position + to.normalized() * AHEAD
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("circle", spot, 0.0, REACH, 0.0, WINDUP)
	_tell("strike", ["2H_Melee_Attack_Chop", WINDUP, 0.38, 0.49])
	_cry("foe_windup")
	_start_plan([[WINDUP, _land.bind(spot)]])

func _land(spot: Vector3) -> void:
	_show_state(State.ATTACK)
	var missed := true
	for t in world.host_targets():
		if ((t.pos - spot) * Vector3(1, 0, 1)).length() <= REACH:
			missed = false
	Net.world_event.rpc("boom", [spot, REACH, "land"])
	world.host_hurt_area(spot, REACH, damage, 11.0)
	if missed:
		_plan = [[WINDUP + 0.45, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.7])], [WINDUP + 2.15, _stand_up]]
	else:
		_plan = [[WINDUP + 0.8, _stand_up]]

func _stand_up() -> void:
	_end_turn(randf_range(0.8, 1.6))
