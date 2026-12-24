extends "res://scripts/frozen_maestro.gd"
## Old Flurry, a snow globe that shook itself awake. His snowflakes land first and then shoot out
## their six arms. A wedge of ice walks around
## the floor like the hand of a clock.

const FLAKE := 2.0
const ARM := 6.6
const ARM_WIDE := 1.7
const HAND := 60.0               ## degrees

func on_show(what: String, d: Array) -> void:
	match what:
		"flake": FoeFx.add(world, id, BossFlake.new(ARM, d[2], d[3]), d[0], d[1])
		"twirl": FoeFx.add(world, id, FrozenRise.field([d[0]], HAND, WEDGE_REACH), d[1])
		_: super(what, d)

func _do_flakes() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["wide"])
	_cry("boss_roar")
	var first := _on_beat(0.5)
	var steps := []
	for i in 2 + phase:
		steps.append([first + i * 5.0 * FrozenBeat.BEAT, _drop_flakes])
	steps.append([steps[-1][0] + 4.0 * FrozenBeat.BEAT + 0.9, _finish_move.bind(0.6)])
	_start_plan(steps)

## Two beats to leave the circle, two more to step between the arms.
func _drop_flakes() -> void:
	_show_state(State.ATTACK)
	var spots := []
	for t in world.host_targets():
		_add_spot(spots, _clamped(t.pos, 2.5))
	for i in 20:
		if spots.size() < 2 + mini(phase, 1):
			_add_spot(spots, home + BossBits.toward(randf() * TAU) * sqrt(randf()) * (ARENA - 3.0))
	var time := 2.0 * FrozenBeat.BEAT
	for spot: Vector3 in spots.slice(0, 3):
		var turn := randf() * TAU
		_mark("circle", spot, 0.0, FLAKE, 0.0, time)
		_tell("flake", [spot, turn, time, time])
		BossBits.later(self, time, func():
			world.host_hurt_area(spot, FLAKE, damage * 0.8, 6.0)
			for k in 3:
				var yaw := turn + k * PI / 3.0
				_mark("lane", spot - BossBits.toward(yaw) * ARM, yaw, ARM * 2.0, ARM_WIDE, time))
		BossBits.later(self, time * 2.0, _open_flake.bind(spot, turn))

func _open_flake(spot: Vector3, turn: float) -> void:
	for t in world.host_targets():
		var at: Vector3 = (t.pos - spot) * Vector3(1, 0, 1)
		for k in 3:
			var dir := BossBits.toward(turn + k * PI / 3.0)
			if absf(at.dot(dir)) < ARM + 0.1 and absf(at.cross(dir).y) < ARM_WIDE * 0.5 + 0.1 and absf(t.pos.y - global_position.y) < 2.0:
				world.host_hurt_player(t.id, damage * 0.8, spot, 6.0, "magic")
				break       # the arms meet in the middle, but one blow is enough

func _add_spot(spots: Array, spot: Vector3) -> void:
	if spots.all(func(other): return other.distance_to(spot) > 7.5):
		spots.append(spot)

## One big hand of ice goes around like on a clock, a sector on every beat. Step through behind it.
## Later it turns back halfway.
func _do_twirl() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["up"])
	_cry("boss_roar")
	var yaw := randf() * TAU
	var way := 1.0 if randf() < 0.5 else -1.0
	var at := _on_beat(2.0)
	var steps := []
	for i in 9 + phase:
		if i == 5 and phase > 0:
			way = -way
			at += 2.0 * FrozenBeat.BEAT
		yaw += way * deg_to_rad(HAND)
		# Three beats of warning: whoever is caught in front of it can still run back behind it.
		var shown := maxf(at - 3.0 * FrozenBeat.BEAT, 0.001)
		steps.append([shown, _mark.bind("fan", home, yaw, WEDGE_REACH, HAND, at - shown)])
		steps.append([at, _strike_hour.bind(yaw)])
		at += FrozenBeat.BEAT
	steps.sort_custom(func(a, b): return a[0] < b[0])
	steps.append([steps[-1][0] + 1.0, _finish_move.bind(0.6)])
	_start_plan(steps)

func _strike_hour(yaw: float) -> void:
	_show_state(State.ATTACK)
	_tell("twirl", [yaw, home])
	_hurt_wedge(home, yaw, WEDGE_REACH, HAND, damage * 0.8, 3.0)
