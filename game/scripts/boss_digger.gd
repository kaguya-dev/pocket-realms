extends "res://scripts/desert_knight.gd"
## Diggory Scoop, the pride of the sandbox. He digs trenches that stay open for a while, so the floor
## falls into pieces. He also tips out a ring of sand around you: then the best place is where you are.

const TRENCH := 2.7
const OPEN := 3.2

func on_show(what: String, d: Array) -> void:
	match what:
		"trench": FoeFx.add(world, id, BossTrench.new(d[2], TRENCH, d[3], OPEN, d[4]), d[0], d[1])
		_: super(what, d)

func _do_trench() -> void:
	var turn := randf() * PI
	var steps := []
	for i in 3 + phase:
		steps.append([0.001 + i * 2.1, _dig.bind(turn + PI / 2.0 * i + randf_range(-0.25, 0.25))])
	steps.append([steps[-1][0] + 2.6, _finish_move.bind(0.6)])
	_start_plan(steps)

## Right through where somebody stands, from rim to rim, but never so far out that a dead end is left.
func _dig(yaw: float) -> void:
	_target = {}
	_choose_target()
	_show_state(State.WINDUP)
	_look_at_target()
	_tell("strike", ["2H_Melee_Attack_Chop", 1.45, 0.38, 0.49])
	_cry("foe_windup")
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var off := 0.0 if _target.is_empty() else side.dot(_clamped(_target.pos, 3.6) - home)
	var lane := BossBits.chord(home, ARENA - 0.4, yaw, off)
	_mark("lane", lane[0], yaw, lane[1], TRENCH, 1.45)
	_tell("trench", [lane[0], yaw, lane[1], 1.45, damage])
	_also(1.45, func():
		_show_state(State.ATTACK)
		Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1), 2.4, "land"]))

func _do_dump() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var steps := []
	for i in 2 + phase:
		steps.append([0.1 + i * 2.7, _tell.bind("strike", ["Throw", 0.5, 0.42, 0.55])])
		steps.append([0.6 + i * 2.7, _tip_out])
	steps.append([steps[-1][0] + 2.9, _finish_move.bind(0.6)])
	_start_plan(steps)

## A ring with somebody in the middle, and a little later the middle itself.
func _tip_out() -> void:
	_show_state(State.ATTACK)
	_target = {}
	_choose_target()
	_look_at_target()
	var mid := _clamped(home if _target.is_empty() else _target.pos, 1.0)
	var turn := randf() * TAU
	var spots := []
	for i in 7:
		var spot := mid + BossBits.toward(turn + i * TAU / 7.0) * 5.2
		if (spot - home).length() < ARENA - 0.5:
			spots.append(spot)
	_lob(spots)
	_also(1.3, func(): _lob([mid]))
