extends Node
## Development only: saves that survive crashes, damage and other versions. Works on its own file.
##   tools/run --headless res://dev/save_check.tscn -- --autopilot= --port=25350
## It starts copies of itself that collect loot and save as fast as they can, and kills them.

const FILE := "user://save_check.json"
const KILLS := 25

var failures := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func _ready() -> void:
	Profile._path = FILE
	if "--role=saver" in OS.get_cmdline_user_args():
		_be_saver()
		return
	_clean()
	_five_heroes()
	await _killed()
	_damaged()
	_strange()
	_clean()
	await _set_aside()
	_clean()
	Profile._path = ""
	print("SAVE CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _clean() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("save_check"):
			DirAccess.remove_absolute("user://" + file)

func _write(text: String, path := FILE) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _start_again() -> void:
	Net.last_message = ""
	Profile._backed_up = -Profile.BACKUP_EVERY
	Profile._load()

func _aside() -> int:
	return Array(DirAccess.get_files_at("user://")).filter(func(f): return f.begins_with("save_check.unreadable")).size()

func _five_heroes() -> void:
	Profile._load()
	for i in 5:
		Profile.create_character(i, GameData.classes().keys()[i], "Hero %d" % i, {})
		for n in 40:
			Profile.collect({"gold": 10 + i, "xp": 5, "items": [Loot.item(9)], "consumables": []})
		Profile.set_keep(Profile.data.bag[-1].uid, true)
	Profile.flush()
	var before := JSON.stringify(Profile.account)
	var start := Time.get_ticks_usec()
	Profile.flush()
	print("five full heroes: %d KB, saved in %.1f ms" % [before.length() / 1024, (Time.get_ticks_usec() - start) / 1000.0])
	_start_again()
	ok(JSON.stringify(JSON.parse_string(JSON.stringify(Profile.account))) == JSON.stringify(JSON.parse_string(before)), "five heroes with full bags survive a restart")
	ok(Profile.is_kept(Profile.data.bag[-1]) and Profile.is_new(Profile.data.bag[-1]), "keep and new too")

# --- Killed while saving ----------------------------------------------------------------------

## Collects one gold at a time and saves at once. Says how much is safe in a file of its own.
func _be_saver() -> void:
	Profile._load()
	var parent := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--parent=") and DirAccess.dir_exists_absolute("/proc/self"):
			parent = "/proc/" + arg.get_slice("=", 1)
	while parent == "" or DirAccess.dir_exists_absolute(parent):      # a check that was stopped leaves nobody behind
		Profile.collect({"gold": 1, "xp": 0, "items": [Loot.item(3)], "consumables": []})
		Profile._backed_up = -Profile.BACKUP_EVERY
		Profile.flush()
		var note := FileAccess.open("user://save_check.told.tmp", FileAccess.WRITE)
		note.store_string(str(Profile.data.gold))
		note.close()
		DirAccess.rename_absolute("user://save_check.told.tmp", "user://save_check.told")
	get_tree().quit()

func _killed() -> void:
	Profile.use_character(0)
	Profile.flush()
	var bad := 0
	var lost := 0
	var saves := 0
	for i in KILLS:
		var from: int = Profile.data.gold
		var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"),
			"res://dev/save_check.tscn", "--", "--autopilot=", "--port=25351", "--role=saver", "--parent=%d" % OS.get_process_id()])
		var old := FileAccess.get_file_as_string("user://save_check.told")
		for n in 600:      # however long the game takes to start, it has to be in the middle of saving
			await get_tree().create_timer(0.02).timeout
			if FileAccess.get_file_as_string("user://save_check.told") != old:
				break
		await get_tree().create_timer(randf() * 0.4).timeout
		OS.kill(pid)
		await get_tree().create_timer(0.05).timeout
		_start_again()
		var told := int(FileAccess.get_file_as_string("user://save_check.told"))
		bad += 0 if Net.last_message == "" and Profile.characters().all(func(c): return c != null) else 1
		lost += maxi(told - int(Profile.data.gold), 0)
		saves += maxi(int(Profile.data.gold) - from, 0)
	ok(saves > KILLS, "killed %d times during %d saves" % [KILLS, saves])
	ok(bad == 0 and lost == 0, "nothing that was saved is lost (%d damaged, %d gold gone)" % [bad, lost])

# --- Damage --------------------------------------------------------------------------------------

