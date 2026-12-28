extends Node
## Everything that is saved on this PC: up to five characters, each with its own class, level,
## gold, items, builds and look. Nothing moves between characters.
## `data` is the character being played; `account` is the whole file.

signal changed                    ## anything about the current character
signal levelled_up(level: int)

const VERSION := 5
const CHARACTERS := 5
const BUILDS := 3                  ## that every toy has; more are bought, see buy_build()
const NAME_LONG := 14              ## letters in the name of a build
const BAG_SIZE := 60               ## before any extra pockets, see bag_size()
const POCKETS := 10                ## room one pocket adds
const TRADES := 2                  ## per completed mission
const SLOTS := ["weapon", "hat", "armor", "charm"]
const BACKUP_EVERY := 60000        ## ms between copies of the save, for when it gets damaged
const WHOLE := ["gold", "xp", "level", "wins", "best", "build", "pockets", "dry", "springs", "free_resets"]    # JSON turns whole numbers into decimals

var account := {}
var data := {}
var run := {}      ## what you gained in the current mission: {gold, xp, gems, items: [], consumables: {}, level_before,
                   ## sold: [items a full bag gave up], seen: the results were on screen,
                   ## spent: coins paid along the way, opened: worlds unlocked,
                   ## feats: [[text, whether the hero turned golden], ...]}
var progress := Progress.new(self)      ## the road through the worlds
var _path := "user://profile.json"
var _dirty := 0.0
var _backed_up := -BACKUP_EVERY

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
		builds.append({"name": "Build %d" % (i + 1), "equip": {"weapon": weapons[kind.weapons[i]].uid, "hat": "", "armor": vest.uid, "charm": ""},
			"abilities": kind.get("gadgets", ["whirl", "leap"]).duplicate(), "talents": {}, "firm": {}, "ult": cls})
	return {"name": called, "class": cls, "gold": 30, "xp": 0, "level": 1, "wins": 0, "best": 0, "look": Loadout.look(look),
		"bag": bag, "builds": builds, "build": 0, "branches": [], "specs": {}, "gadgets": {}, "picks": {}, "pockets": 0, "dry": 0, "springs": 0, "free_resets": 0, "feats": {}, "gold_toy": true, "consumables": {"oil_can": 2, "firecracker": 1}, "offers": {}}

## All five slots; an empty one is null.
func characters() -> Array: return account.characters

func has_character() -> bool: return account.characters[account.current] != null

## An old save's character picks its class once.
func needs_class() -> bool: return has_character() and data["class"] == ""

func choose_class(cls: String) -> void:
	if needs_class() and GameData.classes().has(cls):
		data["class"] = cls
		for one in data.builds:
			one.ult = cls
		if GameData.classes()[cls].has("gadgets"):      # nobody could carry these before
			build().abilities = GameData.classes()[cls].gadgets.duplicate()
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
	return {"v": VERSION, "current": 0, "characters": [null, null, null, null, null], "last_host": {}, "volume": {"music": 0.7, "sfx": 0.9},
		"gems": 0, "cosmetics": [], "beaten": {}, "secrets": [], "bosses": [], "trades": TRADES, "token": "", "trading": {}, "trade_log": {},
		"stickers": [], "scenes": [], "met": {}, "medals": {}, "pets": [], "hardcore": {},
		"kept_open": [], "pioneer": {}, "looks_seen": [], "left_aside": []}

func _load() -> void:
	account = _blank()
	if _path == "":
		account.characters[0] = fresh()     # test players start playing at once
	elif FileAccess.file_exists(_path):
		var saved := _read(_path)
		if saved.is_empty():
			_put_aside()               # broken, or from a newer game: never throw it away
			saved = _read_spare()
		_take(saved)
	elif FileAccess.file_exists(_path + ".new") or FileAccess.file_exists(_path + ".bak") or _set_aside() != "":
		_take(_read_spare())           # stopped in the moment between two files, or an older game was here
	_settle_in()

func _settle_in() -> void:
	_whole_account()
	account.current = clampi(int(account.current), 0, CHARACTERS - 1)
	account.characters.resize(maxi(account.characters.size(), CHARACTERS))
	for i in account.characters.size():
		account.characters[i] = _complete(account.characters[i]) if account.characters[i] is Dictionary else null
	data = account.characters[account.current] if has_character() else fresh()

## A save file's contents, or {} when this game can't read it.
func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var saved: Dictionary = json.data
	var v: Variant = saved.get("v")
	return saved if (v is float or v is int) and v >= 1 and v <= VERSION and (v < 2 or saved.get("characters") is Array) else {}

## The save that was just being written, or else the last backup. A save that an older game put aside because it
## couldn't read it goes first, unless it is the older one of the two; then it takes its old place again.
func _read_spare() -> Dictionary:
	var spare := _path + ".new"
	var saved := _read(spare)
	if saved.is_empty():
		spare = _path + ".bak"
		saved = _read(spare)
	var aside := _set_aside()
	if aside != "" and (saved.is_empty() or FileAccess.get_modified_time(aside) >= FileAccess.get_modified_time(spare)):
		saved = _read(aside)
		DirAccess.rename_absolute(aside, _path)
		Net.last_message = "Your save is back. An older version of the game had put it aside."
		return saved
	Net.last_message = "Your save couldn't be read. It was put aside, in case it can be repaired." if saved.is_empty() else "Your save was damaged, so the last backup was loaded."
	return saved

