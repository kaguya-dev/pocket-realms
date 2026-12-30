extends "res://dev/foe_check.gd"
## Development only: what only Dicey Heights has. foe_check covers the rest of its enemies.
##   LIMIT=400 tools/run --headless res://dev/table_check.tscn -- --autopilot= --port=N --world=table [--only=die,flip]

const PARTS := ["shapes", "clock", "die", "flip", "greet", "interrupted", "minder", "squares", "roll", "topple", "waves", "helpers"]

func _all() -> void:
	# Marks count in frames, blows in steps: on a busy PC they must not drift apart. See bosses_check.
	Engine.physics_ticks_per_second = 400
	Engine.max_physics_steps_per_frame = 6
	var only := PARTS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = Array(arg.get_slice("=", 1).split(","))
	for part: String in only:
		await call("_" + part)

func wait(seconds: float) -> void: await until(func(): return false, seconds)

## A die is a die: opposite sides make seven, and the number that counts lies on top.
func _shapes() -> void:
	var good := 0
	for number in range(1, 7):
		var up: Vector3 = TableKit.turn_up(number).inverse() * Vector3.UP
		var down: Vector3 = TableKit.turn_up(7 - number).inverse() * Vector3.UP
		good += int(up.is_equal_approx(-down))
	check(good == 6, "opposite sides of a die make seven (%d of 6)" % good)
	for pattern in 4:
		var one: Array = load("res://scripts/table_baron.gd").squares(CENTER, pattern, 0)
		var other: Array = load("res://scripts/table_baron.gd").squares(CENTER, pattern, 1)
		check(one.size() > 25 and other.size() > 25 and one.all(func(s): return not s in other), "pattern %d has two halves (%d and %d squares)" % [pattern, one.size(), other.size()])

## Every mission hides exactly one clock.
func _clock() -> void:
	for fights in range(LevelPlan.FEWEST, LevelPlan.MOST + 1):
		var found := 0
		var islands := {}
		for the_seed in 60:
			var plan := LevelPlan.new(the_seed * 311 + 7, false, "table", fights, 1.0 + 0.1 * (fights - 3))
			for island in plan.islands:
				if TableClock.is_here(plan, island):
					var spot := DesertClock.place(island)
					if spot != Vector3.INF and LevelPlan.depth(island, spot) > 0.5:
						found += 1
						islands[island.index] = true
		check(found == 60 and islands.size() == fights, "a stopped clock in %d of 60 missions of %d fights, on any fight island" % [found, fights])

## A fight on a real island, with a die in it.
func _die_falls(number: int, foes := ["t_pawn", "t_book"]) -> Dictionary:
	var island: Dictionary = world.realm.plan.islands[1]
	await _reset(island.center)
	var twist: Node = world.twist
	twist._spots = []
	twist._squares = []
	var out := []
	for i in foes.size():
		var foe: Enemy = world.spawn_enemy(foes[i], island.center + Vector3(3.0 - 6.0 * i, 0.2, -2.0))
		out.append(foe)
	await wait(0.6)
	for foe: Enemy in out:
		foe._show_state(Enemy.State.WALK)
		foe._rest = 1e6
	twist._throw(out)
	twist._number = number
	return {"twist": twist, "foes": out, "island": island}

func _die() -> void:
	await _reset()
	var twist: Node = world.twist
	twist._spots = []
	twist._wait = 0.0
	await wait(1.5)
	check(twist._spots.is_empty(), "no die without foes")
	# It lands on open ground.
	var plan: LevelPlan = world.realm.plan
	var good := 0
	for i in 40:
		var island: Dictionary = plan.islands[1 + i % 4]
		me().global_position = island.center + Vector3(0, 0.1, 0)
		sheet().pos = me().global_position
		var spot: Vector3 = twist._pick_spot([])
		good += int(spot != Vector3.INF and plan.inside(island.index, spot, 1.7) and LevelPlan.is_clear(island, spot - island.center, 1.0))
	check(good >= 38, "it falls on open ground (%d of 40)" % good)
	# What each number does.
	for number in range(1, 7):
		var fight := await _die_falls(number)
		sheet().safe_until = INF
		me().global_position = fight.island.center + Vector3(0, 0.1, 6)
		sheet().hp = sheet().stats.max_hp * 0.5
		sheet().merge({"own": 0.0, "own_at": INF, "shield": 0.0}, true)
		var foes: Array = fight.foes
		var before: Array = foes.map(func(e): return e.hp)
		twist._due = 0.0
		twist._lands_at = 0.0
		await wait(0.15)
		var hurt: bool = foes[0].hp < before[0] and foes[1].hp < before[1]
		var still: bool = foes.all(func(e): return e.state == Enemy.State.STAGGER)
		var healed: bool = sheet().own + sheet().shield > sheet().stats.max_hp * 0.05 and sheet().hp == sheet().stats.max_hp * 0.5
		var squares: int = twist._squares.size()
		var right: bool = {1: squares >= 1 and not hurt, 2: squares >= 3 and not hurt, 3: squares == 0 and not still and not healed, 4: still and not hurt, 5: healed and not still, 6: still and hurt}[number]
		check(right, "a %d: %d squares, foes hurt %s, still %s, healed %s" % [number, squares, hurt, still, healed])
		twist._squares = []
	# A kick turns it over, three times at most.
	var fight := await _die_falls(1)
	sheet().safe_until = INF
	me().global_position = fight.island.center + Vector3(0, 0.1, 30)
	await wait(1.9)
	var seen := [twist._number]
	for i in 5:
		if twist._spots.is_empty():
			break
		me().global_position = twist._spots[0] + Vector3(0.8, 0.1, 0)
		await wait(0.12)
		seen.append(twist._number)
		me().global_position = fight.island.center + Vector3(0, 0.1, 30)
		await wait(0.9)
	var kicks := range(1, seen.size()).filter(func(i): return seen[i] != seen[i - 1]).size()
	check(kicks == 3 and twist._kicks == 3, "a kick always brings another number, three times (%s)" % [seen])
	check(await until(func(): return twist._spots.is_empty(), 6.0), "then it counts")
	twist._squares = []

