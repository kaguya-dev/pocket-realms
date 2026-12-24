extends "res://scripts/haunted_count.gd"
## Doctor Patchwork. Six coils rise around the arena and lightning jumps between them: one
## triangle, then the other, then straight across. Instead of a cape he swings two big fists.

const RING := 11.0
const ZAP_WIDE := 2.0
const CLAP := 8.4
const CLAP_ARC := 92.0

func on_show(what: String, d: Array) -> void:
	match what:
		"coils":
			for spot: Vector3 in d[0]:
				FoeFx.add(world, id, BossCoil.new(d[1]), spot)
			_parts.glow(1.4)
		"zap": FoeFx.add(world, id, BossZap.new(d[2]), d[0], d[1])
		"clap":
			visual.once("Dualwield_Melee_Attack_Slice", d[1] * 1.5)
			await get_tree().create_timer(d[1] - 0.06).timeout
			if state != State.DEAD and not _limp:
				Fx.slash(self, d[0], CLAP * 1.1, CLAP_ARC, false, 0.0, true)
				visual.squash(-0.7)
		_: super(what, d)

func _do_coils() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 1.6])
	_cry("boss_roar")
	var turn := randf() * TAU
	var spots := []
	for i in 6:
		spots.append(home + BossBits.toward(turn + i * TAU / 6.0) * RING)
	var ways := [[[0, 2], [2, 4], [4, 0]], [[1, 3], [3, 5], [5, 1]], [[0, 3], [1, 4], [2, 5]]]
	var rounds := 3 + phase
	var windup := 1.3 - 0.06 * phase
	var gap := windup + 0.25
	var steps := []
	for i in rounds:
		var lanes := []
		for pair in ways[i % 3]:
			var way: Vector3 = spots[pair[1]] - spots[pair[0]]
			lanes.append([spots[pair[0]], BossBits.yaw_of(way), way.length()])
		steps.append([0.6 + i * gap, _charge_up.bind(lanes, windup)])
		steps.append([0.6 + i * gap + windup, _discharge.bind(lanes)])
	_tell("coils", [spots, 0.8 + rounds * gap])
	steps.append([steps[-1][0] + 1.2, _finish_move.bind(0.6)])
	_start_plan(steps)

func _charge_up(lanes: Array, windup: float) -> void:
	_show_state(State.WINDUP)
	for lane in lanes:
		_mark("lane", lane[0], lane[1], lane[2], ZAP_WIDE, windup)

func _discharge(lanes: Array) -> void:
	_show_state(State.ATTACK)
	_cry("foe_shoot")
	for lane in lanes:
		_tell("zap", lane)
		BossBits.hurt_lane(world, lane[0], lane[1], lane[2], ZAP_WIDE, damage * 0.9, 5.0, "magic")

## Claps his hands in front of him, each time at somebody else.
func _do_clap() -> void:
	var each := 1.15 - 0.07 * phase
	var steps := []
	for i in 3 + int(phase == 2):
		steps.append([i * (each + 0.3) + 0.001, _aim_clap.bind(each)])
	steps.append([steps[-1][0] + each + 1.4, _finish_move.bind(0.6)])
	_start_plan(steps)

func _aim_clap(seconds: float) -> void:
	_target = {}
	_choose_target()
	var yaw := _look_at_target()
	_show_state(State.WINDUP)
	_mark("fan", global_position, yaw, CLAP, CLAP_ARC, seconds)
	_tell("clap", [yaw, seconds])
	_cry("foe_windup")
	BossBits.later(self, seconds, func():
		_show_state(State.ATTACK)
		_hurt_fan(yaw, CLAP, CLAP_ARC, damage, 11.0))
