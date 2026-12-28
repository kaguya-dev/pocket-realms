extends "res://dev/growth.gd"
## Development only: the levels of the worlds, friends lifted into them, and what a world still teaches.
##   tools/run --headless res://dev/bands_check.tscn -- --autopilot=none --port=N

var failures := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	_levels()
	_gaps()
	_lifted()
	_teaching()
	print("BANDS CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _levels() -> void:
	var order := Progress.order()
	for m in order.size():
		for d in 5:
			var here := range(4).map(func(k): return Progress.foe_level(order[m], k, d, 1.0))
			ok(here == range(4 * m + 1, 4 * m + 5), "%s, %s: foes %s, bosses one above" % [order[m], GameData.DIFFICULTIES[d], here])
	for d in 5:
		var far := Progress.foe_level("forest", 0, d, 25.0)
		ok(far == (25 if d > 2 else 1), "%s: a party of level 25 meets foes of level %d in the Forest" % [GameData.DIFFICULTIES[d], far])
	ok(Progress.foe_level("desert", 1, 4, 3.0) == 6 and Progress.foe_level("desert", 1, 4, 9.0) == 6, "below and inside its levels a world is the same for everybody")
	for w in order:
		for one in 12:
			var plan: Dictionary = Profile.progress.plan_mission(one % 5, w, "", 30.0)
			if plan.rung != Progress.rungs(w).find(plan.boss) or plan.level != Progress.foe_level(w, plan.rung, one % 5, 30.0) or plan.fights != one % 5 + 3 or Net.clean_mission(plan) != plan:
				ok(false, "a mission in %s fits its boss: %s" % [w, plan])
	Profile.account.medals = {}
	Net.host()
	var first: Vector2i = Profile.progress.level_span("forest", 0, 1.0)
	var plan: Dictionary = Profile.progress.plan_mission(0, "forest", "", 1.0)
	ok(first == Vector2i(plan.level, plan.level + 1), "the lobby knows the first mission exactly: %s" % first)
	for boss in Progress.rungs("desert"): Profile.account.medals[boss] = 1
	ok(Profile.progress.level_span("desert", 0, 1.0) == Vector2i(5, 9), "and afterwards the levels of the world")
	ok(Profile.progress.level_span("desert", 4, 20.0) == Vector2i(20, 21), "or of the party, where foes follow it")

func _gaps() -> void:
	for d in 3:
		Net.mission.difficulty = d
		var young := _toy("guard", 3)
		var grown := _toy("guard", 12)
		ok(blows(grown, 2) >= blows(young, 2) * 2.0 and swings(grown, 2) <= swings(young, 2) * 0.55, "%s: the Forest is easy at level 12: %.1f blows to fall (%.1f at level 3), %.1f swings (%.1f)" % [GameData.DIFFICULTIES[d], blows(grown, 2), blows(young, 2), swings(grown, 2), swings(young, 2)])
	for d in 5:
		Net.mission.difficulty = d
		var ready := _toy("guard", 13)
		var early := _toy("guard", 10)
		var hurt := blows(ready, 13) / blows(early, 13)
		var slow := swings(early, 13) / swings(ready, 13)
		ok(hurt * slow > (1.15 if d == 0 else 1.25) and hurt < 1.8, "%s: three levels too early blows hurt x%.2f, and every fight takes x%.2f" % [GameData.DIFFICULTIES[d], hurt, slow])

func _lifted() -> void:
	ok(Progress.lift_to("haunted", 14) == 12 and Progress.lift_to("haunted", 7) == 7 and Progress.lift_to("forest", 20) == 0, "friends are lifted to just under the world, never past the strongest")
	Net.mission.difficulty = 1
	for cls in ["guard", "tinker"]:
		_toy(cls, 4)
		var own := Profile.loadout()
		var before := var_to_str(own)
		var plain := Stats.compute(own)
		var up := Stats.in_mission(own, 12, 13)
		var real := _toy(cls, 12)
		ok(var_to_str(own) == before and plain.level == 4 and up.level == 4 and up.lifted == 12, "%s: nothing lasting, and the level stays its own" % cls)
		var hit := swings(up, 13) / swings(real, 13)
		var stand := blows(up, 13) / blows(real, 13)
		ok(hit > 0.85 and hit < 1.35 and stand > 0.7 and stand < 1.15, "%s: level 4 lifted to 12 beside a real 12: x%.2f swings, x%.2f blows to fall; not lifted x%.2f, x%.2f" % [cls, hit, stand, swings(plain, 13) / swings(real, 13), blows(plain, 13) / blows(real, 13)])
		ok(Stats.in_mission(own, 3, 13) == plain and not Stats.in_mission(own, 0, 13).has("lifted"), "%s: nobody is pushed down" % cls)
	var brute: Dictionary = GameData.enemies()["warrior"]
	var child := {"level": 4, "gold_find": 0.0, "luck": 0.0}
	var carried := child.merged({"lifted": 12})
	ok(Loot.from_enemy(brute, 13, carried).xp == Loot.from_enemy(brute, 5, {"level": 5, "gold_find": 0.0}).xp and Loot.from_enemy(brute, 13, carried).xp < Loot.from_enemy(brute, 13, child).xp, "who is lifted learns as at home")
	var top := 0
	for i in 2000:
		top = maxi(top, Loot.item(13, "foe", carried).level)
	ok(top <= 5, "and finds things of its own level (%d)" % top)

func _teaching() -> void:
	ok(range(5, 12).map(func(at): return snappedf(Balance.fading(at, 5, 1), 0.01)) == [1.0, 0.8, 0.6, 0.4, 0.2, 0.1, 0.1] and Balance.fading(1, 5, 0) == 1.0, "a fifth less for each level above a world, a tenth at least")
	ok(Balance.fading(20, 5, 3) == 1.0 and Balance.fading(20, 5, 4) == 1.0, "all of it where the foes follow")
	Profile.data = Profile.fresh("guard")
	Profile.data.level = 7
	Profile.begin_run()
	Net.mission.merge({"world": "forest", "difficulty": 1}, true)
	Net.phase = "mission"
	Profile.collect({"gold": 0, "xp": 100, "items": [], "consumables": []})
	ok(Profile.run.xp == 60, "a toy of level 7 learns 60 of 100 in the Forest (%d)" % Profile.run.xp)
	Net.phase = "lobby"
