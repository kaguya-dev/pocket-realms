extends Node
## Development only: the play data of playtesters survives crashes, damage and a full file, costs next to nothing
## and holds nothing about the person.
##   LIMIT=120 tools/run --headless res://dev/telemetry_check.tscn -- --autopilot= --port=44620
## [--keep=/abs/file.prdata] leaves the file of the mission there, for tools/telemetry/report.py.

const FILE := "user://telemetry_check.prdata"
const KILLS := 12
const WHO := "Zebedeu Quintanilha"
const TOY := "Bolotinha Secreta"

var failures := 0
var passed := 0

func ok(good: bool, what: String) -> void:
	print("PASS  " if good else "FAIL  ", what)
	failures += int(not good)
	passed += int(good)

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _ready() -> void:
	if "--role=writer" in OS.get_cmdline_user_args():
		_be_writer()
		return
	await get_tree().process_frame
	get_tree().current_scene = null
	_clean()
	_numbers()
	_cut_off()
	_broken()
	_full()
	await _killed()
	_question()
	await _played()
	_pictures_full()
	await _alpha()
	_clean()
	ok(passed > 95, "everything was looked at (%d)" % passed)
	print("TELEMETRY CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _clean() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("telemetry_check") or file.begins_with(TelemetryFile.NAME) or file.begins_with(TelemetryFile.ALPHA):
			DirAccess.remove_absolute("user://" + file)

func _start() -> void:
	_clean()
	TelemetryFile.begin("user://", FILE)

## A loose pair of blocks like the game writes every half minute.
func _pair(session: int, n: int, fat := 0) -> PackedByteArray:
	var sum := {"secs": 25, "clicks": {"menu|Play": 1}, "max_x": n, "is": {"n": n}, "notes": [n]}
	var records := PackedByteArray()
	for kind: int in [Telemetry.PATH, Telemetry.ROLL]:
		var inside := PackedByteArray()
		for i in (fat if kind == Telemetry.PATH else 2):
			TelemetryFile.put(inside, randi() % 50)
		for number in [kind, 7, inside.size()]:
			TelemetryFile.put(records, number)
		records.append_array(inside)
	var out := TelemetryFile.pack(TelemetryFile.SUMS, TelemetryFile.LOOSE, session, JSON.stringify(sum).to_utf8_buffer())
	out.append_array(TelemetryFile.pack(TelemetryFile.DETAIL, TelemetryFile.LOOSE, session, TelemetryFile.chunk(n * 25, 1, ["forest", "é"], records)))
	return out

func _numbers() -> void:
	var out := PackedByteArray()
	var all := [0, 1, -1, 63, 64, -64, -65, 300, -70000, 1 << 40, -(1 << 40)]
	for n in all:
		TelemetryFile.put(out, n)
	var at := [0]
	ok(all.all(func(n): return TelemetryFile.take(out, at) == n) and at[0] == out.size(), "numbers come back, in %d bytes" % out.size())
	var number := TelemetryFile.new_number()
	ok(number.length() == 8 and number != TelemetryFile.new_number(), "a random number for the installation")

# --- Crashes -------------------------------------------------------------------------

func _cut_off() -> void:
	_start()
	for n in 3:
		TelemetryFile.append(FILE, _pair(5, n, 20))
	var whole := FileAccess.get_file_as_bytes(FILE)
	TelemetryFile.append(FILE, _pair(5, 3, 20))
	var more := FileAccess.get_file_as_bytes(FILE)
	var bad := 0
	for size in range(whole.size() + 1, more.size(), 7):
		var file := FileAccess.open(FILE, FileAccess.WRITE)
		file.store_buffer(more.slice(0, size))
		file.close()
		TelemetryFile.append(FILE, _pair(6, 9, 20))
		var back := TelemetryFile.read_all(FILE)
		bad += int(not (back.sums.has(5) and back.sums[5].secs >= 75.0 and back.sums.has(6) and back.sums[6].secs == 25.0))
		TelemetryFile.tidy(FILE)
		back = TelemetryFile.read_all(FILE)
		bad += int(not (back.sums[5].secs >= 75.0 and back.sums[6].secs == 25.0 and back.broken == 0))
	ok(bad == 0, "cut off anywhere in the last writing, everything before and after it stays")
	_start()
	for n in 4:
		TelemetryFile.append(FILE, _pair(5, n, 20))
	var before := TelemetryFile.read_all(FILE)
	TelemetryFile.tidy(FILE)
	var after := TelemetryFile.read_all(FILE)
	ok(after.blocks == 2 and str(TelemetryFile.neat(before.sums)) == str(TelemetryFile.neat(after.sums)), "joined blocks say the same as loose ones")
	ok(after.sums[5].secs == 100.0 and after.sums[5].max_x == 3.0 and after.sums[5]["is"].n == 3.0 and after.sums[5].clicks["menu|Play"] == 4.0 and after.sums[5].notes.size() == 4, "sums, biggest, facts and lists are joined right")
	DirAccess.rename_absolute(FILE, "user://" + TelemetryFile.NAME + "TEST.prdata.new")
	ok(TelemetryFile.find().ends_with("TEST.prdata") and TelemetryFile.is_ours(TelemetryFile.find()), "stopped between two files, the new one counts")
	_start()

func _broken() -> void:
	_start()
	var ends := []
	for n in 6:
		TelemetryFile.append(FILE, _pair(10 + n, n, 50))
		ends.append(TelemetryFile.size_of(FILE))
	var bytes := FileAccess.get_file_as_bytes(FILE)
	for i in 5:
		bytes[ends[1] + 30 + i] = 0xF5        # inside the sums of the third session
	bytes.encode_u32(ends[3] + 12, 0x7fffffff)      # a silly length in the fifth
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var back := TelemetryFile.read_all(FILE)
	ok(back.broken == 2 and back.sums.keys() == [10, 11, 13, 15] and back.chunks.size() == 6, "two broken blocks cost only themselves")
	file = FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string("something else entirely")
	file.close()
	ok(not TelemetryFile.append(FILE, _pair(1, 1)) and TelemetryFile.read_all(FILE).sums.is_empty(), "a file that isn't ours is left alone")

func _full() -> void:
	var was := TelemetryFile.limit
	TelemetryFile.limit = 120_000
	_start()
	var most := 0
	var all := true
	var start := Time.get_ticks_msec()
	for s in 60:
		TelemetryFile.tidy(FILE)
		for n in 4:
			all = TelemetryFile.append(FILE, _pair(100 + s, n, 1500)) and all
			most = maxi(most, TelemetryFile.size_of(FILE))
	var back := TelemetryFile.read_all(FILE)
	ok(all and most <= TelemetryFile.limit, "a full file never passes its limit (%d of %d bytes, %d ms for 60 sessions)" % [most, TelemetryFile.limit, Time.get_ticks_msec() - start])
	ok(back.sums.size() == 60 and back.sums.values().all(func(s): return s.secs == 100.0), "the sums of all sessions are still there")
	ok(back.thin > 10 and back.chunks[-1][0] == 159 and back.chunks[-1][1].size() > 1000 and back.chunks[0][1].size() < 300, "fine detail left the oldest ones first")
	TelemetryFile.limit = was
	_start()
	var file := FileAccess.open(FILE, FileAccess.READ_WRITE)
	file.seek_end()
	var many := 0
	while file.get_length() < was - 9000:
		many += 1
		file.store_buffer(_pair(many / 40, many, 1500))
	file.close()
	var before := OS.get_static_memory_usage()
	var worker := Thread.new()
	start = Time.get_ticks_msec()
	worker.start(func(): TelemetryFile.tidy(FILE))
	var peak := before
	while worker.is_alive():
		peak = maxi(peak, OS.get_static_memory_usage())
		OS.delay_usec(100)
	worker.wait_to_finish()
	ok(peak - before < 1_000_000 and TelemetryFile.size_of(FILE) < was, "joining a full file of 5 MB takes %d KB of memory and %d ms of a worker thread, once at the start; then it has %d KB" % [(peak - before) / 1024, Time.get_ticks_msec() - start, TelemetryFile.size_of(FILE) / 1024])

func _be_writer() -> void:
	var n := 0
	while true:
		n += 1
		TelemetryFile.append(FILE, _pair(77, n, 200))
		if n % 15 == 0:
			TelemetryFile.tidy(FILE)
		var note := FileAccess.open("user://telemetry_check.told.tmp", FileAccess.WRITE)
		note.store_string(str(n))
		note.close()
		DirAccess.rename_absolute("user://telemetry_check.told.tmp", "user://telemetry_check.told")

func _killed() -> void:
	var lost := 0
	var written := 0
	for i in KILLS:
		_start()
		var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"),
			"res://dev/telemetry_check.tscn", "--", "--autopilot=", "--port=44621", "--role=writer"])
		for n in 600:
			await wait(0.02)
			if FileAccess.file_exists("user://telemetry_check.told"):
				break
		await wait(randf() * 0.3)
		OS.kill(pid)
		await wait(0.05)
		var told := int(FileAccess.get_file_as_string("user://telemetry_check.told"))
		if not FileAccess.file_exists(FILE):
			DirAccess.rename_absolute(FILE + ".new", FILE)
		var sums: Dictionary = TelemetryFile.read_all(FILE).sums
		var have: int = sums[77].clicks["menu|Play"] if sums.has(77) else 0
		lost += maxi(told - have, 0)
		written += told
	ok(written > KILLS * 5 and lost == 0, "killed %d times during %d writings: %d lost" % [KILLS, written, lost])

