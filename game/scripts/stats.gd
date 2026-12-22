class_name Stats
## Turns a build (equipment and talents) into numbers. Used by the host's rules and by the UI.

const NAMES := ["power", "max_hp", "armor", "speed", "crit", "haste", "lifesteal", "focus", "cooldown", "gold_find"]
const TALENTS := {
	"might": {"name": "Might", "text": "+3% damage and +1% critical hits per point", "gives": {"power": 0.03, "crit": 0.01}},
	"vigor": {"name": "Vigor", "text": "+6 health and +1% protection per point", "gives": {"max_hp": 6, "armor": 0.01}},
	"tempo": {"name": "Tempo", "text": "+2% attack speed, +1% move speed and +2% gadget recharge per point", "gives": {"haste": 0.02, "speed": 0.01, "cooldown": 0.02}},
}
const TALENT_MAX := 10
const CAPS := {"armor": 0.6, "speed": 0.4, "crit": 0.75, "haste": 0.8, "lifesteal": 0.2, "cooldown": 0.5}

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

## loadout: {equip: {weapon, armor, charm}, talents: {might, vigor, tempo}}
static func compute(loadout: Dictionary) -> Dictionary:
	var total := {}
	for stat in NAMES:
		total[stat] = 0.0
	total.max_hp = float(GameData.combat().base_hp)
	for slot in loadout.equip:
		var item: Variant = loadout.equip[slot]
		if item is Dictionary and not item.is_empty():
			var gives := of_item(item)
			for stat in gives:
				total[stat] += gives[stat]
	for talent in TALENTS:
		for stat in TALENTS[talent].gives:
			total[stat] += TALENTS[talent].gives[stat] * loadout.talents.get(talent, 0)
	for stat in CAPS:
		total[stat] = minf(total[stat], CAPS[stat])
	return total

static func describe(stat: String, value: float) -> String:
	var info: Dictionary = GameData.item_rules().stats[stat]
	var number := "%+d%%" % roundi(value * 100.0) if info.percent else "%+d" % roundi(value)
	return number + " " + info.name

static func item_name(item: Dictionary) -> String:
	var base: String = GameData.items()[item.id].name
	return base if item.rarity == 0 else GameData.rarity(item.rarity).name + " " + base

static func sell_value(item: Dictionary) -> int:
	return int(GameData.rarity(item.rarity).value * (1.0 + 0.15 * (item.level - 1)))