func _flip() -> void:
	var fight := await _die_falls(2)
	var twist: Node = fight.twist
	var foe: Enemy = fight.foes[0]
	var big: Enemy = fight.foes[1]
	twist._spots = []
	twist._squares = [TableFlip.square_at(fight.island.center, foe.global_position), TableFlip.square_at(fight.island.center, big.global_position), TableFlip.square_at(fight.island.center, me().global_position)]
	twist._flip_at = 0.0
	sheet().safe_until = 0.0
	sheet().hp = sheet().stats.max_hp
	await wait(0.1)
	check(foe.hp < foe.max_hp and big.hp < big.max_hp and foe.state == Enemy.State.STAGGER and big.state == Enemy.State.STAGGER, "flipping squares throw friend and foe")
	check(sheet().hp < sheet().stats.max_hp and sheet().hp > sheet().stats.max_hp * 0.8, "a player only loses a little (%.0f of %.0f)" % [sheet().stats.max_hp - sheet().hp, sheet().stats.max_hp])
	# Whoever walks to the next free square in the time of the warning is safe.
	var worst := 0.0
	for i in 40:
		var island: Dictionary = world.realm.plan.islands[1 + i % 4]
		var at: Vector3 = island.center + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
		var squares: Array = twist._pick_squares([at], 3)
		var near := INF
		for a in 32:
			for far in range(0, 16):
				var spot := at + Vector3.RIGHT.rotated(Vector3.UP, a * TAU / 32) * far * 0.4
				if not TableFlip.on_one(squares, spot, 0.3) and LevelPlan.depth(island, spot - island.center) > 0.4:
					near = minf(near, far * 0.4)
		worst = maxf(worst, near)
	check(worst < RUN * 1.0, "a free place is never far (%.1f m)" % worst)

## Whoever comes back in the middle of it is told.
func _greet() -> void:
	var fight := await _die_falls(3)
	fight.twist.host_greet(1)
	await wait(0.1)
	check(is_instance_valid(fight.twist._die) and fight.twist._die.number == 3, "a returning friend sees the die")
	fight.twist._spots = []

## Tied up in the middle of a move: nobody stays in the air, see-through or on its face.
func _interrupted() -> void:
	for kind: String in world.realm.plan.world.kinds.values():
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
			var inside := me().global_position.distance_to(foe.global_position) <= foe.body_radius + 0.5
			var left := get_tree().get_nodes_in_group("foe_things").filter(func(n): return n.get_meta("owner") == foe.id).size()
			var good: bool = foe._plan.is_empty() and not foe._ghost and (foe.collision_layer == 4 or inside) and foe.state == Enemy.State.STAGGER and absf(toy.position.y) < 0.4 and absf(angle_difference(toy.rotation.x, 0.0)) < 0.3 and left == 0
			clean += int(good)
			if not good:
				print("      %s try %d: plan %s, ghost %s, layer %d, inside %s, state %d, height %.2f, lean %.2f, things left %d" % [kind, again, foe._plan, foe._ghost, foe.collision_layer, inside, foe.state, toy.position.y, toy.rotation.x, left])
		check(clean == 6, "%s can be tied up in the middle of any move (%d of 6)" % [kind, clean])

## One blow stops the sand.
func _minder() -> void:
	await _reset()
	var foe: Enemy = world.spawn_enemy("t_glass", CENTER + Vector3(4, 0, 0))
	await until(func(): return not foe._plan.is_empty(), 15.0)
	await wait(0.8)
	var marks: int = get_tree().get_nodes_in_group("foe_things").size()
	world.host_strike(foe, 1.0, 1, Vector3(1, 0, 0))
	await wait(0.5)
	check(marks == 1 and foe._plan.is_empty() and get_tree().get_nodes_in_group("foe_things").is_empty() and sheet().hp >= sheet().stats.max_hp, "one hit stops the Minute Minder's clock")

