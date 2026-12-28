extends CircusBoss
## The Juggling Twins: Pim stands on Pom, and neither has ever let anything fall. Their clubs hit in front and behind at once. They
## juggle balls in a ring around somebody, who has to run with the beat; a giant ball bounces right through the ring, and between
## two bounces there is room; and they leap, both at once.

const BALL := 1.75
const BEAT := 0.27
const BOUNCE := 2.35
const HOP := 5.4                 ## from one bounce to the next
const LEAP := 3.5

func on_show(what: String, d: Array) -> void:
	match what:
		"bounces": FoeFx.add(world, id, CircusBouncer.new(d[0], d[1], d[2]), d[0][0])
		"hop":
			visual.squash(-1.5)
			_deep_tween = create_tween()
			_deep_tween.tween_property(self, "_deep", -6.0, d[0] * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_deep_tween.tween_property(self, "_deep", 0.0, d[0] * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_deep_tween.tween_callback(visual.squash.bind(1.6))
		_: super(what, d)

func _driver() -> Array: return [CircusKit.ball_of(CircusKit.RED), "We never dropped one before."]

func _slaps(split: bool) -> Array: return [0.0, PI / 2.0, PI, -PI / 2.0] if split else [0.0, PI]

## Balls come down one after the other on a ring around somebody. Stay inside it, or run ahead of them.
func _do_juggle() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 2.4])
	_cry("boss_roar")
	var steps := []
	var rounds := 2 + int(phase > 0)
	var many := 9
	for i in rounds:
		steps.append([0.2 + i * 2.9, _ring_of_balls.bind(many, 1 if i % 2 else -1)])
	steps.append([steps[-1][0] + 1.3 + many * BEAT + 0.5, _finish_move.bind(0.6)])
	_start_plan(steps)

func _ring_of_balls(many: int, way: int) -> void:
	_fresh_target()
	_show_state(State.WINDUP)
	var middle := _clamped(home if _target.is_empty() else _target.pos, 5.0)
	var start := randf() * TAU
	var spots := [middle]              # the first one lands where they stand
	for k in many - 1: spots.append(_clamped(middle + BossBits.toward(start + way * k * TAU / (many - 1.0)) * 4.4, 0.8))
	for k in spots.size():
		var wait := 1.2 + k * BEAT
		_mark("circle", spots[k], 0.0, BALL, 0.0, wait)
		_tell("toss", ["ball%d" % (k % 4), global_position + Vector3.UP * 5.0, spots[k], wait, 1.5])
		_also(wait, func():
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [spots[k], BALL, "land"])
			world.host_hurt_area(spots[k], BALL, damage * 0.7, 5.0))

## One throws, the other should have caught it.
func _do_bounce() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Throw", 1.4])
	_cry("boss_roar")
	var steps := []
	var turn := randf() * TAU
	for i in 2 + phase:
		steps.append([0.2 + i * 1.9, _throw_big.bind(turn + i * PI * 0.5 + randf_range(-0.3, 0.3))])
	steps.append([steps[-1][0] + 3.6, _finish_move.bind(0.6)])
	_start_plan(steps)

func _throw_big(yaw: float) -> void:
	_fresh_target()
	_show_state(State.WINDUP)
	var lane := _lane_through(yaw)
	var dir := BossBits.toward(yaw)
	# One bounce is right where they stand.
	var along: float = 1.5 if _target.is_empty() else ((_target.pos - lane[0]) * Vector3(1, 0, 1)).dot(dir)
	var on := fposmod(along - 1.5, HOP) + 1.5
	var spots := []
	while on < lane[2] - 1.0:
		spots.append(lane[0] + dir * on)
		on += HOP
	if spots.is_empty():
		return
	_tell("bounces", [spots, 1.3, 0.34])
	for k in spots.size():
		var wait := 1.3 + k * 0.34
		_mark("circle", spots[k], 0.0, BOUNCE, 0.0, wait)
		_also(wait, func():
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [spots[k], BOUNCE, "land"])
			world.host_hurt_area(spots[k], BOUNCE, damage * 0.85, 9.0))

## Hop! Both at once, with a wave when they land.
func _do_leap() -> void:
	var air := 1.15
	var steps := []
	for i in 2 + int(phase == 2):
		steps.append([i * 1.8 + 0.01, func():
			_fresh_target()
			_look_at_target()
			var spot := _clamped(global_position if _target.is_empty() else _target.pos, 3.0)
			_spot = spot
			_show_state(State.ATTACK)
			_mark("circle", spot, 0.0, LEAP, 0.0, air)
			_tell("ghost", [true])
			_tell("hop", [air])
			_cry("foe_windup")
			_motion = (spot - global_position) * Vector3(1, 0, 1) / air])
		steps.append([i * 1.8 + air, func():
			_motion = Vector3.ZERO
			global_position = _spot + Vector3.UP * 0.05
			_tell("ghost", [false])
			Net.world_event.rpc("boom", [_spot, LEAP, "boss_slam"])
			world.host_hurt_area(_spot, LEAP, damage, 11.0)
			if phase > 0: Net.world_event.rpc("foe_wave", [id, _spot, 11.0, 7.5, damage * 0.5])])
	steps.append([steps[-1][0] + 1.4, _finish_move.bind(0.7)])
	_start_plan(steps)
