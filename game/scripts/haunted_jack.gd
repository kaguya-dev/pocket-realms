extends Enemy
## Jack Lantern: hops everywhere on its box. It leaps at you twice, each time onto a circle you can
## see. Then its spring is worn out for a moment, and that is when to hit it.

const LAND := 1.65
const LEAP := 6.0
const CROUCH := 0.3
const AIR := 0.6
const HOP_TIME := 0.42           ## one little hop while walking

var _parts: HauntedJackLook
var _age := 0.0
var _bounce := 0.0
var _bounce_speed := 0.0
var _leaping := false

func _build_visual() -> void:
	super()
	_parts = HauntedJackLook.new(visual)
	_bounce = -1.2
	_bounce_speed = 9.0

func _process(delta: float) -> void:
	super(delta)
	visual.waddle = 0.0
	# The head swings on its spring all by itself.
	delta = minf(delta, 0.03)
	_bounce_speed += (-_bounce * 190.0 - _bounce_speed * 6.0) * delta
	_bounce = clampf(_bounce + _bounce_speed * delta, -1.3, 1.6)
	_parts.stretch(_bounce)
	if state == State.DEAD or _leaping:
		return
	var before := _age
	_age = fmod(_age + delta, HOP_TIME) if state == State.WALK or _age > 0.0 else 0.0
	if _age < before:
		_bounce_speed -= 5.0
		if state != State.WALK:
			_age = 0.0
	_parts.toy.position.y = sin(_age / HOP_TIME * PI) * 0.42
	_parts.head.rotation.z = lerpf(_parts.head.rotation.z, 0.35 if state == State.STAGGER else 0.0, delta * 8.0)

func on_show(what: String, d: Array) -> void:
	if what != "leap":
		super(what, d)
		return
	_leaping = true
	var tw := create_tween()
	tw.tween_callback(func(): _bounce_speed = -16.0)
	tw.tween_property(_parts.toy, "scale", Vector3(1.15, 0.72, 1.15), CROUCH)
	tw.tween_callback(func(): _bounce_speed = 22.0)
	tw.tween_property(_parts.toy, "scale", Vector3(0.9, 1.15, 0.9), AIR * 0.2)
	tw.parallel().tween_property(_parts.toy, "position:y", 2.6, AIR * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_parts.toy, "position:y", 0.0, AIR * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_leaping = false
		_age = 0.0
		_bounce_speed = -18.0
		Fx.ring(world, global_position, LAND, Color("ffb35a"))
		Fx.dust(world, global_position, Color("fff0d2"), 8, 0.4))
	tw.tween_property(_parts.toy, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 14.0)
	if to.length() > 7.0:
		return _walk(to, data.speed, delta)
	if to.length() > 2.0 and _ask_turn():
		_leap_twice()
		return Vector3.ZERO
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around + to.normalized() * (to.length() - 5.0) * 0.5, data.speed * 0.75, delta)

func _leap_twice() -> void:
	var each := CROUCH + AIR
	_start_plan([
		[0.0, _leap],
		[CROUCH, _take_off],
		[each, _land],
		[each + 0.25, _leap],
		[each + 0.25 + CROUCH, _take_off],
		[each * 2.0 + 0.25, _land],
		[each * 2.0 + 0.4, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.4])],
		[each * 2.0 + 1.8, func(): _end_turn(randf_range(1.0, 2.0))],
	])

var _way_there := Vector3.ZERO
var _spot := Vector3.ZERO

func _leap() -> void:
	_choose_target()
	if _target.is_empty():
		_drop_plan()
		return
	var to := _to_target()
	_way_there = HauntedKit.free_way(self, to, LEAP)
	visual.rotation.y = atan2(to.x, to.z)
	_show_state(State.WINDUP)
	_spot = global_position + _way_there
	_mark("circle", _spot, 0.0, LAND, 0.0, CROUCH + AIR)
	_tell("leap")
	_cry("foe_windup")

func _take_off() -> void:
	_show_state(State.ATTACK)
	_tell("ghost", [true])
	_motion = _way_there.normalized() * maxf(_way_there.length() - 0.8, 0.0) / AIR

func _land() -> void:
	_motion = Vector3.ZERO
	_tell("ghost", [false])
	world.host_hurt_area(_spot, LAND, damage, 6.0)
