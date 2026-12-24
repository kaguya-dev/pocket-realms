extends "res://scripts/haunted_count.gd"
## Lady Mothilda. Her dust falls on the whole arena, except where a lamp stands. Her wings beat to
## both sides at once, then to the front and the back.

const LAMP := 2.9
const WINGS := 7.2
const WING_ARC := 104.0

func _process(delta: float) -> void:
	super(delta)
	if state != State.DEAD and not _limp:
		_parts.cape.scale.x *= 1.0 - 0.16 * absf(sin(_age * 3.4))      # slow wing beats

func on_show(what: String, d: Array) -> void:
	match what:
		"lamps":
			FoeFx.add(world, id, BossFlood.new(ARENA, d[0], LAMP, d[1], true), d[2])
			_parts.glow(1.2)
			visual.once("Spellcast_Raise", d[1])
			_move_to(2.6, 0.5)
			await get_tree().create_timer(d[1]).timeout
			if state != State.DEAD and not _limp:
				_move_to(HANG, 0.35)
		"dust":
			for i in 14:
				var spot: Vector3 = d[0] + Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * sqrt((i + 0.5) / 14.0) * 13.0
				Fx.dust(world, spot + Vector3.UP * 1.5, [Color("f2b872"), Color("d9c7ea")][i % 2], 7, 0.6)
		"flutter":
			visual.once("Cheer", d[1] * 1.2)
			await get_tree().create_timer(d[1] - 0.06).timeout
			if state != State.DEAD and not _limp:
				Fx.slash(self, d[0], WINGS * 1.12, WING_ARC, false, 0.0, true)
				Fx.slash(self, d[0] + PI, WINGS * 1.12, WING_ARC, false, 0.0, true)
				visual.squash(-0.8)
		_: super(what, d)

func _do_lamps() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var seconds := 2.4 - 0.15 * phase
	var steps := []
	for i in 2 + int(phase == 2):
		steps.append([0.1 + i * (seconds + 0.7), _light_lamps.bind(seconds)])
	steps.append([steps[-1][0] + seconds + 1.4, _finish_move.bind(0.6)])
	_start_plan(steps)

## Every player gets a lamp a few steps away. More of them stand around for the brave.
func _light_lamps(seconds: float) -> void:
	var spots := []
	for t in world.host_targets():
		var here := _clamped(t.pos, 1.0)
		if spots.any(func(s): return s.distance_to(here) < 6.0):
			continue
		var best := Vector3.INF
		for i in 12:
			var spot: Vector3 = here + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12 + randf()) * randf_range(4.0, 5.5)
			if (spot - home).length() < ARENA - LAMP - 0.3 and spots.all(func(s): return s.distance_to(spot) > LAMP * 2.0 + 1.0):
				best = spot
				break
		spots.append(best if best.is_finite() else _clamped(here, LAMP + 0.5))
	for i in 20:
		if spots.size() >= 3:
			break
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, ARENA - LAMP - 0.5)
		if spots.all(func(s): return s.distance_to(spot) > LAMP * 2.0 + 1.5):
			spots.append(spot)
	_tell("lamps", [spots.map(func(s): return (s - home) * Vector3(1, 0, 1)), seconds, home])
	BossBits.later(self, seconds, _shed.bind(spots))

func _shed(spots: Array) -> void:
	_show_state(State.ATTACK)
	_tell("dust", [home])
	_cry("foe_shoot")
	for t in world.host_targets():
		var at: Vector3 = (t.pos - home) * Vector3(1, 0, 1)
		if at.length() < ARENA and spots.all(func(s): return ((t.pos - s) * Vector3(1, 0, 1)).length() > LAMP + 0.15):
			world.host_hurt_player(t.id, damage * 1.1, Vector3.INF, 0.0, "magic")

func _do_flutter() -> void:
	var yaw := _look_at_target() + PI / 2.0
	var each := 1.2 - 0.07 * phase
	var steps := []
	for i in 3 + phase:
		steps.append([i * (each + 0.12) + 0.001, _spread.bind(yaw + PI / 2.0 * (i % 2), each)])
		steps.append([i * (each + 0.12) + each, _beat_wings.bind(yaw + PI / 2.0 * (i % 2))])
	steps.append([steps[-1][0] + 1.4, _finish_move.bind(0.6)])
	_start_plan(steps)

func _spread(yaw: float, seconds: float) -> void:
	_show_state(State.WINDUP)
	for back: float in [0.0, PI]:
		_mark("fan", global_position, yaw + back, WINGS, WING_ARC - 24.0, seconds)
	_tell("flutter", [yaw, seconds])
	_cry("foe_windup")

func _beat_wings(yaw: float) -> void:
	_show_state(State.ATTACK)
	for back: float in [0.0, PI]:
		_hurt_fan(yaw + back, WINGS, WING_ARC - 24.0, damage * 0.9, 12.0)
