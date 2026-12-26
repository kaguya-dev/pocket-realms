extends "res://scripts/foe_mage.gd"
## Sweetwitch: rides around you on her broom. First she throws a handful of sweets that land on
## three circles in a row, then a fan of three bolts with gaps to slip through.

const SWEET := 1.5
const APART := 3.3               ## between two circles: wide enough to stand there
const SWEETS := [Color("ff5fa8"), Color("ffc53d"), Color("8be36a")]

static var _last_throw := -9.0    ## when any witch threw sweets, so circles never cover the whole floor

var _parts: HauntedWitchLook
var _age := randf() * 9.0

func _build_visual() -> void:
	super()
	_parts = HauntedWitchLook.new(visual)

func _process(delta: float) -> void:
	super(delta)
	visual.waddle = 0.0
	if state == State.DEAD:
		return
	_age += delta
	_parts.toy.position.y = 0.28 + sin(_age * 2.6) * 0.1
	_parts.toy.rotation.z = sin(_age * 1.7) * 0.08
	_parts.toy.rotation.x = lerpf(_parts.toy.rotation.x, 0.14 if state == State.WALK else -0.08, delta * 5.0)

func _show_death() -> void:
	super()
	var tw := create_tween().set_parallel()
	tw.tween_property(_parts.toy, "position:y", -0.25, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_parts.toy, "rotation:z", 1.35, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func on_show(what: String, d: Array) -> void:
	match what:
		"charge":            # the lollipop swells, then she swings it
			var tw := create_tween()
			tw.tween_property(_parts.candy, "scale", Vector3.ONE * 1.6, d[0] * 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(_parts.candy, "rotation:x", -0.7, d[0] * 0.85)
			tw.tween_property(_parts.candy, "rotation:x", 1.2, 0.1)
			tw.parallel().tween_property(_parts.candy, "scale", Vector3.ONE, 0.1)
			tw.tween_property(_parts.candy, "rotation:x", 0.25, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"sweet":
			if world._shots.has(d[0]):
				_wrap(world._shots[d[0]]._ball, SWEETS[d[1]])
		_: super(what, d)

## Turns a flying blob into a wrapped sweet.
static func _wrap(ball: MeshInstance3D, color: Color) -> void:
	var sculpted := CraftThings.dyed("toy_sweet", color)
	if sculpted:
		ball.mesh = sculpted
		return
	ball.mesh = HauntedKit.once("sweet " + color.to_html(), func():
		return HauntedKit.new().ball(0.34, color).ring(0.3, 0.06, Color("fff0d2"), Vector3.ZERO, Vector3(0, 0, PI / 2)) \
			.tube(0.24, 0.05, 0.3, color.lightened(0.25), Vector3(0.42, 0, 0), Vector3(0, 0, PI / 2)) \
			.tube(0.24, 0.05, 0.3, color.lightened(0.25), Vector3(-0.42, 0, 0), Vector3(0, 0, -PI / 2)).mesh())
	var mat := FoeFx.ink_ball(Color.WHITE, 0.05)
	mat.set_shader_parameter("vertex_tint", true)
	ball.material_override = mat

func _cast(to: Vector3) -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	_tell("charge", [WINDUP])
	visual.rotation.y = atan2(to.x, to.z)
	var sweets: bool = _lob_next and absf(world.now() - _last_throw) > 2.5
	if sweets:
		_last_throw = world.now()
	_start_plan([
		[WINDUP, _throw_sweets if sweets else _fan_out],
		[WINDUP + 0.9, func(): _end_turn(randf_range(1.6, 2.4))],
	])
	_lob_next = not sweets

func _throw_sweets() -> void:
	_show_state(State.ATTACK)
	_choose_target()
	if _target.is_empty():
		return
	var side := _to_target().cross(Vector3.UP).normalized() * APART
	for i in 3:
		var spot: Vector3 = _target.pos * Vector3(1, 0, 1) + side * [0.0, 1.0, -1.0][i]
		var time: float = FLIGHT + 0.12 * i
		var to := (spot - global_position) * Vector3(1, 0, 1)
		# Owner 0: once they fly, breaking the witch no longer takes the marks away.
		Net.world_event.rpc("foe_mark", [0, "circle", spot, 0.0, SWEET, 0.0, time])
		world.spawn_shot({"from": global_position + Vector3.UP * 1.5, "dir": to.normalized(), "speed": to.length() / time, "life": time, "radius": 0.0,
			"lob": 4.5, "splash": SWEET, "damage": damage, "team": "foe", "look": "thorn", "push": 4.0})
		_tell("sweet", [world._next_shot - 1, i])
	_cry("foe_shoot")

func _fan_out() -> void:
	_show_state(State.ATTACK)
	_choose_target()
	if _target.is_empty():
		return
	var dir := _to_target().normalized()
	visual.rotation.y = atan2(dir.x, dir.z)
	for turn: float in [-0.42, 0.0, 0.42]:
		_fire({"dir": dir.rotated(Vector3.UP, turn), "speed": SPEED * 0.9, "life": 1.9, "radius": 0.35})
