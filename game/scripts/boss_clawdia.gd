extends "res://scripts/future_boss.gd"
## Clawdia. Her crane drives along two rails that cross on somebody, the claw drops where they
## meet, and then the prizes fall out, just where you may have fled to. Her clock has three slow hands.

const RAIL := 2.0
const GRAB := 2.8

func on_show(what: String, d: Array) -> void:
	match what:
		"claw": FoeFx.add(world, id, BossClaw.new(d[1]), d[0])
		_: super(what, d)

func _do_claw() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var steps := []
	for i in 3 + phase:
		steps.append([0.2 + i * 3.0, _aim_claw.bind(i)])
	steps.append([steps[-1][0] + 3.6, _finish_move.bind(0.6)])
	_start_plan(steps)

func _aim_claw(i: int) -> void:
	_target = {}
	_choose_target()
	var spot := _clamped(home if _target.is_empty() else _target.pos, 3.0)
	var windup := 1.35 - 0.05 * phase
	var turn := GameCamera.YAW + PI / 4.0 * (i % 2)
	var lanes := []
	for yaw: float in [turn, turn + PI / 2.0]:
		var off := (spot - home).dot(Vector3(cos(yaw), 0, -sin(yaw)))
		lanes.append([yaw] + BossBits.chord(home, ARENA - 0.4, yaw, off))
		_mark("lane", lanes[-1][1], yaw, lanes[-1][2], RAIL, windup)
	_mark("circle", spot, 0.0, GRAB, 0.0, windup)
	_tell("claw", [spot, windup])
	_tell("pose", ["face_aim", 0.0])
	_later(windup, _grab.bind(spot, lanes, turn))

func _grab(spot: Vector3, lanes: Array, turn: float) -> void:
	_show_state(State.ATTACK)
	_tell("pose", ["face_grin", 0.0])
	_boom(spot, GRAB, "boss_slam")
	world.host_hurt_area(spot, GRAB, damage, 6.0)
	for lane in lanes:
		_tell("beam", [lane[1], lane[0], lane[2], RAIL, FutureBeam.LIFE])
		_hurt_lane(lane[1], lane[0], lane[2], RAIL, damage * 0.8, 4.0)
	# Prizes for the four corners.
	for i in 4:
		var prize := spot + BossBits.toward(turn + PI / 4.0 + i * PI / 2.0) * 4.6
		if (prize - home).length() < ARENA - 0.8:
			Net.world_event.rpc("foe_marble", [id, prize, 1.7, 1.15, damage * 0.7, 0.1 + i * 0.06])

## Three hands instead of one or two, but they turn slowly.
func _start_sweep(last: float) -> void:
	_clockwise = not _clockwise
	var turn := (0.42 + 0.03 * phase) * (-1.0 if _clockwise else 1.0)
	_choose_target()
	var yaw: float = visual.rotation.y if _target.is_empty() else BossBits.yaw_of(_to_target())
	_tell("sweep", [yaw + PI / 3.0, 3, turn, 1.5, last, damage * 0.7])
