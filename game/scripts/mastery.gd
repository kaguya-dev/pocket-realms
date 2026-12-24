class_name Mastery
## Golden Toys: every class has a hard list of feats (data/feats.json). A hero who has done them all
## turns gold. Progress is kept per hero, in hero.feats, as {feat id: how far}.

static func list(cls: String) -> Array:
	var all: Dictionary = GameData._load("feats.json")
	return all.get(cls, []) + all.all

static func progress(hero: Dictionary, feat: Dictionary) -> float:
	match feat.how:
		"level": return minf(hero.level, feat.goal)
		"worlds": return minf(hero.feats.get("worlds", []).size(), feat.goal)
	return minf(hero.feats.get(feat.id, 0.0), feat.goal)

static func done(hero: Dictionary, feat: Dictionary) -> bool: return progress(hero, feat) >= feat.goal

static func is_golden(hero: Dictionary) -> bool:
	return GameData.classes().has(hero["class"]) and list(hero["class"]).all(func(f): return done(hero, f))

## What this player did in a mission that just ended. Returns the feats that got finished by it.
static func note(hero: Dictionary, counts: Dictionary, won: bool, world_id: String, difficulty: int) -> Array:
	var hardest: int = GameData.DIFFICULTIES.size() - 1
	var before := list(hero["class"]).filter(func(f): return done(hero, f))
	if won and difficulty >= hardest:
		var worlds: Array = hero.feats.get("worlds", [])
		if not world_id in worlds:
			worlds.append(world_id)
		hero.feats.worlds = worlds
	for feat in list(hero["class"]):
		var had: float = hero.feats.get(feat.id, 0.0) if feat.how in ["total", "once", "win"] else 0.0
		match feat.how:
			"total": hero.feats[feat.id] = minf(had + counts.get(feat.key, 0.0), feat.goal)
			"once": hero.feats[feat.id] = minf(maxf(had, counts.get(feat.key, 0.0)), feat.goal)
			"win":
				var fine: bool = won and difficulty >= (hardest if feat.get("hard", false) else int(feat.get("difficulty", 0)))
				if feat.has("never"):
					fine = fine and counts.get(feat.never, 0.0) == 0.0
				if feat.has("under"):
					fine = fine and counts.get(feat.under[0], 0.0) < feat.under[1]
				hero.feats[feat.id] = 1.0 if fine or had >= 1.0 else 0.0
	return list(hero["class"]).filter(func(f): return done(hero, f) and not f in before)

## Only known feats with sensible numbers, for saves.
static func clean(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for id in raw:
			if id == "worlds" and raw.worlds is Array:
				out.worlds = raw.worlds.filter(func(w): return w is String and w in GameData.WORLDS)
			elif (raw[id] is float or raw[id] is int) and is_finite(raw[id]):
				out[id] = maxf(raw[id], 0.0)
	return out
