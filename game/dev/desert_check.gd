extends "res://dev/foe_check.gd"
## Development only: what only Sandbox Desert has. foe_check covers the rest of its enemies.
##   LIMIT=400 tools/run --headless res://dev/desert_check.tscn -- --autopilot= --port=N --world=desert

func _all() -> void:
	_clock_everywhere()
	await _geysers()
	await _interrupted()
	await _towers()
	await _glare()
	await _crumble()
	await _many_clods()

func wait(seconds: float) -> void: await until(func(): return false, seconds)

## Every mission hides exactly one clock, and nothing stands on top of it.
func _clock_everywhere() -> void:
	for fights in range(LevelPlan.FEWEST, LevelPlan.MOST + 1):
		var found := 0
		var islands := {}
		for the_seed in 60:
			var plan := LevelPlan.new(the_seed * 311 + 7, false, "desert", fights, 1.0 + 0.1 * (fights - 3))
			for island in plan.islands:
				if DesertClock.is_here(plan, island):
					var spot := DesertClock.place(island)
					if spot != Vector3.INF and LevelPlan.depth(island, spot) > 0.5:
						found += 1
						islands[island.index] = true
		check(found == 60 and islands.size() == fights, "a stopped clock in %d of 60 missions of %d fights, on any fight island" % [found, fights])

func _geysers() -> void:
	await _reset()
	var twist: Node = world.twist
	var crab: Enemy = world.spawn_enemy("d_crab", CENTER + Vector3(4, 0, 0))
	var camel: Enemy = world.spawn_enemy("d_camel", CENTER + Vector3(-4, 0, 0))
	await wait(0.5)
	for foe in [crab, camel]:
		twist._spots.append(foe.global_position)
	twist._blow_at = 0.0
	sheet().safe_until = INF
	await wait(0.1)
	check(crab.hp < crab.max_hp * 0.95 and camel.hp < camel.max_hp * 0.9, "a geyser hurts whoever stands on it (%.0f%%, %.0f%%)" % [crab.hp / crab.max_hp * 100.0, camel.hp / camel.max_hp * 100.0])
	check(crab.state == Enemy.State.STAGGER and camel.state == Enemy.State.STAGGER and crab._plan.is_empty() and camel._plan.is_empty(), "and leaves it dizzy, big or small")
	var camel_at := camel.global_position
	await wait(1.0)
	check(camel.global_position.distance_to(camel_at) < 0.3, "it stays where it is")
	await wait(2.5)
	check(camel.state != Enemy.State.STAGGER or not camel._plan.is_empty(), "and gets up again")
	await _reset()
	sheet().safe_until = 0.0
	twist._spots = [me().global_position]
	twist._blow_at = 0.0
	await wait(0.2)
	check(sheet().hp < sheet().stats.max_hp and sheet().hp > sheet().stats.max_hp * 0.8, "a player only loses a little (%.0f of %.0f)" % [sheet().stats.max_hp - sheet().hp, sheet().stats.max_hp])
	# By itself it only picks open ground, and only during a fight.
	twist._wait = 0.0
	await wait(1.0)
	check(twist._spots.is_empty(), "no geysers without foes")
	var good := 0
	var plan: LevelPlan = world.realm.plan
	for i in 40:
		var island: Dictionary = plan.islands[1 + i % 4]
		var spots: Array = twist._pick_spots([crab] if is_instance_valid(crab) else [])
		me().global_position = island.center + Vector3(0, 0.1, 0)
		sheet().pos = me().global_position
		spots = twist._pick_spots([])
		good += int(not spots.is_empty() and spots.all(func(s): return plan.inside(island.index, s, DesertTwistRadius) and LevelPlan.is_clear(island, s - island.center, 0.5)))
	check(good >= 38, "they come up on open ground (%d of 40)" % good)

const DesertTwistRadius := 1.8

## Tied up in the middle of a move: nobody stays under the sand, in the air or see-through.
func _interrupted() -> void:
	for kind in ["d_crab", "d_snake", "d_cactus", "d_camel"]:
		var clean := 0
		for again in 6:
			await _reset()
			sheet().safe_until = INF
			var foe: Enemy = world.spawn_enemy(kind, CENTER + Vector3(6, 0, 0))
			await until(func(): return not foe._plan.is_empty(), 20.0)
			await wait(0.2 + again * 0.35)
			foe.tied_until = world.now() + 3.0
			await wait(1.4)
			var toy: Node3D = foe.get("parts").toy if foe.get("parts") else foe.get("_parts").toy
			# It stays soft only as long as your own toy stands inside it, see Enemy._update_solid.
			var inside := me().global_position.distance_to(foe.global_position) <= foe.body_radius + 0.5
			var left := get_tree().get_nodes_in_group("foe_things").filter(func(n): return n.get_meta("owner") == foe.id).size()
			var good: bool = foe._plan.is_empty() and not foe._ghost and (foe.collision_layer == 4 or inside) and foe.state == Enemy.State.STAGGER and absf(toy.position.y) < 0.4 and left == 0
			clean += int(good)
			if not good:
				print("      %s try %d: plan %s, ghost %s, layer %d, inside %s, state %d, height %.2f, things left %d" % [kind, again, foe._plan, foe._ghost, foe.collision_layer, inside, foe.state, toy.position.y, left])
		check(clean == 6, "%s can be tied up in the middle of any move (%d of 6)" % [kind, clean])

