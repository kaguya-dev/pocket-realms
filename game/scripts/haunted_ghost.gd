extends Enemy
## Bedsheet: weak alone, comes in crowds. It drifts around you half faded; when it turns solid
## and a circle appears under your feet, it glides there and shouts boo.

const BOO := 1.7
const REACH := 6.0
const WINDUP := 1.0
const SHORT := 1.0               ## stops this far from the middle, to see who it scares

var _parts: HauntedGhostLook
var _age := randf() * 9.0

func _build_visual() -> void:
	super()
	_parts = HauntedGhostLook.new(visual)
	_parts.toy.scale = Vector3.ONE * 0.05
	create_tween().tween_property(_parts.toy, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	super(delta)
	if state == State.DEAD:
		return
	_age += delta
	visual.waddle = 0.0          # it floats
	_parts.toy.position.y = 0.16 + sin(_age * 3.1) * 0.09
	_parts.toy.rotation.z = sin(_age * 2.3) * 0.09
	_parts.toy.rotation.x = lerpf(_parts.toy.rotation.x, 0.22 if state == State.WALK else 0.0, delta * 6.0)

func _show_state(new_state: int) -> void:
	super(new_state)
	_parts.fade(state == State.WALK)

func on_show(what: String, d: Array) -> void:
	match what:
		"gather":             # sucks itself in, then swells for the shout
			var tw := create_tween()
			tw.tween_property(_parts.toy, "scale", Vector3(0.75, 0.8, 0.75), d[0] * 0.75).set_trans(Tween.TRANS_SINE)
			tw.tween_property(_parts.toy, "scale", Vector3(0.7, 1.25, 0.7), d[0] * 0.25)
			tw.tween_property(_parts.toy, "scale", Vector3(1.5, 1.35, 1.5), 0.08)
			tw.tween_property(_parts.toy, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		"boo":
			Fx.ring(world, d[0], BOO, Color("d9ccff"))
			Fx.dust(world, d[0], Color("d9ccff"), 8, 0.4)
		_: super(what, d)

## An empty sheet falls to the floor.
func _show_death() -> void:
	super()
	_parts.fade(false)
	var tw := create_tween()
	tw.tween_property(_parts.toy, "scale", Vector3(0.8, 1.25, 0.8), 0.12)
	tw.tween_property(_parts.toy, "scale", Vector3(1.45, 0.1, 1.45), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_parts.toy, "position:y", 0.0, 0.3)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta)
	if to.length() < REACH + 1.0 and _ask_turn():
		_boo(to)
		return Vector3.ZERO
	if to.length() > 5.2:
		return _walk(to, data.speed, delta)
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around - to.normalized() * maxf(4.2 - to.length(), 0.0) * 2.0, data.speed * 0.55, delta)

func _boo(to: Vector3) -> void:
	var way := HauntedKit.free_way(self, to, REACH)
	var spot := global_position + way
	visual.rotation.y = atan2(to.x, to.z)
	_show_state(State.WINDUP)
	_mark("circle", spot, 0.0, BOO, 0.0, WINDUP)
	_tell("gather", [WINDUP])
	_cry("foe_windup")
	_start_plan([
		[0.25, func():
			_tell("ghost", [true])
			_motion = way.normalized() * maxf(way.length() - SHORT, 0.0) / 0.6],
		[0.85, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])],
		[WINDUP, func():
			_show_state(State.ATTACK)
			_tell("boo", [spot])
			world.host_hurt_area(spot, BOO, damage, 5.0)],
		[WINDUP + 0.9, func(): _end_turn(randf_range(0.9, 1.8))],
	])
