extends "res://scripts/frozen_maestro.gd"
## The Mouse King. His mousetraps cover the floor like a chessboard: first the black squares snap,
## then the white ones. All three heads squeak their notes, each its own way.

const SQUARE := 4.4

func on_show(what: String, d: Array) -> void:
	match what:
		"traps": FoeFx.add(world, id, BossTraps.new(SQUARE, ARENA, d[1], d[2]), d[3], d[0])      # a guest who came late has another `home`
		_: super(what, d)

func _do_traps() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["wide"])
	_cry("boss_roar")
	var yaw := randf() * TAU
	var first := _on_beat(1.5)
	var apart := (3.0 if phase == 0 else 2.0) * FrozenBeat.BEAT
	var odd := randi() % 2
	var steps := []
	for i in 3 + phase:
		var wait := first if i == 0 else apart
		var at := first + i * apart
		var which := (odd + i) % 2
		steps.append([maxf(at - wait, 0.001), _tell.bind("traps", [yaw, which, wait, home])])
		steps.append([at, _snap.bind(yaw, which)])
	steps.sort_custom(func(a, b): return a[0] < b[0])
	steps.append([steps[-1][0] + 1.0, _finish_move.bind(0.6)])
	_start_plan(steps)

func _snap(yaw: float, which: int) -> void:
	_show_state(State.ATTACK)
	Net.world_event.rpc("foe_cry", ["frost_pipe", home])
	for t in world.host_targets():
		var at: Vector3 = ((t.pos - home) * Vector3(1, 0, 1)).rotated(Vector3.UP, -yaw)
		if BossTraps.armed(at, SQUARE, ARENA, which) and t.pos.y < global_position.y + 1.5:
			world.host_hurt_player(t.id, damage * 0.85)      # no push: that could throw you onto the next one

func _do_squeak() -> void:
	_show_state(State.WINDUP)
	var first := _on_beat(1.0)
	_tell("pose", ["up", first])
	_cry("boss_roar")
	var yaw := randf() * TAU
	if not _target.is_empty():
		yaw = atan2(_to_target().x, _to_target().z)
	var steps := []
	for i in 6 + 2 * phase:
		steps.append([first + i * FrozenBeat.BEAT, _squeak.bind(yaw + (i % 3) * TAU / 3.0 + (i / 3) * 0.35)])
	steps.append([steps[-1][0] + 1.6, _finish_move.bind(0.6)])
	_start_plan(steps)

## One head sings a fan of notes.
func _squeak(yaw: float) -> void:
	_show_state(State.ATTACK)
	var many := 5 + phase
	var angles := PackedFloat32Array()
	for k in many:
		angles.append(yaw + (k - (many - 1) * 0.5) * 0.3)
	_volleys += 1
	_tell("notes", [_volleys, angles, 4.6, FrozenBeat.BEAT * 4.5, damage * 0.5])