## The newest save among those put aside that this game can read, or "".
func _set_aside(but := []) -> String:
	var folder := _path.get_base_dir()
	var out := ""
	for file in DirAccess.get_files_at(folder):
		var path := folder.path_join(file)
		if file.begins_with(_path.get_file().trim_suffix(".json") + ".unreadable.") and not file in but and not _read(path).is_empty() \
				and (out == "" or FileAccess.get_modified_time(path) > FileAccess.get_modified_time(out)):
			out = path
	return out

## A save that an older version of the game couldn't read and put aside, while it began one of its own that is here now.
## {file, toys, level, date} of the newest one nobody has said no to yet, or {}.
func left_aside() -> Dictionary:
	var path := _set_aside(account.left_aside) if _path != "" else ""
	if path == "" or FileAccess.get_file_as_string(path) == FileAccess.get_file_as_string(_path):
		return {}
	var toys: Array = _read(path).get("characters", []).filter(func(c): return c is Dictionary)
	return {"file": path, "toys": toys.size(), "level": toys.reduce(func(most, toy): return maxi(most, Loadout._int(toy.get("level"), 1, Stats.MAX_LEVEL)), 1),
		"date": Time.get_date_dict_from_unix_time(FileAccess.get_modified_time(path))}

## Takes it instead of the one that is here, which is kept beside it.
func bring_back(file: String) -> bool:
	if _read(file).is_empty():
		return false
	flush()
	if DirAccess.copy_absolute(_path, _aside("before-return")) != OK or DirAccess.rename_absolute(file, _path) != OK:
		return false
	_load()
	begin_run()
	save(true)
	return true

func leave_aside(file: String) -> void:
	_once("left_aside", file.get_file())
	save(true)

func _take(saved: Dictionary) -> void:
	if saved.is_empty():
		return
	if int(saved.v) < VERSION:
		_keep_copy("before-v%d" % VERSION)
		for step in range(int(saved.v), VERSION):
			saved = _upgrade(saved, step)
	elif not saved.has("kept_open"):      # from a test version of 0.8.0
		_keep_copy("before-road")
		saved = OldSaves.to_road(saved)
		MakerFarewell.turn(saved)
	_fill(account, saved)
	account.v = VERSION

## Copies everything from `from`, except values of the wrong kind. What we don't know stays as it is.
func _fill(into: Dictionary, from: Dictionary) -> void:
	for key in from:
		var number: bool = into.get(key) is int or into.get(key) is float
		if not into.has(key) or typeof(into[key]) == typeof(from[key]) or (number and (from[key] is int or from[key] is float)):
			into[key] = from[key]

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
		2:      # free perks -> a skill tree. The points come back, and everybody keeps the branches they used.
			var out: Dictionary = old.duplicate(true)
			for hero in out.get("characters", []):
				if not hero is Dictionary or not hero.get("builds") is Array:
					continue
				var open := {}
				for one in hero.builds:
					if one is Dictionary and one.get("talents") is Dictionary:
						for perk in one.talents:
							for branch in ["body", "tricks"]:
								if Loadout._int(one.talents[perk], 0, 99) > 0 and Stats.BRANCHES[branch].rows.any(func(r): return perk in r):
									open[branch] = true
				hero.branches = open.keys()
			return out
		3:      # stickers, scenes, the collector's book, trophies and pets start empty
			return old
		4:      # 0.8.0: the road, and one free reset for every toy
			var out := OldSaves.to_road(old)
			for hero in out.get("characters", []):
				if hero is Dictionary:
					hero.free_resets = 1      # the tricks are not what they were
					hero.offers = {}          # they were made at the old prices
					for one in hero.get("builds") if hero.get("builds") is Array else []:
						if one is Dictionary and one.get("talents") is Dictionary:
							one.firm = one.talents.duplicate()
			MakerFarewell.turn(out)
			return out
	return old

