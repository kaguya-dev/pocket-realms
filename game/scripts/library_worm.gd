extends DesertFoe
## Bookworm: eats its way through the floor. It dives, a heap of paper crumbs runs toward you, and it comes
## up through a marked circle. Coming up under nobody, it gets stuck halfway: that is when to hit it.

const FAR := 6.0
const DIVE := 0.4
const WAIT := 1.0
const DIG := 0.75                ## seconds on the way; the rest it sits right below you
const BITE := 1.55

func on_show(what: String, d: Array) -> void:
	match what:
		"dive": parts.dive(d[0])
		"pop":
			_ghost = false        # without rest(), or it would not jump
			parts.pop(d[1])
			Fx.dust(world, d[0], LibraryKit.PAPER, 12, 0.5)
		_: super(what, d)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 9.0)
	if to.length() < FAR and _ask_turn():
		_dig()
		return Vector3.ZERO
	if to.length() > 4.6:
		return _walk(to, data.speed, delta)
	var around := to.cross(Vector3.UP).normalized() * _side
	return _walk(around - to.normalized() * maxf(3.4 - to.length(), 0.0) * 2.0, data.speed * 0.6, delta)

func _dig() -> void:
	_show_state(State.WINDUP)
	_tell("dive", [DIVE])
	_cry("foe_windup")
	_start_plan([[DIVE, func():
		_choose_target()
		if _target.is_empty():
			_drop_plan()
			return
		var to := _to_target()
		var way := HauntedKit.free_way(self, to, FAR)
		var spot := global_position + way
		visual.rotation.y = atan2(to.x, to.z)
		_tell("ghost", [true])
		_mark("circle", spot, 0.0, BITE, 0.0, WAIT)
		_motion = way / DIG
		_plan = [
			[DIVE + DIG, func(): _motion = Vector3.ZERO],
			[DIVE + WAIT, _come_up.bind(spot)],
		]]])

func _come_up(spot: Vector3) -> void:
	var hit: bool = world.host_targets().any(func(t): return ((t.pos - spot) * Vector3(1, 0, 1)).length() <= BITE)
	_show_state(State.ATTACK)
	_tell("pop", [spot, not hit])
	world.host_hurt_area(spot, BITE, damage, 7.0)
	if hit:
		_plan = [[DIVE + WAIT + 0.7, func(): _end_turn(randf_range(0.8, 1.4))]]
		return
	_plan = [
		[DIVE + WAIT + 0.35, func():
			_show_state(State.STAGGER)
			_tell("dizzy", [1.2])],
		[DIVE + WAIT + 1.55, func():
			_tell("ghost", [false])
			_end_turn(randf_range(0.5, 1.1))],
	]
