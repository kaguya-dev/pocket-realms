extends CircusBoss
## Leona, the Wind-up Lioness. She has been told to jump for years, and now she jumps when she likes. Her claws leave three lanes with
## room between them; she leaps from spot to spot through burning hoops; her roar fills a third of the ring, then the next; and the
## fire of her hoop runs outward, to be rolled through.

const CLAW := 1.7
const REACH := 11.0
const LEAP := 3.1
const FLY := 0.5
const ROAR := 11.5               ## how far it carries: beyond it, by the rim, is quiet
const WIDE_OPEN := 100.0

func on_show(what: String, d: Array) -> void:
	match what:
		"hoop": FoeFx.add(world, id, CircusHoop.new(d[2]), d[0], d[1])
		"pounce":
			visual.squash(-1.4)
			visual.once("Jump_Full_Long", d[0] * 1.3)
			_deep_tween = create_tween()
			_deep_tween.tween_property(self, "_deep", -3.4, d[0] * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_deep_tween.tween_property(self, "_deep", 0.0, d[0] * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_deep_tween.tween_callback(visual.squash.bind(1.3))
		"roar": _show_roar(d[0], d[1])
		"rake":
			for yaw: float in d:
				for i in 5: Fx.dust(world, global_position + BossBits.toward(yaw) * (1.5 + i * 2.0), Color("ffd98a"), 5, 0.4)
		_: super(what, d)

func _show_roar(yaw: float, reach: float) -> void:
	Sound.play("boss_roar", global_position)
	visual.squash(-1.0)
	Fx.slash(self, yaw, reach, WIDE_OPEN, false, 0.0, true)

func _driver() -> Array: return [HauntedKit.once("c_kitten", BossLionessLook.kitten), "Finally. No more hoops."]

## Three claws, three lanes, and a second paw.
func _do_claws() -> void:
	var each := 1.15 - 0.08 * phase
	var steps := []
	for i in 2 + int(phase == 2):
		steps.append([i * (each + 0.5) + 0.001, _rake.bind(each, i)])
	steps.append([steps[-1][0] + each + 1.2, _finish_move.bind(0.6)])
	_start_plan(steps)

func _rake(wait: float, number: int) -> void:
	_fresh_target()
	var yaw := _look_at_target() + (0.17 if number % 2 else 0.0)
	_show_state(State.WINDUP)
	_tell("strike", ["2H_Melee_Attack_Chop", wait, 0.38, 0.49])
	_cry("foe_windup")
	var yaws := [yaw, yaw - 0.5, yaw + 0.5]
	var lanes := []
	for one: float in yaws:
		_mark("lane", global_position, one, REACH, CLAW, wait)
		lanes.append([global_position, one, REACH])
	_also(wait, func():
		_show_state(State.ATTACK)
		_tell("rake", yaws)
		Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1) + BossBits.toward(yaw) * 4.0, 2.2, "land"])
		_hurt_lanes(lanes, CLAW, damage * 0.95, 9.0))

## Through one hoop after the other, always to where somebody is.
func _do_hoops() -> void:
	var steps := []
	var each := 1.55
	for i in 3 + phase:
		steps.append([0.1 + i * each, _leap.bind(1.05)])
	steps.append([steps[-1][0] + each + 0.6, _finish_move.bind(0.8)])
	_start_plan(steps)

func _leap(wait: float) -> void:
	_fresh_target()
	_look_at_target()
	var spot := _clamped(global_position if _target.is_empty() else _target.pos, 2.6)
	var from := global_position * Vector3(1, 0, 1)
	var way := (spot - from) * Vector3(1, 0, 1)
	_spot = spot
	_show_state(State.WINDUP)
	_mark("circle", spot, 0.0, LEAP, 0.0, wait)
	if way.length() > 3.0: _tell("hoop", [from.lerp(spot, 0.5), BossBits.yaw_of(way), wait])
	_cry("foe_windup")
	_also(wait - FLY, func():
		_show_state(State.ATTACK)
		_tell("ghost", [true])
		_tell("pounce", [FLY])
		_motion = way / FLY)
	_also(wait, func():
		_motion = Vector3.ZERO
		global_position = _spot + Vector3.UP * 0.05
		_tell("ghost", [false])
		Net.world_event.rpc("boom", [_spot, LEAP, "boss_slam"])
		world.host_hurt_area(_spot, LEAP, damage * 0.95, 10.0))

## A third of the ring, the next third, and the last. Walk around behind her roar.
func _do_roar() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var yaw := randf() * TAU if _target.is_empty() else BossBits.yaw_of(_to_target())
	var way := 1.0 if randf() < 0.5 else -1.0
	var each := 1.35 - 0.1 * phase
	var many := 4 + phase
	var steps := []
	for i in many:
		steps.append([0.001 + i * each, _open_wide.bind(yaw + way * i * TAU / 3.0, 1.6)])
	steps.append([many * each + 1.3, _finish_move.bind(0.6)])
	_start_plan(steps)

func _open_wide(yaw: float, wait: float) -> void:
	_show_state(State.WINDUP)
	_mark("fan", global_position, yaw, ROAR, WIDE_OPEN, wait)
	_also(wait, func():
		visual.rotation.y = yaw
		_show_state(State.ATTACK)
		_tell("roar", [yaw, ROAR * 0.9])
		_hurt_fan(yaw, ROAR, WIDE_OPEN, damage * 0.8, 8.0))

## Swings her hoop once around: rings of fire, one after the other.
func _do_ring() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["2H_Melee_Attack_Spinning", 1.2])
	_mark("circle", global_position, 0.0, 3.4, 0.0, 1.2)
	_cry("foe_windup")
	var steps := [[1.2, func():
		_show_state(State.ATTACK)
		world.host_hurt_area(global_position, 3.4, damage * 0.8, 10.0)]]
	for i in 2 + phase:
		steps.append([1.21 + i * 1.15, func():
			_cry("ability_whirl")
			Net.world_event.rpc("foe_wave", [id, global_position * Vector3(1, 0, 1), arena, 7.0, damage * 0.6])])
	steps.append([steps[-1][0] + 1.6, _finish_move.bind(0.6)])
	_start_plan(steps)
