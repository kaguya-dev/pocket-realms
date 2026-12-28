extends CircusBoss
## Barnaby Boom, the Cannonball Man: he lives in his cannon and is his own favourite shot. He flies straight across the ring; he
## rains bombs; cannonballs roll down every other lane, and then down the others; and one bomb in the middle is far too big.

const WIDTH := 3.6
const SPEED := 24.0
const BOMB := 2.1
const ALLEY := 3.1

var _roll: Tween

func _init() -> void:
	super()
	grit = Color("d9cde8")
	rubble = "gate_close"

func on_show(what: String, d: Array) -> void:
	match what:
		"fly":
			visual.squash(-1.6)
			visual.once("Jump_Full_Long", 0.8)
			_roll = create_tween()
			_roll.tween_property(visual, "rotation:x", TAU, d[0]).from(0.0)
			Fx.dust(world, global_position, Color("fff0d2"), 22, 0.8)
			Sound.play("explode", global_position)
		"land": _stand_up()
		"ghost":
			super(what, d)
			if not d[0]: _stand_up()
		"alleys":
			for lane in d: FoeFx.add(world, id, CircusBowl.new(lane[2]), lane[0], lane[1])
		"big": FoeFx.add(world, id, CircusBigBomb.new(d[1]), d[0])
		_: super(what, d)

## Wherever his somersault was broken off.
func _stand_up() -> void:
	if _roll and _roll.is_valid():
		_roll.kill()
		visual.rotation.x = 0.0

## In with a bang: from over there.
func _come_in() -> void:
	super()
	visual.rotation.x = -0.5
	create_tween().tween_property(visual, "rotation:x", 0.0, 0.5).set_delay(1.05)

func _driver() -> Array: return [CircusKit.ball_of(CircusKit.TEAL), "Is it over? I had my ears shut."]

## Aims with his whole body. The lane goes to the rim, and he lands there with a thud.
func _do_shoot() -> void:
	_shoot(1 + int(phase > 0) + int(phase > 1))

func _shoot(left: int) -> void:
	_fresh_target()
	var yaw := _look_at_target()
	var dir := BossBits.toward(yaw)
	var from := global_position * Vector3(1, 0, 1)
	var at := (from - home).dot(dir)
	var length := maxf(-at + sqrt(maxf(at * at - (from - home).length_squared() + pow(arena - 2.0, 2.0), 0.0)), 2.0)
	var wait := 1.25 - 0.1 * phase
	_show_state(State.WINDUP)
	_mark("lane", from, yaw, length + 1.6, WIDTH, wait)
	_tell("strike", ["2H_Melee_Attack_Spin", wait, 0.25, 0.3])
	_cry("foe_windup")
	var flies := length / SPEED
	_start_plan([
		[wait, func():
			_show_state(State.ATTACK)
			_tell("ghost", [true])
			_tell("fly", [flies])
			_motion = dir * SPEED
			_hurt_lanes([[from, yaw, length + 1.6]], WIDTH, damage * 1.1, 13.0)],
		[wait + flies, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])
			_tell("land")
			Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1), 2.6, "boss_slam"])
			if left > 1: _plan = [[_clock + 0.45, _shoot.bind(left - 1)]]],
		[wait + flies + 1.2, _finish_move.bind(0.8)],
	])

func _do_barrage() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var steps := []
	for i in 3 + phase:
		steps.append([0.1 + i * 1.15, _tell.bind("strike", ["Throw", 0.4, 0.42, 0.55])])
		steps.append([0.4 + i * 1.15, _shower.bind("bomb", 5 + phase, BOMB, 1.2, 0.8, 1.2)])
	steps.append([steps[-1][0] + 2.0, _finish_move.bind(0.6)])
	_start_plan(steps)

## Every other alley, then the rest. The lines between them are always safe for a moment.
func _do_alleys() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 2.2])
	_cry("boss_roar")
	var turn := randf() * PI
	var steps := []
	for i in 2 + phase:
		if i and i % 2 == 0: turn += PI / 2.0
		steps.append([0.2 + i * 2.0, _roll_alleys.bind(turn, i % 2)])
	steps.append([steps[-1][0] + 2.5, _finish_move.bind(0.6)])
	_start_plan(steps)

func _roll_alleys(turn: float, other: int) -> void:
	_show_state(State.WINDUP)
	var lanes := []
	for i in range(-5, 6):
		var line := BossBits.chord(home, arena - 0.2, turn, i * ALLEY)
		if posmod(i, 2) == other and line[1] > 6.0: lanes.append([line[0], turn, line[1]])
	for lane in lanes: _mark("lane", lane[0], lane[1], lane[2], ALLEY - 0.2, 1.5)
	_also(1.5, func():
		_show_state(State.ATTACK)
		_tell("alleys", lanes)
		_hurt_lanes(lanes, ALLEY - 0.2, damage * 0.8, 7.0))

## The one he was saving. Run to the rim; then the rim is where the small ones come down.
func _do_big() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Taunt", 1.8])
	_cry("boss_roar")
	var far := arena * 0.66
	var steps := [[0.05, func():
		_mark("circle", home, 0.0, far, 0.0, 2.6)
		_tell("big", [home, 2.6])],
		[2.65, func():
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [home, far, "boss_slam"])
			world.host_hurt_area(home, far, damage * 1.1, 12.0)
			if phase > 0: _shower("bomb", 6 + phase, BOMB, 1.4, 0.7, 1.2)]]
	steps.append([4.9, _finish_move.bind(0.7)])
	_start_plan(steps)
