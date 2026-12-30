extends "res://dev/foe_check.gd"
## Development only: what only The Whispering Stacks has. foe_check covers the rest of its enemies.
##   LIMIT=400 tools/run --headless res://dev/library_check.tscn -- --autopilot= --port=N --world=library [--only=book,blots]

const PARTS := ["shapes", "clock", "spots", "slam", "press", "cover", "left", "greet", "blots", "interrupted", "worm", "crowd", "waves"]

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

## Books stand on the floor, their spines where they are said to be.
func _shapes() -> void:
	var lying := LibraryKit.book(LevelKit.new(), Vector3(1, 0.4, 1.4), Vector3.ZERO, Basis.IDENTITY, Color.WHITE).mesh().get_aabb()
	check(absf(lying.position.y) < 0.02 and absf(lying.size.y - 0.4) < 0.03, "a book lies on the floor (%s)" % lying)
	var up := LibraryKit.upright(LevelKit.new(), Vector3(0.3, 1.2, 0.8), Vector3.ZERO, Basis.IDENTITY, Color.WHITE).mesh().get_aabb()
	check(absf(up.position.y) < 0.02 and absf(up.size.y - 1.2) < 0.03 and absf(up.get_center().x) < 0.03 and up.end.z > -up.position.z, "and stands on its feet, its spine in front (%s)" % up)
	for island: Dictionary in LevelPlan.new(5, false, "library").islands:
		if island.shape == "book":
			var far := 0.0
			for i in 90:
				far = maxf(far, LevelPlan.edge(island, TAU * i / 90.0))
			check(far < island.radius * 1.19, "a book is no wider than islands may be (%.2f)" % (far / island.radius))

## Every mission hides exactly one clock.
func _clock() -> void:
	for fights in range(LevelPlan.FEWEST, LevelPlan.MOST + 1):
		var found := 0
		var islands := {}
		for the_seed in 60:
			var plan := LevelPlan.new(the_seed * 311 + 7, false, "library", fights, 1.0 + 0.1 * (fights - 3))
			for island in plan.islands:
				if LibraryClock.is_here(plan, island):
					var spot := DesertClock.place(island)
					if spot != Vector3.INF and LevelPlan.depth(island, spot) > 0.5:
						found += 1
						islands[island.index] = true
		check(found == 60 and islands.size() == fights, "a stopped clock in %d of 60 missions of %d fights, on any fight island" % [found, fights])

## It lands where it can be opened, whoever bumps it.
func _spots() -> void:
	await _reset()
	var twist: Node = world.twist
	twist._wait = 0.0
	await wait(1.5)
	check(twist._step == 0, "no book without foes")
	var plan: LevelPlan = world.realm.plan
	var good := 0
	for i in 40:
		var island: Dictionary = plan.islands[1 + i % 4]
		me().global_position = island.center + Vector3(0, 0.1, 0)
		sheet().pos = me().global_position
		var spot: Vector3 = twist._pick_spot([])
		good += int(spot != Vector3.INF and plan.inside(island.index, spot, 1.7) and not twist._ways(spot, randf() * TAU).is_empty())
	check(good >= 36, "it falls on open ground (%d of 40)" % good)

## A fight on a real island with a closed book in it. The foes stand still.
func _book_lies(foes := ["l_worm", "l_tome"]) -> Dictionary:
	var twist: Node = world.twist
	if twist._step != 0:
		twist._leave()
	for index in [1, 2, 3, 4]:
		var island: Dictionary = world.realm.plan.islands[index]
		await _reset(island.center)
		sheet().safe_until = INF
		sheet().pos = me().global_position
		var spot: Vector3 = twist._pick_spot([])
		if spot == Vector3.INF:
			continue
		var out := []
		for kind in foes:
			var foe: Enemy = world.spawn_enemy(kind, island.center + Vector3(0, 0.2, -4))
			foe.set_physics_process(false)
			out.append(foe)
		twist._spot = spot
		twist._yaw = 0.0
		twist._go(1, 0.1)
		Net.world_event.rpc("twist_book", [spot, 0.0, 0.1])
		me().global_position = _far_off()
		await wait(0.8)
		return {"twist": twist, "foes": out, "spot": spot}
	return {}

## On solid ground, away from the book.
func _far_off() -> Vector3: return world.realm.plan.islands[0].center + Vector3.UP * 0.1

## Bumps it, from wherever there is room.
func _bump(fight: Dictionary) -> void:
	var twist: Node = fight.twist
	var way: float = twist._ways(fight.spot, 0.0)[0]
	me().global_position = fight.spot - LevelPlan.toward(way) * 2.0 + Vector3.UP * 0.1
	await until(func(): return twist._step == 3, 1.0)

