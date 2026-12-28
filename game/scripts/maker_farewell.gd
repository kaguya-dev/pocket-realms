class_name MakerFarewell
## The only place that still knows the Music Maker, a class the game had until 0.7. A toy that was one keeps its
## level, things, gold and looks, gets all its points and paths back, and is asked for a new class at the next start.
## What it had done as a musician stays in "feats_old", a memory for the collector's book.

const GONE := "maker"
## The feats every class has go on counting.
const SHARED := ["worlds", "grown", "spotless", "bots:grown", "bots:worlds", "bots:spotless"]
const FEATS := {"nurse": ["Give friends 8000 shield", 8000], "encore": ["Use 80 ultimates", 80], "band": ["Make 30 team combos", 30]}

## Called once by Profile._upgrade, for a save of version 4.
static func turn(save: Dictionary) -> void:
	for hero in save.characters if save.get("characters") is Array else []:
		if hero is Dictionary and hero.get("specs") is Dictionary and hero.specs.get("10") is String and hero.specs["10"] == "engineer":
			hero.specs["10"] = "gadgeteer"      # a path of the Spark Tinker gave its name to the new class
		if not hero is Dictionary or not hero.get("class") is String or hero["class"] != GONE:
			continue
		hero["class"] = ""
		hero.was_maker = true
		var feats: Dictionary = hero.feats if hero.get("feats") is Dictionary else {}
		hero.feats_old = feats.duplicate(true)
		for id in feats.keys():
			if not id in SHARED:
				feats.erase(id)
		hero.feats = feats
		hero.specs = {}
		for one in hero.builds if hero.get("builds") is Array else []:
			if one is Dictionary:
				one.merge({"talents": {}, "firm": {}, "ult": ""}, true)

## Whether this toy has something to remember.
static func remembers(hero: Dictionary) -> bool: return hero.get("was_maker") is bool and hero.was_maker and hero.get("feats_old") is Dictionary

## [[what, how far, goal], ...]
static func memories(hero: Dictionary) -> Array:
	return FEATS.keys().map(func(id): return [FEATS[id][0], minf(Loadout._int(hero.feats_old.get(id), 0, 1 << 30), FEATS[id][1]), FEATS[id][1]])
