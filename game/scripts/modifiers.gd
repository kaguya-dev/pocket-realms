class_name Modifiers
## House rules: at most one per mission, picked by the host. What each one changes is in
## data/modifiers.json; everything it doesn't mention stays as it is.

static func all() -> Dictionary: return GameData._load("modifiers.json")

## The one of this mission, or "".
static func current() -> String:
	return Net.mission.get("modifier", "") if Net.phase == "mission" else ""

static func info(id: String) -> Dictionary: return all().get(id, {})

static func value(what: String, normal := 1.0) -> float:
	return float(info(current()).get(what, normal))

## Turbo: the whole mission runs faster, warnings too, so it stays the same dance.
static func pace() -> float: return value("pace")

## Leaves out part of a wave, evenly, so its mixture stays.
static func thin(kinds: Array) -> Array:
	var part := value("crowd")
	if part >= 1.0:
		return kinds
	var out := []
	for i in kinds.size():
		if floori((i + 1) * part) > floori(i * part):
			out.append(kinds[i])
	return out if out else kinds.slice(0, 1)
