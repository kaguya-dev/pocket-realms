class_name Bots
extends RefCounted
## Players without a person: who they are and how they join. They stand in Net.players like everybody else, with
## an id no real connection may use and a "bot" entry: {level: 0..2, mood, of: "ready" or the borrowed toy's number}.
## In a mission BotCrew looks after them. All their numbers are in data/bots.json. Only the host adds or removes them.

const FIRST := 101             ## ids of bots: FIRST .. FIRST + MOST - 1
const MOST := 5
const MARK := " · bot"         ## part of the name, so every sign, list and older guest shows it

static var _spare := {}        ## id -> what it was picked as: {class or toy, level}

static func data() -> Dictionary: return GameData._load("bots.json")

static func is_id(id: int) -> bool: return id >= FIRST and id < FIRST + MOST

static func ids() -> Array: return Net.players.keys().filter(is_id)

static func people() -> Array: return Net.players.keys().filter(func(id): return not is_id(id))

## Did any play in the mission that runs or has just ended? One who made room for a person counts, too.
static func took_part() -> bool:
	return not ids().is_empty() or is_instance_valid(Net.world) and Net.world.mission != null and Net.world.mission.state.get("bots", false)

## Without the mark.
static func name_of(id: int) -> String: return str(Net.players.get(id, {}).get("name", "")).trim_suffix(MARK)

static func level(id: int) -> Dictionary:
	return data().levels[clampi(int(Net.players.get(id, {}).get("bot", {}).get("level", 1)), 0, 2)]

static func mood(id: int) -> Dictionary:
	return data().moods.get(Net.players.get(id, {}).get("bot", {}).get("mood", ""), data().moods.careful)

## Host, for the telemetry: what the bots did in the mission that runs or has just ended. No names of people or toys.
## {people, bots: [{class, level, mood, own_toy, share, downs, falls, hops, helped, healed}], share: of all the damage}
static func report() -> Dictionary:
	var out := {"people": people().size(), "bots": [], "share": 0.0}
	var world: Node = Net.world
	if not Net.is_host() or world == null:
		return out
	var all := 0.0
	for id in world.sheets:
		all += world.tally.of(id, "damage")
	for id in world.sheets.keys().filter(is_id):
		var info: Dictionary = Net.players.get(id, {})
		if not info.has("bot"):
			continue
		var part: float = world.tally.of(id, "damage") / maxf(all, 1.0)
		out.share += part
		out.bots.append({"class": info.loadout["class"], "level": int(info.bot.level), "mood": info.bot.mood, "own_toy": not info.bot.of is String, "share": snappedf(part, 0.001), "damage": roundi(world.tally.of(id, "damage")),
			"downs": int(world.tally.of(id, "downs")), "falls": int(world.tally.of(id, "cliff")), "hops": world.crew.brains[id].hops if world.crew.brains.has(id) else 0,
			"helped": int(world.tally.of(id, "helped")), "healed": roundi(world.tally.of(id, "healed"))})
	out.share = snappedf(out.share, 0.001)
	return out

# --- Joining and leaving ---------------------------------------------------------------------

## `pick`: {"class": a ready-made companion} or {"toy": number of one of the host's own}, and "level": 0..2.
## Returns its id, or 0 when there is no room.
static func add(pick: Dictionary) -> int:
	if not may_change() or Net.players.size() >= Net.MAX_PLAYERS or _info(pick).is_empty():
		return 0
	var id := FIRST
	while Net.players.has(id):
		id += 1
	if not is_id(id):
		return 0
	var used := Net.players.values().map(func(p): return p.slot)
	var slot := 0
	while slot in used:
		slot += 1
	_spare[id] = pick.duplicate()
	Net.players[id] = _info(pick).merged({"slot": slot, "ready": true})
	_tell()
	return id

static func remove(id: int) -> void:
	if may_change() and is_id(id) and Net.players.erase(id):
		_spare.erase(id)
		_tell()

static func set_level(id: int, value: int) -> void:
	if may_change() and Net.players.has(id) and _spare.has(id):
		_spare[id].level = clampi(value, 0, 2)
		Net.players[id].bot.level = _spare[id].level
		_tell()

static func may_change() -> bool: return Net.is_host() and Net.phase == "lobby"

static func _tell() -> void: Net._sync_players.rpc(Net.players)

## They keep up with the host's level, and lose a borrowed toy that is gone or is being played now.
static func refresh() -> void:
	for id in ids():
		var info := _info(_spare.get(id, {}))
		if info.is_empty():
			Net.players.erase(id)
			_spare.erase(id)
		else:
			Net.players[id].merge(info, true)
			Net.players[id].ready = true

