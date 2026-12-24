extends "res://scripts/table_baron.gd"
## Madame Shuffle. She deals cards in all directions, then once more through the gaps; and she cuts the
## deck: every other stripe of the board, and then the rest.

const RAYS := 9
const CARD := 1.8
const STRIPE := 3.3

func on_show(what: String, d: Array) -> void:
	match what:
		"cards":
			for i in d.size():
				FoeFx.add(world, id, TableFlyer.new(d[i][2], i), d[i][0], d[i][1])
		_: super(what, d)

func _do_deal() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var first := randf() * TAU if _target.is_empty() else BossBits.yaw_of(_to_target())
	var steps := []
	for i in 3 + phase:
		steps.append([0.1 + i * 1.7, _deal.bind(first + (0.5 if i % 2 else 0.0) * TAU / RAYS + 0.1 * i)])
	steps.append([steps[-1][0] + 2.0, _finish_move.bind(0.6)])
	_start_plan(steps)

func _deal(turn: float) -> void:
	_show_state(State.WINDUP)
	_tell("strike", ["Throw", 1.3, 0.42, 0.55])
	var from := global_position * Vector3(1, 0, 1)
	var lanes := []
	for i in RAYS:
		var yaw := turn + i * TAU / RAYS
		var dir := BossBits.toward(yaw)
		# As far as the rim, which is not equally far on all sides.
		var at := (from - home).dot(dir)
		lanes.append([from, yaw, -at + sqrt(maxf(at * at + ARENA * ARENA - (from - home).length_squared(), 1.0))])
	_send(lanes, CARD, 1.3)

func _send(lanes: Array, wide: float, wait: float) -> void:
	for lane in lanes:
		_mark("lane", lane[0], lane[1], lane[2], wide, wait)
	_also(wait, func():
		_show_state(State.ATTACK)
		_tell("cards", lanes)
		_hurt_lanes(lanes, wide, damage * 0.8, 6.0))

func _do_cut() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 2.4])
	_cry("boss_roar")
	var turn := randf() * PI
	var steps := []
	for i in 2 + phase:
		if i and i % 2 == 0:
			turn += PI / 2.0
		steps.append([0.2 + i * 2.0, _cut.bind(turn, i % 2)])
	steps.append([steps[-1][0] + 2.5, _finish_move.bind(0.6)])
	_start_plan(steps)

func _cut(turn: float, other: int) -> void:
	_show_state(State.WINDUP)
	var lanes := []
	for i in range(-4, 5):
		var line := BossBits.chord(home, ARENA, turn, i * STRIPE)
		if posmod(i, 2) == other and line[1] > 6.0:
			lanes.append([line[0], turn, line[1]])
	_send(lanes, STRIPE - 0.1, 1.5)