# --- The question --------------------------------------------------------------------

func _question() -> void:
	ok(not Telemetry.is_on() and not Telemetry.should_ask() and Settings.get_value("playtest") == "ask", "a test run is neither asked nor recorded")
	Settings._take({"diary": true})
	ok(Settings.get_value("playtest") == "ask", "whoever had the old diary on is asked as well")
	Settings.set_value("playtest", "on")
	ok(not Telemetry.is_on() and TelemetryFile.find() == "", "even with a yes, a test run writes nothing")
	Settings.set_value("playtest", "ask")
	var root := Control.new()
	add_child(root)
	var behind := Control.new()
	root.add_child(behind)
	var sign := TelemetryPopup.new(true)
	sign.open(root, behind)
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	sign._unhandled_input(e)
	ok(is_instance_valid(sign) and not sign.is_queued_for_deletion(), "the question wants an answer")
	var two := sign.bar.get_children()
	ok(two.size() == 2 and two[0].size_flags_horizontal == two[1].size_flags_horizontal and two[0].get_theme_stylebox("normal").bg_color == two[1].get_theme_stylebox("normal").bg_color if two[0].get_theme_stylebox("normal") is StyleBoxFlat else two.size() == 2, "with two equal buttons")
	two[0].pressed.emit()
	ok(Settings.get_value("playtest") == "off", "no means off")
	for text in FileAccess.get_file_as_string("res://scripts/telemetry_popup.gd").split("\n"):
		for found in RegEx.create_from_string("\"([A-Z][^\"]{3,})\"").search_all(text):
			if found.get_string(1) != "Linux" and not found.get_string(1).begins_with("AndroidRuntime"):
				ok(TranslationServer.get_translation_object("pt_BR").get_message(found.get_string(1)) != &"", "in Portuguese: " + found.get_string(1).left(40))
	Settings.set_value("playtest", "ask")
	root.queue_free()