## A person is at the door and everything is taken: one bot goes, the last that came. In a mission only while the
## party stands at the checkpoint. True when there is room now.
static func make_room() -> bool:
	if Net.players.size() < Net.MAX_PLAYERS and Net.phase == "lobby":
		return true
	var all := ids()
	if all.is_empty() or Net.phase == "mission" and not door_open():
		return false
	all.sort()
	Net.players.erase(all[-1])
	_spare.erase(all[-1])
	if Net.phase == "mission":
		Net.players_changed.emit()      # its toy goes before the person's comes
	return true

## A mission is under way, but somebody new may come in for a bot.
static func door_open() -> bool:
	if not Net.is_host() or Net.phase != "mission" or Net.world == null or Net.world.over or ids().is_empty():
		return false
	var state: Dictionary = Net.world.mission.state
	return state.rested and state.fight == -1 and state.at == Net.world.realm.plan.rest

# --- What they are ------------------------------------------------------------------------------

## The host's own toys that aren't being played: [[number, hero], ...]
static func toys() -> Array:
	var out := []
	for i in Profile.characters().size():
		var hero: Variant = Profile.characters()[i]
		if hero != null and i != int(Profile.account.current) and GameData.classes().has(hero["class"]):
			out.append([i, hero])
	return out

static func _info(pick: Dictionary) -> Dictionary:
	var bot := {"level": clampi(int(pick.get("level", 1)), 0, 2)}
	if pick.has("toy"):
		for one in toys():
			if one[0] == int(pick.toy):
				var hero: Dictionary = one[1]
				bot.merge({"mood": _mood_of(hero), "of": one[0]})
				return {"name": Net.clean_name(hero.name) + MARK, "loadout": borrowed(hero, Profile.data.level), "bot": bot}
		return {}
	if not data().companions.has(pick.get("class")):
		return {}
	var kind: Dictionary = data().companions[pick["class"]]
	bot.merge({"mood": kind.mood, "of": "ready"})
	return {"name": kind.name + MARK, "loadout": companion(pick["class"], Profile.data.level), "bot": bot}

## Your own toys always behave the same way.
static func _mood_of(hero: Dictionary) -> String:
	return "helpful" if hero["class"] == "engineer" else data().moods.keys()[absi(hash(hero.name)) % data().moods.size()]

## A copy of one of the host's toys, at the level of the one that plays: neither a burden nor a giant.
static func borrowed(hero: Dictionary, at_level: int) -> Dictionary:
	var build: Dictionary = hero.builds[hero.build]
	var equip := {}
	for slot in Profile.SLOTS:
		for item in hero.bag:
			if build.equip.get(slot, "") == item.uid:
				equip[slot] = item.duplicate(true)
				equip[slot].level = at_level
	return Loadout.clean({"class": hero["class"], "look": hero.look, "equip": equip, "abilities": build.abilities, "talents": build.talents, "level": at_level,
		"specs": hero.specs, "ult": build.ult, "gadgets": hero.gadgets, "picks": hero.get("picks", {})})

static func companion(cls: String, at_level: int) -> Dictionary:
	var kind: Dictionary = data().companions[cls]
	var favorite: String = GameData.classes()[cls].favorite
	var equip := {}
	for slot in ["weapon", "armor", "charm", "hat"] if at_level >= 4 else ["weapon", "armor"]:
		for id: String in GameData.items():
			if GameData.items()[id].slot == slot and (slot != "weapon" or GameData.items()[id].get("moves", "") == favorite):
				equip[slot] = {"id": id, "rarity": clampi(at_level / 12, 0, 2), "level": at_level, "affixes": [], "uid": ""}
				break
	var talents := {}
	for perk: String in kind.perks:
		talents[perk] = 99
	for perk: String in Stats.perks(cls):      # the ones above it first, the rest fills up
		if not talents.has(perk):
			talents[perk] = 1
	var abilities: Array = kind.abilities if kind.abilities.all(func(a): return int(GameData.abilities()[a].level) <= at_level) else kind.early
	abilities = abilities.map(func(a): return a if int(GameData.abilities()[a].level) <= at_level else "leap")
	var specs := {}
	for at in GameData.classes()[cls].specs:
		specs[at] = GameData.classes()[cls].specs[at].keys()[0]
	return Loadout.clean({"class": cls, "look": Loadout.default_look().merged(kind.look, true).merged({"hide": {"hat": true}}, true), "equip": equip, "abilities": abilities,
		"talents": talents, "level": at_level, "specs": specs, "ult": cls})
