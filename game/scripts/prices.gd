class_name Prices
## What things cost, in coins unless it says gems. Paying is up to Profile. What the shop's own offers cost is in
## Offers, what things from the belt cost at level 1 in data/consumables.json, what selling brings in Stats.sell_value().

## Everything follows the toy's level as the coins it finds do (Loot.worth), so a mission buys as much late as early.

const POCKETS := [250, 600, 1200, 2000]
const BUILDS := [600, 1200, 2000]     ## the fourth, fifth and sixth build of a toy
const GADGETS := [150, 400, 900]      ## per step; what each changes is in data/abilities.json
const FUSE := [60, 180, 500]          ## by the rarity of the two items, at their level
const RAISE := [11, 21, 36, 64]       ## per level, by rarity
const PATH := 110                     ## times 1, 2 or 3: choosing another class path later
const MISSION := 700                  ## what a mission at level 1 brings, measured with simulated players (28 Dec 2026)
const RESET := 3                      ## missions to save for before all points of a build come back

static func rise(level: int) -> float: return 1.0 + 0.2 * (maxi(level, 1) - 1)

## A price of level 1, at another level.
static func at(price: float, level: int) -> int: return maxi(roundi(price * rise(level) / 5.0) * 5, 5)

## The toy that is being played pays this.
static func now(price: float) -> int: return at(price, int(Profile.data.level))

## One thing for the belt.
static func thing(id: String, level: int) -> int: return at(float(GameData.consumables()[id].price), level)

## One mystery crate.
static func crate(level: int) -> int: return at(55, level)

## Ten at once cost as much as nine.
static func crates(many: int, level: int) -> int: return crate(level) * (many if many < 10 else many - 1)

static func fuse(a: Dictionary, b: Dictionary) -> int: return at(FUSE[a.rarity], maxi(int(a.level), int(b.level)))

## Winding an item up to a higher level.
static func raise(item: Dictionary, to: int) -> int: return at(RAISE[item.rarity] * (to - int(item.level)), to)

## Another class path, at one of Stats.SPEC_LEVELS.
static func path(step: int, level: int) -> int: return at(PATH * step / 10.0, level)

## All points of one build back.
static func reset(level: int) -> int: return at(MISSION * RESET, level)

## What a look costs in gems; 0 for the ones everybody has.
static func look(part: String, choice: String) -> int:
	return int(look_info(part, choice).get("gems", 0))

## What data/looks.json says about where a look comes from: {world, gems}, {pioneer}, or {} for the ones everybody has.
static func look_info(part: String, choice: String) -> Dictionary:
	var looks := GameData.looks()
	for entry in looks.parts[part] if looks.parts.has(part) else looks.colors.get(looks.color_slots.get(part, ""), []):
		if entry[0] == choice:
			return entry[-1] if entry[-1] is Dictionary else {}
	return {}

## Does this world bring looks of its own?
static func sells(world_id: String) -> bool:
	return GameData.looks().parts.values().any(func(list): return list.any(func(entry): return entry[-1] is Dictionary and entry[-1].get("world", "") == world_id))
