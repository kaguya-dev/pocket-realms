class_name Stats
## Turns a build (equipment and talents) into numbers. Used by the host's rules and by the UI.

const NAMES := ["power", "phys", "magic", "max_hp", "armor", "ward", "speed", "crit", "haste", "lifesteal", "focus", "cooldown", "gold_find", "dodge", "range", "healing", "ult", "luck"]
## Perks every class can take. Each class adds its own in data/classes.json.
const SHARED := {
	"might": {"name": "Might", "max": 10, "text": "+3% damage and +1% critical hits per point.", "gives": {"power": 0.03, "crit": 0.01}},
	"vigor": {"name": "Vigor", "max": 10, "text": "+6 health and +1% to both protections per point.", "gives": {"max_hp": 6, "armor": 0.01, "ward": 0.01}},
	"tempo": {"name": "Tempo", "max": 10, "text": "+2% attack speed, +1% move speed and +2% gadget recharge per point.", "gives": {"haste": 0.02, "speed": 0.01, "cooldown": 0.02}},
	"quick_roll": {"name": "Quick Roll", "max": 5, "text": "Dodge recharges 6% faster per point.", "gives": {"dodge": 0.06}},
	"warm_up": {"name": "Warm-up", "max": 5, "text": "Your ultimate charges 6% faster per point.", "gives": {"ult": 0.06}},
	"handy": {"name": "Handy", "max": 5, "text": "+4% gadget power and +1% gadget recharge per point.", "gives": {"focus": 0.04, "cooldown": 0.01}},
	"mending": {"name": "Mending", "max": 5, "text": "+0.5% shield on hit per point.", "gives": {"lifesteal": 0.005}},
	"treasure_nose": {"name": "Treasure Nose", "max": 5, "text": "+8% gold found per point.", "gives": {"gold_find": 0.08}},
	"lucky_star": {"name": "Lucky Star", "max": 5, "text": "Better finds, more often made for your class. +6% luck per point, and friends get half of it.", "gives": {"luck": 0.06}},
}
## The skill tree: three branches. Your class branch is open from the start, the others open once for gold.
## Every row of a branch needs that many points in the branch first.
const BRANCHES := {
	"class": {"name": "Class", "price": 0, "rows": []},       # filled in by branch()
	"body": {"name": "Body", "price": 150, "rows": [["might", "vigor"], ["tempo", "mending"]]},
	"tricks": {"name": "Tricks", "price": 400, "rows": [["quick_roll", "treasure_nose"], ["handy", "warm_up", "lucky_star"]]},
}
const ROW_NEEDS := [0, 2, 5, 9]
const MAX_LEVEL := 50
const SPEC_LEVELS := [10, 20, 30, 40, 50]      ## a class path is chosen at each of these
const FAVORITE_BONUS := 0.10
const REACH := 3            ## things this many levels above yours can still be worn, each level costing a fifth of what they give
const CAPS := {"armor": 0.6, "ward": 0.6, "speed": 0.4, "crit": 0.75, "haste": 0.8, "lifesteal": 0.08, "cooldown": 0.5, "dodge": 0.6, "range": 0.4, "luck": 0.6}

## Every perk this class can take: its own first, then the shared ones.
static func perks(cls: String) -> Dictionary:
	var out: Dictionary = GameData.classes().get(cls, {}).get("perks", {}).duplicate()
	out.merge(SHARED)
	return out

## Rows of perk ids of one branch. The class branch: two at a time, a third in its last row of perks if there is one, and its
## two extra ultimates below them.
static func rows(cls: String, branch: String) -> Array:
	if branch != "class":
		return BRANCHES[branch].rows
	var own: Array = GameData.classes().get(cls, {}).get("perks", {}).keys()
	if own.is_empty():
		return []
	return [own.slice(0, 2), own.slice(2, 4), own.slice(4, -2), own.slice(-2)]

## Where a perk stands: [branch, row], or [] when this class can't have it.
static func place(cls: String, perk: String) -> Array:
	for branch in BRANCHES:
		var list := rows(cls, branch)
		for i in list.size():
			if perk in list[i]:
				return [branch, i]
	return []