## Things that belong to every character, checked after loading.
func _whole_account() -> void:
	account.gems = maxi(int(account.gems), 0)
	account.trades = clampi(int(account.trades), 0, TRADES)
	account.cosmetics = account.cosmetics.filter(func(c): return c is String)
	account.secrets = account.secrets.filter(func(w): return w is String)
	account.bosses = account.bosses.filter(func(b): return b is String)
	for list in ["stickers", "scenes", "pets", "kept_open", "looks_seen", "left_aside"]:
		account[list] = account[list].filter(func(x): return x is String)
	for counts in ["met", "medals"]:
		for id in account[counts].keys():
			account[counts][id] = Loadout._int(account[counts][id], 0, 99999)
	for what in account.hardcore.keys():
		account.hardcore[what] = Loadout._int(account.hardcore[what], 0, 1 << 30)
	for ticket in account.trading.keys():
		var half: Variant = account.trading[ticket]
		if not half is Dictionary or not half.get("uid") is String or not half.get("host") is String or Loadout.any_item(half.get("got")).is_empty():
			account.trading.erase(ticket)
	for id in account.beaten.keys():
		account.beaten[id] = Loadout._int(account.beaten[id], 0, GameData.DIFFICULTIES.size())
	if OldSaves.is_early() and not account.pioneer.has("since"):
		account.pioneer = {"since": str(ProjectSettings.get_setting("application/config/version")), "told": true}
	if account.token.length() != 32:
		account.token = Crypto.new().generate_random_bytes(16).hex_encode()      # says "it's me again" to a host after a crash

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
	var cls: String = hero["class"] if hero.get("class") is String else ""
	var out := fresh(cls, str(hero.get("name", "Player")))
	var builds: Array = out.builds
	_fill(out, hero)
	out["class"] = cls if GameData.classes().has(cls) else ""
	out.look = Loadout.look(hero.get("look"))
	# Items this game doesn't know wait in "unknown" for a game that does.
	var items: Array = out.bag + (out.unknown if out.get("unknown") is Array else [])
	var known := func(item): return item is Dictionary and item.get("id") is String and GameData.items().has(item.id)
	out.bag = items.filter(known)
	out.erase("unknown")
	if out.bag.size() < items.size():
		out.unknown = items.filter(func(item): return item is Dictionary and not known.call(item))
	for item in out.bag:
		_fill_item(item)
	out.builds.resize(clampi(out.builds.size(), BUILDS, most_builds()))
	out.branches = out.branches.filter(func(b): return Stats.BRANCHES.has(b))
	for key in WHOLE:
		out[key] = int(out[key])
	out.level = clampi(out.level, 1, Stats.MAX_LEVEL)
	out.build = clampi(out.build, 0, out.builds.size() - 1)
	out.feats = Mastery.clean(hero.get("feats"))
	out.gold_toy = out.gold_toy if out.gold_toy is bool else true
	out.dry = clampi(out.dry, 0, Loot.PATIENCE)
	out.springs = clampi(out.springs, 0, 99)
	out.free_resets = clampi(out.free_resets, 0, 1)
	out.pockets = clampi(out.pockets, 0, Prices.POCKETS.size())
	for i in out.builds.size():
		out.builds[i] = _whole_build(out.builds[i], builds[i % BUILDS].merged({"name": "Build %d" % (i + 1)}, true))
		if not out.builds[i].abilities.all(func(a): return Engineer.may_carry(out["class"], a)):
			out.builds[i].abilities = ["whirl", "leap"]
		out.builds[i].talents = Stats.legal_talents(out["class"], out.builds[i].talents, out.level - 1, out.branches)
		out.builds[i].firm = Stats.legal_talents(out["class"], out.builds[i].firm, out.level - 1, out.branches)
		if out.builds[i].ult != out["class"] and not out.builds[i].talents.has(out.builds[i].ult):
			out.builds[i].ult = out["class"]
	for id in out.gadgets.keys():
		out.gadgets[id] = Loadout._int(out.gadgets[id], 0, Prices.GADGETS.size())
	for id in out.picks.keys():
		out.picks[id] = Loadout._int(out.picks[id], 0, 1)
	return out

func _fill_item(item: Dictionary) -> void:
	item.rarity = Loadout._int(item.get("rarity"), 0, 3)
	item.level = Loadout._int(item.get("level"), 1, Stats.MAX_LEVEL)
	if not item.get("uid") is String:
		item.uid = "%x%x" % [Time.get_ticks_usec(), randi()]
	if not item.get("affixes") is Array:
		item.affixes = []
	item.affixes = item.affixes.filter(func(a): return a is Dictionary and a.get("stat") is String and a.stat in Stats.NAMES and (a.get("value") is float or a.get("value") is int))

func _whole_build(raw: Variant, spare: Dictionary) -> Dictionary:
	var out := spare.duplicate(true)
	if raw is Dictionary:
		_fill(out, raw)
	for slot in SLOTS:
		if not out.equip.get(slot) is String:
			out.equip[slot] = ""
	if out.abilities.size() != 2 or not out.abilities.all(func(a): return a is String and GameData.abilities().has(a)):
		out.abilities = ["whirl", "leap"]
	return out

func _keep_copy(why: String) -> void:
	DirAccess.copy_absolute(_path, _aside(why))

## Moves the save away, which works even on a full disk, so it never becomes the backup.
func _put_aside() -> void:
	DirAccess.rename_absolute(_path, _aside("unreadable"))