func _slam() -> void:
	var fight := await _book_lies()
	var twist: Node = fight.twist
	check(twist._step == 2 and is_instance_valid(twist._book), "it waits for somebody")
	await _bump(fight)
	var away: Vector3 = (fight.spot - me().global_position) * Vector3(1, 0, 1)
	check(twist._step == 3 and twist._way().dot(away.normalized()) > 0.3, "a bump opens it, away from you")
	for foe: Enemy in fight.foes:
		foe.global_position = fight.spot + twist._way() * LibraryPopup.DEEP
	sheet().safe_until = 0.0
	sheet().hp = sheet().stats.max_hp      # it fell off the island while it waited out of the way
	await until(func(): return twist._step == 4, 2.0)
	await wait(0.1)
	check(fight.foes.all(func(e): return e.hp < e.max_hp and e.tied_until > world.now()), "whoever is in the way is thrown")
	var stands: Vector3 = (me().global_position - fight.spot) * Vector3(1, 0, 1)
	check(sheet().hp >= sheet().stats.max_hp, "you are behind it, and safe (%.0f of %.0f, %.1f m along, %.1f m aside)" % [sheet().hp, sheet().stats.max_hp, stands.dot(twist._way()), stands.cross(twist._way()).length()])
	fight.wall = twist._book._wall
	check(fight.wall != null and fight.wall.get_child_count() == 1, "a wall stands on its fold")

func _press() -> void:
	var fight := await _book_lies()
	var twist: Node = fight.twist
	await _bump(fight)
	me().global_position = _far_off()
	await until(func(): return twist._step == 4, 2.0)
	await wait(1.0)
	var fold: Vector3 = fight.spot + twist._way() * LibraryPopup.DEEP * 0.5
	fight.foes[0].global_position = fold + twist._way() * 1.5
	fight.foes[1].global_position = fold - twist._way() * 1.5
	me().global_position = fight.spot - twist._way() * LibraryPopup.TAB + Vector3.UP * 0.1
	check(await until(func(): return twist._step == 5, 1.0), "the ribbon shuts it")
	sheet().safe_until = 0.0
	sheet().hp = sheet().stats.max_hp
	await until(func(): return twist._step == 6, 2.0)
	await wait(0.1)
	check(fight.foes.all(func(e): return e.hp <= e.max_hp * 0.75 and e.tied_until > world.now() + 1.0), "both pages press what stands on them")
	check(sheet().hp >= sheet().stats.max_hp, "the ribbon itself is safe")
	check(await until(func(): return twist._step == 0, 3.0), "and then it is gone")
	# Somebody who stays on the page loses a little, and has time to leave.
	fight = await _book_lies(["l_worm"])
	twist = fight.twist
	await _bump(fight)
	await until(func(): return twist._step == 4, 2.0)
	twist._go(5, 0.3)
	me().global_position = fight.spot + Vector3.UP * 0.1
	sheet().safe_until = 0.0
	sheet().hp = sheet().stats.max_hp
	await until(func(): return twist._step == 6, 2.0)
	await wait(0.1)
	check(sheet().hp < sheet().stats.max_hp and sheet().hp > sheet().stats.max_hp * 0.75, "a toy on the page only loses a little (%.0f of %.0f)" % [sheet().stats.max_hp - sheet().hp, sheet().stats.max_hp])
	check(RUN * twist.SHUTS > LibraryPopup.WIDE * 0.5 + 1.0 and RUN * twist.OPENS > LibraryPopup.WIDE * 0.5 + 1.0, "whoever walks off in time is safe")

func _cover() -> void:
	var fight := await _book_lies(["l_worm"])
	var twist: Node = fight.twist
	await _bump(fight)
	me().global_position = _far_off()
	await until(func(): return twist._step == 4, 2.0)
	await wait(0.2)
	var fold: Vector3 = fight.spot + twist._way() * LibraryPopup.DEEP * 0.5
	world.spawn_shot({"from": fold + twist._way() * 5.0 + Vector3.UP, "dir": -twist._way(), "speed": 7.0, "life": 1.9, "radius": 0.35, "damage": 5.0, "team": "foe", "look": "thorn"})
	var number: int = world._shots.keys()[-1]
	var nearest := [INF]
	await until(func():
		var shot: Shot = world._shots.get(number)
		if shot == null or shot._opts.is_empty():
			return true
		nearest[0] = (shot.global_position - fold).dot(twist._way())
		return false, 2.5)
	check(nearest[0] > -0.6 and nearest[0] < 1.2, "a foe's shot ends at the castle (%.1f m)" % nearest[0])

## Nobody cares for it: it goes by itself, and an open one shuts.
func _left() -> void:
	var fight := await _book_lies(["l_worm"])
	var twist: Node = fight.twist
	twist._until = 0.0
	await wait(0.5)
	check(twist._step == 0 and twist._book == null, "a book nobody bumps leaves again")

## Whoever comes back in the middle of it is told.
func _greet() -> void:
	var fight := await _book_lies(["l_worm"])
	var twist: Node = fight.twist
	await _bump(fight)
	await until(func(): return twist._step == 4, 2.0)
	me().global_position = fight.spot - twist._way() * LibraryPopup.TAB + Vector3.UP * 0.1
	await wait(1.5)
	check(twist._step == 4, "whoever opened it may stay at the ribbon")
	me().global_position = _far_off()
	twist.host_greet(1)
	await wait(1.0)
	check(is_instance_valid(twist._book) and twist._book._wall != null and twist._book._castle.visible and absf(angle_difference(twist._book.rotation.y, twist._yaw)) < 0.05, "a returning friend sees the open book")
	twist._leave()

