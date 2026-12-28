class_name OldSaves
## What the road of 0.8.0 makes of a save from before it. Nothing that was earned is lost: worlds that were won stay open
## for good and count as their great boss beaten, medals from before there was a shelf are written down, and a world that was open but never won and shuts now
## pays gems. The gears need nothing: Progress counts them from the rest.

const PAID := 15               ## gems for every world that shuts again
## What opened a world before: nothing, or these worlds won ("beaten") or their secrets found ("secrets").
const WAS := {"forest": [], "haunted": [], "future": [], "frozen": ["beaten", ["forest", "haunted", "future"]], "desert": ["secrets", ["forest", "haunted", "future"]],
	"table": ["beaten", ["frozen", "desert"]], "library": ["beaten", ["table"]]}
const FIRST := {"desert": "d_knight"}      ## who was the main boss then, where it is somebody else now
const PARTS := {"hat": "pioneer", "cape": "pioneer", "key_color": "pioneer"}      ## the Pioneer set

## Everybody who plays before 1.0 is a pioneer, and stays one.
static func is_early() -> bool: return str(ProjectSettings.get_setting("application/config/version")).begins_with("0.")

## A whole save, as it lay in the file. The same save always becomes the same.
static func to_road(old: Dictionary) -> Dictionary:
	var out := old.duplicate(true)
	var beaten := _counts(old.get("beaten"))
	var medals := _counts(old.get("medals"))
	var secrets := _names(old.get("secrets"))
	var won := beaten.keys()
	for boss: String in _names(old.get("bosses")):
		medals[boss] = maxi(medals.get(boss, 0), 1)
	for world_id: String in won:      # nobody else was ever beaten there
		if world_id in Progress.order() and not Progress.rungs(world_id).any(func(b): return medals.has(b)):
			medals[FIRST.get(world_id, Progress.great_of(world_id))] = beaten[world_id]
		if world_id in Progress.order():
			var great := Progress.great_of(world_id)
			medals[great] = maxi(medals.get(great, 0), beaten[world_id])
	var was_open := WAS.keys().filter(func(w): return w in won or WAS[w].is_empty() or WAS[w][1].all(func(by): return by in (won if WAS[w][0] == "beaten" else secrets)))
	var now := {"beaten": beaten, "medals": medals, "secrets": secrets, "kept_open": won}
	var shut := was_open.filter(func(w): return not Progress.open_in(now, w))
	out.beaten = beaten
	out.medals = medals
	out.kept_open = won
	out.looks_seen = was_open
	out.gems = Loadout._int(old.get("gems"), 0, 1 << 30) + PAID * shut.size()
	out.pioneer = {"since": "before the road", "shut": shut, "gems": PAID * shut.size(), "told": false}
	var scenes := _names(old.get("scenes"))
	for world_id: String in won:      # their cloth fell long ago
		if not "map_" + world_id in scenes:
			scenes.append("map_" + world_id)
	out.scenes = scenes
	return out

static func _names(from: Variant) -> Array: return from.filter(func(x): return x is String) if from is Array else []

static func _counts(from: Variant) -> Dictionary:
	var out := {}
	for key in from if from is Dictionary else {}:
		var many := Loadout._int(from[key], 0, 99999)
		if many > 0:
			out[key] = many
	return out