## Only what the tree allows, in the order of its rows, with at most `points` points.
static func legal_talents(cls: String, wanted: Dictionary, points: int, open: Array) -> Dictionary:
	var out := {}
	for branch in BRANCHES:
		if branch != "class" and not branch in open:
			continue
		var spent := 0
		var list := rows(cls, branch)
		for i in list.size():
			if spent < ROW_NEEDS[i]:
				break
			var here := 0
			for perk in list[i]:
				var most: int = perks(cls)[perk].max
				var take := mini(Loadout._int(wanted.get(perk), 0, most), points)
				if take > 0:
					out[perk] = take
					points -= take
					here += take
			spent += here
	return out

## The chosen class paths as data: [{name, gives, rule, own}, ...]
static func specs(loadout: Dictionary) -> Array:
	var all: Dictionary = GameData.classes().get(loadout.get("class", ""), {}).get("specs", {})
	var out := []
	for at in SPEC_LEVELS:
		var id: String = loadout.get("specs", {}).get(str(at), "")
		if int(loadout.get("level", MAX_LEVEL)) >= at and all.has(str(at)) and all[str(at)].has(id):
			out.append(all[str(at)][id])
	return out

## Damage types this toy deals in full. The other one is a bit weaker.
static func own_types(loadout: Dictionary) -> Array:
	var out := [GameData.classes().get(loadout.get("class", ""), {}).get("damage", "phys")]
	for spec in specs(loadout):
		if spec.has("own"):
			out.append(spec.own)
	return out

## How much a hit of this type is multiplied by.
static func might(stats: Dictionary, type: String) -> float:
	return (1.0 + stats.power + stats[type]) * stats.get("grip", 1.0) * (1.0 if type in stats.own else float(GameData.combat().wrong_type))

static func likes(cls: String, item: Dictionary) -> bool:
	return not item.is_empty() and favors(cls, GameData.items()[item.id].get("moves", ""))

## Its favourite kind of weapon, or the other one ("also") it is as good with.
static func favors(cls: String, moves: String) -> bool:
	var info: Dictionary = GameData.classes().get(cls, {})
	return moves != "" and moves in [info.get("favorite", "-"), info.get("also", "-")]

## Made for this class: its favourite weapon, or something with a strength the class is known for.
static func suits(cls: String, id: String) -> bool:
	var kind: Dictionary = GameData.items()[id]
	var info: Dictionary = GameData.classes().get(cls, {})
	if kind.slot == "weapon":
		return favors(cls, kind.get("moves", ""))
	return kind.base.has(info.get("damage", "phys")) or info.get("stats", {}).keys().any(func(stat): return kind.base.get(stat, 0.0) > 0.0)

## How much of itself an item gives to a toy of this level.
static func strain(item: Dictionary, level: int) -> float:
	return clampf(1.0 - 0.2 * (int(item.get("level", 1)) - level), 0.2, 1.0)

static func too_high(item: Dictionary, level: int) -> bool: return int(item.get("level", 1)) > level + REACH

## What one item gives a toy of this level, affixes included.
static func of_item(item: Dictionary, level := MAX_LEVEL) -> Dictionary:
	var part := strain(item, level)
	var out := {}
	var kind: Dictionary = GameData.items()[item.id]
	var grade: float = GameData.rarity(item.rarity).scale
	var growth := 1.0 + 0.06 * (int(item.level) - 1)
	for stat in kind.base:
		var v: float = kind.base[stat]
		out[stat] = v * grade * growth if v > 0 else v
	if kind.slot == "weapon":
		var type := GameData.damage_type(item)
		out[type] = out.get(type, 0.0) + 0.05 * (int(item.level) - 1) + (grade - 1.0) * 0.5
	for affix in item.affixes:
		out[affix.stat] = out.get(affix.stat, 0.0) + affix.value * (0.5 if affix.stat == "lifesteal" else 1.0)      # saved before 0.7.0, when it was twice as much
	for stat in out:
		out[stat] *= part if out[stat] > 0.0 else 1.0
	return out

## What the body adds: {stat: amount}. Its health is a share of `health`, all that the rest of the build gives.
static func of_body(look: Dictionary, health: float) -> Dictionary:
	var out := LookBody.stats(look)
	if out.has("max_hp"):
		out.max_hp = roundf(out.max_hp * health)
	return out