func _towers() -> void:
	await _reset(CENTER + Vector3(0, 0, 8))
	var tower: Enemy = world.spawn_enemy("d_tower", CENTER)
	check(await until(func(): return sheet().hp < sheet().stats.max_hp, 8.0), "a turret hits a player who stands still")
	sheet().safe_until = INF
	check(tower.global_position.distance_to(CENTER) < 0.3, "it never moves")
	check(await until(func(): return tower.is_dead(), 16.0), "it crumbles by itself")

## The hot spot is slower than a walking player, and hurts one who stands still.
func _glare() -> void:
	for walks in [true, false]:
		await _reset(CENTER + Vector3(0, 0, 7))
		var boss = world.spawn_enemy("d_knight", CENTER)
		await until(func(): return not boss._safe, 6.0)
		await _boss_free(boss)
		boss.phase = 2
		me().global_position = CENTER + Vector3(0, 0.1, 7)
		await wait(0.2)
		sheet().hp = sheet().stats.max_hp
		sheet().safe_until = 0.0
		var angle := [0.0]
		boss._choose_target()
		boss._do_glare()
		boss._plan = boss._plan.filter(func(step): return step[0] > 5.0)      # only the light, without the spade
		if walks:
			_walk = func(delta: float):
				angle[0] += delta * RUN * 0.75 / 7.0
				return (CENTER + Vector3(sin(angle[0]), 0, cos(angle[0])) * 7.0 - me().global_position) * Vector3(1, 0, 1)
		await until(func(): return boss._plan.is_empty(), 12.0)
		_walk = Callable()
		var lost: float = sheet().stats.max_hp - sheet().hp
		check(lost == 0.0 if walks else lost > 0.0, "the magnifying glass %s (%.0f lost)" % ["misses a player who keeps walking" if walks else "burns one who stands still", lost])

func _boss_free(boss: Enemy) -> void:
	boss._drop_plan()
	boss._rest = 1e6
	await until(func(): return get_tree().get_nodes_in_group("foe_things").is_empty(), 6.0)

func _crumble() -> void:
	await _reset(CENTER + Vector3(0, 0, 9))
	sheet().safe_until = INF
	var boss = world.spawn_enemy("d_knight", CENTER)
	await until(func(): return not boss._safe, 6.0)
	for move in ["burrow", "crumble"]:
		await _boss_free(boss)
		boss._choose_target()
		boss.call("_do_" + move)
		await wait(1.0)
		var sunk: float = boss._deep
		var before: float = boss.hp
		world.host_strike(boss, 50.0, 1, Vector3.ZERO)
		check(sunk > 2.0 and boss.hp < before, "%s: he sinks %.1f m and can be hit" % [move, sunk])
		await until(func(): return boss._plan.is_empty(), 20.0)
		check(boss._deep < 0.1, "%s: he stands up again" % move)
	# A new phase in the middle of a dive brings him up too.
	await _boss_free(boss)
	boss._do_burrow()
	await wait(0.9)
	world.host_strike(boss, 1e6, 1, Vector3.ZERO)
	await wait(1.5)
	check(boss.phase == 1 and boss._deep < 0.1 and not boss._ghost, "a new phase brings him out of the sand")

## Where the clods fall is chance, so three tries, as in foe_check, are too few to trust. And they
## fly fast: in steps ten times too long, as elsewhere in this check, one lands up to 1.8 m past its mark.
func _many_clods() -> void:
	Engine.physics_ticks_per_second = 600
	Engine.max_physics_steps_per_frame = 60
	await _reset(CENTER + Vector3(0, 0, 7))
	var boss: Enemy = world.spawn_enemy("d_knight", CENTER)
	await until(func(): return not boss._safe, 6.0)
	boss.phase = 2
	var dry := 0
	for i in 60:
		boss._drop_plan()
		boss._rest = 1e6
		await until(func(): return get_tree().get_nodes_in_group("foe_things").is_empty(), 5.0)
		me().global_position = CENTER + Vector3(0, 0.1, 6).rotated(Vector3.UP, randf() * TAU)
		await wait(0.2)
		sheet().merge({"hp": sheet().stats.max_hp, "down": false, "safe_until": 0.0}, true)
		_walk = _leave_marks
		boss._choose_target()
		boss._do_clods()
		await until(func(): return boss._plan.is_empty(), 20.0)
		_walk = Callable()
		dry += int(sheet().hp >= sheet().stats.max_hp)
	check(dry == 60, "the last phase's clods miss a player who leaves (%d of 60)" % dry)
