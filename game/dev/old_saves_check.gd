extends Node
## Development only: what becomes of saves from older versions. Checks every .json in a folder of made-up saves
## (tools/old_saves/make writes them with the old versions' own code), and a few broken ones made from them.
##   tools/run --headless res://dev/old_saves_check.tscn -- --autopilot= --port=N --from=/abs/folder
## It never prints names or tokens.

const FILE := "user://old_saves_check.json"
const FIRST := ["forest", "haunted", "future"]

var failures := 0
var _from := ""

func ok(good: bool, what: String) -> void:
	if not good:
		print("FAIL  %s" % what)
	failures += 0 if good else 1

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="): _from = arg.get_slice("=", 1)
	Profile._path = FILE
	var all := Array(DirAccess.get_files_at(_from)).filter(func(f): return f.ends_with(".json"))
	for file: String in all:
		_one(file, FileAccess.get_file_as_string(_from.path_join(file)))
	if all:
		var best: Array = all.filter(func(f): return "three_worlds" in f)
		_cut(FileAccess.get_file_as_string(_from.path_join(best[-1] if best else all[-1])))
		await _aside(FileAccess.get_file_as_string(_from.path_join(best[-1] if best else all[-1])))
	_new_one()
	_clean()
	Profile._path = ""
	print("OLD SAVES CHECK %s files=%d failures=%d" % ["PASS" if failures == 0 and all else "FAIL", all.size(), failures])
	get_tree().quit(1 if failures or all.is_empty() else 0)

func _clean() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("old_saves_check"):
			DirAccess.remove_absolute("user://" + file)

func _write(text: String, path := FILE) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _start_again() -> void:
	Net.last_message = ""
	Profile._backed_up = -Profile.BACKUP_EVERY
	Profile._load()

func _number(from: Variant) -> int: return int(from) if from is float or from is int else 0

## What the old game showed as open, from its own words.
func _was_open(old: Dictionary) -> Array:
	var beaten: Dictionary = old.get("beaten", {})
	var won := func(w): return _number(beaten.get(w)) > 0
	var out := FIRST.duplicate()
	if FIRST.all(won): out.append("frozen")
	if FIRST.all(func(w): return w in old.get("secrets", [])): out.append("desert")
	if won.call("frozen") and won.call("desert"): out.append("table")
	if won.call("table"): out.append("library")
	return out

func _one(file: String, text: String) -> void:
	var before := failures
	_clean()
	_write(text)
	var old: Dictionary = JSON.parse_string(text)
	_start_again()
	Profile.flush()
	var now := Profile.account
	var beaten: Dictionary = old.get("beaten", {})
	for i in old.characters.size():
		var was: Variant = old.characters[i]
		var toy: Variant = now.characters[i]
		if was == null:
			ok(toy == null, "%s: no toy came from nowhere" % file)
			continue
		var things: int = toy.bag.size() + toy.get("unknown", []).size()
		ok(toy.name == was.name and int(toy.level) == int(was.level) and int(toy.gold) == int(was.gold) and int(toy.xp) == int(was.xp) and int(toy.wins) == int(was.wins) and things == was.bag.size() + was.get("unknown", []).size(),
			"%s: toy %d keeps its level, gold and things (level %d, %d gold, %d things)" % [file, i, toy.level, toy.gold, things])
		ok(toy["class"] == was["class"] or was["class"] == "maker" and toy["class"] == "", "%s: toy %d keeps its class" % [file, i])
		ok(toy.look.hat == was.look.hat and toy.look.horns == was.look.horns and toy.look.hair == was.look.hair, "%s: toy %d keeps its look" % [file, i])
		ok(toy.free_resets == 1 and toy.offers == {} and toy.builds.size() == was.builds.size(), "%s: toy %d has one free reset, new offers and its builds" % [file, i])
	for list in ["cosmetics", "pets", "stickers", "scenes", "secrets", "bosses"]:
		ok(old.get(list, []).all(func(x): return x in now[list]), "%s: %s are all there" % [file, list])
	ok(old.get("medals", {}).keys().all(func(b): return _number(now.medals.get(b)) >= _number(old.medals[b])) and beaten.keys().all(func(w): return _number(now.beaten.get(w)) == _number(beaten[w])), "%s: medals and wins are there" % file)
	ok(old.get("trading", {}).keys() == now.trading.keys(), "%s: a promise stays one" % file)
	for key in old:
		ok(now.has(key), "%s: %s is not lost" % [file, key])
	# The road.
	var open := Progress.order().filter(Profile.is_unlocked)
	var shut := _was_open(old).filter(func(w): return not w in open)
	ok(open[0] == "forest" and beaten.keys().all(func(w): return w in open), "%s: what was won stays open: %s" % [file, open])
	ok(now.pioneer.shut.size() == shut.size() and shut.all(func(w): return w in now.pioneer.shut), "%s: what shuts is noted: %s, %s" % [file, shut, now.pioneer])
	ok(int(now.gems) == _number(old.get("gems")) + OldSaves.PAID * shut.size(), "%s: and paid for (%d, was %d)" % [file, now.gems, _number(old.get("gems"))])
	var gears := 0
	for w: String in Progress.order():      # counted once more, from the old file alone
		var many := int(w in old.get("secrets", [])) + int(_number(beaten.get(w)) >= 3) + int(_number(beaten.get(w)) >= 4)
		for boss: String in Progress.rungs(w):
			many += int(_number(old.get("medals", {}).get(boss)) > 0 or boss in old.get("bosses", []) or boss == Progress.rungs(w)[3] and _number(beaten.get(w)) > 0 \
				or w == "desert" and boss == "d_knight" and _number(beaten.get(w)) > 0 and not Progress.rungs(w).any(func(b): return b in old.get("bosses", []) or old.get("medals", {}).has(b)))
		ok(many == Profile.progress.gears(w), "%s: %s has %d gears, should be %d" % [file, w, Profile.progress.gears(w), many])
		gears += many
	ok(gears == Profile.progress.gears(), "%s: all together" % file)
	for ride: String in GameData.looks().ride_worlds:
		ok(_number(beaten.get(GameData.looks().ride_worlds[ride])) == 0 or Profile.ride(ride).owned, "%s: the ride %s is still theirs" % [file, ride])
	ok(Profile.is_pioneer() and OldSaves.PARTS.keys().all(func(p): return Profile.owns(p, OldSaves.PARTS[p])) and (RoadLetter.due() or not Profile.has_character()), "%s: a pioneer, who gets a letter" % file)
	ok(Array(DirAccess.get_files_at("user://")).any(func(f): return f.begins_with("old_saves_check.before-v5") and FileAccess.get_file_as_string("user://" + f) == text), "%s: the old file was copied first" % file)
	# And again, twice, and after playing on.
	var once := FileAccess.get_file_as_string(FILE)
	for i in 2:
		_start_again()
		Profile.flush()
		ok(JSON.parse_string(FileAccess.get_file_as_string(FILE)) == JSON.parse_string(once), "%s: opening it again changes nothing" % file)
	_clean()      # the same file always becomes the same
	_write(text)
	_start_again()
	Profile.flush()
	var other: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var first: Dictionary = JSON.parse_string(once)
	other.token = first.token
	ok(other == first, "%s: and it always becomes the same" % file)
	if Profile.has_character():
		Profile.set_look("hat", "pioneer")
		Profile.account.pioneer.told = true
		var goal := Profile.progress.next_goal()
		if goal and GameData.enemies().has(goal.gear):
			Profile.won(goal.world, 0, goal.gear)
		Profile.flush()
		_start_again()
		ok(Profile.data.look.hat == "pioneer" and not RoadLetter.due() and (goal.is_empty() or Profile.progress.next_goal() != goal), "%s: the game goes on from there" % file)
	print("%s  %s: open %s, %d gears, %d gems, shut %s" % ["PASS" if failures == before else "FAIL", file, open, gears, now.gems, shut])

