extends "res://dev/balance_check.gd"
## Development only: how strong toys and enemies are against each other, without playing. For every difficulty and
## a gap between the levels: how many plain blows an enemy takes, and how many of its blows a toy takes.
##   tools/run --headless res://dev/growth.tscn -- --autopilot=none
func _ready() -> void:
	await get_tree().process_frame
	var foe: Dictionary = GameData.world("library").foes.values()[0]
	for cls in ["guard", "tinker"]:
		print("GROWTH %s: toy level, might, health, protection" % cls)
		for level in [1, 5, 10, 15, 18, 20, 25, 30, 40, 50]:
			var s := _toy(cls, level)
			print("GROWTH  %d %.2f %d %.2f | foes of that level: health x%.2f damage x%.2f" % [level, Stats.might(s, s.type) * (1.0 + s.crit) * (1.0 + s.haste), s.max_hp, s.armor, 1.0 + 0.16 * (level - 1), 1.0 + 0.11 * (level - 1)])
		for d in [3, 4]:
			for level in [15, 30, 45]:
				for gap in [-15, -10, -5, 0, 5, 10, 15]:
					var at: int = clampi(level + gap, 1, 55)
					var s := _toy(cls, level)
					var hp: float = 60.0 * (1.0 + 0.16 * (at - 1))
					var bite: float = 12.0 * Balance.BITE[d] * (1.0 + 0.11 * (at - 1)) * (1.0 - s.armor)
					print("GAP %s %s toy %d foes %d: %.1f swings to beat one, %.1f blows to fall" % [cls, GameData.DIFFICULTIES[d], level, at, hp / (14.7 * Stats.might(s, s.type) * (1.0 + s.crit)), s.max_hp / bite])
	get_tree().quit()

func _toy(cls: String, level: int) -> Dictionary:
	Profile.data = Profile.fresh(cls)
	Profile.data.level = level
	_dress(cls, level, 2 if level < 30 else 3)
	for at in Profile.paths_waiting():
		Profile.choose_path(at, GameData.classes()[cls].specs[str(at)].keys()[0])
	return Stats.compute(Profile.loadout())
