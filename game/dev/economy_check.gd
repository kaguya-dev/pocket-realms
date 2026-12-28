extends Node
## Development only: how rare the good things are, what they cost at every level, and what a reset takes.
##   tools/run --headless res://dev/economy_check.tscn -- --autopilot= --port=40610

const MANY := 40000
var failures := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func _ready() -> void:
	await get_tree().process_frame
	_finds()
	_patience()
	_springs()
	_prices()
	_reset()
	print("ECONOMY CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func shares(from: String, luck := 0.0) -> Array:
	var out := [0.0, 0.0, 0.0, 0.0]
	for i in MANY: out[Loot.rarity(from, luck)] += 1.0 / MANY
	return out

func _finds() -> void:
	for from: String in Loot.FINDS:
		var s := shares(from)
		var want: Array = Loot.FINDS[from]
		ok(range(3).all(func(i): return absf(s[i + 1] - want[i]) < 0.012), "%s: %s" % [from, s.map(func(x): return "%.1f%%" % (x * 100))])
		ok(s[0] > s[1] and s[1] > s[2] and s[2] > s[3], "%s: each rarer than the one before" % from)
		var most: Array = shares(from, 9.0)
		ok(most[3] < want[2] * 1.5 + 0.012 and most[2] > most[3], "%s: with all the luck there is, masterworks %.1f%%" % [from, most[3] * 100])
	ok(shares("boss", -0.5)[3] < 0.06, "bad luck counts, too")

func _boss_drop(rarity: int) -> Dictionary: return {"boss": true, "items": [Loot.make("tin_sword", rarity, 5)]}

func _patience() -> void:
	Profile.data.dry = 0
	var brought := 0
	for i in Loot.PATIENCE:
		var drop := _boss_drop(1)
		Profile.be_patient(drop)
		brought += int(drop.items[0].rarity == 3)
	var last := _boss_drop(1)
	Profile.be_patient(last)
	ok(brought == 0 and last.items.size() == 1 and last.items[0].rarity == 3 and last.items[0].id == "tin_sword" and Profile.data.dry == 0, "after %d bosses without one, the next brings a masterwork" % Loot.PATIENCE)
	Profile.data.dry = 9
	Profile.be_patient({"items": [Loot.make("tin_sword", 1, 5)]})
	ok(Profile.data.dry == 9, "chests don't count")
	Profile.be_patient(_boss_drop(3))
	ok(Profile.data.dry == 0, "a masterwork starts the count again")
	# Four bosses in five are common ones.
	var sure := 0
	for person in 4000:
		var dry := 0
		for i in 40:
			if randf() < (0.15 if i % 4 == 3 else 0.06): dry = 0
			else: dry += 1
			if dry > Loot.PATIENCE:
				sure += 1
				break
	print("INFO  within 40 bosses, patience helps %.1f%% of the players" % (sure / 40.0))

func _springs() -> void:
	var stats := {"gold_find": 0.0, "luck": 0.0, "cls": "guard", "level": 5}
	var kind := {"gold": [1, 2], "xp": 1, "sure_items": 1}
	var got := 0
	for i in 6000: got += Loot.from_enemy(kind, 5, stats, 0, "great").springs
	ok(absf(got / 6000.0 - Loot.SPRINGS) < 0.03 and Loot.from_enemy(kind, 5, stats, 0, "boss").springs == 0 and not Loot.from_enemy(kind, 5, stats).has("boss"), "only great bosses have Mainsprings (%.2f)" % (got / 6000.0))
	var d: Dictionary = Profile.data
	d.springs = 0
	d.gold = 1000000
	var two := [Loot.make("tiny_top", 2, 5), Loot.make("tiny_top", 2, 7)]
	d.bag.append_array(two)
	ok(Profile.fuse(two[0].uid, two[1].uid).is_empty() and d.gold == 1000000 and Profile.find(two[0].uid) != {}, "two gilded things stay two without one, and nothing is paid")
	Profile.progress.won("forest", 0, Progress.rungs("forest")[3])
	Profile.progress.won("forest", 0, Progress.rungs("forest")[3])
	Profile.progress.won("forest", 0, Progress.rungs("forest")[0])
	ok(d.springs == 1, "the first win against a great boss brings one, the second none for sure (%d)" % d.springs)
	var made := Profile.fuse(two[0].uid, two[1].uid)
	ok(made.get("rarity") == 3 and d.springs == 0 and d.gold == 1000000 - Prices.at(500, 7), "with one they become a masterwork")
	var plain := [Loot.make("tiny_top", 0, 5), Loot.make("tiny_top", 0, 7)]
	d.bag.append_array(plain)
	ok(Profile.fuse(plain[0].uid, plain[1].uid).get("rarity") == 1, "simpler things need none")

## A mission's coins against a basket of things, level by level.
func _prices() -> void:
	var first := 0.0
	var worst := 0.0
	for level in [1, 5, 9, 13, 17, 21, 25, 29, 33, 37]:
		var basket: int = 3 * Prices.thing("oil_can", level) + Prices.crate(level) + Offers.worth(2, level) + Prices.at(Prices.GADGETS[1], level) + Prices.raise({"rarity": 1, "level": level}, level + 1)
		var part: float = Prices.MISSION * Loot.worth(level, {}) / basket
		if first == 0.0: first = part
		worst = maxf(worst, absf(part / first - 1.0))
	ok(worst < 0.15, "a mission buys as much at every level (at most %.0f%% off)" % (worst * 100))
	var bad := []
	for level in [1, 10, 37]:
		for rarity in 4:
			if Offers.worth(rarity, level) * 0.65 <= Stats.sell_value({"rarity": rarity, "level": level}): bad.append([rarity, level])
		var back := 0.0
		for i in 4: back += (1.0 - 0.36 - 0.13 - 0.01 if i == 0 else Loot.FINDS.crate[i - 1]) * Stats.sell_value({"rarity": i, "level": level})
		if back >= Prices.crate(level) * 0.8: bad.append(["crate", level])
	ok(bad.is_empty(), "nothing is worth buying only to sell it %s" % [bad])

func _reset() -> void:
	var d: Dictionary = Profile.data
	d.level = 10
	d.free_resets = 1
	Profile.build().merge({"talents": {}, "firm": {}}, true)
	for i in 3: Profile.change_talent("thick_tin", 1)
	Profile.change_talent("thick_tin", -1)
	ok(Profile.talent("thick_tin") == 2 and Profile.reset_price() == 0, "before a mission points move freely")
	Profile.settle_points()
	Profile.change_talent("thick_tin", 1)
	Profile.change_talent("thick_tin", -1)
	Profile.change_talent("thick_tin", -1)
	ok(Profile.talent("thick_tin") == 2, "after one only the new ones do")
	d.gold = 100
	ok(Profile.reset_talents() and d.gold == 100 and d.free_resets == 0 and Profile.build().talents.is_empty(), "once a reset is free")
	Profile.change_talent("thick_tin", 1)
	Profile.settle_points()
	ok(not Profile.reset_talents() and Profile.talent("thick_tin") == 1, "then not without the coins")
	d.gold = Prices.reset(10) + 7
	ok(Prices.reset(10) == 3 * Prices.at(Prices.MISSION, 10) and Profile.reset_talents() and d.gold == 7 and Profile.talent_points_free() == 9, "it costs three missions (%d)" % Prices.reset(10))
