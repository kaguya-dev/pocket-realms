class_name LobbySums
## What a build adds up to, and where every number comes from. Only for showing; the rules are in Stats.

const PROTECTION := ["armor", "ward"]

## What the chosen character would be with another of its builds.
static func loadout_of(index: int) -> Dictionary:
	var out := Profile.loadout()
	var build: Dictionary = Profile.data.builds[index]
	out.equip = {}
	for slot in Profile.SLOTS:
		out.equip[slot] = Profile.find(build.equip.get(slot, ""))
	out.abilities = build.abilities
	out.talents = build.talents
	out.ult = build.ult
	return out

## Average damage of one swing or spark, before critical hits.
static func hit(loadout: Dictionary, stats: Dictionary) -> float:
	return _bare_hit(loadout) * Stats.might(stats, stats.type)

static func _bare_hit(loadout: Dictionary) -> float:
	var weapon: Dictionary = loadout.equip.get("weapon", {})
	var moves: Array = GameData.combat().moves[GameData.items()[weapon.id].moves if weapon else "sword"]
	return moves.reduce(func(sum, move): return sum + move.damage, 0.0) / moves.size()

## The four big ones: {hit, max_hp, armor, ward}.
static func big(loadout: Dictionary) -> Dictionary:
	var stats := Stats.compute(loadout)
	return {"hit": hit(loadout, stats), "max_hp": stats.max_hp, "armor": stats.armor, "ward": stats.ward}

## What gets better or worse going from one loadout to the other: {hit: 0.2 (a fifth more), max_hp: -10, guard: 0.05}.
## Differences too small to see are left out.
static func change(from: Dictionary, to: Dictionary) -> Dictionary:
	var a := big(from)
	var b := big(to)
	var out := {}
	if absf(b.hit / a.hit - 1.0) >= 0.005:
		out.hit = b.hit / a.hit - 1.0
	if absf(b.max_hp - a.max_hp) >= 0.5:
		out.max_hp = b.max_hp - a.max_hp
	var guard: float = (b.armor + b.ward - a.armor - a.ward) / 2.0
	if absf(guard) >= 0.005:
		out.guard = guard
	return out

## Everything that gives a number: [[name, value], ...], already translated. They add up to what Stats says,
## the last line being what goes over the limit.
static func sources(loadout: Dictionary, stat: String) -> Array:
	var out := []
	var cls: String = loadout["class"]
	var kind: Dictionary = GameData.classes().get(cls, {})
	if stat == "max_hp":
		_note(out, LobbyKit.t("Every toy"), float(GameData.combat().base_hp))
	_note(out, LobbyKit.t(kind.get("name", "")), float(kind.get("stats", {}).get(stat, 0.0)))
	for slot in Profile.SLOTS:
		var item: Dictionary = loadout.equip.get(slot, {})
		if item:
			_note(out, LobbyKit.t(GameData.items()[item.id].name), float(Stats.of_item(item, int(loadout.level)).get(stat, 0.0)))
	if stat == "power" and Stats.likes(cls, loadout.equip.get("weapon", {})):
		_note(out, LobbyKit.t("A weapon your class loves"), Stats.FAVORITE_BONUS)
	var perks := Stats.perks(cls)
	for id in loadout.talents:
		if perks.has(id):
			var many: int = loadout.talents[id]
			_note(out, LobbyKit.t(perks[id].name) + (" x%d" % many if many > 1 else ""), float(perks[id].get("gives", {}).get(stat, 0.0)) * many)
	for spec in Stats.specs(loadout):
		_note(out, LobbyKit.t(spec.name), float(spec.gives.get(stat, 0.0)))
	var bare: float = out.reduce(func(all, line): return all + line[1], 0.0)
	_note(out, LobbyKit.t("Body"), float(Stats.of_body(loadout.get("look", {}), bare).get(stat, 0.0)))
	var sum: float = out.reduce(func(all, line): return all + line[1], 0.0)
	if Stats.CAPS.has(stat) and sum > Stats.CAPS[stat]:
		_note(out, LobbyKit.t("Over the limit"), Stats.CAPS[stat] - sum)
	return out

## The big damage number: a bare swing first, then what makes it stronger. Values are texts here.
static func hit_sources(loadout: Dictionary) -> Array:
	var stats := Stats.compute(loadout)
	var weapon: Dictionary = loadout.equip.get("weapon", {})
	var out := [[LobbyKit.t(GameData.items()[weapon.id if weapon else "tin_sword"].name), str(roundi(_bare_hit(loadout)))]]
	for stat in ["power", stats.type]:
		for line in sources(loadout, stat):
			out.append([line[0], LobbyItems.amount(stat, line[1])])
	if not stats.type in stats.own:
		out.append([LobbyKit.t("Not the type your class deals"), "x%s" % GameData.combat().wrong_type])
	return out

static func _note(out: Array, name: String, value: float) -> void:
	if absf(value) > 0.0004:
		out.append([name, value])
