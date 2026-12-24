extends "res://scripts/haunted_count.gd"
## Baron von Straw. Bales of straw roll across his field: first in every other lane, then in the
## ones between. His threads go tight one after the other, like a rake pulled over the floor.

const LANE := 3.0
const BALE_WIDE := 2.6
const BALE_SPEED := 11.5

func on_show(what: String, d: Array) -> void:
	match what:
		"bale": FoeFx.add(world, id, BossBale.new(d[2], BALE_SPEED, d[3], d[4]), d[0], d[1])
		_: super(what, d)

func _do_bales() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Cheer", 1.4])
	_cry("boss_roar")
	var yaw := randf() * TAU
	var steps := []
	for i in 2 + phase:
		steps.append([0.2 + i * 3.2, _roll.bind(yaw + (PI / 2.0 if i > 1 else 0.0) + PI * (i % 2), i % 2 == 1)])
	steps.append([steps[-1][0] + 4.2, _finish_move.bind(0.6)])
	_start_plan(steps)

func _roll(yaw: float, between: bool) -> void:
	_show_state(State.ATTACK)
	var wait := 1.35
	for i in range(-4, 5):
		if (absi(i) % 2 == 1) != between:
			continue
		var lane := BossBits.chord(home, ARENA - 0.5, yaw, i * LANE)
		if lane[1] > 6.0:
			_mark("lane", lane[0], yaw, lane[1], BALE_WIDE, wait)
			_tell("bale", [lane[0], yaw, lane[1], wait, damage * 0.9])

## Lanes side by side that close one after the other. Slip through behind them.
func _do_rake() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 2.4])
	_cry("boss_roar")
	var yaw := randf() * TAU
	var steps := []
	for pull in 1 + int(phase > 0):
		for i in 8:
			var start: float = 0.3 + pull * 3.9 + i * 0.27
			var lane := BossBits.chord(home, ARENA, yaw + PI / 2.0 * pull, -11.9 + i * 3.4)
			steps.append([start, _mark.bind("lane", lane[0], yaw + PI / 2.0 * pull, lane[1], 2.5, 1.25)])
			steps.append([start + 1.25, _pull.bind(lane, yaw + PI / 2.0 * pull)])
	steps.sort_custom(func(a, b): return a[0] < b[0])
	steps.append([steps[-1][0] + 1.0, _finish_move.bind(0.6)])
	_start_plan(steps)

func _pull(lane: Array, yaw: float) -> void:
	_show_state(State.ATTACK)
	_tell("web", [lane[0], yaw, lane[1]])
	_hurt_lane(lane[0], yaw, lane[1], 2.5, damage * 0.8, 4.0)
