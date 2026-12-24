extends "res://scripts/table_baron.gd"
## Double Dominic. He does everything twice: his blows go forward and backward at once. Rows of dominoes
## run right through where you stand and topple one after the other; step to the side they don't bend to.

const WAIT := 1.35
const EACH := 0.1

func on_show(what: String, d: Array) -> void:
	match what:
		"chain": FoeFx.add(world, id, TableChain.new(d[0], WAIT, EACH), Vector3.ZERO)
		_: super(what, d)

func _slaps(split: bool) -> Array: return [0.0, PI / 2.0, PI, -PI / 2.0] if split else [0.0, PI]

func _do_chain() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 2.0])
	_cry("boss_roar")
	var turn := randf() * TAU
	var steps := []
	var last := 0.0
	for i in 2 + phase:
		var at := 0.2 + i * 1.7
		var spots := _row(turn + i * PI / 2.0 + randf_range(-0.3, 0.3))
		steps.append([at, _tell.bind("chain", [spots])])
		for k in spots.size():
			var way := TableChain.way(spots, k)
			var lane := [spots[k], BossBits.yaw_of(way), TableChain.TALL]
			steps.append([at + k * EACH, _mark.bind("lane", lane[0], lane[1], lane[2], TableChain.WIDE, WAIT)])
			steps.append([at + k * EACH + WAIT, _hurt_lanes.bind([lane], TableChain.WIDE, damage * 0.8, 6.0)])
		last = maxf(last, at + spots.size() * EACH + WAIT)
	steps.sort_custom(func(a, b): return a[0] < b[0])
	steps.append([last + 0.6, _finish_move.bind(0.6)])
	_start_plan(steps)

## From rim to rim through where somebody stands, in a soft bend.
func _row(yaw: float) -> Array:
	_target = {}
	_choose_target()
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var off := 0.0 if _target.is_empty() else side.dot(_clamped(_target.pos, 4.0) - home)
	var line := BossBits.chord(home, ARENA - 1.2, yaw, off)
	var middle := 0.0 if _target.is_empty() else BossBits.toward(yaw).dot((_target.pos - line[0]) * Vector3(1, 0, 1))
	var bend := randf_range(1.2, 2.2) * (1.0 if randf() < 0.5 else -1.0)
	var out := []
	for i in int(line[1] / TableChain.APART):
		var along := i * TableChain.APART
		out.append(_clamped(line[0] + BossBits.toward(yaw) * along + side * sin((along - middle) * 0.35) * bend, 1.0))
	return out