# --- A mission -----------------------------------------------------------------------

func _played() -> void:
	_clean()
	Net.my_name = WHO
	Profile.data = Profile.fresh("guard", TOY)
	Profile.account.characters[Profile.account.current] = Profile.data
	Profile.account.last_host = {"ip": "192.168.77.5", "name": WHO}
	Net.games["192.168.77.6"] = {"name": WHO + "s", "players": 1, "max": 6, "v": 1, "seen": 0}
	var memory := OS.get_static_memory_usage()
	Telemetry._forced = FILE
	Telemetry._obey()
	Telemetry._wait()
	memory = OS.get_static_memory_usage() - memory
	var portuguese := OS.get_static_memory_usage()
	Telemetry._portuguese()
	portuguese = OS.get_static_memory_usage() - portuguese
	ok(Telemetry.is_on() and Telemetry.path == FILE, "--telemetry= writes where it is told")
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(1.0)
	var menu: Node = get_tree().current_scene
	menu._ip_box.text = "192.168.77.5"
	var named := Button.new()
	named.text = "Playing as " + TOY
	menu._root.add_child(named)
	ok(not TOY in Telemetry._name_of(named), "a button with a name on it is called '%s'" % Telemetry._name_of(named))
	ok(Telemetry._name_of(menu._host_button) == "Play", "a button of the game by its words")
	Telemetry._click("clicks", Telemetry._name_of(named))
	menu._open_settings()
	await wait(0.7)
	Settings.set_value("shake", 0.5)
	await wait(0.3)
	Settings.set_value("shake", 1.0)
	menu._popup.close()
	print("these two errors belong to the test:")
	push_error("Can't open %s/Pictures/%s.png for %s at 192.168.77.5" % [OS.get_environment("HOME"), TOY, WHO])
	push_error("Can't open C:\\Users\\Zebedeu\\thing.txt or /home/zebedeu/other/thing.txt")
	Net.host()
	await wait(0.5)
	Net.start_mission(0)
	await Autopilot.until(func(): return Telemetry._running, "the mission is noticed", 20.0)
	var world := Net.world
	Telemetry.flush(true)
	var press := InputEventKey.new()
	press.keycode = KEY_F8
	press.pressed = true
	Input.parse_input_event(press)
	Autopilot.follow_goal()
	await wait(1.0)
	for i in 6:
		world.spawn_enemy("minion", world.local_player().global_position + Vector3(4, 0, 0).rotated(Vector3.UP, i))
	await Autopilot.fight(9.0)
	_cost()
	world.host_hurt_player(1, 9.0, world.local_player().global_position + Vector3.RIGHT)
	await wait(0.5)
	world.sheets[1].safe_until = 0.0
	world.host_hurt_player(1, 9999.0, world.local_player().global_position + Vector3.RIGHT)
	await wait(0.4)
	world.host_finish(false)
	await wait(0.5)
	ok(memory + portuguese < 700_000, "memory: %d KB when it starts, %d KB more for Portuguese labels, and %d KB waiting to be written" % [memory / 1024, portuguese / 1024, (Telemetry._records.size() + var_to_bytes(Telemetry._sum).size()) / 1024])
	Telemetry.finish()
	ok(TelemetryFile.read_all(FILE).blocks <= 3, "one block of sums and one or two of detail when it is taken away")
	var left: Node = Telemetry._world
	Telemetry._running = true
	Net.world = null
	left.free()
	Telemetry._physics_process(0.5)
	ok(not Telemetry._running, "a mission that is gone is over")
	Telemetry._close("quit")
	Telemetry._forced = ""
	var back := TelemetryFile.read_all(FILE)
	var s: Dictionary = back.sums.values()[0]
	var run: Dictionary = s.runs["1"]
	ok(back.broken == 0 and s.end == "quit" and run.end == "left" and run.downs == 1 and run.deaths.size() == 1 and run.deaths[0].hit > 100, "the end, the fall and what did it: %s" % run.deaths)
	ok(run["is"].world == "forest" and run["is"]["class"] == "guard" and run["is"].party == 1 and run["is"].gear.has("weapon") and run["is"].body.size() == 3, "who played what")
	ok(run.has("dealt") and run.by.has("plain") and run.has("hurt") and run.press.attack > 3 and run.rooms.size() > 0, "blows both ways")
	ok(s.set.size() == 1 and s.set[0].key == "shake" and s.set[0].to == 1.0 and s.screens.has("menu>SettingsPopup"), "screens and changed settings")
	ok(s.ms.has("forest") and s.ms.forest.max_ms > 0.0, "frames by world")
	ok(s.notes.size() == 1 and s.notes[0].has("room"), "a note says where, not more: %s" % s.notes)
	ok(s.errors.size() >= 2, "mistakes: %s" % str(s.errors.slice(0, 3)))
	ok(back.chunks.size() > 0, "and fine detail")
	ok(Telemetry.alpha == null and back.pictures.is_empty() and s["is"].schema.size() == Telemetry.SCHEMA.size() and not s["is"].has("alpha") and not run.has("heals") and not run.has("given"), "an ordinary version takes no pictures and keeps none of the finer things")
	var raw: String = back.raw.get_string_from_ascii() + FileAccess.get_file_as_bytes(FILE).get_string_from_ascii() + JSON.stringify(back.sums)
	for part in [back.raw, FileAccess.get_file_as_bytes(FILE)]:      # letters only, so nothing hides between other bytes
		var letters := PackedByteArray()
		for byte in part:
			letters.append(byte if byte >= 32 and byte < 127 else 32)
		raw += letters.get_string_from_ascii()
	for secret: String in [WHO, "Zebedeu", "Quintanilha", TOY, "Bolotinha", "192.168", OS.get_environment("HOME"), OS.get_environment("USER"), "/home/", "Users", "user_data", OS.get_user_data_dir()]:
		ok(secret.length() < 2 or not secret.to_lower() in raw.to_lower(), "nowhere in the file: %s" % secret)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--keep="):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(FILE), arg.get_slice("=", 1))
	Telemetry._forced = FILE
	Telemetry._obey()
	var number := FileAccess.get_file_as_bytes(FILE).slice(8, 16)
	Telemetry.forget()
	ok(Telemetry.is_on() and FileAccess.get_file_as_bytes(FILE).slice(8, 16) != number and TelemetryFile.size_of(FILE) == TelemetryFile.HEAD, "deleted, and a new number")
	Telemetry._close("quit")
	Telemetry._forced = ""

