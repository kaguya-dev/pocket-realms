extends Node
## Everything that is saved on this PC: up to five characters, each with its own class, level,
## gold, items, builds and look. Nothing moves between characters.
## `data` is the character being played; `account` is the whole file.

signal changed                    ## anything about the current character
signal levelled_up(level: int)

const VERSION := 2
const CHARACTERS := 5
const BUILDS := 3
const BAG_SIZE := 60
const SLOTS := ["weapon", "armor", "charm"]
const WHOLE := ["gold", "xp", "level", "wins", "best", "build"]    # JSON turns whole numbers into decimals

var account := {}
var data := {}
var run := {}      ## what you gained in the current mission: {gold, xp, items: [], consumables: {}, level_before,
                   ## sold: [items a full bag gave up], seen: the results were on screen}
var _path := "user://profile.json"
var _dirty := 0.0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autopilot="):
			_path = ""      # test players never touch your real save
	_load()
	begin_run()

# --- Characters ----------------------------------------------------------------------

## A new character, not saved yet. `cls` may be "" for one that still has to choose.
func fresh(cls := "guard", called := "Player", look := {}) -> Dictionary:
	var kind: Dictionary = GameData.classes().get(cls, GameData.classes().guard)
	var vest := Loot.make("felt_vest", 0, 1)
	var bag := [vest]
	var weapons := {}
	for id in kind.weapons:
		if not weapons.has(id):
			weapons[id] = Loot.make(id, 0, 1)
			bag.append(weapons[id])
	var builds := []
	for i in BUILDS:
		builds.append({"name": "Build %d" % (i + 1), "equip": {"weapon": weapons[kind.weapons[i]].uid, "armor": vest.uid, "charm": ""},
			"abilities": ["whirl", "leap"], "talents": {}})
	return {"name": called, "class": cls, "gold": 30, "xp": 0, "level": 1, "wins": 0, "best": 0, "look": Loadout.look(look),
		"bag": bag, "builds": builds, "build": 0, "consumables": {"oil_can": 2, "firecracker": 1}}

## All five slots; an empty one is null.
func characters() -> Array: return account.characters

func has_character() -> bool: return account.characters[account.current] != null

## An old save's character picks its class once.
func needs_class() -> bool: return has_character() and data["class"] == ""

func choose_class(cls: String) -> void:
	if needs_class() and GameData.classes().has(cls):
		data["class"] = cls
		save(true)

func create_character(slot: int, cls: String, called: String, look: Dictionary) -> bool:
	if account.characters[slot] != null or not GameData.classes().has(cls):
		return false
	account.characters[slot] = fresh(cls, Net.clean_name(called), look)
	return use_character(slot)

func use_character(slot: int) -> bool:
	if account.characters[slot] == null or (Net.active and Net.phase == "mission"):
		return false
	account.current = slot
	data = account.characters[slot]
	begin_run()
	save(true)
	return true

## Gone for good. The caller must have asked, by name.
func delete_character(slot: int) -> void:
	if account.characters[slot] == null or (Net.active and slot == account.current):
		return
	account.characters[slot] = null
	if slot == account.current:
		for i in CHARACTERS:
			if account.characters[i] != null:
				account.current = i
				break
	data = account.characters[account.current] if has_character() else fresh()
	save(true)

# --- Saving --------------------------------------------------------------------------

func _blank() -> Dictionary:
	return {"v": VERSION, "current": 0, "characters": [null, null, null, null, null], "last_host": {}, "volume": {"music": 0.7, "sfx": 0.9}}

func _load() -> void:
	account = _blank()
	if _path == "":
		account.characters[0] = fresh()     # test players start playing at once
	elif FileAccess.file_exists(_path):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path))
		if saved is Dictionary and (saved.get("v") is float or saved.get("v") is int) and saved.v >= 1 and saved.v <= VERSION:
			if int(saved.v) < VERSION:
				_keep_copy("before-v%d" % VERSION)
				for step in range(int(saved.v), VERSION):
					saved = _upgrade(saved, step)
			account.merge(saved, true)
			account.v = VERSION
		else:
			_keep_copy("unreadable")   # broken, or from a newer game: never throw it away
	account.current = clampi(int(account.current), 0, CHARACTERS - 1)
	for i in CHARACTERS:
		if account.characters[i] is Dictionary:
			account.characters[i] = _complete(account.characters[i])
	data = account.characters[account.current] if has_character() else fresh()

## Turns a save written by version `from` into the next one. Add a step here whenever the
## format changes, and never edit old steps: people skip versions.
func _upgrade(old: Dictionary, from: int) -> Dictionary:
	match from:
		1:      # one character with numbered looks -> five characters with named looks
			var out := _blank()
			var hero: Dictionary = old.duplicate(true)
			hero["class"] = ""
			hero.look = _named_look(old.get("look", {}))
			for key in ["v", "last_host", "volume"]:
				hero.erase(key)
				if key != "v" and old.has(key):
					out[key] = old[key]
			out.characters[0] = hero
			return out
	return old

