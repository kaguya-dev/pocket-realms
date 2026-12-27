class_name Loot
## Rolls drops. Everyone gets their own, so nobody fights over them.

const AHEAD := 5             ## levels above your own that still count

## `stats` belongs to whoever finds it: their luck makes it better, and more often something for their class.
static func item(level: int, luck := 0.0, stats := {}) -> Dictionary:
	var ids: Array = GameData.items().keys()
	luck += stats.get("luck", 0.0)
	if randf() < 2.0 * stats.get("luck", 0.0):
		ids = ids.filter(func(id): return Stats.suits(stats.get("cls", ""), id))
	return make(ids.pick_random(), _rarity(luck), clampi(mini(level + randi_range(-1, 1), ahead(stats)), 1, Stats.MAX_LEVEL))

static func make(id: String, rarity: int, level: int) -> Dictionary:
	var out := {"id": id, "rarity": rarity, "level": level, "affixes": [], "uid": "%x%x" % [Time.get_ticks_usec(), randi()]}
	var pool: Dictionary = GameData.item_rules().affixes
	var stats: Array = pool.keys()
	stats.shuffle()
	for i in int(GameData.rarity(rarity).affixes):
		var span: Array = pool[stats[i]]
		var value := randf_range(span[0], span[1]) * (1.0 + 0.04 * (level - 1))
		out.affixes.append({"stat": stats[i], "value": roundf(value) if span[0] >= 1 else snappedf(value, 0.001)})
	return out

## Winds an item up to another level, with the bonuses it has.
static func raise(item: Dictionary, level: int) -> void:
	var pool: Dictionary = GameData.item_rules().affixes
	for affix in item.affixes:
		var value: float = affix.value * (1.0 + 0.04 * (level - 1)) / (1.0 + 0.04 * (int(item.level) - 1))
		affix.value = roundf(value) if pool.get(affix.stat, [0.0])[0] >= 1 else snappedf(value, 0.001)
	item.level = level

static func _rarity(luck: float) -> int:
	var roll := randf() * (1.0 + luck)
	return 3 if roll > 0.97 else 2 if roll > 0.85 else 1 if roll > 0.52 else 0

static func consumable() -> String:
	var roll := randf()
	# Spare Keys only work for the only person.
	return "oil_can" if roll < 0.45 else "firecracker" if roll < 0.72 else "candy" if roll < 0.95 or Bots.people().size() > 1 else "spare_key"

## The highest level that still counts for this toy. One that was lifted for a mission is not carried up by it.
static func ahead(stats: Dictionary) -> int:
	return int(stats.level) + (Balance.LIFTED_AHEAD if stats.has("lifted") else AHEAD) if stats.has("level") else Stats.MAX_LEVEL + AHEAD

## Foes far above you teach no more than those five levels up. Otherwise the hardest difficulty would
## be the quickest way up for a brand-new toy that friends carry through.
static func growth(level: int, stats: Dictionary) -> float: return 1.0 + 0.15 * (mini(level, ahead(stats)) - 1)

## The same for their coins.
static func worth(level: int, stats: Dictionary) -> float: return 1.0 + 0.2 * (mini(level, ahead(stats)) - 1)

## Drop for one player from one defeated enemy: {gold, xp, items, consumables}. The house rule and what
## the enemy is (see Champion) both count.
static func from_enemy(kind: Dictionary, level: int, stats: Dictionary, mark := 0) -> Dictionary:
	var gold_find: float = stats.gold_find
	var often: Dictionary = GameData.combat().drops
	var luck := Modifiers.value("luck", 0.0) + Champion.of(mark, "luck", 0.0)
	var drop := {"gold": roundi(randi_range(int(kind.gold[0]), int(kind.gold[1])) * (1.0 + gold_find) * worth(level, stats) * Modifiers.value("gold") * Weather.value("gold") * Champion.of(mark, "gold")),
		"xp": int(kind.xp * growth(level, stats) * Modifiers.value("xp") * Weather.value("xp") * Champion.of(mark, "xp")), "items": [], "consumables": []}
	for i in mini(int(kind.get("sure_items", 0)), int(often.boss_items)) + int(Champion.of(mark, "sure", 0.0)):
		drop.items.append(item(level, 0.35 + luck, stats))
	if randf() < kind.get("item_chance", 0.0) * often.enemy * (1.0 + stats.get("luck", 0.0)) * Modifiers.value("items"):
		drop.items.append(item(level, luck, stats))
	if randf() < kind.get("consumable_chance", 0.0):
		drop.consumables.append(consumable())
	return drop

## `sure`: the big ones and those you paid for always hold an item.
static func from_chest(level: int, stats: Dictionary, extra_luck := 0.0, sure := false) -> Dictionary:
	var gold_find: float = stats.gold_find
	var drop := {"gold": roundi(randi_range(25, 45) * (1.0 + gold_find) * worth(level, stats) * Modifiers.value("gold") * Modifiers.value("gold_chest")),
		"xp": roundi(10 * Modifiers.value("xp")), "items": [], "consumables": [consumable()]}
	var found := 1 if sure or randf() < GameData.combat().drops.chest * (1.0 + stats.get("luck", 0.0)) else 0
	for i in found + int(Modifiers.value("chest_items", 0.0)):
		drop.items.append(item(level, maxf(0.15 + extra_luck + Modifiers.value("chest_luck", 0.0), 0.0), stats))
	return drop