## Ink sticks to toys and foes, and dries.
func _blots() -> void:
	await _reset()
	var foe: Enemy = world.spawn_enemy("l_ink", CENTER + Vector3(7, 0, 0))
	sheet().safe_until = INF
	check(await until(func(): return LibraryBlot.pace(CENTER) < 1.0, 15.0), "ink lands where you stood")
	world._remove_enemy(foe.id)
	check(LibraryBlot.pace(CENTER + Vector3(0, 0, 9)) == 1.0 and LibraryBlot.pace(CENTER + Vector3.UP * 2.0) == 1.0, "not beside it, not above it")
	check(await until(func(): return LibraryBlot._all.is_empty(), 12.0), "it dries")
	for i in 20:
		var blot := LibraryBlot.new(1.0, 0.0)
		blot.position = CENTER + Vector3(i % 5, 0, i / 5)
		world.add_child(blot)
	check(LibraryBlot._all.size() <= LibraryBlot.MOST, "never more than %d puddles" % LibraryBlot.MOST)
	await until(func(): return LibraryBlot._all.is_empty(), 12.0)

## Tied up in the middle of a move: nobody stays under the floor, in the air or stretched out.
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
			var look: Object = foe.get("parts") if foe.get("parts") else foe.get("_parts")
			var toy: Node3D = look.toy
			var inside := me().global_position.distance_to(foe.global_position) <= foe.body_radius + 0.5
			var left := get_tree().get_nodes_in_group("foe_things").filter(func(n): return n.get_meta("owner") == foe.id).size()
			var away: bool = look is LibraryPlaneLook and look._wings.any(func(w): return w.top_level)
			var long: bool = look is LibraryRibbonLook and look._reach > 0.05
			var good: bool = foe._plan.is_empty() and not foe._ghost and (foe.collision_layer == 4 or inside) and foe.state == Enemy.State.STAGGER and absf(toy.position.y) < 0.4 and absf(angle_difference(toy.rotation.x, 0.0)) < 0.3 and left == 0 and not away and not long
			clean += int(good)
			if not good:
				print("      %s try %d: plan %s, ghost %s, layer %d, inside %s, state %d, height %.2f, lean %.2f, things left %d, away %s, long %s" % [kind, again, foe._plan, foe._ghost, foe.collision_layer, inside, foe.state, toy.position.y, toy.rotation.x, left, away, long])
		check(clean == 6, "%s can be tied up in the middle of any move (%d of 6)" % [kind, clean])

## A hit on the crumbs brings it up; coming up under nobody, it is stuck.
func _worm() -> void:
	await _reset()
	var foe: Enemy = world.spawn_enemy("l_worm", CENTER + Vector3(4, 0, 0))
	await until(func(): return foe._ghost, 15.0)
	world.host_strike(foe, 1.0, 1, Vector3(1, 0, 0))
	await wait(0.6)
	check(foe._plan.is_empty() and not foe._ghost and get_tree().get_nodes_in_group("foe_things").is_empty(), "a hit brings a digging Bookworm up")
	await until(func(): return foe._ghost, 15.0)
	me().global_position = CENTER + Vector3(0, 0.1, 10)
	check(await until(func(): return foe.state == Enemy.State.STAGGER, 4.0), "it gets stuck when it misses")

## Standing in a full wave: nobody is ever broken by one blow.
func _crowd() -> void:
	for kind: String in world.realm.plan.world.kinds.values():
		await _reset()
		world.spawn_enemy(kind, CENTER + Vector3(5, 0, 0))
		var before := [sheet().hp]
		var worst := [0.0]
		await until(func():
			worst[0] = maxf(worst[0], before[0] - sheet().hp)
			before[0] = sheet().hp
			return worst[0] > 0.0, 15.0)
		check(worst[0] > 0.0 and worst[0] < sheet().stats.max_hp * 0.5, "%s takes %.0f of %.0f with one blow" % [kind, worst[0], sheet().stats.max_hp])

## The fifth kind turns up in the waves.
func _waves() -> void:
	var kinds: Dictionary = world.realm.plan.world.kinds
	var wave: Array = [kinds.d, kinds.m, kinds.d, kinds.r, kinds.d, kinds.r, kinds.d]
	var before: Dictionary = world.realm.plan.recipe
	world.realm.plan.recipe = Rungs.of(Net.mission.world, 3)      # the early missions of a world do without it
	world.mission.waves.mix_in(wave)
	world.realm.plan.recipe = before
	check(wave.count("l_ribbon") >= 1 and wave.count("l_ink") >= 1, "Lashmarks take some of the throwers' places %s" % [wave])
