extends "res://scripts/future_boss.gd"
## General Toasty. Slices as big as doors land on their edge and then tip over onto whoever is
## near: two marks, one after the other. His mitts punch their way toward you in a straight line.

static var _slices := 0

func on_show(what: String, d: Array) -> void:
	match what:
		"toast":
			toy.pose("raise", 0.6)
			visual.squash(-0.8)
			FoeFx.add(world, id, BossToast.new(d[0], d[3], d[2]), d[1])
		"tip":
			for node in get_tree().get_nodes_in_group("foe_things"):
				if node is BossToast and node.number == d[0]:
					node.tip(d[1], d[2])
		_: super(what, d)

func _do_toast() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var steps := []
	for i in 3 + phase:
		steps.append([0.2 + i * 1.15, _pop_up])
	steps.append([steps[-1][0] + 3.3, _finish_move.bind(0.6)])
	_start_plan(steps)

## Two at a time: one next to a player and one somewhere else.
func _pop_up() -> void:
	var all: Array = world.host_targets()
	var spots := []
	if all:
		spots.append(_clamped(all.pick_random().pos, 2.0))
	for i in 12:
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(4.0, ARENA - 3.0)
		if spots.size() < 2 and spots.all(func(s): return s.distance_to(spot) > 6.0):
			spots.append(spot)
	for spot: Vector3 in spots:
		_slices += 1
		var number := _slices
		var yaw := _toward_nearest(spot)
		var dir := BossBits.toward(yaw)
		var edge := spot - dir * BossToast.THICK / 2.0
		_mark("lane", edge, yaw, BossToast.THICK, BossToast.WIDE, 1.1)
		_tell("toast", [number, spot, 1.1, yaw])
		BossBits.later(self, 1.1, _stand.bind(number, spot, edge, yaw))

func _toward_nearest(spot: Vector3) -> float:
	var near: Dictionary = world.host_nearest_target(spot)
	var to: Vector3 = (near.pos if near else home) - spot
	return BossBits.yaw_of(to) if (to * Vector3(1, 0, 1)).length() > 0.3 else visual.rotation.y

func _stand(number: int, spot: Vector3, edge: Vector3, yaw: float) -> void:
	_show_state(State.ATTACK)
	_boom(spot, 1.6, "land")
	BossBits.hurt_lane(world, edge, yaw, BossToast.THICK, BossToast.WIDE, damage * 0.7, 7.0)
	var turn := _toward_nearest(spot)
	_mark("lane", spot, turn, BossToast.TALL, BossToast.WIDE, 1.1)
	_tell("tip", [number, turn, 1.1])
	BossBits.later(self, 1.1, func():
		_cry("land")
		BossBits.hurt_lane(world, spot, turn, BossToast.TALL, BossToast.WIDE, damage, 8.0))

## Punches that walk away from him, twice, and then both mitts at once.
func _do_knead() -> void:
	_show_state(State.WINDUP)
	var steps := []
	for i in 2:
		steps.append([0.05 + i * 3.0, _walk_fists])
	steps.append([6.2, _throw_both])
	steps.append([9.0, _finish_move.bind(0.5)])
	_start_plan(steps)

func _walk_fists() -> void:
	_target = {}
	_choose_target()
	if _target.is_empty():
		return
	var dir := _to_target().normalized()
	visual.rotation.y = BossBits.yaw_of(dir)
	for i in 4:
		var spot := global_position * Vector3(1, 0, 1) + dir * (3.6 + i * 3.2)
		if (spot - home).length() < ARENA - 1.0:
			BossBits.later(self, 0.01 + i * 0.57, _punch_at.bind(i % 2, spot))

func _punch_at(which: int, spot: Vector3) -> void:
	_mark("circle", spot, 0.0, PUNCH, 0.0, 1.05)
	_tell("punch", [which, spot, 1.05, 0.04])
	_later(1.05, func():
		_boom(spot, PUNCH, "land")
		world.host_hurt_area(spot, PUNCH, damage * 0.8, 9.0))