func _named_look(old: Dictionary) -> Dictionary:
	var kits := ["knight", "barbarian", "mage", "rogue"]
	var head := int(old.get("head", 0))
	var hat := int(old.get("hat", -1))
	var cape := int(old.get("cape", -1))
	return {"hair": ["swept", "none", "short", "long"][head], "beard": "full" if head == 1 else "none",
		"hair_color": ["blond", "silver", "ink", "auburn"][head], "top": kits[int(old.get("body", 0))], "legs": kits[int(old.get("legs", 0))],
		"hat": kits[hat] if hat >= 0 and hat < 3 else "none", "cape": kits[cape] if cape >= 0 else "none",
		"top_color": ["own", "moss", "teal", "ocean", "grape", "rose", "coral", "honey"][int(old.get("dye", 0))],
		"key_color": ["brass", "bubblegum", "mint", "sky", "ruby"][int(old.get("key", 0))]}

## Fills in anything a newer game expects and drops what no longer exists.
func _complete(hero: Dictionary) -> Dictionary:
	var out := fresh(hero.get("class", ""), str(hero.get("name", "Player")))
	out.merge(hero, true)
	out.look = Loadout.look(hero.get("look"))
	out.bag = out.bag.filter(func(item): return item is Dictionary and GameData.items().has(item.get("id")))
	for item in out.bag:
		item.rarity = int(item.rarity)
		item.level = int(item.level)
	for key in WHOLE:
		out[key] = int(out[key])
	return out

func _keep_copy(why: String) -> void:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	DirAccess.copy_absolute(_path, _path.trim_suffix(".json") + ".%s.%s.json" % [why, stamp])

## Marks the save as changed. It's written within two seconds, or at once with `now`,
## because writing on every coin makes the game stutter.
func save(now := false) -> void:
	_dirty = maxf(_dirty, 0.001)
	if now:
		flush()
	changed.emit()

func _process(delta: float) -> void:
	if _dirty > 0.0:
		_dirty += delta
		if _dirty > 2.0:
			flush()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_CRASH or what == NOTIFICATION_APPLICATION_PAUSED:
		if _dirty > 0.0:
			flush()

func flush() -> void:
	_dirty = 0.0
	if _path == "" or account.is_empty():
		return
	# Write aside first, so a crash can't leave half a save.
	var file := FileAccess.open(_path + ".new", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(account, "\t"))
		file.close()
		DirAccess.rename_absolute(_path + ".new", _path)

# --- Builds --------------------------------------------------------------------------

func build() -> Dictionary: return data.builds[data.build]

func use_build(index: int) -> void:
	data.build = clampi(index, 0, BUILDS - 1)
	save()

func find(uid: String) -> Dictionary:
	for item in data.bag:
		if item.uid == uid:
			return item
	return {}

func equipped(slot: String) -> Dictionary: return find(build().equip.get(slot, ""))

func equip(uid: String) -> void:
	var item := find(uid)
	if not item.is_empty():
		build().equip[GameData.items()[item.id].slot] = uid
		save()

func unequip(slot: String) -> void:
	if slot != "weapon":      # you always hold something
		build().equip[slot] = ""
		save()

func is_equipped_anywhere(uid: String) -> bool:
	return data.builds.any(func(b): return uid in b.equip.values())

func set_ability(slot: int, id: String) -> void:
	var list: Array = build().abilities
	if GameData.abilities()[id].level > data.level:
		return
	if list[1 - slot] == id:
		list[1 - slot] = list[slot]      # swap instead of doubling up
	list[slot] = id
	save()

func talent_points_free() -> int:
	var used := 0
	for t in build().talents:
		used += int(build().talents[t])
	return data.level - 1 - used

func talent(id: String) -> int: return int(build().talents.get(id, 0))

func change_talent(id: String, by: int) -> void:
	var known := Stats.perks(data["class"])
	var now := talent(id)
	if not known.has(id) or (by > 0 and (talent_points_free() < by or now + by > known[id].max)) or now + by < 0:
		return
	build().talents[id] = now + by
	save()

func reset_talents() -> void:
	build().talents = {}
	save()

func set_look(part: String, value: String) -> void:
	data.look[part] = value
	save()

## Hides worn "armor" or "charm" so your own clothes show instead.
func set_hidden(slot: String, on: bool) -> void:
	data.look.hide[slot] = on
	save()

## What other players and the host need to know about you.
func loadout() -> Dictionary:
	var equip := {}
	for slot in SLOTS:
		equip[slot] = equipped(slot)
	return {"class": data["class"], "look": data.look, "equip": equip, "abilities": build().abilities, "talents": build().talents, "level": data.level}

# --- Gold, items, experience ---------------------------------------------------------

