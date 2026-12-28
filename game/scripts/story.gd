class_name Story
## Act one as data: what is said, by whom, and how far this account has come. The words are in
## data/story.json; the pictures in story_film.gd (snow globes) and story_shop.gd (the toy shop).
## Progress is Profile.account.scenes. A piece of the Great Key is yours once "after_<world>" is in it.
## Pages: "opening", "before_<world>", "after_<world>", "duel", "duel_after", "cliffhanger".

const RIVAL := "Snatchet"
const DUEL_AT := 3             ## pieces the host owns when Snatchet wants his duel
const MET := "snatchet"        ## also in the list of scenes: he has introduced himself

## Dev scenes play the story with a throwaway save, too; other tests are left alone.
static var forced := false

static func data() -> Dictionary: return GameData._load("story.json")

## The entries of worlds this version of the game has.
static func worlds() -> Array:
	var out: Array = data().worlds.filter(func(w): return w.world in GameData.WORLDS)
	out.sort_custom(func(a, b): return GameData.WORLDS.find(a.world) < GameData.WORLDS.find(b.world))
	return out

static func of(world_id: String) -> Dictionary:
	for entry in worlds():
		if entry.world == world_id:
			return entry
	return {}

## Worlds with a piece of the Great Key, in order.
static func key_worlds() -> Array: return worlds().filter(func(w): return w.key).map(func(w): return w.world)

static func seen(id: String) -> bool: return id in Profile.account.scenes

static func has_piece(world_id: String) -> bool: return seen("after_" + world_id)

static func pieces() -> int: return key_worlds().filter(has_piece).size()

## Saves that are thrown away belong to tests, which have no time for stories.
static func is_told() -> bool: return forced or Profile._path != ""

## What this PC shows: "full", "short" or "off".
static func mode() -> String: return Cinema.wanted() if is_told() else "off"

## Somebody new plays the beginning instead of watching it, see Prologue.
static func opening_due() -> bool: return is_told() and not seen("opening") and not prologue_due()

static func prologue_due() -> bool: return is_told() and mode() != "off" and not seen("prologue") and is_new()

## Whoever already knows the game is asked once, and finds it in the book all the same.
static func prologue_offer_due() -> bool: return is_told() and mode() != "off" and not seen("prologue") and not seen("prologue_offer") and not is_new()

## No toy of this account has come home from anywhere yet.
static func is_new() -> bool:
	return Profile.account.medals.is_empty() and Profile.characters().all(func(hero): return hero == null or int(hero.get("level", 1)) <= 1 and int(hero.get("wins", 0)) == 0)

static func cliffhanger_due() -> bool: return is_told() and pieces() == key_worlds().size() and not seen("cliffhanger")

static func duel_due() -> bool: return is_told() and pieces() >= DUEL_AT and not seen("duel_after")

## The original boss waits until the story of this world was told, even for somebody who beat it long ago.
static func needs_main_boss(world_id: String) -> bool: return is_told() and not of(world_id).is_empty() and not has_piece(world_id)

## {title, lines} of a page, or {}.
static func page(id: String) -> Dictionary:
	if id in ["opening", "cliffhanger", "prologue"]:
		return data()[id]
	if id in ["duel", "duel_after"]:
		return data().duel["before" if id == "duel" else "after"]
	var world := of(id.get_slice("_", 1))
	return world.get(id.get_slice("_", 0), {}) if id.get_slice("_", 0) in ["before", "after"] else {}

static func pages() -> Array:
	var out := ["opening"]
	for entry in worlds():
		out.append_array(["before_" + entry.world, "after_" + entry.world])
	return out + ["duel", "duel_after", "cliffhanger"]

## The lines that are left with this setting.
static func lines(id: String, how := "full") -> Array:
	return page(id).lines.filter(func(line): return how == "full" or line[2].begins_with("*"))

## Long enough to read aloud, in the language that is shown.
static func seconds(text: String) -> float:
	return 2.4 if text == "" else clampf(1.35 + TranslationServer.translate(text).length() * 0.043, 2.2, 5.0)

static func name_of(who: String, world_id: String) -> String:
	return GameData.enemies()[GameData.world(world_id).boss].name if who == "boss" else who

# --- Snatchet and Tic between the scenes ---------------------------------------------------------------

static var _bags := {}         ## kind -> lines not said yet

static func rival_line(kind: String) -> String:
	if kind == "taunt" and seen("cliffhanger"):
		kind = "wary"
	elif kind == "taunt" and seen("duel_after"):
		kind = "friend"
	if not _bags.has(kind) or _bags[kind].is_empty():
		_bags[kind] = data().rival[kind].duplicate()
		_bags[kind].shuffle()
	return _bags[kind].pop_back()

## What Tic may say on top of her usual lines, by how far the story is.
static func tic_lines(kind: String) -> Array:
	var out := []
	var more: Dictionary = data().tic.get(kind, {})
	for step in more:
		if seen("opening") if step == "0" else seen("duel_after") if step == "duel" else seen("cliffhanger") if step == "act" else seen("before_library") if step == "library" else seen("before_circus") if step == "circus" else pieces() >= int(step):
			out.append_array(more[step])
	return out
