class_name Loot
## Rolls drops. Everyone gets their own, so nobody fights over them.

const AHEAD := 5             ## levels above your own that still count
## How often a find is polished, gilded or a masterwork, by where it comes from; the rest is plain. Everywhere each is
## rarer than the one before. `great` is the last boss of a world.
const FINDS := {"foe": [0.33, 0.067, 0.003], "chest": [0.36, 0.14, 0.02], "crate": [0.36, 0.13, 0.01], "boss": [0.33, 0.21, 0.06], "great": [0.28, 0.24, 0.15]}
const LUCKIEST := 1.5        ## luck of every kind together makes the two best at most this much likelier
const PATIENCE := 25         ## bosses without a masterwork, until the next one brings it for sure
const SPRINGS := 0.33        ## how often a great boss drops a Mainspring; the first win against each always brings one

## `stats` belongs to whoever finds it: their luck makes it better, and more often something for their class.
static func item(level: int, from := "foe", stats := {}, luck := 0.0) -> Dictionary:
	var ids: Array = GameData.items().keys()
	luck += stats.get("luck", 0.0)
	if randf() < 2.0 * stats.get("luck", 0.0):
		ids = ids.filter(func(id): return Stats.suits(stats.get("cls", ""), id))
	return make(ids.pick_random(), rarity(from, luck), clampi(mini(level + randi_range(-1, 1), ahead(stats)), 1, Stats.MAX_LEVEL))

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

static func rarity(from: String, luck := 0.0) -> int:
	var finds: Array = FINDS[from]
	var more := clampf(1.0 + luck, 0.0, LUCKIEST)
	var roll := randf()
	for i in [3, 2, 1]:
		roll -= finds[i - 1] * (more if i > 1 else 1.0)
		if roll < 0.0:
			return i
	return 0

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
## the enemy is (see Champion) both count. `boss`: "boss" or "great" for the one at the end of a mission.
static func from_enemy(kind: Dictionary, level: int, stats: Dictionary, mark := 0, boss := "") -> Dictionary:
	var gold_find: float = stats.gold_find
	var often: Dictionary = GameData.combat().drops
	var luck := Modifiers.value("luck", 0.0) + Champion.of(mark, "luck", 0.0)
	var drop := {"gold": roundi(randi_range(int(kind.gold[0]), int(kind.gold[1])) * (1.0 + gold_find) * worth(level, stats) * Modifiers.value("gold") * Weather.value("gold") * Champion.of(mark, "gold")),
		"xp": int(kind.xp * growth(level, stats) * Modifiers.value("xp") * Weather.value("xp") * Champion.of(mark, "xp")), "items": [], "consumables": []}
	for i in mini(int(kind.get("sure_items", 0)), int(often.boss_items)) + int(Champion.of(mark, "sure", 0.0)):
		drop.items.append(item(level, boss if boss != "" else "chest", stats, luck))
	if randf() < kind.get("item_chance", 0.0) * often.enemy * (1.0 + stats.get("luck", 0.0)) * Modifiers.value("items"):
		drop.items.append(item(level, "foe", stats, luck))
	if randf() < kind.get("consumable_chance", 0.0):
		drop.consumables.append(consumable())
	if boss != "":
		drop.boss = true
		drop.springs = int(boss == "great" and randf() < SPRINGS)
	return drop

## `sure`: the big ones and those you paid for always hold an item.
static func from_chest(level: int, stats: Dictionary, extra_luck := 0.0, sure := false) -> Dictionary:
	var gold_find: float = stats.gold_find
	var drop := {"gold": roundi(randi_range(25, 45) * (1.0 + gold_find) * worth(level, stats) * Modifiers.value("gold") * Modifiers.value("gold_chest")),
		"xp": roundi(10 * Modifiers.value("xp")), "items": [], "consumables": [consumable()]}
	var found := 1 if sure or randf() < GameData.combat().drops.chest * (1.0 + stats.get("luck", 0.0)) else 0
	for i in found + int(Modifiers.value("chest_items", 0.0)):
		drop.items.append(item(level, "chest", stats, extra_luck + Modifiers.value("chest_luck", 0.0)))
	return drop
