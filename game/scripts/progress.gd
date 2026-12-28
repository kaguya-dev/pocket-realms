class_name Progress
extends RefCounted
## The road through the worlds: which are open, what a win brings, medals and secrets, and what the next mission is
## like. It reads and writes the account of the profile and keeps nothing of its own.
##
## data/progress.json holds the road: the order of the worlds, their levels, the gears they ask for, their four bosses
## from the first to the great one, the fights of each difficulty, and how each boss is trimmed (see trim() and great()).

var profile: Node

func _init(of: Node) -> void: profile = of

# --- The next mission ---

## Host only: everything the party has to know about a mission before it starts. `rule` is a checked house rule.
## level: of its common foes, the boss is one above. rung: which of the world's four bosses, from 0. lift: the level that
## weaker friends are lifted to, 0 for nobody. hardcore and resume (what a mission goes on from) travel along, but
## nothing asks for them yet. `strongest`: the highest level in the party. `wish`: the boss the host has chosen.
func plan_mission(difficulty: int, world_id: String, rule: String, party_level: float, strongest := 0, wish := "") -> Dictionary:
	var out := {"seed": randi() % 100000, "difficulty": clampi(difficulty, 0, GameData.DIFFICULTIES.size() - 1),
		"world": Autopilot.world_id if Autopilot.world_id != "" else world_id if may_enter(world_id) else "forest", "modifier": rule, "run": randi_range(1, 1 << 30),
		"hardcore": false, "rung": 0, "fights": fights_for(difficulty), "resume": ""}
	out.boss = boss_for(out.world, wish, out.seed)
	if Autopilot.boss_id != "":
		out.boss = GameData.known_boss(out.world, Autopilot.boss_id)
	out.rung = rung_of(out.world, out.boss)
	out.level = foe_level(out.world, out.rung, out.difficulty, party_level)
	out.lift = lift_to(out.world, maxi(strongest, floori(party_level)))
	return out

## Only the host needs a world unlocked. Test players may go anywhere.
func may_enter(world_id: String) -> bool:
	return world_id in GameData.WORLDS and (is_unlocked(world_id) or profile._path == "")

# --- The ladder of bosses ---

## A world's four bosses come in their order, and the great one waits until the other three are beaten. A beaten boss
## can be chosen again. This is the first one this account has not beaten, or "" when all four are.
func next_boss(world_id: String) -> String:
	for id: String in rungs(world_id):
		if not has_beaten(id):
			return id
	return ""

func has_beaten(boss: String) -> bool: return beat_in(profile.account, boss)

## Whether the host may choose this boss: a beaten one, or whose turn it is.
func may_fight(world_id: String, boss: String) -> bool:
	return boss in rungs(world_id) and (has_beaten(boss) or boss == next_boss(world_id))

## Who can be chosen here, from the first rung up.
func choices(world_id: String) -> Array: return rungs(world_id).filter(func(b): return may_fight(world_id, b))

## Who waits at the end: the host's wish, else whose turn it is. Where all four are beaten, any of them, by the seed;
## only an account that missed the story of this world meets the great one first.
func boss_for(world_id: String, wish: String, the_seed: int) -> String:
	if may_fight(world_id, wish):
		return wish
	if next_boss(world_id) != "":
		return next_boss(world_id)
	return rungs(world_id)[3] if Story.needs_main_boss(world_id) else GameData.pick_boss(world_id, the_seed)

# --- Which worlds are open ---

## What opens a world: "bosses", or "" for the first one, which is always open.
static func lock(world_id: String) -> String: return "bosses" if order().find(world_id) > 0 else ""

## Has this world done its part to open the next one?
func is_done(world_id: String) -> bool: return has_beaten(great_of(world_id))

## The world that opens this one: the one before it on the road.
static func openers(world_id: String) -> Array:
	var at := order().find(world_id)
	return order().slice(at - 1, at) if at > 0 else []

## The gears a world asks for besides: gears_needed().
func has_gears(world_id: String) -> bool: return gears() >= gears_needed(world_id)

func is_unlocked(world_id: String) -> bool: return open_in(profile.account, world_id)

# --- Gears ---