# --- Private test versions -----------------------------------------------------------

func _pictures_full() -> void:
	var was := TelemetryFile.limit
	TelemetryFile.limit = 700_000
	_start()
	var most := 0
	var all := true
	for n in 90:
		var webp := PackedByteArray()
		webp.resize(20_000)
		for i in range(0, 20_000, 4):
			webp.encode_u32(i, randi())
		var rank := 2 if n % 10 == 0 else 1 if n % 10 == 5 else 0
		all = TelemetryFile.append(FILE, TelemetryFile.pack_picture(500 + n / 30, {"t": n, "run": 1, "why": "é %d" % rank}, webp, rank)) and all
		all = TelemetryFile.append(FILE, _pair(500 + n / 30, n, 200)) and all
		most = maxi(most, TelemetryFile.size_of(FILE))
	TelemetryFile.tidy(FILE)
	var back := TelemetryFile.read_all(FILE)
	var by := [0, 0, 0]
	for p in back.pictures:
		by[p.rank] += 1
	ok(all and most <= TelemetryFile.limit and back.broken == 0, "a file full of pictures never passes its limit (%d of %d bytes)" % [most, TelemetryFile.limit])
	ok(by[2] == 9 and back.pictures.any(func(p): return p.about.t == 89.0) and by[0] < 10, "quiet pictures left first, every fall is there: %s" % [by])
	ok(back.sums.size() == 3 and back.sums.values().all(func(one): return one.secs == 750.0) and back.pictures[0].about.why == "é 2" and back.pictures[0].webp.size() == 20_000, "the sums stayed, and pictures come back whole")
	TelemetryFile.limit = was

