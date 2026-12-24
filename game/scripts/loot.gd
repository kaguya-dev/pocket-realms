class_name Loot
## Rolls drops. Everyone gets their own, so nobody fights over them.

static func item(level: int, luck := 0.0) -> Dictionary:
	var ids: Array = GameData.items().keys()
	return make(ids.pick_random(), _rarity(luck), clampi(level + randi_range(-1, 1), 1, 30))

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

static func _rarity(luck: float) -> int:
	var roll := randf() * (1.0 + luck)
	return 3 if roll > 0.97 else 2 if roll > 0.85 else 1 if roll > 0.52 else 0

static func consumable() -> String:
	var roll := randf()
	# Spare Keys only work when playing alone.
	return "oil_can" if roll < 0.45 else "firecracker" if roll < 0.72 else "candy" if roll < 0.95 or Net.players.size() > 1 else "spare_key"

## Drop for one player from one defeated enemy: {gold, xp, items, consumables}. The house rule and what
## the enemy is (see Champion) both count.
static func from_enemy(kind: Dictionary, level: int, gold_find: float, mark := 0) -> Dictionary:
	var luck := Modifiers.value("luck", 0.0) + Champion.of(mark, "luck", 0.0)
	var drop := {"gold": roundi(randi_range(int(kind.gold[0]), int(kind.gold[1])) * (1.0 + gold_find) * (1.0 + 0.2 * (level - 1)) * Modifiers.value("gold") * Champion.of(mark, "gold")),
		"xp": int(kind.xp * (1.0 + 0.15 * (level - 1)) * Modifiers.value("xp") * Champion.of(mark, "xp")), "items": [], "consumables": []}
	for i in int(kind.get("sure_items", 0)) + int(Champion.of(mark, "sure", 0.0)):
		drop.items.append(item(level, 0.35 + luck))
	if randf() < kind.get("item_chance", 0.0) * Modifiers.value("items"):
		drop.items.append(item(level, luck))
	if randf() < kind.get("consumable_chance", 0.0):
		drop.consumables.append(consumable())
	return drop

static func from_chest(level: int, gold_find: float, extra_luck := 0.0) -> Dictionary:
	var drop := {"gold": roundi(randi_range(25, 45) * (1.0 + gold_find) * (1.0 + 0.2 * (level - 1)) * Modifiers.value("gold") * Modifiers.value("gold_chest")),
		"xp": roundi(10 * Modifiers.value("xp")), "items": [], "consumables": [consumable()]}
	for i in 1 + int(Modifiers.value("chest_items", 0.0)):
		drop.items.append(item(level, maxf(0.15 + extra_luck + Modifiers.value("chest_luck", 0.0), 0.0)))
	return drop
