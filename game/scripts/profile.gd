extends Node
## Your saved character: gold, items, builds and looks. Lives on your PC and goes with you
## into any friend's game. Everything you pick up is saved at once, even if the mission fails.

signal changed
signal levelled_up(level: int)

const BUILDS := 3
const BAG_SIZE := 60
const SLOTS := ["weapon", "armor", "charm"]

var data := {}
var run := {}      ## what you gained in the current mission: {gold, xp, items: [], consumables: {}, level_before}
var _path := "user://profile.json"

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autopilot="):
			_path = ""      # test players never touch your real save
	_load()
	begin_run()

func _fresh() -> Dictionary:
	var sword := Loot.make("tin_sword", 0, 1)
	var vest := Loot.make("felt_vest", 0, 1)
	var wand := Loot.make("spark_wand", 0, 1)
	var cleaver := Loot.make("crate_cleaver", 0, 1)
	var builds := []
	for i in BUILDS:
		var weapon: Dictionary = [sword, cleaver, wand][i]
		builds.append({"name": ["Brawler", "Crusher", "Tinkerer"][i], "equip": {"weapon": weapon.uid, "armor": vest.uid, "charm": ""},
			"abilities": ["whirl", "leap"], "talents": {"might": 0, "vigor": 0, "tempo": 0}})
	return {"v": 1, "name": "Player", "gold": 30, "xp": 0, "level": 1, "wins": 0, "best": 0,
		"look": {"head": 0, "body": 0, "legs": 0, "hat": 0, "cape": 0, "dye": 0, "key": 0},
		"bag": [sword, vest, wand, cleaver], "builds": builds, "build": 0,
		"consumables": {"oil_can": 2, "firecracker": 1}, "last_host": {}, "volume": {"music": 0.7, "sfx": 0.9}}

func _load() -> void:
	data = _fresh()
	if _path == "" or not FileAccess.file_exists(_path):
		return
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path))
	if saved is Dictionary and saved.get("v") == 1:
		data.merge(saved, true)
		for item in data.bag:
			item.rarity = int(item.rarity)
			item.level = int(item.level)
		for key in ["gold", "xp", "level", "wins", "best", "build"]:
			data[key] = int(data[key])
	else:
		DirAccess.copy_absolute(_path, _path + ".broken")   # never throw away a save we can't read

func save() -> void:
	if _path != "":
		# Write aside first, so a crash can't leave half a save.
		var file := FileAccess.open(_path + ".new", FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(data, "\t"))
			file.close()
			DirAccess.rename_absolute(_path + ".new", _path)
	changed.emit()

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

func change_talent(id: String, by: int) -> void:
	var now := int(build().talents[id])
	if by > 0 and (talent_points_free() < by or now + by > Stats.TALENT_MAX) or now + by < 0:
		return
	build().talents[id] = now + by
	save()

func set_look(part: String, value: int) -> void:
	data.look[part] = value
	save()

## What other players and the host need to know about you.
func loadout() -> Dictionary:
	var equip := {}
	for slot in SLOTS:
		equip[slot] = equipped(slot)
	return {"look": data.look, "equip": equip, "abilities": build().abilities, "talents": build().talents, "level": data.level}

# --- Gold, items, experience ---------------------------------------------------------

func xp_needed(level: int = data.level) -> int: return 120 + 110 * (level - 1)

func begin_run() -> void:
	run = {"gold": 0, "xp": 0, "items": [], "consumables": {}, "level_before": data.level}

## Adds a drop from the host and saves it right away.
func collect(drop: Dictionary) -> void:
	data.gold += drop.gold
	run.gold += drop.gold
	run.xp += drop.xp
	for item in drop.items:
		if data.bag.size() < BAG_SIZE:
			data.bag.append(item)
		else:
			data.gold += Stats.sell_value(item)     # a full bag sells the extra automatically
		run.items.append(item)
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
	data.bag.append(item)
	save()
	return item

func sell(uid: String) -> bool:
	var item := find(uid)
	if item.is_empty() or is_equipped_anywhere(uid):
		return false
	data.gold += Stats.sell_value(item)
	data.bag.erase(item)
	save()
	return true