## loadout: {class, equip: {weapon, armor, charm}, talents: {perk id: points}, look}
static func compute(loadout: Dictionary) -> Dictionary:
	var total := {}
	for stat in NAMES:
		total[stat] = 0.0
	total.max_hp = float(GameData.combat().base_hp)
	var cls: String = loadout.get("class", "")
	_add(total, GameData.classes().get(cls, {}).get("stats", {}))
	for slot in loadout.equip:
		var item: Variant = loadout.equip[slot]
		if item is Dictionary and not item.is_empty():
			_add(total, of_item(item, int(loadout.get("level", MAX_LEVEL))))
	if likes(cls, loadout.equip.get("weapon", {})):
		total.power += FAVORITE_BONUS
	var known := perks(cls)
	for perk in loadout.talents:
		if known.has(perk):
			_add(total, known[perk].get("gives", {}), loadout.talents[perk])
	for spec in specs(loadout):
		_add(total, spec.gives)
	_add(total, of_body(loadout.get("look", {}), total.max_hp))
	for stat in CAPS:
		total[stat] = minf(total[stat], CAPS[stat])
	total.own = own_types(loadout)
	total.cls = cls
	total.level = int(loadout.get("level", MAX_LEVEL))
	total.building = Engineer.strength(loadout)
	total.standing = Engineer.longer(loadout)
	total.grip = 0.5 + 0.5 * strain(loadout.equip.get("weapon", {}), total.level)      # swings themselves get weaker, too
	total.type = GameData.damage_type(loadout.equip.get("weapon", {}))
	return total

## A toy in a mission. One below `to` plays as if it were of that level: its things count for
## more, only here and only now. `level` stays its own, so what it finds and learns does, too; `lifted` is what it plays as.
static func in_mission(loadout: Dictionary, to: int, foes: int) -> Dictionary:
	var own := int(loadout.get("level", MAX_LEVEL))
	if own >= to:
		return compute(loadout)
	var stronger := loadout.duplicate(true)
	stronger.level = to
	for slot in stronger.equip:
		var item: Variant = stronger.equip[slot]
		if item is Dictionary and not item.is_empty():
			Loot.raise(item, mini(int(item.level) + to - own, MAX_LEVEL))
	var out := compute(stronger)
	out.level = own
	out.lifted = to
	# Foes hit by its own level (see Life), so its health makes up for that.
	out.max_hp = roundf(out.max_hp * Balance.bite(foes, own) / Balance.bite(foes, to))
	return out

## One number for how strong a build is: damage times how much it can take. Only for comparing.
static func score(loadout: Dictionary) -> float:
	var s := compute(loadout)
	var swings: float = might(s, s.type) * (1.0 + s.crit) * (1.0 + s.haste)
	var gadgets: float = might(s, s.own[0]) * (1.0 + s.focus) / (1.0 - s.cooldown)
	var toughness: float = s.max_hp / (1.0 - 0.6 * s.armor - 0.4 * s.ward) * (1.0 + 2.0 * s.lifesteal) * (1.0 + 0.5 * s.speed)
	var extras: float = 1.0 + 0.1 * s.gold_find + 0.2 * s.luck + 0.2 * (s.dodge + s.range + s.healing + s.ult)
	return (swings * 0.75 + gadgets * 0.25) * toughness * extras

static func _add(total: Dictionary, gives: Dictionary, times := 1.0) -> void:
	for stat in gives:
		total[stat] += gives[stat] * times

## Life on hit comes in halves, so it keeps one decimal.
static func percent(stat: String, value: float) -> String:
	if stat != "lifesteal" or absf(fposmod(value * 100.0 + 0.05, 1.0)) < 0.1:
		return "%+d%%" % roundi(value * 100.0)
	var out := "%+.1f%%" % (value * 100.0)
	return out.replace(".", ",") if TranslationServer.get_locale().begins_with("pt") else out

static func describe(stat: String, value: float) -> String:
	var info: Dictionary = GameData.item_rules().stats[stat]
	var number := percent(stat, value) if info.percent else "%+d" % roundi(value)
	return number + " " + _tr(info.name)

static func item_name(item: Dictionary) -> String:
	var base := _tr(GameData.items()[item.id].name)
	return base if item.rarity == 0 else _tr("{rarity} {item}").format({"rarity": _tr(GameData.rarity(item.rarity).name), "item": base})

static func _tr(text: String) -> String: return TranslationServer.translate(text)

static func sell_value(item: Dictionary) -> int:
	return int(GameData.rarity(item.rarity).value * (1.0 + 0.15 * (item.level - 1)))
