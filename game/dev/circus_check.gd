extends "res://dev/foe_check.gd"
## Development only: what only the Wind-Up Circus has. foe_check covers the rest of its enemies, bosses_check its stars.
##   LIMIT=400 tools/run --headless res://dev/circus_check.tscn -- --autopilot= --port=N --world=circus [--only=stands,mood]

const PARTS := ["stands", "clock", "mood", "present", "tomatoes", "greet", "stars", "hats", "still", "gold", "bots", "warm"]

func _all() -> void:
	Engine.physics_ticks_per_second = 400
	Engine.max_physics_steps_per_frame = 6
	var only := PARTS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = Array(arg.get_slice("=", 1).split(","))
	for part: String in only:
		await call("_" + part)

func wait(seconds: float) -> void: await until(func(): return false, seconds)

## Seats beside nearly every ring, never on a bridge or in another island, and not too many people.
func _stands() -> void:
	var rings := 0
	var seated := 0
	var clear := true
	var arena := 0
	for the_seed in 40:
		var fights := 3 + the_seed % 5
		var plan := LevelPlan.new(the_seed * 311 + 7, false, "circus", fights, 1.0 + 0.1 * (fights - 3))
		for island in plan.islands:
			if not island.kind in ["fight", "arena"]: continue
			var places := CircusStand.places(plan, island)
			rings += 1
			seated += int(not places.is_empty())
			arena += places.size() if island.kind == "arena" else 0
			clear = clear and places.size() * CircusStand.ROWS * CircusStand.SEATS <= 150 and places == CircusStand.places(plan, island)
			for angle in places:
				clear = clear and plan.bridges.all(func(b): return Geometry3D.get_closest_point_to_segment(CircusStand._spot(island, angle), b.from, b.to).distance_to(CircusStand._spot(island, angle)) > 5.0)
	check(seated >= rings * 0.9, "seats beside %d of %d rings" % [seated, rings])
	check(arena >= 80, "%d stands around 40 great rings" % arena)
	check(clear, "none in the way, never more than 150 people, everybody sees the same")

func _clock() -> void:
	for fights in range(LevelPlan.FEWEST, LevelPlan.MOST + 1):
		var found := 0
		for the_seed in 60:
			var plan := LevelPlan.new(the_seed * 311 + 7, false, "circus", fights, 1.0 + 0.1 * (fights - 3))
			for island in plan.islands:
				if CircusClock.is_here(plan, island): found += int(DesertClock.place(island) != Vector3.INF)
		check(found == 60, "a stopped clock in %d of 60 missions of %d fights" % [found, fights])

## On a real fight island, with foes that stand still.
func _ring(foes := ["c_clown", "c_strong"]) -> Dictionary:
	var island: Dictionary = world.realm.plan.islands[2]
	await _reset(island.center)
	world.twist._present = Vector3.INF
	world.twist._rounds = []
	world.twist._wait = 1e6
	sheet().pos = me().global_position
	var out := []
	for kind in foes:
		var foe: Enemy = world.spawn_enemy(kind, island.center + Vector3(0, 0.2, -4))
		foe.set_physics_process(false)
		foe._show_state(Enemy.State.WALK)
		out.append(foe)
	return {"twist": world.twist, "foes": out, "island": island}

func _mood() -> void:
	var fight := await _ring(["c_clown", "c_clown"])
	var twist: Node = fight.twist
	twist.mood = 0.0
	twist._known = {}
	await wait(0.6)
	check(absf(twist.mood) < 0.02, "an audience without a show thinks nothing")
	world.host_strike(fight.foes[0], 1e6, 1, Vector3.ZERO)
	await wait(0.6)
	var glad: float = twist.mood
	check(glad > 0.04, "a fallen foe pleases it (%.2f)" % glad)
	sheet().safe_until = 0.0
	world.host_hurt_player(1, 3.0, Vector3.INF, 0.0)
	await wait(0.6)
	check(twist.mood < glad - 0.05, "a hit doesn't (%.2f)" % twist.mood)
	var low: float = twist.mood
	await wait(4.0)
	check(absf(twist.mood) < absf(low) or absf(low) < 0.01, "and in time it forgets")

