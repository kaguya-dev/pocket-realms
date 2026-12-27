class_name GameData
## Loads the JSON files in res://data. New content should be new data, not new code.

const SLOT_COLORS: Array[Color] = [Color("4fc3f7"), Color("ff8a65"), Color("aed581"), Color("ce93d8"), Color("ffd740"), Color("f277b0")]
const DIFFICULTIES := ["Cosy", "Lively", "Tricky", "Fierce", "Overwound"]
const WORLDS: Array[String] = ["forest", "haunted", "future", "frozen", "desert", "table", "library"]     # snow globes to choose from
const BELT := ["oil_can", "firecracker", "candy", "spare_key"]   # consumables on keys 1-4

## How much harder a mission gets with 1 to 6 friends. Health and crowd together ask about the same work
## of everyone, however many play; a boss is one body that everybody hits at once.
const PARTY := {
	"health": [1.0, 1.45, 1.85, 2.2, 2.5, 2.8],       # of normal enemies
	"boss": [1.0, 1.75, 2.5, 3.2, 3.9, 4.6],          # health of bosses
	"crowd": [1.0, 1.3, 1.6, 1.85, 2.05, 2.25],       # enemies in a wave
	"damage": [1.0, 1.05, 1.1, 1.15, 1.2, 1.25]}

## A bot counts as a part of a player (data/bots.json).
static func for_party(what: String, players: int, bots := 0) -> float:
	var steps: Array = PARTY[what]
	var many := clampf(players + bots * float(_load("bots.json").counts[what]), 1.0, steps.size())
	return lerpf(steps[floori(many) - 1], steps[ceili(many) - 1], fmod(many, 1.0))

## Enemy level. Every world has a strength of its own ("tier"), enemies follow the party's average level, at a
## slower pace on the gentle difficulties, and a harder one adds to that. See Balance.
static func enemy_level(world_id: String, difficulty: int, party_level: float) -> int:
	var floor_level := 1.0 + 3.0 * float(world(world_id).tier)
	return clampi(roundi(floor_level + Balance.FOLLOW[difficulty] * maxf(party_level - floor_level, 0.0) + Balance.ABOVE[difficulty]), 1, 55)

## "phys" or "magic": what a weapon deals.
static func damage_type(item: Dictionary) -> String:
	return "magic" if not item.is_empty() and items()[item.id].get("moves", "") == "wand" else "phys"

## The class an ultimate belongs to, or "".
static func ult_class(id: String) -> String:
	for cls in classes():
		if classes()[cls].ultimates.has(id):
			return cls
	return ""

static func ultimate(id: String) -> Dictionary: return classes()[ult_class(id)].ultimates[id]

static var _cache := {}

static func _load(file: String) -> Variant:
	if not _cache.has(file):
		_cache[file] = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))
	return _cache[file]

static func heroes() -> Array: return _load("heroes.json")
## Every world's enemies together. The order is the same on every PC; snapshots rely on it.
static func enemies() -> Dictionary:
	if not _cache.has("foes"):
		var all: Dictionary = _load("enemies.json").duplicate()
		for id in WORLDS:
			all.merge(world(id).foes)
		_add_variants(all)
		_cache.foes = all
	return _cache.foes

## Other shapes of the bosses. Each one in bosses.json only says how it differs from the boss it comes "of".
static func _add_variants(all: Dictionary) -> void:
	for id: String in variants():
		var info: Dictionary = all[variants()[id].of].duplicate(true)
		info.merge(variants()[id], true)
		all[id] = info

static func variants() -> Dictionary: return _load("bosses.json")

## Everyone who can wait at the end of this world, the original boss first.
static func bosses(world_id: String) -> Array:
	var first: String = world(world_id).boss
	return [first] + variants().keys().filter(func(id): return variants()[id].of == first)

## The first time it is always the original; once the host has beaten a world, the seed picks.
static func pick_boss(world_id: String, the_seed: int, beaten: bool) -> String:
	var all := bosses(world_id)
	return all[the_seed % all.size()] if beaten else all[0]

## Checks a boss that came over the network.
static func known_boss(world_id: String, id: Variant) -> String:
	return id if id is String and id in bosses(world_id) else bosses(world_id)[0]

## One of WORLDS: names, colours, rooms, enemies and scripts.
static func world(id: String) -> Dictionary: return _load("worlds/%s.json" % (id if id in WORLDS else WORLDS[0]))
## The places and roads of the map in the lobby, see MapRoads.
static func map() -> Dictionary: return _load("map.json")
## The road through the worlds, see Progress.
static func progress() -> Dictionary: return _load("progress.json")
static func combat() -> Dictionary: return _load("combat.json")
static func item_rules() -> Dictionary: return _load("items.json")
static func items() -> Dictionary: return item_rules().items
static func rarity(index: int) -> Dictionary: return item_rules().rarities[clampi(index, 0, 3)]
static func abilities() -> Dictionary: return _load("abilities.json")
static func consumables() -> Dictionary: return _load("consumables.json")
static func classes() -> Dictionary: return _load("classes.json")
## The colour with this id in a palette of looks.json ("skin", "hair", "cloth", "key").
static func look_color(palette: String, id: String) -> Color:
	for entry in looks().colors[palette]:
		if entry[0] == id and entry[2] != "":
			return Color(entry[2])
	return Color.WHITE

## What can be chosen for a toy. The body sizes come from body.json, by the names saves know them by.
static func looks() -> Dictionary:
	var all: Dictionary = _load("looks.json")
	if not all.parts.has("height"):
		for part in body():
			all.parts[part] = body()[part].steps.map(func(s): return [s.id, s.name])
	return all

## Height, weight and head: five steps each, with their size and what they change. See LookBody.
static func body() -> Dictionary: return _load("body.json")
static func helpers() -> Dictionary: return _load("helpers.json")
static func goals() -> Dictionary: return _load("goals.json")
static func book() -> Dictionary: return _load("book.json")
static func eggs() -> Dictionary: return _load("eggs.json")
