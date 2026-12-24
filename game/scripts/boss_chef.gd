extends "res://scripts/boss_winder.gd"
## Chef Flapjack. His pancakes leave hot syrup where they land, so the arena gets smaller for a
## while. He stirs his bolts one way, stops, and stirs them back.

func on_show(what: String, d: Array) -> void:
	match what:
		"pancake": FoeFx.add(world, id, BossPancake.new(d[1], d[2], d[3], d[4], d[5]), d[0], d[6])
		_: super(what, d)

func _do_pancakes() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var steps := []
	for i in 3 + int(phase == 2):
		steps.append([0.1 + i * 1.7, _flip])
	steps.append([steps[-1][0] + 2.3, _finish_move.bind(0.6)])
	_start_plan(steps)

## One for each player and a few more, never close together: there is always floor left.
func _flip() -> void:
	_tell("act", ["1H_Melee_Attack_Slice_Diagonal", 0.8])
	var spots := []
	for t in world.host_targets():
		var spot := _clamped(t.pos, 1.5)
		if spots.all(func(s): return s.distance_to(spot) > 5.2):
			spots.append(spot)
	for i in 30:
		if spots.size() >= 4 + phase:
			break
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * (ARENA - 2.0)
		if spots.all(func(s): return s.distance_to(spot) > 5.2):
			spots.append(spot)
	for i in spots.size():
		_tell("pancake", [spots[i], 2.1, 1.25, i * 0.07, damage * 0.85, 0.6 if i == 0 else 0.0, randf() * TAU])

func _do_whisk() -> void:
	var steps := _cast_steps()
	var way := 1.0 if randf() < 0.5 else -1.0
	var arms := 4 + phase
	for i in 16:
		var first := i < 8
		# A breath in the middle, before it turns back.
		steps.append([1.0 + i * 0.27 + (0.0 if first else 0.75), func():
			var angles := PackedFloat32Array()
			for k in arms:
				angles.append(k * TAU / arms + (i if first else 15 - i) * 0.2 * way)
			_volley(angles, 5.0)])
	steps.append([6.6, _finish_move.bind(0.6)])
	_start_plan(steps)
