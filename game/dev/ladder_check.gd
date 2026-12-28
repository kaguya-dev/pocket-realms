extends Node
## Development only: the ladder of bosses, played on paper from a new account.
##   LIMIT=60 tools/run --headless res://dev/ladder_check.tscn -- --autopilot= --port=N

func _ready() -> void:
	Profile.account.medals = {}
	Profile.account.beaten = {}
	var bad := 0
	for world_id: String in Progress.order():
		var open: Array = Progress.order().filter(Profile.progress.is_unlocked)
		if not world_id in open or open[-1] != world_id:
			bad += 1
			print("FAIL  %s is the last open world: %s" % [world_id, open])
		for rung in 4:
			var plan: Dictionary = Profile.progress.plan_mission(1, world_id, "", 1.0, 1)
			var want: String = Progress.rungs(world_id)[rung]
			var good: bool = plan.world == world_id and plan.boss == want and int(plan.level) == Progress.rung_level(world_id, rung)
			bad += int(not good)
			print("%s  %s %d: %s, foes %d" % ["PASS" if good else "FAIL", plan.world, rung, plan.boss, plan.level])
			for id: String in Progress.order():
				MapSign.missing(id)
			Profile.progress.won(world_id, 1, plan.boss)
			if rung == 2:      # one of the other three gears
				Profile.found_secret(world_id)
			if rung == 2 and world_id in ["forest", "desert", "frozen"]:      # the last worlds ask for a few harder wins
				Profile.progress.won(world_id, 2, plan.boss)
	print("LADDER CHECK %s" % ("PASS" if bad == 0 else "FAIL"))
	get_tree().quit(bad)