## Seven in every world: one for each of its four bosses, one for its secret room, one for a win on Tricky or harder and
## one for a win on Fierce or harder. They are never saved, only counted from what the account did: a mistake in here is
## mended for everybody by mending it here. These work on any account, see OldSaves.
const WINS := {"tricky": 3, "fierce": 4}      ## account.beaten counts difficulties from 1

static func gears_of(world_id: String) -> Array: return rungs(world_id) + ["secret", "tricky", "fierce"]

static func gear_in(account: Dictionary, world_id: String, gear: String) -> bool:
	if gear == "secret":
		return world_id in account.secrets
	return int(account.beaten.get(world_id, 0)) >= WINS[gear] if WINS.has(gear) else beat_in(account, gear)

## A world that was won before there was a ladder ("crowned") counts as its great boss beaten.
static func beat_in(account: Dictionary, boss: String) -> bool:
	return int(account.medals.get(boss, 0)) > 0 or account.crowned.any(func(w): return w in order() and great_of(w) == boss)

static func gears_in(account: Dictionary, world_id: String) -> int:
	return gears_of(world_id).filter(func(g): return gear_in(account, world_id, g)).size()

static func all_gears_in(account: Dictionary) -> int:
	return order().reduce(func(sum, w): return sum + gears_in(account, w), 0)

## The first world, whatever was won before the road was laid ("kept_open"), and what the great boss before it and enough gears open.
static func open_in(account: Dictionary, world_id: String) -> bool:
	return lock(world_id) == "" or world_id in account.kept_open or all_gears_in(account) >= gears_needed(world_id) and openers(world_id).all(func(w): return beat_in(account, great_of(w)))

func has_gear(world_id: String, gear: String) -> bool: return gear_in(profile.account, world_id, gear)

## All of them, or those of one world.
func gears(world_id := "") -> int: return gears_in(profile.account, world_id) if world_id else all_gears_in(profile.account)

## Where the road goes on: {world, gear}, or {} when nothing is left. First the great boss of an open world, then the
## gears that the next one still asks for: bosses before secrets, and those before hard wins.
func next_goal() -> Dictionary:
	var open := order().filter(is_unlocked)
	for world_id: String in open:
		if not is_done(world_id):
			return {"world": world_id, "gear": next_boss(world_id)}
	for kinds in [[0, 4], [4, 5], [5, 6], [6, 7]]:
		for world_id: String in open:
			for gear: String in gears_of(world_id).slice(kinds[0], kinds[1]):
				if not has_gear(world_id, gear):
					return {"world": world_id, "gear": gear}
	return {}

func _shut_worlds() -> Array: return GameData.WORLDS.filter(func(w): return not is_unlocked(w))

func _note_opened(shut: Array) -> void: profile.run.opened += shut.filter(is_unlocked)

## Called on every PC when a mission is won. The first win of each world and difficulty pays gems,
## and so does the first win against each variant of a boss.
func won(world_id: String, difficulty: int, boss := "") -> void:
	var shut := _shut_worlds()
	profile.data.wins += 1
	profile.data.best = maxi(profile.data.best, difficulty + 1)
	profile.account.trades = profile.TRADES
	if is_great(world_id, boss) and int(profile.account.medals.get(boss, 0)) == 0:
		profile.gain_spring()
	var before := int(profile.account.beaten.get(world_id, 0))
	for step in range(before, difficulty + 1):
		profile.add_gems(3 + step)
	profile.account.beaten[world_id] = maxi(before, difficulty + 1)
	if GameData.variants().has(boss) and not boss in profile.account.bosses:
		profile.account.bosses.append(boss)
		profile.add_gems(1)
	medal(boss if boss != "" else GameData.world(world_id).boss, difficulty)
	_meet_pet(world_id, difficulty)
	_note_opened(shut)

## Now and then the pet of a world follows you home. The harder the mission, the likelier.
func _meet_pet(world_id: String, difficulty: int) -> void:
	for entry in GameData.looks().parts.pet:
		if entry.size() > 2 and entry[2].get("world", "") == world_id and not entry[0] in profile.account.pets and randf() < 0.10 + 0.05 * difficulty:
			profile.account.pets.append(entry[0])
			profile.run.pet = entry[0]