func _alpha() -> void:
	ok(not ProjectSettings.get_setting("application/config/alpha", false), "the project itself is no private version")
	_clean()
	Net.leave()
	await wait(0.3)
	Telemetry.set_alpha(true)
	Telemetry._obey()
	ok(Telemetry.agreed() and not Telemetry.is_on() and not Telemetry.should_ask() and TelemetryFile.limit == 10_000_000, "a private version starts without asking, but still not in tests")
	Settings.set_value("playtest", "off")
	ok(not Telemetry.agreed(), "and can be switched off")
	var own := TelemetryFile.begin()
	var mine := TelemetryFile.find()
	TelemetryFile.prefix = TelemetryFile.NAME
	ok(own != "" and mine == own and TelemetryFile.find() == "", "an ordinary version never takes the file of a private one")
	TelemetryFile.prefix = TelemetryFile.ALPHA
	DirAccess.remove_absolute(own)
	Settings.set_value("playtest", "ask")
	ok(TelemetryPopup.menu_line().find_children("*", "Label", true, false)[0].text.contains("takes pictures"), "the title screen says it")
	for text in FileAccess.get_file_as_string("res://scripts/telemetry_questions.gd").split("\n"):
		for found in RegEx.create_from_string("\"([A-Z][^\"]{3,})\"").search_all(text):
			ok(TranslationServer.get_translation_object("pt_BR").get_message(found.get_string(1)) != &"", "in Portuguese: " + found.get_string(1))
	Profile.data = Profile.fresh("archer", TOY)
	Profile.account.characters[Profile.account.current] = Profile.data
	Telemetry._forced = FILE
	Telemetry._obey()
	var a := Telemetry.alpha
	Net.host()
	await wait(0.5)
	Net.start_mission(0)
	await Autopilot.until(func(): return Telemetry._running, "the mission is noticed", 20.0)
	var world := Net.world
	var me: Player = world.local_player()
	var s: Dictionary = world.sheets[1]
	for i in 3:
		world.spawn_enemy("minion", me.global_position + Vector3(5, 0, 0).rotated(Vector3.UP, i))
	await wait(0.5)
	for i in 4:      # a perfect shot, a hasty one, and so on
		world.skills.host_charge(1, true)
		await wait(Charge.drawn(world._haste(s)) + 0.03 if i % 2 == 0 else 0.2)
		var foe: Enemy = world.host_nearest(me.global_position) if world.has_method("host_nearest") else world.enemies.values()[0]
		var to := foe.global_position - me.global_position
		world.host_attack(1, Charge.PERFECT if i % 2 == 0 else Charge.PLAIN, s.pos, atan2(to.x, to.z) if i < 3 else atan2(-to.x, -to.z))
		await wait(1.0)
	s.hp = s.stats.max_hp * 0.5
	world.host_consumable(1, "oil_can", s.pos, Vector3.ZERO)
	await wait(0.2)
	s.hp = s.stats.max_hp * 0.5
	s.stats.lifesteal = 0.5
	world.host_strike(world.enemies.values()[0], 10.0, 1, Vector3.ZERO)
	a._slow = TelemetryAlpha.SLOW_ONES      # a busy PC must not take the turn of the next picture
	await wait(4.5)
	s.safe_until = 0.0
	s.hp = s.stats.max_hp * 0.55
	s.own = 0.0
	s.shield = 0.0
	world.host_hurt_player(1, s.stats.max_hp * 0.4, me.global_position + Vector3.RIGHT)
	s.safe_until = INF      # with so little left the three minions could end it here
	await wait(6.0)
	_alpha_cost()
	_unseen()
	s.hp = s.stats.max_hp
	var biter: Enemy = world.enemies.values()[0]
	for i in 20:      # a step or a roll keeps the player safe for a moment
		s.safe_until = 0.0
		if biter._hurt_fan(0.0, 99.0, 360.0, 3.0, 0.0) and s.hp < s.stats.max_hp:
			break
		await wait(0.1)
	world.skills.host_charge(1, true)
	await wait(Charge.full("bow", world._haste(s)) + 0.1)
	world.host_attack(1, Charge.SKILL, s.pos, 0.0)
	await wait(1.0)
	s.safe_until = 0.0
	var armor: float = s.stats.armor      # and foes a few levels above hit harder
	var bite := Balance.bite(world.level, s.level)
	s.own = 0.0
	s.shield = 0.0
	world.host_hurt_player(1, 9999.0, me.global_position + Vector3.RIGHT)
	await wait(0.5)
	var tally: float = world.tally.of(1, "damage")
	world.host_finish(false)
	Telemetry.answer("hard", "right")
	Telemetry.answer("annoyed", "camera")
	Telemetry.add_bots([{"name": "Bolt", "class": "guard", "level": 5, "damage": 812.5, "falls": 1, "hops": 9, "revives": 2, "odd": [1]}])
	await Autopilot.until(func(): return a._due.is_empty(), "the pictures after the end", 25.0)
	var in_run := a._count
	await _gamepad(world)
	Telemetry.answer("hard", "right")
	Telemetry.answer("annoyed", "camera")
	Telemetry._clock += 10.0
	for i in 240:
		a.soon("x%d" % i, TelemetryAlpha.QUIET if i < 120 else TelemetryAlpha.MOMENT if i < 165 else TelemetryAlpha.PRECIOUS)
		a._take_due()
		if i % 3 == 0:
			Telemetry._clock += 5.0
			a._due = []
	ok(a._count == 60, "never more than 60 pictures a mission (%d before)" % in_run)
	Telemetry.finish()
	Telemetry._close("quit")
	Telemetry._forced = ""
	var back := TelemetryFile.read_all(FILE)
	var run: Dictionary = back.sums.values()[0].runs["1"]
	var why: Array = back.pictures.map(func(p): return p.about.why)
	ok(back.broken == 0 and back.sums.values()[0]["is"].alpha and ["before-fall", "fall", "low-health", "big-blow", "lost", "results"].all(func(w): return w in why), "pictures of what matters: %s" % [why.filter(func(w): return not w.begins_with("x"))])
	var at: Array = back.pictures.filter(func(p): return p.about.why != "before-fall" and p.about.why != "fall").map(func(p): return p.about.t)
	at.sort()
	ok(range(1, at.size()).all(func(i): return at[i] - at[i - 1] >= 3.9), "never two within four seconds")
	var image := Image.new()
	ok(image.load_webp_from_buffer(back.pictures[0].webp) == OK and image.get_width() == 640 and back.pictures.all(func(p): return p.webp.size() < 60_000), "each 640 wide, %d KB" % (back.pictures[0].webp.size() / 1024))
	ok(run.heals.has("item") and not run.heals.has("life on hit") and not run.heals.has("?"), "healing says where it came from: %s" % run.heals)
	ok(run.arrows.n == 4 and run.arrows.perfect == 2 and run.arrows.hit >= 1 and run.arrows.hit < 4, "every shot of the bow: %s" % run.arrows)
	ok(run.given.has("shot/dart_gold") and run.taken.size() > 0 and run.taken.keys().any(func(k): return k.begins_with("telemetry_check/")), "blows by the code that dealt them: %s / %s" % [run.given.keys(), run.taken.keys()])
	ok(run.answers.hard == "right" and run.answers.annoyed == "camera" and run.bots[0].damage == 812.5 and not run.bots[0].has("odd"), "answers and bots")
	var given: float = run.given.values().reduce(func(sum, one): return sum + one.hp, 0.0)
	ok(absf(given - tally) < 1.0, "damage given is what they really lost: %.1f, the game's tally says %.1f" % [given, tally])
	var fatal: Dictionary = run.deaths[-1]
	ok(run.taken.values().all(func(one): return one.hp < 1000.0) and fatal.code.begins_with("telemetry_check/") and absf(fatal.hit - 9999.0 * bite * (1.0 - armor)) < 2.0, "damage taken too, and the fall names its code: %s" % fatal)
	ok(run.taken.has("enemy/_hurt_fan") and _words_in(back.chunks).has("minion"), "a blow of an enemy: %s" % run.taken)
	ok(run.did.get("big move", 0) == 1 and run.given.keys().all(func(k): return k != "shot/dart" or run.given[k].n <= 2), "the big move is counted, and its darts have a name: %s" % [run.given.keys()])
	var kinds := {}
	for chunk in back.chunks:
		_kinds_in(chunk[1], kinds)
	ok([TelemetryAlpha.FIGHT, TelemetryAlpha.GAVE, TelemetryAlpha.TOOK, TelemetryAlpha.HEALED, TelemetryAlpha.ARROW].all(func(k): return kinds.has(k)), "all the fine records are there: %s" % kinds)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--keep-alpha="):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(FILE), arg.get_slice("=", 1))
	Telemetry.set_alpha(false)
	ok(TelemetryFile.limit == 5_000_000 and Telemetry.should_ask() == false and not Telemetry.agreed(), "off again, all as before")