func _aside(why: String) -> String:
	return _path.trim_suffix(".json") + ".%s.%s.json" % [why, Time.get_datetime_string_from_system().replace(":", "-")]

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
	# Write aside first, so a crash or a full disk can't leave half a save.
	var file := FileAccess.open(_path + ".new", FileAccess.WRITE)
	var written := file != null and file.store_string(JSON.stringify(account, "\t"))
	if file:
		file.flush()
		written = written and file.get_error() == OK
		file.close()
	if written and Time.get_ticks_msec() - _backed_up >= BACKUP_EVERY and FileAccess.file_exists(_path):
		_backed_up = Time.get_ticks_msec()
		DirAccess.copy_absolute(_path, _path + ".bak")
	if not written or DirAccess.rename_absolute(_path + ".new", _path) != OK:
		_dirty = 0.001          # try again soon

# --- Starting all over ---------------------------------------------------------------

const OLD := "before-new-start"

## Empties everything: toys, coins, worlds, stickers. What was there stays beside it as a copy, see old_saves().
## False, and nothing is touched, when that copy can't be made.
func start_over() -> bool:
	if Net.active or not _keep_old():
		return false
	_put_in_place({})
	return true

## The saves put aside by start_over(), the newest first: [{path, when, toys: [[name, class, level], ...]}, ...]
func old_saves() -> Array:
	var out := []
	if _path == "":
		return out
	var folder := _path.get_base_dir()
	for file in DirAccess.get_files_at(folder):
		if not file.begins_with(_path.get_file().trim_suffix(".json") + "." + OLD + "."):
			continue
		var saved := _read(folder.path_join(file))
		var toys: Array = saved.get("characters", []).filter(func(h): return h is Dictionary) if saved.get("characters") is Array else []
		if toys:
			out.append({"path": folder.path_join(file), "when": FileAccess.get_modified_time(folder.path_join(file)),
				"toys": toys.map(func(h): return [str(h.get("name", "")), str(h.get("class", "")), int(h.get("level", 1)) if h.get("level") is float else 1])})
	out.sort_custom(func(a, b): return a.when > b.when if a.when != b.when else a.path > b.path)
	return out

## Undoes start_over(). What was played since then is put aside the same way, so this can be undone, too.
func undo_start_over(path: String) -> bool:
	var saved := _read(path)
	if Net.active or saved.is_empty() or has_character() and not _keep_old():
		return false
	_put_in_place(saved)
	return true

## Writes the save and copies it. True when the copy can be read again.
func _keep_old() -> bool:
	if _path == "" or not _saved():
		return false
	var to := _aside(OLD)
	while FileAccess.file_exists(to):      # twice in one second
		to = to.trim_suffix(".json") + "-2.json"
	return DirAccess.copy_absolute(_path, to) == OK and not _read(to).is_empty()

func _put_in_place(saved: Dictionary) -> void:
	account = _blank()
	_take(saved)
	_settle_in()
	begin_run()
	for i in 2:      # the second time the backup is made anew, or a damaged file would bring the wrong one
		_backed_up = -BACKUP_EVERY
		flush()
	changed.emit()

# --- Builds --------------------------------------------------------------------------

func build() -> Dictionary: return data.builds[data.build]

func use_build(index: int) -> void:
	data.build = clampi(index, 0, data.builds.size() - 1)
	save()

static func most_builds() -> int: return BUILDS + Prices.BUILDS.size()

## What one more build costs, or 0 when this toy has them all.
func build_price() -> int:
	return Prices.now(Prices.BUILDS[data.builds.size() - BUILDS]) if data.builds.size() < most_builds() else 0

## One more build, and it is in use at once. It starts as a copy of the last one, with every point free to move.
func buy_build() -> bool:
	var price := build_price()
	if price == 0 or not _pay(price):
		return false
	var copy := build().duplicate(true)
	copy.name = "Build %d" % (data.builds.size() + 1)
	copy.firm = {}
	data.builds.append(copy)
	use_build(data.builds.size() - 1)
	return true

func rename_build(called: String) -> void:
	called = called.strip_edges().left(NAME_LONG)
	if called != "":
		build().name = called
		save()

## Which builds wear this, by number.
func builds_with(uid: String) -> Array: return range(data.builds.size()).filter(func(i): return uid in data.builds[i].equip.values())

func find(uid: String) -> Dictionary:
	for item in data.bag:
		if item.uid == uid:
			return item
	return {}

func equipped(slot: String) -> Dictionary: return find(build().equip.get(slot, ""))

func equip(uid: String) -> void:
	var item := find(uid)
	if not item.is_empty() and not is_promised(uid) and not Stats.too_high(item, data.level):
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
	if GameData.abilities()[id].level > data.level or not Engineer.may_carry(data["class"], id):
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
	if by < 0 and is_firm(id):
		return
	if not known.has(id) or now + by < 0 or now + by > known[id].max or (by > 0 and why_not(id) != ""):
		return
	var then: Dictionary = build().talents.duplicate()
	then[id] = now + by
	if then[id] == 0:
		then.erase(id)
	if by < 0 and Stats.legal_talents(data["class"], then, data.level - 1, data.branches) != then:
		return      # something further down still leans on this point
	build().talents = then
	if not then.has(build().ult):
		build().ult = data["class"]
	save()