## Written only by half, with a good backup beside it.
func _cut(text: String) -> void:
	_clean()
	_write(text.left(text.length() / 2))
	_write(text, FILE + ".bak")
	_start_again()
	ok(Profile.has_character() and Profile.is_pioneer() and Profile.account.v == Profile.VERSION and Net.last_message != "", "a save cut in half comes back from its copy")

## 0.7 can't read a save of 0.8: it puts it aside and begins its own. Back in 0.8, the old one is offered.
func _aside(text: String) -> void:
	_clean()
	_write(text)
	_start_again()
	Profile.data.gold = 4321
	Profile.save(true)
	DirAccess.rename_absolute(FILE, "user://old_saves_check.unreadable.2026-12-28T01-00-00.json")
	await get_tree().create_timer(1.1).timeout
	_write(JSON.stringify({"v": 4, "current": 0, "characters": [{"name": "New", "class": "guard", "gold": 5, "level": 1, "bag": [], "builds": [], "look": {}}, null, null, null, null]}))
	DirAccess.remove_absolute(FILE + ".bak")
	_start_again()
	var found := Profile.left_aside()
	ok(Profile.data.gold == 5 and not found.is_empty() and found.toys == 2 and found.level == 9, "a save that an older game put aside is found: %s toys, level %s" % [found.get("toys"), found.get("level")])
	Profile.leave_aside(found.file)
	_start_again()
	ok(Profile.left_aside().is_empty(), "nobody is asked twice")
	Profile.account.left_aside = []
	ok(Profile.bring_back(found.file) and Profile.data.gold == 4321, "it can be brought back")
	ok(Array(DirAccess.get_files_at("user://")).any(func(f): return f.begins_with("old_saves_check.before-return")), "and the other one is kept")
	_start_again()
	ok(Profile.data.gold == 4321 and Profile.left_aside().is_empty() and Net.last_message == "", "for good")

## Every save made before 1.0 has the mark, also a new one.
func _new_one() -> void:
	_clean()
	_start_again()
	Profile.create_character(0, "guard", "Ana", {})
	Profile.flush()
	_start_again()
	ok(Profile.is_pioneer() and Profile.account.pioneer.since == str(ProjectSettings.get_setting("application/config/version")) and not RoadLetter.due(), "a new save of 0.x is a pioneer's, too, without a letter")
	ok(Progress.order().filter(Profile.is_unlocked) == ["forest"] and Profile.account.gems == 0, "and begins at the beginning")
