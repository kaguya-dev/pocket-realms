extends "res://scripts/desert_knight.gd"
## Genie Whoosh. He lets whirlwinds out of his lamp that wander over the floor; dots show where they
## are going. His carpets fly across from two sides at once: stand in the squares between them.

const WIND_TIME := 8.0
const CARPET := 2.7
const APART := 5.8

func on_show(what: String, d: Array) -> void:
	match what:
		"twister": FoeFx.add(world, id, BossTwister.new(d[1], d[2], d[3], WIND_TIME, d[4]), d[0])
		"carpet": FoeFx.add(world, id, BossCarpet.new(d[2]), d[0], d[1])
		_: super(what, d)

func _do_twisters() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 2.2])
	_cry("boss_roar")
	var turn := randf() * TAU
	var way := 1.0 if randf() < 0.5 else -1.0
	var many := 2 + int(phase > 0)
	for i in many:
		var angle := turn + i * TAU / many
		_mark("circle", home + BossTwister.place(angle, way, 0.0), 0.0, BossTwister.WIDE, 0.0, 1.4)
		_tell("twister", [home, angle, way, 1.4, damage * 0.7])
	var steps := [[1.4, _show_state.bind(State.ATTACK)]]
	if phase > 0:                # he doesn't just watch any more
		steps.append([4.0, _raise_spade.bind(1.3, false)])
	steps.append([1.4 + WIND_TIME + 0.4, _finish_move.bind(0.5)])
	_start_plan(steps)

func _do_carpets() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 2.4])
	_cry("boss_roar")
	var turn := randf() * TAU
	var steps := []
	for i in 2 + phase:
		# The next round flies over the squares that were free.
		steps.append([0.2 + i * 2.1, _send_carpets.bind(turn, APART * 0.5 * (i % 2))])
	steps.append([steps[-1][0] + 2.7, _finish_move.bind(0.6)])
	_start_plan(steps)

func _send_carpets(turn: float, shift: float) -> void:
	_show_state(State.WINDUP)
	var lanes := []
	for side in 2:
		var yaw := turn + side * PI / 2.0
		for i in range(-2, 3):
			var chord := BossBits.chord(home, ARENA, yaw, i * APART + shift)
			if chord[1] > 9.0:
				lanes.append([chord[0], yaw, chord[1]])
				_mark("lane", chord[0], yaw, chord[1], CARPET, 1.55)
	_also(1.55, func():
		_show_state(State.ATTACK)
		for lane in lanes:
			_tell("carpet", lane)
		_hurt_lanes(lanes, CARPET, damage * 0.8, 6.0))