## A point stays for good once a mission has begun with it. Until then it can be taken back.
func is_firm(id: String) -> bool: return talent(id) > 0 and talent(id) <= int(build().firm.get(id, 0))

func settle_points() -> void: build().firm = build().talents.duplicate()

## Why no point can go into this perk: "", "points", "branch" (still shut), "row" (more points above first) or "full".
func why_not(id: String) -> String:
	var at := Stats.place(data["class"], id)
	if at.is_empty() or talent(id) >= Stats.perks(data["class"])[id].max:
		return "full"
	if at[0] != "class" and not at[0] in data.branches:
		return "branch"
	if branch_points(at[0]) < Stats.ROW_NEEDS[at[1]]:
		return "row"
	return "" if talent_points_free() > 0 else "points"

func branch_points(branch: String) -> int:
	var sum := 0
	for row in Stats.rows(data["class"], branch):
		for perk in row:
			sum += talent(perk)
	return sum

func _pay(price: int) -> bool:
	if data.gold < price:
		return false
	data.gold -= price
	return true

func branch_price(branch: String) -> int: return Prices.at(Stats.BRANCHES[branch].price, data.level) if Stats.BRANCHES[branch].price > 0 else 0

func open_branch(branch: String) -> bool:
	if not Stats.BRANCHES.has(branch) or branch == "class" or branch in data.branches or not _pay(branch_price(branch)):
		return false
	data.branches.append(branch)
	save()
	return true

## The ultimate this build uses. The two extra ones have to be learned in the tree.
func choose_ult(id: String) -> void:
	if id == data["class"] or (talent(id) > 0 and Stats.perks(data["class"])[id].has("ult")):
		build().ult = id
		save()

## The class path at one of Stats.SPEC_LEVELS. The first choice is free.
func path_price(at: int) -> int:
	return Prices.path(at, data.level) if data.specs.has(str(at)) else 0

func choose_path(at: int, id: String) -> bool:
	var choices: Dictionary = GameData.classes().get(data["class"], {}).get("specs", {}).get(str(at), {})
	if data.level < at or not choices.has(id) or data.specs.get(str(at)) == id or not _pay(path_price(at)):
		return false
	data.specs[str(at)] = id
	save()
	return true

## Levels where a class path waits to be chosen.
func paths_waiting() -> Array:
	return Stats.SPEC_LEVELS.filter(func(at): return data.level >= at and not data.specs.has(str(at)) and data["class"] != "")

func gadget_step(id: String) -> int: return int(data.gadgets.get(id, 0))

func upgrade_gadget(id: String) -> bool:
	if not GameData.abilities().has(id) or GameData.abilities()[id].level > data.level or not Engineer.may_carry(data["class"], id) or gadget_step(id) >= Prices.GADGETS.size() or not _pay(Prices.at(Prices.GADGETS[gadget_step(id)], data.level)):
		return false
	data.gadgets[id] = gadget_step(id) + 1
	save()
	return true

## Which of the two last steps this gadget has. Changing it costs nothing.
func gadget_pick(id: String) -> int: return int(data.picks.get(id, 0))

func pick_gadget(id: String, which: int) -> void:
	if GameData.abilities().has(id) and gadget_pick(id) != which:
		data.picks[id] = clampi(which, 0, 1)
		save()

## All points back: free as long as no mission began with any of them, or with the one free reset after the update.
func reset_price() -> int: return 0 if build().firm.is_empty() or data.free_resets > 0 else Prices.reset(data.level)

func reset_talents() -> bool:
	if not _pay(reset_price()):
		return false
	if not build().firm.is_empty() and data.free_resets > 0:
		data.free_resets -= 1
	build().talents = {}
	build().firm = {}
	build().ult = data["class"]
	save()
	return true

func set_look(part: String, value: String) -> void:
	if not owns(part, value):
		return
	data.look[part] = value
	save()

## Hides a worn "hat", "armor" or "charm" so your own clothes show instead.
func set_hidden(slot: String, on: bool) -> void:
	data.look.hide[slot] = on
	save()

## What other players and the host need to know about you.
func loadout() -> Dictionary:
	var equip := {}
	for slot in SLOTS:
		equip[slot] = equipped(slot)
	return {"class": data["class"], "look": data.look, "equip": equip, "abilities": build().abilities, "talents": build().talents, "level": data.level,
		"specs": data.specs, "ult": build().ult, "gadgets": data.gadgets, "picks": data.picks, "golden": data.gold_toy and Mastery.is_golden(data), "rides": rides()}

# --- Gold, items, experience ---------------------------------------------------------

## Slow at the top: every level up there brings a gift, a path or a perk point worth waiting for.
func xp_needed(level: int = data.level) -> int: return 120 + 110 * (level - 1) + 3 * (level - 1) * (level - 1)

func begin_run() -> void:
	run = {"gold": 0, "xp": 0, "gems": 0, "items": [], "consumables": {}, "level_before": data.level, "sold": [], "seen": false, "spent": 0, "opened": [], "feats": [], "springs": 0}