## The trophy shelf: the highest difficulty (1 to 5) this boss was beaten on.
## "bots:" and its name remembers that bots took part, until people do as well without any.
func medal(boss: String, difficulty: int) -> void:
	var best := int(profile.account.medals.get(boss, 0))
	if difficulty + 1 > best and Bots.took_part():
		profile.account.medals["bots:" + boss] = 1
	elif difficulty + 1 >= best and not Bots.took_part():
		profile.account.medals.erase("bots:" + boss)
	profile.account.medals[boss] = maxi(best, difficulty + 1)

func found_secret(world_id: String) -> void:
	if not world_id in profile.account.secrets:
		var shut := _shut_worlds()
		profile.account.secrets.append(world_id)
		profile.add_gems(2)
		_note_opened(shut)

# --- Levels and fights: data/progress.json ---

## The level of a mission's common foes. They belong to the world; on the two hardest difficulties they follow a party
## that has outgrown it. Its boss is always one level above them.
static func foe_level(world_id: String, rung: int, difficulty: int, party_level: float) -> int:
	var own := rung_level(world_id, rung)
	var party := roundi(party_level)
	return clampi(maxi(own, party) if Balance.FOLLOWS[difficulty] and party > band(world_id).y else own, 1, 55)

## From the lowest foe to the boss, as far as the lobby can know. A guest doesn't know whose turn it is for the host.
func level_span(world_id: String, difficulty: int, party_level: float, wish := "") -> Vector2i:
	var waits := boss_for(world_id, wish, 0) if Net.is_host() and (next_boss(world_id) != "" or may_fight(world_id, wish)) else ""
	var first := rung_of(world_id, waits) if waits else 0
	return Vector2i(foe_level(world_id, first, difficulty, party_level), foe_level(world_id, first if waits else 3, difficulty, party_level) + 1)

## Experience from a world this toy has outgrown.
func still_worth(xp: int) -> int:
	return roundi(xp * Balance.fading(profile.data.level, band(Net.mission.world).y, int(Net.mission.difficulty))) if Net.phase == "mission" else xp

static func rung_of(world_id: String, boss: String) -> int: return maxi(rungs(world_id).find(boss), 0)

## Friends below a world's levels are lifted to just under its first one, for this mission only, but never past the
## strongest of the party: alone, or all of them too young, nobody is lifted.
static func lift_to(world_id: String, strongest: int) -> int: return mini(band(world_id).x - 1, strongest)

# --- The road: data/progress.json ---

## The worlds in the order they are travelled.
static func order() -> Array: return _road().worlds.map(func(w): return w.id)

## The first and the last level of a world: its first boss waits near the start, its great boss at the top.
static func band(world_id: String) -> Vector2i:
	var levels: Array = _entry(world_id).levels
	return Vector2i(int(levels[0]), int(levels[1]))

## The level of a world's foes, or of the boss, on one of its four rungs (0 to 3).
static func rung_level(world_id: String, rung: int, boss := false) -> int:
	return band(world_id).x + clampi(rung, 0, 3) + int(boss)

## Gears that open a world, together with the great boss of the one before it. See open_in().
static func gears_needed(world_id: String) -> int: return int(_entry(world_id).gears)

## The four bosses of a world from the first to the last, who is the great one.
static func rungs(world_id: String) -> Array: return _entry(world_id).bosses

static func great_of(world_id: String) -> String: return rungs(world_id)[3]

## The last boss of a world.
static func is_great(world_id: String, boss: String) -> bool: return great_of(world_id) == boss

static func fights_for(difficulty: int) -> int: return int(_road().fights[clampi(difficulty, 0, _road().fights.size() - 1)])

## Is this the great boss of any world?
static func is_a_great_one(boss: String) -> bool: return _road().worlds.any(func(w): return w.bosses[3] == boss)

## What all great bosses share: "marks" (the parts of its health where a phase ends), "floor" (how far from the middle
## it fights, 14 for others) and "island" (the radius of its island, 17.5 for others). See BossFinale.
static func great() -> Dictionary: return _road().great

## Multiplies a boss's health and damage: {hp, damage}. For the ladder to rise; measured with tools/sim/ladder.
static func trim(boss: String) -> Dictionary: return _road().trim.get(boss, {})

static func _road() -> Dictionary: return GameData.progress()

static func _entry(world_id: String) -> Dictionary:
	for entry in _road().worlds:
		if entry.id == world_id:
			return entry
	return _road().worlds[0]