func xp_needed(level: int = data.level) -> int: return 120 + 110 * (level - 1)

func begin_run() -> void:
	run = {"gold": 0, "xp": 0, "items": [], "consumables": {}, "level_before": data.level, "sold": [], "seen": false}

## Adds a drop from the host and saves it right away.
func collect(drop: Dictionary) -> void:
	data.gold += drop.gold
	run.gold += drop.gold
	run.xp += drop.xp
	for item in drop.items:
		item["new"] = true
		data.bag.append(item)
		run.items.append(item)
		if data.bag.size() > BAG_SIZE:
			_give_up(_least(item))
	for id in drop.consumables:
		run.consumables[id] = run.consumables.get(id, 0) + 1
		add_consumable(id, 1)
	data.xp += drop.xp
	while data.xp >= xp_needed() and data.level < 30:
		data.xp -= xp_needed()
		data.level += 1
		levelled_up.emit(data.level)
	save()

func count(id: String) -> int: return int(data.consumables.get(id, 0))

func add_consumable(id: String, by: int) -> void:
	data.consumables[id] = clampi(count(id) + by, 0, int(GameData.consumables()[id].stack))
	changed.emit()

func buy_consumable(id: String) -> bool:
	var kind: Dictionary = GameData.consumables()[id]
	if data.gold < kind.price or count(id) >= kind.stack:
		return false
	data.gold -= int(kind.price)
	add_consumable(id, 1)
	save()
	return true

func mystery_price() -> int: return 40 + 15 * data.level

func buy_mystery_item() -> Dictionary:
	if data.gold < mystery_price() or data.bag.size() >= BAG_SIZE:
		return {}
	data.gold -= mystery_price()
	var item := Loot.item(data.level, 0.1)
	item["new"] = true
	data.bag.append(item)
	save()
	return item

func sell(uid: String) -> bool:
	var item := find(uid)
	if item.is_empty() or not _is_free(item):
		return false
	data.gold += Stats.sell_value(item)
	data.bag.erase(item)
	save()
	return true

# --- Sorting out the bag -------------------------------------------------------------
# Items may carry two marks of their own, "keep" and "new". Older saves simply don't have them.

func is_kept(item: Dictionary) -> bool: return item.get("keep", false) == true

func is_new(item: Dictionary) -> bool: return item.get("new", false) == true

## Kept items can't be sold, not one by one and not together.
func set_keep(uid: String, on: bool) -> void: _mark(uid, "keep", on)

## Takes the "new" mark off.
func seen(uid: String) -> void:
	if is_new(find(uid)):
		_mark(uid, "new", false)

func _mark(uid: String, mark: String, on: bool) -> void:
	var item := find(uid)
	if item.is_empty():
		return
	if on:
		item[mark] = true
	else:
		item.erase(mark)
	save()

## How much stronger the chosen build gets with this item: 1.1 is a tenth stronger.
func gain(item: Dictionary) -> float:
	var now := loadout()
	var then := now.duplicate(true)
	then.equip[GameData.items()[item.id].slot] = item
	return Stats.score(then) / Stats.score(now)

## Clearly better than what the chosen build wears, or useful in an empty place.
func better(item: Dictionary) -> bool:
	var worn := equipped(GameData.items()[item.id].slot)
	return worn.get("uid", "") != item.uid and gain(item) > (1.001 if worn.is_empty() else 1.05)

## Everything in the bag that is better than what you wear.
func stronger() -> Array: return data.bag.filter(better)

func _is_free(item: Dictionary) -> bool: return not is_kept(item) and not is_equipped_anywhere(item.uid)

## What can go in one sweep, up to a rarity: nothing kept, nothing any build wears, nothing better.
func sellable(max_rarity := 1) -> Array:
	return data.bag.filter(func(item): return item.rarity <= max_rarity and _is_free(item) and not better(item))

## Sells those of these items that sellable() allows. Returns the gold.
func sell_many(uids: Array) -> int:
	var going := {}
	var gold := 0
	for item in sellable(3):
		if item.uid in uids:
			going[item.uid] = true
			gold += Stats.sell_value(item)
	if going.is_empty():
		return 0
	data.bag = data.bag.filter(func(item): return not going.has(item.uid))
	data.gold += gold
	save()
	return gold

## What a full bag gives up for `fresh_one`: the cheapest free thing that isn't better, or else the
## cheapest free thing. When everything is kept or worn, only the new one is left to sell.
func _least(fresh_one: Dictionary) -> Dictionary:
	var free: Array = data.bag.filter(_is_free)
	free.sort_custom(func(a, b): return Stats.sell_value(a) < Stats.sell_value(b))
	for item in free:
		if not better(item):
			return item
	return free[0] if free else fresh_one

func _give_up(item: Dictionary) -> void:
	data.bag = data.bag.filter(func(other): return other.uid != item.uid)
	data.gold += Stats.sell_value(item)
	run.sold.append(item)
