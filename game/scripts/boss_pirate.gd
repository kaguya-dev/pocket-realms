extends "res://scripts/boss_winder.gd"
## Captain Bubblebeard. Throws his anchor along a lane, then pulls himself after it: two blows along
## one line. His marbles are cannon balls that walk across the arena in rows.

const THROW_WIDE := 2.6
const HAUL_SPEED := 17.0

func on_show(what: String, d: Array) -> void:
	match what:
		"anchor":
			visual.once("2H_Melee_Attack_Spin", d[2] + 0.1)
			var thrown := BossAnchor.new(d[1], d[2], d[3], self)
			FoeFx.add(world, id, thrown, global_position * Vector3(1, 0, 1), d[0])
			var held := _parts.mallet
			get_tree().create_timer(maxf(d[2] - BossAnchor.FLIGHT, 0.0)).timeout.connect(func():
				if is_instance_valid(thrown) and is_instance_valid(held):
					held.visible = false)
			thrown.tree_exiting.connect(func():
				if is_instance_valid(held):
					held.visible = true)
		_: super(what, d)

func _do_anchor() -> void:
	_charges = 1 + int(phase > 0)
	_throw(1.25)

func _throw(windup: float) -> void:
	_target = {}
	_choose_target()
	var yaw := _look_at_target() if not _target.is_empty() else visual.rotation.y
	var dir := BossBits.toward(yaw)
	var length := minf(_way_to_edge(dir), 15.0)
	var from := global_position * Vector3(1, 0, 1)
	var spot := from + dir * length
	var haul := 1.1
	var there := windup + 0.15 + haul + length / HAUL_SPEED
	_hurt = {}
	_charges -= 1
	_show_state(State.WINDUP)
	_mark("lane", from, yaw, length, THROW_WIDE, windup)
	_mark("circle", spot, 0.0, 3.0, 0.0, windup)
	_tell("anchor", [yaw, length, windup, there - windup])
	_cry("foe_windup")
	_start_plan([
		[windup, func():
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [spot, 3.0, "boss_slam"])
			BossBits.hurt_lane(world, from, yaw, length, THROW_WIDE, damage, 8.0)
			world.host_hurt_area(spot, 3.0, damage, 10.0)],
		[windup + 0.15, func():
			_show_state(State.WINDUP)
			_mark("lane", from, yaw, length, CHARGE_WIDTH, haul)
			_mark("circle", spot, 0.0, SLAM, 0.0, haul + length / HAUL_SPEED)],
		[windup + 0.15 + haul, func():
			_tell("ghost", [true])
			_tell("spin", [true])
			_show_state(State.ATTACK)
			_motion = dir * HAUL_SPEED],
		[there, _moor],
	])

func _moor() -> void:
	_motion = Vector3.ZERO
	_tell("spin", [false])
	_tell("ghost", [false])
	Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1), SLAM, "boss_slam"])
	for t in world.host_targets():
		if not _hurt.has(t.id) and ((t.pos - global_position) * Vector3(1, 0, 1)).length() < SLAM:
			world.host_hurt_player(t.id, damage * 1.1, global_position, 12.0)
	if _charges > 0:
		_start_plan([[0.6, _throw.bind(1.15)]])
		return
	_show_state(State.STAGGER)
	_tell("dizzy", [2.2])
	_start_plan([[2.2, _finish_move.bind(0.6)]])

## Rows of cannon balls, one behind the other. In the last phase they come back crosswise.
func _do_broadside() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Taunt_Longer", 2.0])
	_cry("boss_roar")
	var yaw := GameCamera.YAW + (randi() % 4) * PI / 2.0
	var steps := [[0.3, _fire_rows.bind(yaw)]]
	if phase == 2:
		steps.append([4.3, _fire_rows.bind(yaw + PI / 2.0)])
	steps.append([steps[-1][0] + 4.6, _finish_move.bind(0.5)])
	_start_plan(steps)

func _fire_rows(yaw: float) -> void:
	_show_state(State.ATTACK)
	var ahead := BossBits.toward(yaw)
	var side := Vector3(ahead.z, 0, -ahead.x)
	for row in 6:
		var along := -11.5 + row * 4.6
		for i in range(-3, 4):
			var across := (i + 0.5 * (row % 2)) * 4.7
			if Vector2(along, across).length() < ARENA - 1.2:
				Net.world_event.rpc("foe_marble", [id, home + ahead * along + side * across, 1.9, 1.25, damage * 0.8, row * 0.5 + absf(across) * 0.015])