## Coins paid during a mission; below zero gives change back.
func spend(coins: int) -> void:
	data.gold = maxi(data.gold - coins, 0)
	run.spent += coins
	save()

func gain_spring() -> void:
	data.springs += 1
	run.springs += 1
	save()

## Counts bosses that brought no masterwork. After enough of them the next one does.
func be_patient(drop: Dictionary) -> void:
	if drop.items.any(func(i): return i.rarity == 3):
		data.dry = 0
	elif drop.get("boss", false) and not drop.items.is_empty():
		data.dry += 1
		if data.dry > Loot.PATIENCE:
			var last: Dictionary = drop.items.pop_back()
			drop.items.append(Loot.make(last.id, 3, last.level))
			data.dry = 0

## Adds a drop from the host and saves it right away.
func collect(drop: Dictionary) -> void:
	data.gold += drop.gold
	run.gold += drop.gold
	var xp := Balance.learned(progress.still_worth(int(drop.xp)), data.level, run.level_before)
	for item in drop.items:
		item["new"] = true
		data.bag.append(item)
		run.items.append(item)
		met(item.id)
		if data.bag.size() > bag_size():
			_give_up(_least(item))
	for id in drop.consumables:
		run.consumables[id] = run.consumables.get(id, 0) + 1
		add_consumable(id, 1)
	for i in drop.get("springs", 0):
		gain_spring()
	Hardcore.found(xp)
	gain_xp(xp)
	save()

func gain_xp(xp: int) -> void:
	run.xp += xp
	data.xp += xp
	while data.xp >= xp_needed() and data.level < Stats.MAX_LEVEL:
		data.xp -= xp_needed()
		data.level += 1
		levelled_up.emit(data.level)

func count(id: String) -> int: return int(data.consumables.get(id, 0))

func add_consumable(id: String, by: int) -> void:
	data.consumables[id] = clampi(count(id) + by, 0, int(GameData.consumables()[id].stack))
	changed.emit()

func buy_consumable(id: String) -> bool:
	var kind: Dictionary = GameData.consumables()[id]
	if data.gold < Prices.thing(id, data.level) or count(id) >= kind.stack:
		return false
	data.gold -= Prices.thing(id, data.level)
	add_consumable(id, 1)
	save()
	return true

func mystery_price() -> int: return Prices.crate(data.level)

func crates_price(many: int) -> int: return Prices.crates(many, data.level)

## Opens some mystery crates. Finds up to the rarity `sell_to` that aren't better than yours are sold right away.
## Returns {items, sold: how many, gold}, or {} without the gold or the room.
func buy_crates(many: int, sell_to := -1) -> Dictionary:
	if data.bag.size() + many > bag_size() or not _pay(crates_price(many)):
		return {}
	var out := {"items": [], "sold": 0, "gold": 0}
	for i in many:
		var item := Loot.item(data.level, "crate")
		if item.rarity <= sell_to and not better(item) and not later(item):
			out.sold += 1
			out.gold += Stats.sell_value(item)
			continue
		item["new"] = true
		data.bag.append(item)
		out.items.append(item)
	data.gold += out.gold
	save(true)
	return out

func buy_mystery_item() -> Dictionary:
	if data.gold < mystery_price() or data.bag.size() >= bag_size():
		return {}
	data.gold -= mystery_price()
	var item := Loot.item(data.level, "crate")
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

func bag_size() -> int: return BAG_SIZE + POCKETS * int(data.pockets)

func buy_pocket() -> bool:
	if data.pockets >= Prices.POCKETS.size() or not _pay(Prices.at(Prices.POCKETS[data.pockets], data.level)):
		return false
	data.pockets += 1
	save()
	return true

# --- Fusing and trading --------------------------------------------------------------

