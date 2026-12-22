class_name GameData
## Loads the JSON files in res://data. New content should be new data, not new code.

const SLOT_COLORS: Array[Color] = [Color("4fc3f7"), Color("ff8a65"), Color("aed581"), Color("ce93d8")]
const DIFFICULTIES := ["Cosy", "Lively", "Tricky", "Fierce", "Overwound"]
const BELT := ["oil_can", "firecracker", "candy", "spare_key"]   # consumables on keys 1-4

static var _cache := {}

static func _load(file: String) -> Variant:
	if not _cache.has(file):
		_cache[file] = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))
	return _cache[file]

static func heroes() -> Array: return _load("heroes.json")
static func enemies() -> Dictionary: return _load("enemies.json")
static func combat() -> Dictionary: return _load("combat.json")
static func item_rules() -> Dictionary: return _load("items.json")
static func items() -> Dictionary: return item_rules().items
static func rarity(index: int) -> Dictionary: return item_rules().rarities[clampi(index, 0, 3)]
static func abilities() -> Dictionary: return _load("abilities.json")
static func consumables() -> Dictionary: return _load("consumables.json")
static func looks() -> Dictionary: return _load("looks.json")
