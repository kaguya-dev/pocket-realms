extends "res://scripts/frozen_maestro.gd"
## Big Brrr. He sets a snowball rolling that comes back from every rim, bigger each time. His fists
## come down on one half of the floor around him, then on the other.

const BALL_BEATS := 2.0          ## from rim to rim
const FIST_REACH := 7.6
const FIST_ARC := 172.0

func on_show(what: String, d: Array) -> void:
	match what:
		"snowball": FoeFx.add(world, id, BossSnowball.new(d[2], d[3], d[4], d[5], d[6], d[7], d[8]), d[0], d[1])
		"fist":
			parts.strike("")
			visual.squash(1.1)
			for i in 6:
				var at := BossBits.toward(d[0] + (i - 2.5) * 0.5) * (4.0 + 1.6 * (i % 2))
				Fx.dust(world, global_position + at, FrozenKit.SNOW, 7, 0.6)
		_: super(what, d)

## Every run is marked while the one before it still rolls, and always goes toward somebody.
func _do_snowball() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["up", 1.4])
	_cry("boss_roar")
	var first := _on_beat(1.3)
	var many := 4 + phase
	_start_plan([[first + many * BALL_BEATS * FrozenBeat.BEAT + 0.6, _finish_move.bind(0.6)]])
	_aim_ball(_clamped(global_position, 2.2), 0, many, first)

func _aim_ball(from: Vector3, number: int, many: int, wait: float) -> void:
	_choose_another()
	var to: Vector3 = ((home if _target.is_empty() else _target.pos) - from) * Vector3(1, 0, 1)
	# Never a short hop along the rim: that would come too fast to read.
	var inward := (home - from) * Vector3(1, 0, 1)
	if inward.length() > 6.0 and inward.angle_to(to) > 0.9:
		to = inward
	var dir := to.normalized() if to.length() > 0.5 else BossBits.toward(randf() * TAU)
	if number == 0:
		from = _clamped(from + dir * 2.6, 2.4)       # he rolls it together in front of him
	var length := _way_to_edge(from, dir)
	var yaw := BossBits.yaw_of(dir)
	var small := 0.95 + 0.17 * number
	var time := BALL_BEATS * FrozenBeat.BEAT
	_mark("lane", from, yaw, length, small * 2.0 + 0.5, wait)
	_tell("snowball", [from, yaw, length, small, small + 0.17, wait, time, damage, number == many - 1])
	if number + 1 < many:
		BossBits.later(self, wait, func():
			_show_state(State.ATTACK)
			_aim_ball(from + dir * length, number + 1, many, time))

func _do_thump() -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	var yaw := visual.rotation.y
	if not _target.is_empty():
		yaw = atan2(_to_target().x, _to_target().z)
	var first := _on_beat(1.3)
	var apart := 2.0 * FrozenBeat.BEAT
	var steps := []
	for i in 3 + phase:
		var side := yaw + PI * (i % 2)
		var wait := first if i == 0 else apart
		var at := first + i * apart
		steps.append([maxf(at - wait, 0.001), func():
			_tell("pose", ["up"])
			_mark("fan", global_position, side, FIST_REACH, FIST_ARC, wait)])
		steps.append([at, func():
			_show_state(State.ATTACK)
			visual.rotation.y = side
			_tell("fist", [side])
			Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1) + BossBits.toward(side) * 3.0, 3.0, "land"])
			_hurt_wedge(global_position, side, FIST_REACH, FIST_ARC, damage, 9.0)])
	# A blow and the next warning share a moment: the blow goes first.
	steps.sort_custom(func(a, b): return a[0] < b[0])
	steps.append([steps[-1][0] + 1.0, _finish_move.bind(0.6)])
	_start_plan(steps)