func _present() -> void:
	for gift: String in load("res://scripts/circus_twist.gd").GIFTS:
		var fight := await _ring()
		var twist: Node = fight.twist
		twist.mood = 0.6
		sheet().safe_until = INF
		sheet().shield = 0.0
		twist._give(fight.foes)
		check(twist._present != Vector3.INF and world.realm.plan.inside(2, twist._present, 1.0), "%s: a present on open ground" % gift)
		twist._gift = gift
		me().global_position = twist._present + Vector3.UP * 0.1
		sheet().pos = me().global_position
		await wait(0.8)
		check(twist._present != Vector3.INF, "nobody opens it in the air")
		for foe: Enemy in fight.foes: foe.global_position = twist._present + Vector3(1.5, 0.1, 0)
		await until(func(): return twist._present == Vector3.INF, 3.0)
		await wait(0.1)
		match gift:
			"candy": check(sheet().shield > 0.0, "candy is a shield")
			"glove": check(fight.foes.all(func(e): return e.hp < e.max_hp), "the glove hits who is near")
			"confetti": check(fight.foes.all(func(e): return e.tied_until > world.now()), "confetti makes them gape")
			_: check(twist._present == Vector3.INF, "coins")
	var last := await _ring()
	last.twist._give(last.foes)
	me().global_position = world.realm.plan.islands[0].center + Vector3.UP * 0.1
	check(await until(func(): return last.twist._present == Vector3.INF, 14.0), "one that nobody wants goes away")

func _tomatoes() -> void:
	var fight := await _ring()
	var twist: Node = fight.twist
	sheet().safe_until = 0.0
	sheet().hp = sheet().stats.max_hp
	twist._pelt(fight.foes)
	await wait(0.3)
	check(not twist._rounds[0][1].is_empty() and twist._rounds[0][1].any(func(s): return s.distance_to(me().global_position * Vector3(1, 0, 1)) < 0.6), "one is for you")
	await until(func(): return sheet().hp + sheet().get("own", 0.0) < sheet().stats.max_hp + sheet().get("own_max", 0.0), 4.0)
	check(sheet().hp + sheet().get("own", 0.0) < sheet().stats.max_hp + sheet().get("own_max", 0.0), "it hurts who stands there")
	await until(func(): return twist._rounds.is_empty(), 5.0)
	check(fight.foes.any(func(e): return e.hp < e.max_hp), "and the foes")
	fight = await _ring()
	sheet().safe_until = 0.0
	var before: float = sheet().hp
	twist._pelt(fight.foes)
	await wait(0.3)
	me().global_position = fight.island.center + Vector3(5.0, 0.1, 4.0)
	await wait(1.0)
	me().global_position = fight.island.center + Vector3(-2.0, 0.1, 6.0)
	await until(func(): return twist._rounds.is_empty() or twist._rounds[0][1].is_empty(), 5.0)
	check(sheet().hp >= before, "who leaves isn't hit")
	await until(func(): return twist._rounds.is_empty(), 5.0)

func _greet() -> void:
	var fight := await _ring()
	fight.twist._give(fight.foes)
	fight.twist.host_greet(1)
	fight.twist._pelt(fight.foes)
	await wait(0.3)
	fight.twist.host_greet(1)
	await wait(0.5)
	check(is_instance_valid(fight.twist._box), "a latecomer sees what is going on")

## Everybody can reach a star in time, and there is room on them.
func _stars() -> void:
	var dona: GDScript = load("res://scripts/circus_cartola.gd")
	for party in [1, 2, 4, 6]:
		var good := 0
		var fewest := 99
		for i in 200:
			var people := range(party).map(func(_k): return CENTER + LevelPlan.toward(randf() * TAU) * randf_range(2.0, 14.0))
			var spots: Array = dona.star_spots(people, CENTER, 15.5, 2.3)
			fewest = mini(fewest, spots.size())
			good += int(people.all(func(p): return spots.any(func(s): return s.distance_to(p) < 6.8 * 1.75 + dona.STAR)))
		check(good >= 196 and fewest >= 1, "%d players: a star within reach (%d of 200, at least %d stars)" % [party, good, fewest])