## Two of the same kind and rarity become one of the next rarity.
func can_fuse(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and not b.is_empty() and a.uid != b.uid and a.id == b.id and a.rarity == b.rarity and a.rarity < 3 and _is_free(a) and _is_free(b)

## Two gilded things only become a masterwork around a Mainspring, which great bosses have.
static func needs_spring(a: Dictionary) -> bool: return int(a.rarity) == 2

func fuse(uid_a: String, uid_b: String) -> Dictionary:
	var a := find(uid_a)
	var b := find(uid_b)
	if not can_fuse(a, b) or (needs_spring(a) and data.springs < 1) or not _pay(Prices.fuse(a, b)):
		return {}
	if needs_spring(a):
		data.springs -= 1
	var made := Loot.make(a.id, a.rarity + 1, maxi(a.level, b.level))
	made["new"] = true
	if a.get("traded", false) or b.get("traded", false):
		made["traded"] = true      # or two swapped items would be a way around the limit
	data.bag.erase(a)
	data.bag.erase(b)
	data.bag.append(made)
	save()
	return made

## What it costs to wind something up to your own level, or 0 if it is there already.
func raise_price(item: Dictionary) -> int:
	if item.is_empty() or int(item.level) >= data.level or is_promised(item.uid):
		return 0
	return Prices.raise(item, data.level)

func raise(uid: String) -> bool:
	var item := find(uid)
	var price := raise_price(item)
	if price == 0 or not _pay(price):
		return false
	Loot.raise(item, data.level)
	save()
	return true

## Something a friend may get: not worn, not kept, and never traded before.
func can_trade(item: Dictionary) -> bool:
	return not item.is_empty() and _is_free(item) and not item.get("traded", false)

## Both sides of a swap have to be worth about the same.
static func fair_trade(a: Dictionary, b: Dictionary) -> bool:
	return a.rarity == b.rarity and absi(int(a.level) - int(b.level)) <= 3

## Gives one item away for another. Both players agreed; see the trade window.
func swap(uid: String, got: Dictionary) -> bool:
	var mine := find(uid)
	if trades_left() <= 0 or not can_trade(mine) or not fair_trade(mine, got):
		return false
	_exchange({"uid": uid, "got": got})
	save(true)
	return true

# A swap between two PCs has to survive a crash of either at any moment (see trade.gd). Each side first
# saves a promise: a ticket with what it gives and gets, after which the thing can't go anywhere else.
# The host then decides, saves that, and only then does anybody get anything.

func trades_left() -> int: return maxi(account.trades - account.trading.size(), 0)

func is_promised(uid: String) -> bool:
	return account.trading.values().any(func(half): return half.uid == uid)

## Says who decides about a swap, without telling anybody the token itself.
func trader_id() -> String: return ("trade:" + account.token).sha256_text().left(32)

func promise_trade(ticket: String, uid: String, got: Dictionary, host: String) -> bool:
	if account.trading.has(ticket):
		return account.trading[ticket].uid == uid
	var mine := find(uid)
	if trades_left() <= 0 or not can_trade(mine) or not fair_trade(mine, got):
		return false
	account.trading[ticket] = {"uid": uid, "got": got.duplicate(true), "host": host}
	if _saved():
		return true
	account.trading.erase(ticket)
	return false

## The host has decided. Returns whether it is safely saved.
func settle_trade(ticket: String, yes: bool) -> bool:
	var half: Dictionary = account.trading.get(ticket, {})
	account.trading.erase(ticket)
	if yes and not half.is_empty():
		_exchange(half)
	return _saved()

## Host only: the moment a swap is decided. The decision, and the host's own half (`mine`, or ""), go into
## one save, so there is nothing in between. `others`: tickets of guests who still have to hear about it.
func decide_trade(others: Array, mine: String) -> bool:
	var half: Dictionary = account.trading.get(mine, {})
	for ticket in others:
		account.trade_log[ticket] = true
	account.trading.erase(mine)
	var undo := _exchange(half) if not half.is_empty() else Callable()
	if _saved():
		return true
	for ticket in others:
		account.trade_log.erase(ticket)
	if not half.is_empty():
		undo.call()
		account.trading[mine] = half
	return false

## A guest has its half: nobody will ask about this ticket again.
func forget_trade(ticket: String) -> void:
	if account.trade_log.erase(ticket):
		save()

## The toy that promised it may not be the one being played any more. Returns how to take it back.
func _exchange(half: Dictionary) -> Callable:
	for hero in account.characters + [data]:
		if hero == null:
			continue
		for i in hero.bag.size():
			var mine: Dictionary = hero.bag[i]
			if mine.uid != half.uid:
				continue
			var item: Dictionary = half.got.duplicate(true)
			_fill_item(item)
			item.uid = "%x%x" % [Time.get_ticks_usec(), randi()]
			item["traded"] = true
			item["new"] = true
			var before: int = account.trades
			account.trades = maxi(before - 1, 0)
			hero.bag.remove_at(i)
			hero.bag.append(item)
			return func():
				hero.bag.erase(item)
				hero.bag.insert(i, mine)
				account.trades = before
	return func(): pass

## Writes everything now and says whether it worked.
func _saved() -> bool:
	flush()
	var good := _dirty == 0.0
	changed.emit()
	return good

# --- Things every character shares ---------------------------------------------------

func add_gems(many: int) -> void:
	account.gems += many
	run.gems += many
	save()

static func gem_price(part: String, choice: String) -> int: return Prices.look(part, choice)

## What stands between this profile and a ride of the world map: {owned, world, boss}. A ride is won by beating
## the main boss of its world, never bought. `boss` is an id for GameData.enemies(), "" for the wagon everybody has.
func ride(id: String) -> Dictionary:
	var world: String = GameData.looks().ride_worlds.get(id, "")
	var boss: String = GameData.world(world).boss if world != "" else ""
	return {"owned": id == "wagon" or boss != "" and progress.has_beaten(boss), "world": world, "boss": boss}

## The rides this profile has won. The wagon isn't among them: everybody has it.
func rides() -> Array: return GameData.looks().ride_worlds.keys().filter(func(id): return ride(id).owned)

func owns(part: String, choice: String) -> bool:
	if part == "ride":
		return ride(choice).owned
	if Prices.look_info(part, choice).get("pioneer", false):
		return is_pioneer()
	return gem_price(part, choice) == 0 or (choice in account.pets if part == "pet" else "%s:%s" % [part, choice] in account.cosmetics)

## Somebody who played before 1.0. The Pioneer set is theirs, and nobody else can ever get it.
func is_pioneer() -> bool: return account.pioneer.has("since")

## The world that has to open before this look can be bought, or "". What is owned stays owned.
func look_waits(part: String, choice: String) -> String:
	var world: String = Prices.look_info(part, choice).get("world", "")
	return world if world != "" and not owns(part, choice) and not progress.may_enter(world) else ""

## Worlds whose looks came to the mirror and nobody has looked at yet.
func new_looks() -> Array:
	return Progress.order().slice(1).filter(func(w): return is_unlocked(w) and not w in account.looks_seen and Prices.sells(w))

func saw_looks(world_id: String) -> void:
	if world_id in new_looks():
		_once("looks_seen", world_id)

func buy_cosmetic(part: String, choice: String) -> bool:
	var price := gem_price(part, choice)
	if part == "ride" or owns(part, choice) or price == 0 or look_waits(part, choice) != "" or account.gems < price:
		return false
	account.gems -= price
	if part == "pet":
		account.pets.append(choice)
	else:
		account.cosmetics.append("%s:%s" % [part, choice])
	save()
	return true

# Opening worlds, wins, medals and secrets are in progress.gd. These are its short calls.

func is_unlocked(world_id: String) -> bool: return progress.is_unlocked(world_id)
func won(world_id: String, difficulty: int, boss := "") -> void: progress.won(world_id, difficulty, boss)
func medal(boss: String, difficulty: int) -> void: progress.medal(boss, difficulty)
func found_secret(world_id: String) -> void: progress.found_secret(world_id)

## Something hidden was found. True the first time; the sticker album keeps it.
func find_sticker(id: String) -> bool: return _once("stickers", id)

## A scene of the story was seen, so the story book can show it again. True the first time.
func saw_scene(id: String) -> bool: return _once("scenes", id)

func _once(list: String, id: String) -> bool:
	if id in account[list]:
		return false
	account[list].append(id)
	save()
	return true

## The collector's book: enemies, bosses and items, by id. Saved with the mission, not on every hit.
func met(id: String, many := 1) -> void: account.met[id] = int(account.met.get(id, 0)) + many

## What you did in a mission counts for your class's feats. Tells about the finished ones.
signal feat_done(text: String, golden: bool)

func note_feats(counts: Dictionary, victory: bool, world_id: String, difficulty: int) -> void:
	if not GameData.classes().has(data["class"]):
		return
	for feat in Mastery.note(data, counts, victory, world_id, difficulty):
		if Bots.took_part():
			data.feats["bots:" + feat.id] = 1.0
		run.feats.append([feat.text, Mastery.is_golden(data)])
		feat_done.emit(feat.text, Mastery.is_golden(data))
	save(true)

# --- Sorting out the bag -------------------------------------------------------------
# Items may carry two marks of their own, "keep" and "new". Older saves simply don't have them.

func is_kept(item: Dictionary) -> bool: return item.get("keep") is bool and item.keep

func is_new(item: Dictionary) -> bool: return item.get("new") is bool and item["new"]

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

## How much stronger the chosen build gets with this item: 1.1 is a tenth stronger. `level` asks about later.
func gain(item: Dictionary, level: int = data.level) -> float:
	var now := loadout()
	now.level = level
	var then := now.duplicate(true)
	then.equip[GameData.items()[item.id].slot] = item
	return Stats.score(then) / Stats.score(now)

## Clearly better than what the chosen build wears, or useful in an empty place.
func better(item: Dictionary) -> bool:
	var worn := equipped(GameData.items()[item.id].slot)
	return worn.get("uid", "") != item.uid and not Stats.too_high(item, data.level) and gain(item) > (1.001 if worn.is_empty() else 1.05)

## Too strong for you today, but better than what you wear once you reach its level.
func later(item: Dictionary) -> bool:
	return int(item.level) > data.level and not better(item) and gain(item, int(item.level)) > 1.05

## Everything in the bag that is better than what you wear.
func stronger() -> Array: return data.bag.filter(better)

func _is_free(item: Dictionary) -> bool: return not is_kept(item) and not is_equipped_anywhere(item.uid) and not is_promised(item.uid)

## What can go in one sweep, up to a rarity: nothing kept, nothing any build wears, nothing better.
func sellable(max_rarity := 1) -> Array:
	return data.bag.filter(func(item): return item.rarity <= max_rarity and _is_free(item) and not better(item) and not later(item))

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
		if not better(item) and not later(item):
			return item
	return free[0] if free else fresh_one

func _give_up(item: Dictionary) -> void:
	data.bag = data.bag.filter(func(other): return other.uid != item.uid)
	data.gold += Stats.sell_value(item)
	run.sold.append(item)
