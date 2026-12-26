extends "res://scripts/boss_winder.gd"
## Sergeant Rattatat. His drum roll makes the floor jump in wedges, left and right in turn: step
## over to the other wedge on every beat. He charges in short quick marches.

const REACH := 11.5
const ARC := 52.0
const MARCH := 8.5

func _init() -> void:
	super()
	_rush_pose = "Running_A"

func on_show(what: String, d: Array) -> void:
	match what:
		"beat":
			visual.once("Dualwield_Melee_Attack_Chop", 0.5)
			visual.squash(0.9)
			for i in 3:
				Fx.slash(self, d[0] + i * TAU / 3.0, REACH, ARC, i % 2 == 1, 0.0, true)
			Fx.dust(world, global_position, Color("fff0d2"), 14, 0.5)
			world.camera.shake(0.1)
		_: super(what, d)

## Three wedges, then the three between them, faster in every phase.
func _do_drumroll() -> void:
	var yaw := _look_at_target()
	var gap := 1.35 - 0.08 * phase
	_show_state(State.WINDUP)
	_tell("act", ["Cheer", 0.9])
	_cry("boss_roar")
	var steps := []
	for i in 4 + phase:
		var turn := yaw + (i % 2) * PI / 3.0
		steps.append([0.2 + i * gap, _aim_beat.bind(turn, gap - 0.05)])
		steps.append([0.15 + (i + 1) * gap, _beat.bind(turn)])
	steps.append([steps[-1][0] + 1.1, _finish_move.bind(0.6)])
	_start_plan(steps)

func _aim_beat(turn: float, seconds: float) -> void:
	_show_state(State.WINDUP)
	for i in 3:
		_mark("fan", global_position, turn + i * TAU / 3.0, REACH, ARC, seconds)

func _beat(turn: float) -> void:
	_show_state(State.ATTACK)
	_tell("beat", [turn])
	_cry("foe_windup")
	for i in 3:
		_hurt_fan(turn + i * TAU / 3.0, REACH, ARC, damage * 0.9, 7.0)

## Short dashes, a new direction every time. Only the last one leaves him dizzy.
func _do_march() -> void:
	_charges = 3 + int(phase == 2)
	_step_out(1.05)

func _step_out(windup: float) -> void:
	_target = {}
	_choose_target()
	var yaw := _look_at_target() if not _target.is_empty() else visual.rotation.y
	var dir := BossBits.toward(yaw)
	var length := minf(_way_to_edge(dir), MARCH)
	_hurt = {}
	_charges -= 1
	_show_state(State.WINDUP)
	_mark("lane", global_position, yaw, length + CHARGE_PAST, CHARGE_WIDTH, windup)
	_tell("act", ["Dualwield_Melee_Attack_Slice", windup * 0.9])
	_cry("foe_windup")
	_start_plan([
		[windup, func():
			_tell("ghost", [true])
			_tell("spin", [true])
			_show_state(State.ATTACK)
			_motion = dir * CHARGE_SPEED],
		[windup + length / CHARGE_SPEED, _halt],
	])

func _halt() -> void:
	_motion = Vector3.ZERO
	_tell("spin", [false])
	_tell("ghost", [false])
	if _charges > 0:
		_step_out(1.05)
		return
	_show_state(State.STAGGER)
	_tell("dizzy", [2.4])
	_start_plan([[2.4, _finish_move.bind(0.5)]])