func _damaged() -> void:
	Profile.flush()
	_start_again()
	Profile.flush()
	var good := FileAccess.get_file_as_string(FILE)
	var gold: int = Profile.data.gold
	for text: String in ["", "{", good.left(good.length() / 2), "null", "[]", "{\"v\": 2}", "{\"v\": 2, \"characters\": 7}", "xx" + good, "{\"v\": 99, \"characters\": []}"]:
		var count := _aside()
		_write(good, FILE + ".bak")
		_write(text)
		DirAccess.remove_absolute(FILE + ".new")
		_start_again()
		ok(Profile.data.gold == gold and Profile.has_character() and Net.last_message != "" and _aside() == count + 1, "'%s...' falls back to the backup" % text.left(12).c_escape())
		Profile.flush()
		Profile._backed_up = -Profile.BACKUP_EVERY
		OS.delay_msec(1050)          # the copies are named by the second
	DirAccess.remove_absolute(FILE)
	_write(good, FILE + ".new")
	_start_again()
	ok(Profile.data.gold == gold, "stopped between two files, the new one counts")
	DirAccess.remove_absolute(FILE)
	DirAccess.remove_absolute(FILE + ".new")
	DirAccess.remove_absolute(FILE + ".bak")
	_write("{ broken")
	_start_again()
	ok(not Profile.has_character() and Net.last_message != "", "without any backup you are told, and the file is kept")

## An older game couldn't read our save and put it aside. Its name says when that was, its date when it was written.
func _set_aside() -> void:
	var hero := func(gold: int, v := Profile.VERSION) -> String: return JSON.stringify({"v": v, "current": 0, "characters": [{"name": "Ana", "class": "guard", "gold": gold, "level": 7}, null, null, null, null]})
	var aside := "user://save_check.unreadable.2026-12-27T10-00-0%d.json"
	_write("{ broken", aside % 9)
	_start_again()
	ok(not Profile.has_character() and Net.last_message == "", "a broken file that lies aside is no save")
	_write(hero.call(11), FILE + ".bak")
	await get_tree().create_timer(1.1).timeout      # dates are whole seconds
	_write(hero.call(22), aside % 1)
	await get_tree().create_timer(1.1).timeout
	_write(hero.call(33), aside % 2)
	_start_again()
	ok(Profile.data.gold == 33 and Net.last_message != "", "without a save, the newest one that was put aside comes back, before an older backup")
	ok(FileAccess.file_exists(FILE) and _aside() == 2, "in its old place, and only that one")
	_start_again()
	ok(Profile.data.gold == 33 and Net.last_message == "", "once")
	DirAccess.remove_absolute(FILE)
	await get_tree().create_timer(1.1).timeout
	_write(hero.call(44), FILE + ".bak")
	_start_again()
	ok(Profile.data.gold == 44, "a newer backup goes before it")
	_write(hero.call(55))
	_start_again()
	ok(Profile.data.gold == 55 and Net.last_message == "" and _aside() == 2, "and a save that is there before everything")
	_write(hero.call(66, 99), FILE)
	DirAccess.remove_absolute(FILE + ".bak")
	_start_again()
	ok(Profile.data.gold == 22, "a save from a newer game makes room for the one we can read")
	_clean()
	_write(hero.call(77, 4), aside % 3)
	_start_again()
	Profile.flush()
	ok(Profile.data.gold == 77 and Profile.account.v == Profile.VERSION and Array(DirAccess.get_files_at("user://")).any(func(f): return f.begins_with("save_check.before-v5")), "an old one is copied and turned into a new one")

## Files that can be read but are wrong inside, or come from a game that knows more.
func _strange() -> void:
	_write(JSON.stringify({"v": 2, "current": 1, "season": {"pass": 3}, "volume": 4, "bosses": ["b_chef", 7, null, "later_boss"], "last_host": null, "characters": [null, {"name": "Later", "class": "guard", "gold": 50, "xp": 1, "level": 4, "pet": "owl",
		"bag": [{"id": "moon_hammer", "rarity": 5, "level": 9, "uid": "m"}, {"id": "tin_sword", "rarity": 1, "level": 2, "uid": "t", "affixes": [], "polish": 7}, {"id": "ruby_gear"}, 5],
		"builds": [{"name": "A", "equip": {"weapon": "t", "armor": null}, "abilities": ["teleport", "leap"], "talents": {"might": 1}}, 3]}]}))
	_start_again()
	Profile.save(true)
	_start_again()
	var d: Dictionary = Profile.data
	ok(d.name == "Later" and d.gold == 50 and d.level == 4 and Profile.equipped("weapon").id == "tin_sword", "a file from a newer game loads")
	ok(d.pet == "owl" and Profile.account.season == {"pass": 3.0} and Profile.find("t").polish == 7.0, "and keeps what we don't know")
	ok(d.get("unknown", []).size() == 1 and d.unknown[0].id == "moon_hammer" and d.bag.size() == 2, "items we don't know wait for a game that does")
	ok(Profile.account.volume is Dictionary and d.build == 0, "wrong values become usual ones")
	ok(Profile.account.bosses == ["b_chef", "later_boss"], "the album of bosses keeps names and drops nonsense")
	Profile.begin_run()
	Stats.compute(Loadout.clean(Profile.loadout()))
	_write(JSON.stringify({"v": 2, "characters": [{}, {"class": "wizard", "bag": 3, "look": 5, "builds": {}, "consumables": []}]}))
	_start_again()
	ok(Profile.characters().size() == 5 and Profile.characters()[1]["class"] == "" and Profile.needs_class(), "nearly empty heroes still load")
	ok(Profile.account.bosses == [], "a file from before the boss variants gets an empty album")