## Nothing is drawn while the window is away, so no picture may be taken, and none that comes late may be kept.
func _unseen() -> void:
	var a := Telemetry.alpha
	var before := a._count
	a._frames = [[Telemetry._clock, PackedByteArray([1]), Vector2i.ONE]]
	Telemetry._away = true
	a.fell()
	a.step(Telemetry._me())
	ok(a._count == before and a._frames.is_empty() and not a._shoot("fall", TelemetryAlpha.PRECIOUS), "no pictures while the window is away")
	Telemetry._away = false
	var got := []
	var now := Time.get_ticks_msec() / 1000.0
	a._count += 2
	a._wanting = [[now - 30.0, func(_b, _s): got.append("old"), true], [now, func(_b, _s): got.append("new"), true]]
	a._arrived(PackedByteArray(), Vector2i.ONE)
	ok(got == ["new"] and a._count == before + 1, "a picture that comes far too late is thrown away and not counted")
	a._count = before
	a._frames = [[Telemetry._clock - 5.0, PackedByteArray([1]), Vector2i.ONE]]
	a.fell()
	ok(a._count == before + 1, "an old frame is no picture of before the fall")
	a._frames = []

func _press_pad(button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.1)

func _gamepad(world: Node) -> void:
	await Autopilot.until(func(): return is_instance_valid(world.hud._results), "the results", 25.0)
	var sheet: HudResults = world.hud._results
	sheet.skip()
	await wait(1.5)
	var questions: TelemetryQuestions = sheet.find_children("*", "TelemetryQuestions", true, false)[0]
	questions._col.find_children("*", "Button", true, false)[0].grab_focus()
	var held := []
	for i in 3:
		await _press_pad(JOY_BUTTON_A)
		var now := get_viewport().gui_get_focus_owner()
		held.append("main" if now == sheet._first else "answer" if now and questions.is_ancestor_of(now) else "none")
	ok(questions._at == 3 and held == ["answer", "answer", "main"], "a gamepad answers all three and is back at the main button: %d, %s" % [questions._at, held])

