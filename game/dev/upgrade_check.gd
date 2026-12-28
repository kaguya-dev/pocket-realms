extends Node
## Development only: loads the save it finds (put a COPY of an older one into the test's data folder first) and says
## what became of it. The same file again as upgrade_before.json is what it compares with. XDG_DATA_HOME_TEST=/abs/folder tools/run --headless res://dev/upgrade_check.tscn -- --port=N

const PRIVATE := ["token", "last_host", "trading", "trade_log", "name"]      ## somebody's real save: these are never printed

func _same(a: Variant, b: Variant) -> bool: return JSON.parse_string(JSON.stringify(a)) == JSON.parse_string(JSON.stringify(b))

## Builds without the mark for settled points, which is new.
func _plain(key: String, what: Variant) -> Variant:
	return what.map(func(b): var out: Dictionary = b.duplicate(); out.erase("firm"); return out) if key == "builds" and what is Array else what

func _ready() -> void:
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://upgrade_before.json")) if FileAccess.file_exists("user://upgrade_before.json") else {}
	var now := Profile.account
	var bad := 0
	for i in 5:
		var old: Variant = before.characters[i] if before.has("characters") else null
		var toy: Variant = now.characters[i]
		if old == null:
			continue
		var same: bool = toy != null and toy["class"] == old["class"] and int(toy.level) == int(old.level) and int(toy.gold) >= int(old.gold) and toy.bag.size() == old.bag.size() and toy.xp <= Profile.xp_needed(int(toy.level))
		bad += int(not same)
		print("%s  toy %d: %s, level %d, %d gold, %d things (was level %d, %d gold, %d things)" % ["PASS" if same else "FAIL", i, toy["class"], toy.level, toy.gold, toy.bag.size(), old.level, old.gold, old.bag.size()])
		print("      points free %d, paths waiting %s" % [Profile.talent_points_free() if i == int(now.current) else -1, Profile.paths_waiting() if i == int(now.current) else []])
	var kept: bool = int(now.gems) == int(before.get("gems", 0)) + int(now.pioneer.get("gems", 0)) and now.beaten.size() == before.get("beaten", {}).size() and now.cosmetics.size() >= before.get("cosmetics", []).size()
	print("%s  gems, worlds and cosmetics are there (%d, %s, %d)" % ["PASS" if kept else "FAIL", now.gems, now.beaten, now.cosmetics.size()])
	var all_kept := true
	var says := "FAIL " if before and int(before.v) >= 4 else "older"      # what the older steps change is no mistake
	for key in before:      # everything the file held, as it was; numbers come back from JSON as decimals
		var same: bool = key in ["v", "characters", "gems"] or key == "token" and before.token == "" or _same(now.get(key), before[key]) \
			or key == "scenes" and before.scenes.all(func(x): return x in now.scenes) or key == "medals" and before.medals.keys().all(func(b): return int(now.medals.get(b, 0)) >= int(before.medals[b]))
		all_kept = all_kept and same
		if not same: print("%s %s changed%s" % [says, key, "" if key in PRIVATE else ": was %s, is %s" % [before[key], now.get(key)]])
	for i in 5:
		if not before.has("characters") or before.characters[i] == null: continue
		for key in before.characters[i]:
			var same: bool = key in ["offers", "free_resets"] or key == "look" and before.characters[i].look.keys().all(func(k): return _same(now.characters[i].look.get(k), before.characters[i].look[k])) or _same(_plain(key, now.characters[i].get(key)), _plain(key, before.characters[i][key]))
			all_kept = all_kept and same
			if not same: print("%s toy %d: %s changed%s" % [says, i, key, "" if key in PRIVATE else ": was %s, is %s" % [str(before.characters[i][key]).left(300), str(now.characters[i].get(key)).left(300)]])
	print("      open: %s, %d gears, shut again: %s, goes on with %s, letter %s, aside: %s" % [Progress.order().filter(Profile.is_unlocked), Profile.progress.gears(), now.pioneer.get("shut"), Profile.progress.next_goal(), RoadLetter.due(), not Profile.left_aside().is_empty()])
	for w in Progress.order(): print("      %s: %s" % [w, Progress.gears_of(w).filter(func(g): return Profile.progress.has_gear(w, g))])
	print("%s  every other word of the file is as it was" % ["PASS" if all_kept else says])
	var copies := Array(DirAccess.get_files_at("user://")).filter(func(f): return f.begins_with("profile.before-v%d." % Profile.VERSION))
	var copied: bool = not before or int(before.v) == Profile.VERSION or copies.any(func(f): return FileAccess.get_file_as_string("user://" + f) == FileAccess.get_file_as_string("user://upgrade_before.json"))
	print("%s  the old file was copied first: %s" % ["PASS" if copied else "FAIL", copies])
	Profile.flush()
	var once := FileAccess.get_file_as_string("user://profile.json")
	Profile._load()
	Profile.flush()
	var stays: bool = int(Profile.account.v) == Profile.VERSION and JSON.parse_string(once) == JSON.parse_string(FileAccess.get_file_as_string("user://profile.json"))
	print("%s  opening it again changes nothing" % ["PASS" if stays else "FAIL"])
	print("UPGRADE CHECK %s" % ("PASS" if bad == 0 and kept and (all_kept or says == "older") and copied and stays and before else "FAIL"))
	Profile.save(true)
	await get_tree().create_timer(1.5).timeout
	get_tree().quit()
