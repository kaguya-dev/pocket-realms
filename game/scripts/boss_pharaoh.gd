extends "res://scripts/desert_knight.gd"
## Pharaoh Naptime. The walls of his labyrinth rise one after the other, in a square spiral. When he
## comes out of the sand, two false graves open together with his own.

const WALL := 3.0
const GRAVE := 3.0
## The corners of the labyrinth, from the outside in. Between two walls there is always a corridor.
const WAY := [[-9.6, -9.6], [9.6, -9.6], [9.6, 9.6], [-9.6, 9.6], [-9.6, -4.4], [4.4, -4.4], [4.4, 4.4], [-4.4, 4.4], [-4.4, 0.4], [0.4, 0.4]]

var _graves: Array = []

func on_show(what: String, d: Array) -> void:
	match what:
		"wall": FoeFx.add(world, id, BossWall.new(d[2], WALL), d[0], d[1])
		"graves":
			for spot: Vector3 in d:
				Fx.dust(world, spot, DesertKit.SAND, 22, 0.8)
		_: super(what, d)

func _do_maze() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 2.4])
	_cry("boss_roar")
	var turn := randf() * TAU
	var steps := []
	var start := 0.2
	for round_ in 1 + int(phase == 2):
		var corners: Array = WAY.map(func(c): return home + (Vector3(c[0], 0, c[1]) * (arena / 14.0)).rotated(Vector3.UP, turn))
		if round_ == 1 or randf() < 0.4:
			corners.reverse()        # sometimes it grows from the inside
		for i in corners.size() - 1:
			var at := start + i * (0.5 - 0.06 * phase)
			var run: Vector3 = corners[i + 1] - corners[i]
			var dir := run.normalized()
			var lane := [corners[i] - dir * WALL * 0.5, BossBits.yaw_of(dir), run.length() + WALL]
			steps.append([at, _mark.bind("lane", lane[0], lane[1], lane[2], WALL, 1.4)])
			steps.append([at + 1.4, func():
				_show_state(State.ATTACK)
				_tell("wall", lane)
				_hurt_lanes([lane], WALL, damage * 0.8, 5.0)])
		start += 6.4
		turn += PI / 4.0
	steps.sort_custom(func(a, b): return a[0] < b[0])
	steps.append([steps[-1][0] + 1.0, _finish_move.bind(0.6)])
	_start_plan(steps)

## The finale. His pyramid, seen from above: every other step of it shoots up, then the ones between. Each step is as wide
## as a corridor, so the next free one is always the one beside you.
func _do_pyramid() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 2.4])
	_cry("boss_roar")
	var turn := randf() * TAU
	var steps := []
	for i in 6:
		steps.append([0.3 + i * 2.1, _raise_steps.bind(turn, i % 2)])
	steps.append([steps[-1][0] + 2.6, _finish_move.bind(0.6)])
	_start_plan(steps)

func _raise_steps(turn: float, which: int) -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	var lanes := []
	for far: float in [[14.0, 8.0, 2.0], [11.0, 5.0]][which]:
		for k in 4:
			lanes.append(BossBits.short_chord(home, arena - 0.2, turn + k * PI / 2.0, far, far * 2.0 + WALL))
	for lane in lanes:
		_mark("lane", lane[0], lane[1], lane[2], WALL, 1.5)
	_also(1.5, func():
		_show_state(State.ATTACK)
		for lane in lanes:
			_tell("wall", lane)
		_hurt_lanes(lanes, WALL, damage * 0.8, 5.0))

func _aim_rise() -> void:
	super()
	_graves = []
	var turn := randf() * TAU
	for i in 6:
		var spot := _clamped(_spot + BossBits.toward(turn + i * TAU / 6.0) * 9.4, GRAVE - 1.0)
		if _graves.size() < 2 + mini(phase, 1) and spot.distance_to(_spot) > RISE + GRAVE + 2.0 and _graves.all(func(g): return g.distance_to(spot) > GRAVE * 2.0 + 2.0):
			_graves.append(spot)
			_mark("circle", spot, 0.0, GRAVE, 0.0, 1.2)

func _burst_out() -> void:
	super()
	_tell("graves", _graves)
	for spot: Vector3 in _graves:
		world.host_hurt_area(spot, GRAVE, damage * 0.8, 8.0)
