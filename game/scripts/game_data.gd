class_name GameData
## Loads the JSON files in res://data. New content should be new data, not new code.

static var _cache := {}

static func _load(file: String) -> Variant:
	if not _cache.has(file):
		_cache[file] = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + file))
	return _cache[file]

static func heroes() -> Array: return _load("heroes.json")
static func enemies() -> Dictionary: return _load("enemies.json")
static func combat() -> Dictionary: return _load("combat.json")

const SLOT_COLORS: Array[Color] = [Color("4fc3f7"), Color("ff8a65"), Color("aed581"), Color("ce93d8")]
