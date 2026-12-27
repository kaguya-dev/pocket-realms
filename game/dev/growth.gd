extends "res://dev/balance_check.gd"
## Development only: how strong toys and enemies are against each other, without playing. For every difficulty and
## a gap between the levels: how many plain blows an enemy takes, and how many of its blows a toy takes. Then the
## levels of every world: first foe to last boss, for a party at its first level and one 8 levels above its last.
##   tools/run --headless res://dev/growth.tscn -- --autopilot=none
func _ready() -> void:
	await get_tree().process_frame
	var foe: Dictionary = GameData.world("library").foes.values()[0]
	for cls in ["guard", "tinker"]:
		print("GROWTH %s: toy level, might, health, protection" % cls)
		for level in [1, 5, 10, 15, 18, 20, 25, 30, 40, 50]:
			var s := _toy(cls, level)
			print("GROWTH  %d %.2f %d %.2f | foes of that level: health x%.2f damage x%.2f" % [level, Stats.might(s, s.type) * (1.0 + s.crit) * (1.0 + s.haste), s.max_hp, s.armor, 1.0 + 0.16 * (level - 1), 1.0 + 0.11 * (level - 1)])
		for d in 5:
			Net.mission.difficulty = d
			for level in [8, 24]:
				for gap in [-9, -4, 0, 3, 6]:
					var at: int = clampi(level + gap, 1, 55)
					var s := _toy(cls, level)
					print("GAP %s %s toy %d foes %d: %.1f swings to beat one, %.1f blows to fall" % [cls, GameData.DIFFICULTIES[d], level, at, swings(s, at), blows(s, at)])
	for w in Progress.order():
		var top := Progress.band(w).y
		for party in [Progress.band(w).x, top + 8]:
			print("LEVELS %s party %d: %s" % [w, party, range(5).map(func(d): return "%s %d-%d" % [GameData.DIFFICULTIES[d], Progress.foe_level(w, 0, d, party), Progress.foe_level(w, 3, d, party) + 1])])
	get_tree().quit()

func _toy(cls: String, level: int) -> Dictionary:
	Profile.data = Profile.fresh(cls)
	Profile.data.level = level
	_dress(cls, level, 2 if level < 30 else 3)
	for at in Profile.paths_waiting():
		Profile.choose_path(at, GameData.classes()[cls].specs[str(at)].keys()[0])
	return Stats.compute(Profile.loadout())

## Plain swings that a small foe of the third world takes, and its blows that a toy takes.
static func swings(s: Dictionary, foes: int) -> float:
	return 60.0 * Balance.by(Balance.TOUGH) * (1.0 + 0.16 * (foes - 1)) / (14.7 * Stats.might(s, s.type) * (1.0 + s.crit) * Balance.dealt(foes, s.get("lifted", s.level)))

static func blows(s: Dictionary, foes: int) -> float:
	return s.max_hp / (12.0 * Balance.by(Balance.BITE) * Balance.by(Balance.THREAT) * (1.0 + 0.11 * (foes - 1)) * (1.0 - s.armor) * Balance.bite(foes, s.level))
