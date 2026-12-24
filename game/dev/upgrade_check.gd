extends Node
## Development only: loads the save it finds (put a COPY of an older one into the test's data folder first) and says
## what became of it. XDG_DATA_HOME_TEST=/abs/folder tools/run --headless res://dev/upgrade_check.tscn -- --port=N

func _ready() -> void:
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://upgrade_before.json")) if FileAccess.file_exists("user://upgrade_before.json") else {}
	var now := Profile.account
	var bad := 0
	for i in 5:
		var old: Variant = before.get("characters", [])[i] if before else null
		var toy: Variant = now.characters[i]
		if old == null:
			continue
		var same: bool = toy != null and toy["class"] == old["class"] and int(toy.level) == int(old.level) and int(toy.gold) >= int(old.gold) and toy.bag.size() == old.bag.size() and toy.xp <= Profile.xp_needed(int(toy.level))
		bad += int(not same)
		print("%s  toy %d: %s, level %d, %d gold, %d things (was level %d, %d gold, %d things)" % ["PASS" if same else "FAIL", i, toy["class"], toy.level, toy.gold, toy.bag.size(), old.level, old.gold, old.bag.size()])
		print("      points free %d, paths waiting %s" % [Profile.talent_points_free() if i == int(now.current) else -1, Profile.paths_waiting() if i == int(now.current) else []])
	var kept: bool = int(now.gems) == int(before.get("gems", 0)) and now.beaten.size() == before.get("beaten", {}).size() and now.cosmetics.size() >= before.get("cosmetics", []).size()
	print("%s  gems, worlds and cosmetics are there (%d, %s, %d)" % ["PASS" if kept else "FAIL", now.gems, now.beaten, now.cosmetics.size()])
	print("UPGRADE CHECK %s" % ("PASS" if bad == 0 and kept and before else "FAIL"))
	Profile.save(true)
	await get_tree().create_timer(1.5).timeout
	get_tree().quit()
