class_name Progress
extends RefCounted
## The road through the worlds: which are open, what a win brings, medals and secrets, and what the next mission is
## like. It reads and writes the account of the profile and keeps nothing of its own.
##
## data/progress.json holds the road of 0.8.0: the order of the worlds, their levels, the gears they ask for, their
## four bosses and the fights of each difficulty. NOTHING IN THE GAME USES IT YET: the rules in force are the ones
## under "The road today", GameData.enemy_level(), GameData.pick_boss() and LevelPlan.FIGHTS.

const OPENERS := ["forest", "haunted", "future"]      ## the worlds whose bosses or secrets open the others

var profile: Node

func _init(of: Node) -> void: profile = of

# --- The next mission ---

## Host only: everything the party has to know about a mission before it starts. `rule` is a checked house rule.
## hardcore, rung (which of the world's four bosses, from 0), fights and resume (what a mission goes on from) travel
## along, but nothing asks for them yet.
func plan_mission(difficulty: int, world_id: String, rule: String, party_level: float) -> Dictionary:
	var out := {"seed": randi() % 100000, "difficulty": clampi(difficulty, 0, GameData.DIFFICULTIES.size() - 1),
		"world": Autopilot.world_id if Autopilot.world_id != "" else world_id if may_enter(world_id) else "forest", "modifier": rule, "run": randi_range(1, 1 << 30),
		"hardcore": false, "rung": 0, "fights": LevelPlan.FIGHTS, "resume": ""}
	out.boss = GameData.pick_boss(out.world, out.seed, int(profile.account.beaten.get(out.world, 0)) > 0 and not Story.needs_main_boss(out.world))
	if Autopilot.boss_id != "":
		out.boss = GameData.known_boss(out.world, Autopilot.boss_id)
	out.level = GameData.enemy_level(out.world, out.difficulty, party_level)
	return out

## Only the host needs a world unlocked. Test players may go anywhere.
func may_enter(world_id: String) -> bool:
	return world_id in GameData.WORLDS and (is_unlocked(world_id) or profile._path == "")

# --- The road today ---

## A world may name others that open it ("needs").
static func openers(world_id: String) -> Array: return GameData.world(world_id).get("needs", OPENERS)

func is_unlocked(world_id: String) -> bool:
	match GameData.world(world_id).get("unlock", ""):
		"bosses": return openers(world_id).all(func(w): return int(profile.account.beaten.get(w, 0)) > 0)
		"secrets": return openers(world_id).all(func(w): return w in profile.account.secrets)
	return true

func _shut_worlds() -> Array: return GameData.WORLDS.filter(func(w): return not is_unlocked(w))

func _note_opened(shut: Array) -> void: profile.run.opened += shut.filter(is_unlocked)

## Called on every PC when a mission is won. The first win of each world and difficulty pays gems,
## and so does the first win against each variant of a boss.
func won(world_id: String, difficulty: int, boss := "") -> void:
	var shut := _shut_worlds()
	profile.data.wins += 1
	profile.data.best = maxi(profile.data.best, difficulty + 1)
	profile.account.trades = profile.TRADES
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
		if entry.size() > 2 and entry[2].world == world_id and not entry[0] in profile.account.pets and randf() < 0.10 + 0.05 * difficulty:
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

# --- The road of 0.8.0, not in use yet ---

## The worlds in the order they are travelled.
static func order() -> Array: return _road().worlds.map(func(w): return w.id)

## The first and the last level of a world: its first boss waits near the start, its great boss at the top.
static func band(world_id: String) -> Vector2i:
	var levels: Array = _entry(world_id).levels
	return Vector2i(int(levels[0]), int(levels[1]))

## The level of a world's foes, or of the boss, on one of its four rungs (0 to 3).
static func rung_level(world_id: String, rung: int, boss := false) -> int:
	return band(world_id).x + clampi(rung, 0, 3) + int(boss)

## Gears that open a world, together with the great boss of the one before it.
static func gears_needed(world_id: String) -> int: return int(_entry(world_id).gears)

## The four bosses of a world from the first to the last, who is the great one.
static func rungs(world_id: String) -> Array: return _entry(world_id).bosses

static func fights_for(difficulty: int) -> int: return int(_road().fights[clampi(difficulty, 0, _road().fights.size() - 1)])

static func _road() -> Dictionary: return GameData.progress()

static func _entry(world_id: String) -> Dictionary:
	for entry in _road().worlds:
		if entry.id == world_id:
			return entry
	return _road().worlds[0]