func _words_in(chunks: Array) -> Array:
	var out := []
	for chunk in chunks:
		var at := [0]
		while at[0] < chunk[1].size():
			var end := TelemetryFile.take(chunk[1], at)
			end += at[0]
			TelemetryFile.take(chunk[1], at)
			TelemetryFile.take(chunk[1], at)
			for i in TelemetryFile.take(chunk[1], at):
				var letters := TelemetryFile.take(chunk[1], at)
				out.append(chunk[1].slice(at[0], at[0] + letters).get_string_from_utf8())
				at[0] += letters
			at[0] = end
	return out

func _kinds_in(raw: PackedByteArray, into: Dictionary) -> void:
	var at := [0]
	while at[0] < raw.size():
		var size := TelemetryFile.take(raw, at)
		var end: int = at[0] + size
		TelemetryFile.take(raw, at)
		TelemetryFile.take(raw, at)
		for i in TelemetryFile.take(raw, at):
			var letters := TelemetryFile.take(raw, at)
			at[0] += letters
		while at[0] < end:
			var kind := TelemetryFile.take(raw, at)
			TelemetryFile.take(raw, at)
			var length := TelemetryFile.take(raw, at)
			at[0] += length
			into[kind] = into.get(kind, 0) + 1

func _alpha_cost() -> void:
	var a := Telemetry.alpha
	var me := Telemetry._me()
	var start := Time.get_ticks_usec()
	for i in 200:
		a._add_row(me)
	var row := (Time.get_ticks_usec() - start) / 200.0
	a._rows = TelemetryAlpha._no_rows()
	start = Time.get_ticks_usec()
	for i in 200:
		a._source()
	print("alpha cost: %.0f us a row (4 a second), %.1f us to find a source" % [row, (Time.get_ticks_usec() - start) / 200.0])

## What it takes from every frame of a fight.
func _cost() -> void:
	var all := [0, 0, 0]
	for i in 600:
		var a := Time.get_ticks_usec()
		Telemetry._process(0.016)
		var b := Time.get_ticks_usec()
		Telemetry._physics_process(0.016)
		var c := Time.get_ticks_usec()
		all[0] += b - a
		all[1] += c - b
		all[2] = maxi(all[2], c - a)
	var a := Time.get_ticks_usec()
	Telemetry.flush()
	var b := Time.get_ticks_usec()
	Telemetry._wait()
	print("cost: %.1f us a frame and %.1f us a physics step with %d foes, worst %d us; handing over %d us, the worker %d us" % [all[0] / 600.0, all[1] / 600.0, Net.world.enemies.size(), all[2], b - a, Time.get_ticks_usec() - b])
	ok(all[0] / 600.0 + all[1] / 600.0 < 150.0, "no measurable time")
