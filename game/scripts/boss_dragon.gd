extends "res://scripts/table_baron.gd"
## The Half-Painted Dragon. It draws thick strokes across the board that stay wet for a while, and it
## breathes paint: three wide wedges, one after the other. Its left side is much prettier.

const STROKE := 2.6
const WET := 3.0
const BREATH := 11.0
const WEDGE := 72.0

func on_show(what: String, d: Array) -> void:
	match what:
		"stroke": FoeFx.add(world, id, TablePaint.new(d[2], STROKE, d[3], WET, d[4], d[5]), d[0], d[1])
		"breath": _spray(d[0])
		_: super(what, d)

func _spray(yaw: float) -> void:
	for i in 7:
		var turn := yaw + deg_to_rad(WEDGE) * 0.4 * ((i % 3) - 1)
		Fx.dust(world, global_position + BossBits.toward(turn) * (2.5 + i * 1.2), TablePaint.COLORS[i % 3], 9, 0.8)

## Each stroke crosses the one before, right through where somebody stands.
func _do_strokes() -> void:
	var turn := randf() * PI
	var steps := []
	for i in 3 + phase:
		steps.append([0.001 + i * 1.95, _stroke.bind(turn + PI / 2.0 * i + randf_range(-0.3, 0.3), i)])
	steps.append([steps[-1][0] + 2.5, _finish_move.bind(0.6)])
	_start_plan(steps)

func _stroke(yaw: float, color: int) -> void:
	_target = {}
	_choose_target()
	_show_state(State.WINDUP)
	_look_at_target()
	_tell("strike", ["2H_Melee_Attack_Chop", 1.4, 0.38, 0.49])
	_cry("foe_windup")
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var off := 0.0 if _target.is_empty() else side.dot(_clamped(_target.pos, 3.6) - home)
	var lane := BossBits.chord(home, ARENA - 0.4, yaw, off)
	_mark("lane", lane[0], yaw, lane[1], STROKE, 1.4)
	_tell("stroke", [lane[0], yaw, lane[1], 1.4, damage, color])
	_also(1.4, _show_state.bind(State.ATTACK))

func _do_breath() -> void:
	_cry("boss_roar")
	var steps := []
	for i in 3 + phase:
		steps.append([0.1 + i * 1.75, _breathe.bind([0.0, 0.5, -0.5][i % 3])])
	steps.append([steps[-1][0] + 2.3, _finish_move.bind(0.6)])
	_start_plan(steps)

func _breathe(beside: float) -> void:
	_target = {}
	_choose_target()
	_show_state(State.WINDUP)
	var yaw := _look_at_target() + beside
	visual.rotation.y = yaw
	_mark("fan", global_position, yaw, BREATH, WEDGE, 1.35)
	_tell("strike", ["Spellcast_Shoot", 1.35, 0.25, 0.35])
	_cry("foe_windup")
	_also(1.35, func():
		_show_state(State.ATTACK)
		_tell("breath", [yaw])
		_hurt_fan(yaw, BREATH, WEDGE, damage * 0.85, 9.0))