func _hats() -> void:
	var good := true
	for i in 200:
		var swaps := []
		for k in 5:
			var one := randi() % 3
			swaps.append([one, (one + 1 + randi() % 2) % 3])
		var at := CircusHats.ends(swaps)
		var sorted := at.duplicate()
		sorted.sort()
		good = good and sorted == [0, 1, 2]
	check(good and CircusHats.ends([[0, 1]]) == [1, 0, 2] and CircusHats.ends([[0, 1], [1, 2]]) == [2, 0, 1], "three hats stay three hats")

func _boss_of() -> Enemy:
	await _reset()
	var boss: Enemy = world.spawn_enemy("c_cartola", CENTER)
	sheet().safe_until = INF
	await until(func(): return not boss._safe, 8.0)
	boss._rest = 1e6
	boss._drop_plan()
	return boss

## Stand, and nothing happens. Take a step, and it does.
func _still() -> void:
	for walks in [false, true]:
		var boss := await _boss_of()
		me().global_position = CENTER + Vector3(0, 0.1, 8)
		sheet().pos = me().global_position
		await wait(0.3)
		heal_up()
		boss._do_still()
		var shown := await until(func(): return get_tree().get_nodes_in_group("foe_things").any(func(n): return n is CircusStill), 2.0)
		check(shown, "the drum rolls")
		if walks:
			await until(func(): return boss._watching, 4.0)
			me().global_position += Vector3(2.5, 0, 0)
		await until(func(): return boss._plan.is_empty(), 14.0)
		check((sheet().hp < sheet().stats.max_hp) == walks, "who %s (%.0f of %.0f)" % ["walks is hit" if walks else "stands isn't hit", sheet().hp, sheet().stats.max_hp])

func heal_up() -> void: sheet().merge({"hp": sheet().stats.max_hp, "down": false, "safe_until": 0.0, "shield": 0.0, "own": 0.0, "own_max": 0.0}, true)

func _gold() -> void:
	for clever in [false, true]:
		var boss := await _boss_of()
		var hits := 0
		for i in 3:
			me().global_position = CENTER + Vector3(0, 0.1, 8).rotated(Vector3.UP, i)
			sheet().pos = me().global_position
			await wait(0.2)
			heal_up()
			boss._start_plan([[0.01, boss._light_stars.bind(2.0)], [2.6, func(): pass]])
			var gold := [null]
			await until(func():
				for n in get_tree().get_nodes_in_group("foe_things"):
					if n is CircusGold: gold[0] = n
				return gold[0] != null, 2.0)
			if gold[0] == null:
				check(false, "stars light up")
				return
			var safe: Vector3 = gold[0].refuge(me().global_position)
			check(gold[0].covers(CENTER + Vector3(0, 0, 0.1)) != (safe.distance_to(CENTER) < 2.2) and not gold[0].covers(safe), "covers() knows gold from floor") if i == 0 else null
			if clever: me().global_position = safe + Vector3.UP * 0.1
			await until(func(): return boss._plan.is_empty(), 5.0)
			hits += int(sheet().hp < sheet().stats.max_hp)
		check(hits == 0 if clever else hits >= 2, "%d of 3 hits for who %s" % [hits, "stands on gold" if clever else "doesn't care"])

## Bots understand both rules that have no mark.
func _bots() -> void:
	await _boss_of()
	var sense := BotSense.new(world, {"react": [0.2, 0.0], "sees": 1.0})
	var at := CENTER + Vector3(6, 0, 0)
	var gold := CircusGold.new([CENTER + Vector3(-6, 0, 0)], 2.5, 60.0, 14.0)
	FoeFx.add(world, 0, gold, CENTER)
	sense.way_out(at)
	await wait(0.5)
	check(sense.way_out(at).x < -0.5 and sense.is_warned(at) and not sense.is_warned(CENTER + Vector3(-6, 0, 0)), "a bot runs to the gold")
	gold.queue_free()
	var still := CircusStill.new(0.3, 60.0, 14.0)
	FoeFx.add(world, 0, still, CENTER)
	await wait(0.4)
	sense.holds_still()
	await wait(0.5)
	check(sense.holds_still(), "and stands still when told to")
	still.queue_free()

func _warm() -> void:
	var stage := Node3D.new()
	world.add_child(stage)
	world.twist.warm(stage)
	load("res://scripts/circus_cartola.gd").warm(stage)
	await wait(0.2)
	check(stage.get_child_count() > 12, "everything can be shown before a mission")
	stage.queue_free()
