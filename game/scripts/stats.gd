class_name Stats
## Turns a build (equipment and talents) into numbers. Used by the host's rules and by the UI.

const NAMES := ["power", "max_hp", "armor", "speed", "crit", "haste", "lifesteal", "focus", "cooldown", "gold_find", "dodge", "range", "healing", "ult"]
## Perks every class can take. Each class adds its own in data/classes.json.
const SHARED := {
	"might": {"name": "Might", "max": 10, "text": "+3% damage and +1% critical hits per point.", "gives": {"power": 0.03, "crit": 0.01}},
	"vigor": {"name": "Vigor", "max": 10, "text": "+6 health and +1% protection per point.", "gives": {"max_hp": 6, "armor": 0.01}},
	"tempo": {"name": "Tempo", "max": 10, "text": "+2% attack speed, +1% move speed and +2% gadget recharge per point.", "gives": {"haste": 0.02, "speed": 0.01, "cooldown": 0.02}},
	"quick_roll": {"name": "Quick Roll", "max": 5, "text": "Dodge recharges 6% faster per point.", "gives": {"dodge": 0.06}},
	"warm_up": {"name": "Warm-up", "max": 5, "text": "Your ultimate charges 6% faster per point.", "gives": {"ult": 0.06}},
	"mending": {"name": "Mending", "max": 5, "text": "+1% life on hit per point.", "gives": {"lifesteal": 0.01}},
	"treasure_nose": {"name": "Treasure Nose", "max": 5, "text": "+8% gold found per point.", "gives": {"gold_find": 0.08}},
}
const FAVORITE_BONUS := 0.10
const CAPS := {"armor": 0.6, "speed": 0.4, "crit": 0.75, "haste": 0.8, "lifesteal": 0.2, "cooldown": 0.5, "dodge": 0.6, "range": 0.4}

## Every perk this class can take: its own first, then the shared ones.
static func perks(cls: String) -> Dictionary:
	var out: Dictionary = GameData.classes().get(cls, {}).get("perks", {}).duplicate()
	out.merge(SHARED)
	return out

static func likes(cls: String, item: Dictionary) -> bool:
	return not item.is_empty() and GameData.items()[item.id].get("moves", "") == GameData.classes().get(cls, {}).get("favorite", "-")

## What one item gives, affixes included.
static func of_item(item: Dictionary) -> Dictionary:
	var out := {}
	var kind: Dictionary = GameData.items()[item.id]
	var grade: float = GameData.rarity(item.rarity).scale
	var growth := 1.0 + 0.06 * (int(item.level) - 1)
	for stat in kind.base:
		var v: float = kind.base[stat]
		out[stat] = v * grade * growth if v > 0 else v
	if kind.slot == "weapon":
		out.power = out.get("power", 0.0) + 0.05 * (int(item.level) - 1) + (grade - 1.0) * 0.5
	for affix in item.affixes:
		out[affix.stat] = out.get(affix.stat, 0.0) + affix.value
	return out

## loadout: {class, equip: {weapon, armor, charm}, talents: {perk id: points}}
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
			_add(total, of_item(item))
	if likes(cls, loadout.equip.get("weapon", {})):
		total.power += FAVORITE_BONUS
	var known := perks(cls)
	for perk in loadout.talents:
		if known.has(perk):
			_add(total, known[perk].get("gives", {}), loadout.talents[perk])
	for stat in CAPS:
		total[stat] = minf(total[stat], CAPS[stat])
	return total

## One number for how strong a build is: damage times how much it can take. Only for comparing.
static func score(loadout: Dictionary) -> float:
	var s := compute(loadout)
	var swings: float = (1.0 + s.power) * (1.0 + s.crit) * (1.0 + s.haste)
	var gadgets: float = (1.0 + s.power) * (1.0 + s.focus) / (1.0 - s.cooldown)
	var toughness: float = s.max_hp / (1.0 - s.armor) * (1.0 + 2.0 * s.lifesteal) * (1.0 + 0.5 * s.speed)
	var extras: float = 1.0 + 0.1 * s.gold_find + 0.2 * (s.dodge + s.range + s.healing + s.ult)
	return (swings * 0.75 + gadgets * 0.25) * toughness * extras

static func _add(total: Dictionary, gives: Dictionary, times := 1.0) -> void:
	for stat in gives:
		total[stat] += gives[stat] * times

static func describe(stat: String, value: float) -> String:
	var info: Dictionary = GameData.item_rules().stats[stat]
	var number := "%+d%%" % roundi(value * 100.0) if info.percent else "%+d" % roundi(value)
	return number + " " + _tr(info.name)

static func item_name(item: Dictionary) -> String:
	var base := _tr(GameData.items()[item.id].name)
	return base if item.rarity == 0 else _tr("{rarity} {item}").format({"rarity": _tr(GameData.rarity(item.rarity).name), "item": base})

static func _tr(text: String) -> String: return TranslationServer.translate(text)

static func sell_value(item: Dictionary) -> int:
	return int(GameData.rarity(item.rarity).value * (1.0 + 0.15 * (item.level - 1)))
