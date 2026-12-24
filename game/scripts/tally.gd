class_name Tally
extends RefCounted
## Host only: counts what every player does in this mission, for the goals and the awards.

signal counted(id: int, what: String, by: float)

var _counts := {}          ## player id -> {what: how much}

func add(id: int, what: String, by := 1.0) -> void:
	if id <= 0 or by <= 0.0:
		return
	var mine: Dictionary = _counts.get_or_add(id, {})
	mine[what] = mine.get(what, 0.0) + by
	counted.emit(id, what, by)

func of(id: int, what: String) -> float: return _counts.get(id, {}).get(what, 0.0)

func all(id: int) -> Dictionary: return _counts.get(id, {})

## As a guest gets it from the host: only sensible numbers.
static func clean(raw: Dictionary) -> Dictionary:
	var out := {}
	for what in raw:
		if what is String and (raw[what] is float or raw[what] is int) and is_finite(raw[what]):
			out[what] = float(raw[what])
	return out

## For somebody who leaves and may come back under another id.
func take(id: int) -> Dictionary:
	var mine: Dictionary = _counts.get(id, {})
	_counts.erase(id)
	return mine

func put(id: int, counts: Dictionary) -> void: _counts[id] = counts
