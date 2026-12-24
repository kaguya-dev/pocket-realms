extends "res://scripts/foe_mage.gd"
## Pricklepot: a cactus that hops about in its flowerpot. It puffs up and throws burrs all round,
## twice, the second time through the gaps of the first; or it lobs three blossoms that burst in a
## row, one after the other, from in front of you to behind you. Step to the side.

const BLOSSOM := 1.5
const APART := 2.9
const BURRS := 6
const PETALS := [DesertKit.CORAL, Color("ff8fc0"), DesertKit.SUN]

var _parts: DesertCactusLook
var _age := randf() * 9.0

func _build_visual() -> void:
	super()
	_parts = DesertCactusLook.new(visual)
	_parts.toy.scale = Vector3.ONE * 0.05
	create_tween().tween_property(_parts.toy, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	super(delta)
	visual.waddle = 0.0
	if state != State.DEAD:
		_age += delta
		_parts.move(_age, state == State.WALK, delta)

func _show_death() -> void:
	super()
	_parts.fall()

func on_show(what: String, d: Array) -> void:
	match what:
		"puff": _parts.puff(d[0])
		"swing": _parts.swing(d[0])
		"ghost":
			super(what, d)
			if not d[0]:
				_parts.rest()
		"burrs":
			for i in d[1]:
				DesertKit.wrap(world, d[0] + i, DesertCactusLook.burr())
		"blossom": DesertKit.wrap(world, d[0], DesertCactusLook.blossom(PETALS[d[1]]))
		_: super(what, d)

func _cast(to: Vector3) -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	visual.rotation.y = atan2(to.x, to.z)
	if _lob_next:
		_tell("swing", [WINDUP])
		_start_plan([[WINDUP, _throw_blossoms], [WINDUP + 1.0, func(): _end_turn(randf_range(1.6, 2.4))]])
	else:
		_tell("puff", [WINDUP + 0.45])
		_start_plan([
			[WINDUP, _burst.bind(0.0)],
			[WINDUP + 0.45, _burst.bind(0.5)],
			[WINDUP + 1.3, func(): _end_turn(randf_range(1.6, 2.4))],
		])
	_lob_next = not _lob_next

## Always one straight at you the first time; the second round leaves that way free.
func _burst(shift: float) -> void:
	_show_state(State.ATTACK)
	var first: int = world._next_shot
	for i in BURRS:
		var way := visual.basis.z.normalized().rotated(Vector3.UP, (i + shift) * TAU / BURRS)
		world.spawn_shot({"from": global_position + Vector3.UP * 1.1 + way * 0.5, "dir": way, "speed": SPEED * 0.8, "life": 1.7, "radius": 0.3,
			"damage": damage * 0.8, "team": "foe", "look": "thorn", "push": 3.0})
	_tell("burrs", [first, BURRS])
	_cry("foe_shoot")

func _throw_blossoms() -> void:
	_show_state(State.ATTACK)
	_choose_target()
	if _target.is_empty():
		return
	var along := _to_target().normalized() * APART
	visual.rotation.y = atan2(along.x, along.z)
	for i in 3:
		var spot: Vector3 = _target.pos * Vector3(1, 0, 1) + along * (i - 1)
		var time: float = FLIGHT + 0.22 * i
		var to := (spot - global_position) * Vector3(1, 0, 1)
		# Owner 0: once they fly, breaking the cactus no longer takes the marks away.
		Net.world_event.rpc("foe_mark", [0, "circle", spot, 0.0, BLOSSOM, 0.0, time])
		world.spawn_shot({"from": global_position + Vector3.UP * 1.6, "dir": to.normalized(), "speed": to.length() / time, "life": time, "radius": 0.0,
			"lob": 4.2, "splash": BLOSSOM, "damage": damage, "team": "foe", "look": "thorn", "push": 4.0, "type": "magic"})
		_tell("blossom", [world._next_shot - 1, i])
	_cry("foe_shoot")
