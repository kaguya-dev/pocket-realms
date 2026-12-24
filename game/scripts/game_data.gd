class_name GameData
## Loads the JSON files in res://data. New content should be new data, not new code.

const SLOT_COLORS: Array[Color] = [Color("4fc3f7"), Color("ff8a65"), Color("aed581"), Color("ce93d8"), Color("ffd740"), Color("f277b0")]
const DIFFICULTIES := ["Cosy", "Lively", "Tricky", "Fierce", "Overwound"]
const WORLDS: Array[String] = ["forest", "haunted", "future", "frozen", "desert"]     # snow globes to choose from
const BELT := ["oil_can", "firecracker", "candy", "spare_key"]   # consumables on keys 1-4

## How much harder a mission gets with 1 to 6 friends. Health and crowd together ask about the same work
## of everyone, however many play; a boss is one body that everybody hits at once.
const PARTY := {
	"health": [1.0, 1.45, 1.85, 2.2, 2.5, 2.8],       # of normal enemies
	"boss": [1.0, 1.75, 2.5, 3.2, 3.9, 4.6],          # health of bosses
	"crowd": [1.0, 1.3, 1.6, 1.85, 2.05, 2.25],       # enemies in a wave
	"damage": [1.0, 1.05, 1.1, 1.15, 1.2, 1.25]}

static func for_party(what: String, players: int) -> float:
	return PARTY[what][clampi(players, 1, PARTY[what].size()) - 1]

## Enemy level. Every world has a strength of its own ("tier"), enemies follow the party's average level
## at a slower pace, and a harder difficulty adds to that.
static func enemy_level(world_id: String, difficulty: int, party_level: float) -> int:
	var floor_level := 1.0 + 3.0 * float(world(world_id).tier)
	return clampi(roundi(floor_level + 0.6 * maxf(party_level - floor_level, 0.0) + 2.5 * difficulty), 1, 40)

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
		_cache.foes = all
	return _cache.foes

## One of WORLDS: names, colours, rooms, enemies and scripts.
static func world(id: String) -> Dictionary: return _load("worlds/%s.json" % (id if id in WORLDS else WORLDS[0]))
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

static func looks() -> Dictionary: return _load("looks.json")
static func helpers() -> Dictionary: return _load("helpers.json")
static func goals() -> Dictionary: return _load("goals.json")