func _free_boss(at := Vector3(0, 0, 7)) -> Enemy:
	await _reset(CENTER + at)
	var boss: Enemy = world.spawn_enemy("t_baron", CENTER)
	await until(func(): return not boss._safe, 6.0)
	await _stop(boss)
	return boss

func _stop(boss: Enemy) -> void:
	boss._drop_plan()
	boss._rest = 1e6
	await until(func(): return get_tree().get_nodes_in_group("foe_things").is_empty(), 6.0)
	sheet().merge({"hp": sheet().stats.max_hp, "down": false, "safe_until": 0.0}, true)

## Turning squares are no FoeMarks, so foe_check can't walk off them. Here somebody does.
func _squares() -> void:
	var boss := await _free_boss()
	for walks in [true, false]:
		var lost := 0.0
		for i in 9 if walks else 3:       # standing through all of them would break anybody
			await _stop(boss)
			sheet().merge({"own": 0.0, "own_at": INF, "shield": 0.0}, true)
			boss.phase = i % 3 if walks else 0
			me().global_position = CENTER + Vector3(0, 0.1, 6).rotated(Vector3.UP, randf() * TAU)
			_walk = _leave_squares if walks else Callable()
			boss._choose_target()
			boss._do_squares()
			await until(func(): return boss._plan.is_empty(), 20.0)
			_walk = Callable()
			lost += sheet().stats.max_hp - sheet().hp
		check(lost == 0.0 if walks else lost > 0.0, "turning squares %s (%.0f lost)" % ["miss who walks to the next one" if walks else "hurt who stands still", lost])

func _leave_squares(delta: float) -> Vector3:
	var flips := get_tree().get_nodes_in_group("foe_things").filter(func(n): return n is TableFlip)
	var here := (me().global_position - CENTER) * Vector3(1, 0, 1)
	for far in range(0, 12):
		for i in 24:
			var spot := here + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 24) * far * 0.4
			if spot.length() < RADIUS - 0.7 and flips.all(func(f): return not f.covers(CENTER + spot, 0.35)):
				return (spot - here).limit_length(RUN * delta)
	return Vector3.ZERO

## Many throws: the number on the die is how many small ones follow, and there is always a way out.
func _roll() -> void:
	var boss := await _free_boss()
	var lost := 0.0
	for i in 12:
		await _stop(boss)
		sheet().merge({"own": 0.0, "own_at": INF, "shield": 0.0}, true)      # so that every blow counts
		boss.phase = i % 3
		me().global_position = CENTER + Vector3(0, 0.1, 6).rotated(Vector3.UP, randf() * TAU)
		_walk = _leave_marks
		boss._choose_target()
		boss._do_roll()
		await until(func(): return boss._plan.is_empty(), 20.0)
		_walk = Callable()
		if sheet().hp < sheet().stats.max_hp:
			print("      round %d, phase %d: %.0f lost at %s" % [i, boss.phase, sheet().stats.max_hp - sheet().hp, me().global_position - CENTER])
		lost += sheet().stats.max_hp - sheet().hp
	check(lost == 0.0, "his dice miss who leaves (%.0f lost in 12 rounds)" % lost)

func _topple() -> void:
	var boss := await _free_boss(Vector3(0, 0, 9))
	sheet().safe_until = INF
	boss._choose_target()
	boss._do_crumble()
	await wait(1.2)
	var tipped: float = boss.visual.rotation.x
	var before: float = boss.hp
	world.host_strike(boss, 50.0, 1, Vector3.ZERO)
	check(tipped < -1.0 and boss.hp < before, "he tips over (%.1f) and can be hit" % tipped)
	await until(func(): return boss._plan.is_empty(), 12.0)
	check(absf(boss.visual.rotation.x) < 0.1, "and stands up again")
	boss._do_crumble()
	await wait(1.2)
	boss._safe = false
	boss.host_damage(1e6, Vector3.ZERO)
	await wait(1.0)
	check(boss.phase == 1 and absf(boss.visual.rotation.x) < 0.1, "a new phase brings him up too")

## The fifth kind turns up in the waves.
func _waves() -> void:
	var kinds: Dictionary = world.realm.plan.world.kinds
	var wave: Array = [kinds.d, kinds.m, kinds.d, kinds.r, kinds.d, kinds.r, kinds.d]
	var before: Dictionary = world.realm.plan.recipe
	world.realm.plan.recipe = Rungs.of(Net.mission.world, 3)      # the early missions of a world do without it
	world.mission.waves.mix_in(wave)
	world.realm.plan.recipe = before
	check(wave.count("t_glass") >= 1 and wave.count("t_cup") >= 1, "Minute Minders take some of the throwers' places %s" % [wave])

func _helpers() -> void:
	var boss := await _free_boss()
	sheet().safe_until = INF
	for i in 6:
		boss._drop_plan()
		boss.phase = 2
		boss._do_recruit()
		await until(func(): return boss._plan.is_empty(), 6.0)
	check(world.living_enemies() - 1 in range(2, 6), "never more than a handful of recruits (%d)" % (world.living_enemies() - 1))
