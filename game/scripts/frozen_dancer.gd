extends FrozenFoe
## Pirouette: the little dancer of the music box, quick and brittle. She draws a triangle on the
## floor and whirls along it, one side on every beat: one, two, three. Then she curtsies, out of breath.

const SIDE := 4.6
const WIDE := 1.5
const TURN := TAU / 3.0
const LEAST := 0.78
const DASH := 0.3

var _whirl := 0.0                ## how fast she spins right now, on every PC

func _process(delta: float) -> void:
	super(delta)
	visual.waddle = 0.0          # she glides on her brass foot
	var want := 20.0 if state == State.ATTACK or state == State.WINDUP else 5.0 if state == State.WALK else 1.2
	_whirl = lerpf(_whirl, 0.0 if state in [State.STAGGER, State.DEAD] else want, 1.0 - exp(-7.0 * delta))
	parts.whirl(_whirl * delta, _whirl)

func on_show(what: String, d: Array) -> void:
	match what:
		"step":
			visual.squash(-0.7)
			Fx.dust(world, global_position, Color("ffd6ea"), 6, 0.28)
		"curtsy": parts.curtsy()
		_: super(what, d)

func _show_death() -> void:
	super()
	parts.shatter()

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 14.0)
	if to.length() > 6.6:
		return _walk(to, data.speed, delta)
	if to.length() > 1.6 and _ask_turn():
		if _waltz(to.normalized()):
			return Vector3.ZERO
		_attacking = 0
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around + to.normalized() * (to.length() - 4.6) * 0.5, data.speed * 0.8, delta)

## Three lanes, all shown at once. False if there is no room for them here.
func _waltz(dir: Vector3) -> bool:
	var corners := [global_position]
	for i in 3:
		var way := dir.rotated(Vector3.UP, TURN * _side * i)
		var length := _free_from(corners[-1], way, maxf(SIDE, minf(_to_target().length() + 1.2, 6.5)) if i == 0 else SIDE)
		if length < 2.2:
			break
		corners.append(corners[-1] + way * length)
	if corners.size() < 3:
		return false
	var first := _on_beat(LEAST)
	var steps := []
	_show_state(State.WINDUP)
	_cry("foe_windup")
	for i in corners.size() - 1:
		var from: Vector3 = corners[i]
		var leg: Vector3 = corners[i + 1] - from
		var yaw := atan2(leg.x, leg.z)
		var at := first + i * FrozenBeat.BEAT
		_mark("lane", from, yaw, leg.length() + 0.3, WIDE, at)
		steps.append([at, _step.bind(from, yaw, leg)])
		steps.append([at + DASH, func(): _motion = Vector3.ZERO])
	var last: float = steps[-1][0]
	steps.append([last + 0.05, func():
		_tell("ghost", [false])
		_show_state(State.STAGGER)
		_tell("curtsy")])
	steps.append([last + 1.5, func():
		_tell("rest")
		_end_turn(randf_range(0.8, 1.6))])
	_start_plan(steps)
	return true

func _step(from: Vector3, yaw: float, leg: Vector3) -> void:
	_show_state(State.ATTACK)
	_tell("ghost", [true])
	_tell("step")
	visual.rotation.y = yaw
	_motion = (from + leg - global_position) * Vector3(1, 0, 1) / DASH
	_hurt_lane(from, yaw, leg.length() + 0.3, WIDE, damage, 5.0)
