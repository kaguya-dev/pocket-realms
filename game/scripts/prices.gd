class_name Prices
## What things cost, in coins unless it says gems. Paying is up to Profile. What the shop's own offers cost is in
## Offers, what things from the belt cost in data/consumables.json, what selling brings in Stats.sell_value().

const POCKETS := [250, 600, 1200, 2000]
const GADGETS := [150, 400, 900]      ## per step; what each changes is in data/abilities.json
const FUSE := [60, 180, 500]          ## by the rarity of the two items
const RAISE := [14, 26, 45, 80]       ## per level, by rarity; higher levels cost more, see raise()
const PATH := 300                     ## times 1, 2 or 3: choosing another class path later

## One mystery crate.
static func crate(level: int) -> int: return 40 + 15 * level

## Ten at once cost as much as nine.
static func crates(many: int, level: int) -> int: return crate(level) * (many if many < 10 else many - 1)

## Winding an item up to a higher level.
static func raise(item: Dictionary, to: int) -> int:
	return roundi(RAISE[item.rarity] * (to - int(item.level)) * (1.0 + 0.05 * to) / 5.0) * 5

## Another class path, at one of Stats.SPEC_LEVELS.
static func path(at: int) -> int:
	@warning_ignore("integer_division")
	return PATH * at / 10

## What a look costs in gems; 0 for the ones everybody has.
static func look(part: String, choice: String) -> int:
	for entry in GameData.looks().parts.get(part, []):
		if entry[0] == choice and entry.size() > 2:
			return int(entry[2].gems)
	return 0
