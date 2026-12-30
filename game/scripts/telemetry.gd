extends Node
## What playtesters share, if they said yes: how missions go, where people fall, what they press and how fast
## the game runs. It all goes into one small file on this device (see TelemetryFile) and nowhere else; the
## player sends that file by hand. Never in it: names, addresses, chat, folders, the time of day beyond the
## hour, or anything typed.
##   --telemetry=/abs/file.prdata writes there, whatever the setting says. Other test runs write nothing.
## Sums (JSON) are kept for good. Records (packed numbers, see SCHEMA) are fine detail and leave when the file is full.

const PARTS := 1                 ## of the format; raise it only if old readers would get something wrong
const LOOK := 0.5                ## seconds between two looks at the fight
const FLUSH_FROM := 20.0         ## written from here on when nobody is near,
const FLUSH_LATEST := 28.0       ## and now at any rate
const STUCK := 45.0              ## seconds on one spot with nothing to fight
const JUDGED := 0.8              ## seconds after which a roll helped or not
const NOTE_KEY := KEY_F8         ## "something is odd here"
const MOST := {"deaths": 60, "errors": 20, "notes": 40, "stuck": 40, "set": 80, "labels": 150}      ## a session
const ACTIONS := ["dodge", "ability_1", "ability_2", "ultimate", "together", "belt_1", "belt_2", "belt_3", "belt_4", "map", "emote", "pause"]
const EDGES: Array[float] = [4, 6, 8, 10, 12, 14, 17, 20, 25, 30, 34, 40, 50, 67, 100, 150, 250, 500, 1000]      ## ms of a frame
const MORE_SETTINGS := ["pointer_size", "subtitles", "vibration", "music", "sfx", "menu_sounds", "surroundings", "show_fps", "crate_sell", "crate_show"]
const SETS_OFF := {"whirl": 0.7, "leap": 1.0, "bomb": 1.1, "firecracker": 1.1}      ## seconds until its last heavy blow

## The records, by number. New fields only ever go at the end and new records get new numbers; nothing is
## renumbered. "*" is a whole column of numbers, "+" each one as the difference to the last, "@" a word.
enum {PATH = 1, SCREEN = TelemetryFile.STAYS, ROOM, ROLL, HURT, DOWN, DID, OVER}
const SCHEMA := {
	PATH: ["path", "n", "*+x", "*+z", "*+hp", "*foes", "*attacks", "*keys"],      ## one column entry a second
	SCREEN: ["screen", "@name"],
	ROOM: ["room", "@name"],
	ROLL: ["roll", "row", "outcome"],
	HURT: ["hurt", "amount", "hp", "@source"],
	DOWN: ["down", "x", "z", "@source"],
	DID: ["did", "@what"],
	OVER: ["over", "won"],
}
const OUTCOMES := ["calm", "near", "warned", "close", "hit"]      ## what a roll was good for

var alpha: TelemetryAlpha        ## only in private test versions, see there
var path := ""                   ## the file that is being written, "" while off
var _forced := ""
var _test := false
var _session := 0
var _clock := 0.0                ## seconds, also when a test runs faster than real time
var _sum := {}                   ## what is new since the last writing
var _records := PackedByteArray()
var _words := PackedStringArray()
var _from := 0.0                 ## when this stretch of records began
var _task := -1
var _made := {}                  ## how many entries each list has had
var _errors := ErrorEar.new()
var _settings := {}
var _next_look := 0.0
var _screen := ""
var _away := false
var _was_active := false
var _party := 0
var _phase := ""
var _phase_at := 0
var _in_party := false
# Frames
var _last_tick := 0
var _frames := PackedInt32Array()
var _worst := 0.0
var _frame_place := ""
# The mission
var _world: Node
var _run := 0
var _bots: Array = []             ## what the bots have done so far, in case the mission is left
var _running := false
var _room := ""
var _own := 0.0               ## the own shield, when it was last looked at
var _hp := 0.0
var _hurts: Array = []           ## [amount, health before, fell down]
var _lately: Array = []          ## [when, amount], for the last five seconds before a death
var _roll := {}
var _marks := {}                 ## warning -> what you did about it
var _full := ["", -9.0, 0]       ## the last warning that ran out under you: shape, when, whose
var _shots := {}                 ## shot -> [look, who fired it]
var _landed := ["", -9.0, ""]    ## the last shot that ended beside you: look, when, whose
var _fell := -9.0
var _act := ["", -9.0]
var _ready_since := -1.0
var _spot := Vector3.INF
var _spot_since := 0.0
var _columns := _no_columns()
var _next_row := 0.0
var _hurt_count := 0
var _pressed := [0, 0]           ## this second: attacks, everything else as bits

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 100
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--telemetry="):
			_forced = arg.get_slice("=", 1)
		_test = _test or arg.begins_with("--autopilot=")
	if ProjectSettings.get_setting("application/config/alpha", false):
		set_alpha(true)
	Settings.changed.connect(_obey)
	Net.mission_over.connect(_on_over)
	Net.join_failed.connect(func(reason): if is_on(): _bump(_part("net").get_or_add("failed", {}), _fixed(reason, "other")))
	_obey.call_deferred()

func is_on() -> bool: return path != ""

## Whether the question is still open. Tests are never asked.
func should_ask() -> bool: return not _test and alpha == null and Settings.get_value("playtest") == "ask"

## What the player chose. A private test version is on until it is switched off.
func agreed() -> bool: return Settings.get_value("playtest") == "on" or alpha != null and Settings.get_value("playtest") == "ask"

## Before anything is written. Only for the start and for tests.
func set_alpha(on: bool) -> void:
	if on == (alpha != null):
		return
	if on:
		alpha = TelemetryAlpha.new(self)
		add_child(alpha)
		TelemetryFile.limit = TelemetryAlpha.LIMIT
		TelemetryFile.prefix = TelemetryFile.ALPHA
	else:
		alpha.wait()
		alpha.queue_free()
		alpha = null
		TelemetryFile.limit = 5_000_000
		TelemetryFile.prefix = TelemetryFile.NAME

func _obey() -> void:
	var wanted: bool = _forced != "" or agreed() and not _test
	if wanted and not is_on():
		_open()
	elif is_on() and not wanted:
		_close("off")
	elif is_on():
		_note_settings()

func _open() -> void:
	path = _forced if _forced else TelemetryFile.find()
	if path == "" or not TelemetryFile.is_ours(path):
		path = TelemetryFile.begin("user://", _forced)
	if path == "":
		return
	_session = Crypto.new().generate_random_bytes(4).decode_u32(0) & 0x7fffffff      # not randi(): tests count on their luck
	_clock = 0.0
	_from = 0.0
	_next_look = 0.0
	_next_row = 0.0
	_sum = {}
	_made = {}
	_forget_records()
	_screen = ""
	_world = null
	_running = false
	_run = 0
	_was_active = false
	_party = 0
	_phase = Net.phase
	_frames.resize(EDGES.size() + 1)
	_settings = _settings_now()
	_sum["is"] = _device().merged({"settings": _settings.duplicate(), "schema": SCHEMA, "format": PARTS})
	if alpha:
		_sum["is"].merge({"alpha": true, "schema": SCHEMA.merged(TelemetryAlpha.SCHEMA)}, true)
	OS.add_logger(_errors)
	var file := path
	_task = WorkerThreadPool.add_task(func(): TelemetryFile.tidy(file), false, "tidy play data")
	if alpha:
		alpha.opened()

func _close(how: String) -> void:
	if _running:
		_leave_run()
	_running = false
	_sum["end"] = how
	OS.remove_logger(_errors)
	flush(true)
	if alpha:
		alpha.closed()
	path = ""

func _exit_tree() -> void:
	if is_on():
		_close("quit")

## This session only, for the report: which test player it was.
func mark_test(row: Array) -> void:
	if is_on():
		_part("is")["test"] = row

## What the bots of the last mission did, one row each: class, level, mood, share, damage, falls, hops, revives and
## whatever else is a number. Call it once, when the mission ends. Only private test versions keep it.
func add_bots(rows: Array) -> void:
	if alpha == null or not is_on() or _run == 0:
		return
	for row: Dictionary in rows.slice(0, 8):
		var out := {}
		for key in row:
			if row[key] is int or row[key] is float or row[key] is bool:
				out[str(key).left(20)] = row[key]
			elif row[key] is String or row[key] is StringName:
				out[str(key).left(20)] = str(row[key]).left(24)
		_run_part().get_or_add("bots", []).append(out)

## Host: the same from what Bots knows, while the world is there. A guest's file has no bots.
func _bot_rows() -> Array:
	if alpha == null or not Net.is_host() or not is_instance_valid(_world):
		return []
	var out := []
	for row: Dictionary in Bots.report().bots:
		row = row.duplicate()
		row["revives"] = row.helped
		row.erase("helped")
		out.append(row)
	return out

func _leave_run() -> void:
	_run_part()["end"] = "left"
	add_bots(_bots)
	_bots = []

## An answer to one of the questions on the results page, see TelemetryQuestions.
func answer(question: String, what: String) -> void:
	if alpha and is_on() and _run > 0:
		_run_part().get_or_add("answers", {})[question] = what

# The host's rules say here what they know about your own toy. Nothing happens in ordinary versions.
# `lost` is the health that really went, never more than there was.
func host_gives(id: int, lost: float) -> void: if alpha and _running and id == Net.my_id(): alpha.gives(lost)
func host_hurts(id: int, from: Vector3, lost: float) -> void: if alpha and _running and id == Net.my_id(): alpha.hurts(from, lost)
func host_heals(id: int, amount: float, why := "", healer := 0) -> void: if alpha and _running and id == Net.my_id(): alpha.heals(amount, why, healer)
func host_did(id: int, what: String) -> void: if alpha and _running and id == Net.my_id(): _did(what)
func host_drew(id: int, held: float) -> void: if alpha and _running and id == Net.my_id(): alpha.drew(held)
func arrow(id: int, perfect: bool, row: int, from: Vector3) -> Dictionary: return alpha.arrow(perfect, row, from) if alpha and _running and id == Net.my_id() else {}

func count(what: String) -> void:
	if is_on() and _running:
		_bump(_run_part(), what)

## Deletes everything collected. If it stays on, a new file with a new number begins.
func forget() -> void:
	var on := is_on()
	if on:
		_wait()
		if alpha:
			alpha.wait()
		OS.remove_logger(_errors)
		path = ""
	var folder := _forced.get_base_dir() if _forced else "user://"
	for file in DirAccess.get_files_at(folder):
		if (file.begins_with(TelemetryFile.prefix) and TelemetryFile.TYPE in file) if _forced == "" else file == _forced.get_file():
			DirAccess.remove_absolute(folder.path_join(file))
	if on:
		_open()

## What this device is, without saying whose.
func _device() -> Dictionary:
	var now := Time.get_datetime_dict_from_system()
	var screen := DisplayServer.screen_get_size()
	return {"v": ProjectSettings.get_setting("application/config/version"), "hour": "%04d-%02d-%02d %02d" % [now.year, now.month, now.day, now.hour],
		"os": OS.get_name(), "phone": Handheld.is_phone(), "model": OS.get_model_name() if Handheld.is_phone() else "", "cores": OS.get_processor_count(),
		"ram": roundi(OS.get_memory_info().physical / 1073741824.0), "gpu": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(),
		"screen": [screen.x, screen.y, roundi(DisplayServer.screen_get_refresh_rate())] if DisplayServer.get_name() != "headless" else [], "window": [get_window().size.x, get_window().size.y]}

func _settings_now() -> Dictionary:
	var out := {"keys": int(KeyMap.is_changed("desk")) + 2 * int(KeyMap.is_changed("pad"))}
	for key: String in Settings.SHARED + MORE_SETTINGS:
		out[key] = Settings.get_value(key)
	return out

func _note_settings() -> void:
	var now := _settings_now()
	for key: String in now:
		if not is_same(now[key], _settings[key]):
			var list: Array = _sum.get("set", [])
			if list and list[-1].key == key and _clock - list[-1].t < 5.0:      # a slider on its way
				list[-1].to = now[key]
			else:
				_list(_sum, "set", {"t": int(_clock), "key": key, "to": now[key], "in": _screen})
	_settings = now

# --- Keeping -------------------------------------------------------------------------

func _part(key: String) -> Dictionary: return _sum.get_or_add(key, {})
func _run_part() -> Dictionary: return _part("runs").get_or_add(str(_run), {})

func _bump(what: Dictionary, key: String, by: float = 1) -> void: what[key] = what.get(key, 0) + by

func _list(where: Dictionary, key: String, entry: Variant) -> void:
	_made[key] = _made.get(key, 0) + 1
	if _made[key] <= MOST.get(key, 200):
		where.get_or_add(key, []).append(entry)

func _record(kind: int, numbers: Array) -> void:
	var inside := PackedByteArray()
	for number: int in numbers:
		TelemetryFile.put(inside, number)
	TelemetryFile.put(_records, kind)
	TelemetryFile.put(_records, roundi((_clock - _from) * 10.0))
	TelemetryFile.put(_records, inside.size())
	_records.append_array(inside)

static func _no_columns() -> Array: return range(6).map(func(_i): return PackedInt32Array())

func _word(text: String) -> int:
	var at := _words.find(text)
	if at == -1:
		_words.append(text)
		at = _words.size() - 1
	return at

func _forget_records() -> void:
	_records = PackedByteArray()
	_words = PackedStringArray()
	_columns = _no_columns()
	_from = _clock

func _wait() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

## Hands everything new to a worker thread, which packs and writes it. `now`: waits until it is on the disk.
func flush(now := false) -> void:
	if not is_on():
		return
	_write_frames()
	_write_columns()
	if alpha:
		alpha.write_rows()
	for error in _errors.fetch():
		_list(_sum, "errors", clean(error))
	_sum["secs"] = _clock - _from
	var sums := JSON.stringify(TelemetryFile.neat(_sum)).to_utf8_buffer()
	var detail := TelemetryFile.chunk(int(_from), _run, _words, _records) if _records else PackedByteArray()
	_sum = {}
	_forget_records()
	_wait()
	_task = WorkerThreadPool.add_task(_write.bind(path, _session, sums, detail), false, "write play data")
	if now:
		_wait()

## Everything on the disk and joined, before somebody takes the file away.
func finish() -> void:
	if is_on():
		flush(true)
		if alpha:
			alpha.wait()
		TelemetryFile.tidy(path)

static func _write(file: String, session: int, sums: PackedByteArray, detail: PackedByteArray) -> void:
	var out := TelemetryFile.pack(TelemetryFile.SUMS, TelemetryFile.LOOSE, session, sums)
	if detail:
		out.append_array(TelemetryFile.pack(TelemetryFile.DETAIL, TelemetryFile.LOOSE, session, detail))
	TelemetryFile.append(file, out)

func _notification(what: int) -> void:
	if not is_on():
		return
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT: _away = true
		NOTIFICATION_APPLICATION_FOCUS_IN: _away = false
		NOTIFICATION_APPLICATION_PAUSED:      # Android may never come back
			_sum["end"] = "paused"
			flush(true)
		NOTIFICATION_APPLICATION_RESUMED:
			_sum["end"] = ""
			_last_tick = 0

# --- Without anybody in it -----------------------------------------------------------

## Takes folders, addresses and everybody's names out of a text.
static func clean(text: String) -> String:
	for folder in [OS.get_user_data_dir(), OS.get_environment("HOME"), OS.get_environment("USERPROFILE")]:
		if folder.length() > 3:
			text = text.replace(folder, "~").replace(folder.replace("/", "\\"), "~")
	text = RegEx.create_from_string("(?<![a-z:/~])(?:[A-Za-z]:)?[\\\\/](?:[^\\\\/\\n\"':]+[\\\\/])+").sub(text, "~/", true)
	text = RegEx.create_from_string("\\d+\\.\\d+\\.\\d+\\.\\d+|(?:[0-9a-fA-F]{1,4}:){3,}[0-9a-fA-F:]*").sub(text, "<address>", true)
	var names := [OS.get_environment("USER"), OS.get_environment("USERNAME"), Profile.account.get("last_host", {}).get("name", "") if Profile.account.get("last_host") is Dictionary else ""]
	for one in Net.players.values() + Profile.characters() + Net.games.values():
		if one is Dictionary:
			names.append(str(one.get("name", "")))
	for one: String in names:
		if one.length() > 1:
			text = text.replacen(one, "<name>")
	return text.left(200)

## A text that is part of the game itself, or `otherwise`. So nothing anybody typed gets through.
static func _fixed(text: String, otherwise: String) -> String:
	if text in Net.REASONS:
		return text.left(60)
	if text.length() < 2 or text.length() > 80:
		return otherwise
	var pt := TranslationServer.get_translation_object("pt_BR")
	if pt and pt.get_message(text) != &"":
		return text
	return text if TranslationServer.get_locale().begins_with("pt") and _portuguese().has(text.hash()) else otherwise

## Labels that were translated before they reached their button.
static var _pt := {}
static func _portuguese() -> Dictionary:
	if _pt.is_empty():
		for line in TranslationServer.get_translation_object("pt_BR").get_translated_message_list():
			if line.length() <= 80:
				_pt[line.hash()] = true
	return _pt

## What a button is: its fixed text, or else what it calls.
func _name_of(button: BaseButton) -> String:
	var out := _fixed(button.text, "") if button is Button else ""
	if out == "":
		for label: Label in button.find_children("*", "Label", true, false):
			if label.is_visible_in_tree():
				out = _fixed(label.text, "")
			if out:
				break
	if out == "":
		out = _fixed(button.tooltip_text, "")
	if out == "":
		for link in button.pressed.get_connections():
			var calls := String(link.callable.get_method())
			if not "lambda" in calls and calls != "_on_button_pressed" and calls.is_valid_ascii_identifier():      # that one only makes the click
				return calls + "()"
		return button.get_script().get_global_name() if button.get_script() and button.get_script().get_global_name() else button.get_class()
	return out

# --- What you press -------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_on() or event is InputEventMouseMotion or event is InputEventScreenDrag:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == NOTE_KEY:
		note()
		return
	if _running:
		if event.is_action_pressed("attack"):
			_pressed[0] += 1
			_bump(_run_part().get_or_add("press", {}), "attack")
		else:
			for i in ACTIONS.size():
				if event.is_action_pressed(ACTIONS[i]):
					_pressed[1] |= 1 << i
					_bump(_run_part().get_or_add("press", {}), ACTIONS[i])
	var on: Control = null
	var finger: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if finger:
		on = get_viewport().gui_get_hovered_control()
	elif event.is_action_pressed("ui_accept"):
		on = get_viewport().gui_get_focus_owner()
	if on is BaseButton:
		_click("dead" if on.disabled else "clicks", _name_of(on))
	elif finger and not (_running and on == null) and _does_nothing(on):
		var view := get_viewport().get_visible_rect().size
		_click("dead", "nothing at %d,%d" % [event.position.x * 10.0 / maxf(view.x, 1.0), event.position.y * 10.0 / maxf(view.y, 1.0)])      # in tenths of the screen

func _click(list: String, what: String) -> void:
	if alpha and list == "dead":
		alpha.dead_click()
	var labels := _part(list)
	var key := _screen + "|" + what
	if not labels.has(key):
		_made[list] = _made.get(list, 0) + 1
		if _made[list] > MOST.labels:
			key = _screen + "|(more)"
	_bump(labels, key)

func _does_nothing(on: Control) -> bool:
	return on == null or on.get_script() == null and (on is Label or on is Container or on is Panel or on is ColorRect or on is TextureRect)

## F8, or the button in the break menu of a private test version.
func note() -> void:
	var me := _me()
	var entry := {"t": int(_clock), "in": _screen}
	if me:
		entry.merge({"run": _run, "room": _room_now(), "x": roundi(me.global_position.x), "z": roundi(me.global_position.z), "foes": _world.enemies.size()})
	_list(_sum, "notes", entry)
	if alpha:
		alpha.note()
	if is_instance_valid(_world) and _world.get("hud"):
		_world.hud.toast("Noted in your play data.")

# --- How it runs ---------------------------------------------------------------------

func _process(_delta: float) -> void:
	if not is_on():
		return
	var tick := Time.get_ticks_usec()
	var ms := (tick - _last_tick) / 1000.0
	if _last_tick > 0 and not _away:
		_frames[EDGES.bsearch(ms)] += 1
		_worst = maxf(_worst, ms)
		if alpha and ms > TelemetryAlpha.SLOW_FRAME:
			alpha.slow_frame(ms)
	_last_tick = tick

func _write_frames() -> void:
	if _frame_place and _worst > 0.0:
		var here: Dictionary = _part("ms").get_or_add(_frame_place, {})
		here["max_ms"] = maxf(here.get("max_ms", 0.0), _worst)
		for i in _frames.size():
			if _frames[i]:
				_bump(here, "<%d" % EDGES[i] if i < EDGES.size() else "more", _frames[i])
	_frames.fill(0)
	_worst = 0.0

func _place() -> String:
	return _world.realm.world_id if _running else "loading" if Net.phase == "mission" and _world == null else "results" if is_instance_valid(_world) else "menus"

func _where() -> String:
	var scene := get_tree().current_scene
	if is_instance_valid(_world) and _world.get("hud"):
		var pause: Control = _world.hud.pause_menu
		return "mission" + (">pause" if pause.visible else "") + (_popup_of(pause) if pause.visible else "")
	if scene == null:
		return _screen
	var out := scene.scene_file_path.get_file().get_basename()
	if out == "lobby":
		out += ":" + str(scene.page)
	return out + _popup_of(scene)

func _popup_of(node: Node) -> String:
	var popup: Variant = node.get("_popup")
	return ">" + popup.get_script().get_global_name() if popup is Object and is_instance_valid(popup) and popup.get_script() else ""

# --- Where you are -------------------------------------------------------------------

func _room_now() -> String: return "%d %s" % [_world.mission.state.at, _world.realm.plan.islands[_world.mission.state.at].kind]

func _me() -> Player: return _world.local_player() if _running and is_instance_valid(_world) and not _world.over else null

func _physics_process(delta: float) -> void:
	if not is_on():
		return
	_clock += delta
	if Net.phase != _phase or Net.active and not _in_party:      # whoever comes back into a mission loads anew
		_phase = Net.phase
		_phase_at = Time.get_ticks_msec()
	_in_party = Net.active
	if Net.world != _world or _running and not is_instance_valid(_world):      # a freed one counts as null
		if _running:
			_leave_run()
			_running = false
		_world = Net.world
	if not _running and is_instance_valid(_world) and not Prologue.on() and not _world.over and _world.local_player() and (_world.hud.root.modulate.a > 0.0 or DisplayServer.get_name() == "headless"):      # the way in is over
		_begin()
	var me := _me()
	if me:
		_watch_hurts(me)
		if Engine.get_physics_frames() % 2 == 0:
			_watch_marks(me)
		_watch_ultimate(me)
		if _roll and _clock - _roll.at > JUDGED:
			_judge_roll()
	if alpha:
		alpha.step(me)
	if _clock < _next_look:
		return
	_next_look = maxf(_next_look + LOOK, _clock)      # no drift: every look counts as half a second
	_look_at_menus()
	_look_at_party()
	var calm := true
	if me:
		calm = _look_around(me)
		if alpha:
			alpha.looked(calm)
			_bots = _bot_rows()
	if _clock - _from > (FLUSH_FROM if calm else FLUSH_LATEST) and (_task == -1 or WorkerThreadPool.is_task_completed(_task)):
		flush()

func _look_at_menus() -> void:
	var place := _place()
	if place != _frame_place:
		_write_frames()
		_frame_place = place
	var where := _where()
	if where != _screen:
		if _screen == "" and _clock < 5.0:
			_part("is")["start_s"] = Time.get_ticks_msec() / 1000.0
		_screen = where
		if alpha:
			alpha.page()
		_bump(_part("screens").get_or_add(where, {}), "n")
		_record(SCREEN, [_word(where)])
	if _screen:
		_bump(_part("screens").get_or_add(_screen, {}), "s", LOOK)
	if _away:
		_bump(_sum, "away", LOOK)

func _look_at_party() -> void:
	if Net.active != _was_active:
		_was_active = Net.active
		if Net.active:
			_bump(_part("net"), "hosted" if Net.is_host() else "joined")
		else:
			_bump(_part("net").get_or_add("ended", {}), _fixed(Net.last_message, "left") + (" (mission)" if _phase == "mission" else ""))
		_party = 0
	if Net.active:
		if Net.is_host() and Bots.people().size() < _party:
			_bump(_part("net"), "guests_gone")
		_party = Bots.people().size()

func _begin() -> void:
	_run += 1
	if _records:      # a stretch of records belongs to one mission
		_run -= 1
		flush()
		_run += 1
	_running = true
	_room = ""
	_hp = 0.0
	_hurts = []
	_lately = []
	_roll = {}
	_marks = {}
	_shots = {}
	_ready_since = -1.0
	_spot = Vector3.INF
	_bots = []
	if alpha:
		alpha.began()
	var m := Net.mission
	var d := Profile.data
	var build := Profile.build()
	var gear := {}
	for slot in build.equip:
		var item := Profile.equipped(slot)
		if item:
			gear[slot] = [item.id, item.rarity, item.level]
	var body := {}
	for part in ["height", "shape", "head_size"]:
		body[part] = d.look.get(part, "regular")
	_run_part()["is"] = {"t": int(_clock), "world": m.world, "difficulty": int(m.difficulty), "rule": m.get("modifier", ""), "boss": m.get("boss", ""), "hard": bool(m.get("hardcore", false)), "rung": int(m.get("rung", 0)), "fights": int(m.get("fights", 4)), "seed": int(m.seed), "foes": int(m.get("level", 0)), "party": Bots.people().size(), "bots": Bots.ids().size(),
		"host": Net.is_host(), "class": d["class"], "level": int(d.level), "gear": gear, "body": body, "perks": build.talents.duplicate(), "paths": d.specs.duplicate(), "gadgets": build.abilities.duplicate(), "ult": build.ult,
		"gold": d.gold, "input": InputMode.Kind.keys()[InputMode.now], "load_s": (Time.get_ticks_msec() - _phase_at) / 1000.0}

func _on_over(victory: bool) -> void:
	if is_on() and _running:
		_run_part()["end"] = "won" if victory else "lost"
		_note_road()
		add_bots(_bot_rows())
		_bots = []
		_record(OVER, [int(victory)])
		_write_columns()
		if alpha:
			alpha.write_rows()
			alpha.over(victory)
		_running = false

## What 0.8.0 brought: what the stall sold, what was paid and found on the way.
func _note_road() -> void:
	var sold := {}
	for spot in _world.mission.state.spots if is_instance_valid(_world) else []:
		if spot.kind == "stall" and int(spot.sold) > 0:
			var what: String = spot.what if spot.who == "" else spot.who
			sold[what] = int(sold.get(what, 0)) + int(spot.sold)
	_run_part()["road"] = {"stall": sold, "spent": int(Profile.run.spent), "coins": int(Profile.run.gold), "springs": int(Profile.run.springs), "hard_xp": int(Profile.run.get("hardcore", 0)), "masterworks": Profile.run.items.filter(func(i): return i.rarity == 3).size(), "dry": int(Profile.data.dry)}

## Twice a second: the room, who is near, how far you stand. Returns whether it is quiet.
func _look_around(me: Player) -> bool:
	var run := _run_part()
	var state: Dictionary = _world.mission.state
	var fighting: bool = state.fight != -1
	var room := _room_now()
	if room != _room:
		_room = room
		var island: Dictionary = _world.realm.plan.islands[state.at]
		var here: Dictionary = run.get_or_add("rooms", {}).get_or_add(room, {})
		here["is"] = {"x": roundi(island.center.x), "z": roundi(island.center.z), "r": roundi(island.radius)}      # levels differ, so places are compared room by room
		_bump(here, "n")
		_record(ROOM, [_word(room)])
	_bump(run.get_or_add("rooms", {}).get_or_add(room, {}), "s", LOOK)
	_bump(run, "secs", LOOK)
	run["max_hp"] = roundi(me.max_hp)
	var glass: Dictionary = run.get_or_add("shield", {})      # the own shield: how often it broke, how long it was gone
	glass["max_own"] = roundi(me.own_max)
	if fighting and me.own_max > 0.0:
		_bump(glass, "fight_s", LOOK)
		if me.own <= 0.5:
			_bump(glass, "gone_s", LOOK)
			if _own > 0.5: _bump(glass, "broke")
	_own = me.own
	var close := 0
	var nearest := INF
	for foe: Enemy in _world.enemies.values():
		if not foe.is_dead():
			var far := foe.global_position.distance_to(me.global_position) - foe.body_radius
			close += int(far < 6.0)
			nearest = minf(nearest, far)
	if close > 0:
		_bump(run, "fight_s", LOOK)
		_bump(run.get_or_add("dist", {}), str(maxi(int(nearest), 0)))
		if Vector2(me.velocity.x, me.velocity.z).length() < 0.5:
			_bump(run, "still_s", LOOK)
	if _spot.distance_to(me.global_position) > 5.0 or fighting or nearest < 12.0 or _away or me.is_down():
		_spot = me.global_position
		_spot_since = _clock
	elif _clock - _spot_since > STUCK and _spot_since > 0.0:
		_list(run, "stuck", {"t": int(_clock), "room": room, "x": roundi(_spot.x), "z": roundi(_spot.z)})
		_spot_since = INF      # once is enough for one spot
	if _clock >= _next_row:
		_next_row = maxf(_next_row + 1.0, _clock + 0.5)
		var row := [roundi(me.global_position.x), roundi(me.global_position.z), roundi(me.hp * 100.0 / maxf(me.max_hp, 1.0)), close, _pressed[0], _pressed[1]]
		for i in row.size():
			_columns[i].append(row[i])
		_pressed = [0, 0]
	return nearest > 12.0 and not fighting

## A second a row. It ends with the stretch, the mission or a menu in between, so gaps show.
func _write_columns() -> void:
	if _columns[0].is_empty():
		return
	var numbers := [_columns[0].size()]
	for i in _columns.size():
		var last := 0
		for value in _columns[i]:
			numbers.append(value - last)
			last = value if i < 3 else 0
	_record(PATH, numbers)
	_columns = _no_columns()

# --- The fight ------------------------------------------------------------------------

## Every event of the mission passes by here, see World.on_event.
func heard(kind: String, d: Array) -> void:
	if not is_on() or not _running:
		return
	match kind:
		"hit":
			if d[2] == Net.my_id() and _world.enemies.has(d[0]):
				_dealt(_world.enemies[d[0]].kind, d[1], d[3], d[4])
				if alpha:
					alpha.gave(_world.enemies[d[0]], d)
		"shot":
			if str(d[1]).begins_with("dart") or d[1] == "spark_ball":      # an Archer's or a Tinker's, bots too: these hurt nobody of us
				return
			if _shots.size() > 40:
				_shots.clear()
			_shots[d[0]] = [d[1], _owner_near(d[2])]
		"shot_end":
			var me := _me()
			if me and _shots.has(d[0]) and ((d[1] - me.global_position) * Vector3(1, 0, 1)).length() < d[2] + 1.5:
				_landed = [_shots[d[0]][0], _clock, _shots[d[0]][1]]
			_shots.erase(d[0])
		"hurt":
			if d[0] == Net.my_id():
				_hurts.append([d[1], maxf(_hp, 1.0), false] + (alpha.take_cause() if alpha else []))
				if alpha:
					alpha.big_blow(d[1])
		"down":
			if d[0] == Net.my_id():
				if _hurts.is_empty():
					_hurts.append([0, _hp, true])
				_hurts[-1][2] = true
		"ability", "used", "ult":
			if d[0] == Net.my_id():
				_did(str(d[1]))
				if SETS_OFF.has(d[1]) or kind == "ult":
					_act = [str(d[1]), _clock + SETS_OFF.get(d[1], Ultimates.CALM.get(d[1], 1.0))]
		"close_call":
			if d[0] == Net.my_id():
				_bump(_run_part(), "close_calls")
				if _roll:
					_roll.close = true
		"revive", "last_stand":
			if d[0] == Net.my_id():
				_bump(_run_part(), kind)
		"heal":
			if d[0] == Net.my_id():
				_bump(_run_part(), "healed", d[1])
		"loot":
			var found: Dictionary = _run_part().get_or_add("found", {})
			_bump(found, "gold", d[1].get("gold", 0))
			_bump(found, "xp", d[1].get("xp", 0))
			for item in d[1].get("items", []):
				_bump(found, "rarity_%d" % item.rarity)

func _did(what: String) -> void:
	_bump(_run_part().get_or_add("did", {}), what)
	_record(DID, [_word(what)])

## Which of your blows it was is a guess: the heavy ones just after a gadget or an ultimate are theirs.
func _dealt(kind: String, amount: int, heavy: bool, killed: bool) -> void:
	var run := _run_part()
	var to: Dictionary = run.get_or_add("dealt", {}).get_or_add(kind, {})
	_bump(to, "n")
	_bump(to, "hp", amount)
	if killed:
		_bump(to, "kills")
	var source: String = _act[0] if _clock < _act[1] and (heavy or not SETS_OFF.has(_act[0])) else "heavy" if heavy else "plain"
	var by: Dictionary = run.get_or_add("by", {}).get_or_add(source, {})
	_bump(by, "n")
	_bump(by, "hp", amount)

func fell() -> void: _fell = _clock

func _owner_near(at: Vector3) -> String:
	var best := 4.0
	var out := ""
	for foe: Enemy in _world.enemies.values():
		var far := (foe.global_position - at).length() - foe.body_radius
		if far < best:
			best = far
			out = foe.kind
	return out

## Who and what it was: "f_bot/spark", "boss/lane", "boss/BossPancake", "minion/blow", "fall". Seen from outside,
## so a crowd can mislead it.
func _blame(me: Player) -> String:
	if _clock - _fell < 0.4:
		return "fall"
	if _clock - _landed[1] < 0.2:
		return "%s/%s" % [_landed[2] if _landed[2] else "?", _landed[0]]
	if _clock - _full[1] < 0.2:
		return "%s/%s" % [_kind_of(_full[2]), _full[0]]
	for node in get_tree().get_nodes_in_group("foe_things"):
		if node is Node3D and not node is FoeMark and node.get_script() and ((node.global_position - me.global_position) * Vector3(1, 0, 1)).length() < 2.5:
			return "%s/%s" % [_kind_of(node.get_meta("owner", 0)), node.get_script().get_global_name()]
	var best := 7.0
	var out := "?/?"
	for foe: Enemy in _world.enemies.values():
		var far := foe.global_position.distance_to(me.global_position) - foe.body_radius - (3.0 if foe.state in [Enemy.State.WINDUP, Enemy.State.ATTACK] else 0.0)
		if far < best and not foe.is_dead():
			best = far
			out = foe.kind + "/blow"
	return out

func _kind_of(id: int) -> String: return _world.enemies[id].kind if _world.enemies.has(id) else "?"

func _watch_hurts(me: Player) -> void:
	if _hurts:
		var run := _run_part()
		var source := _blame(me)
		_hurt_count += _hurts.size()
		for one in _hurts:
			var from: Dictionary = run.get_or_add("hurt", {}).get_or_add(source, {})
			_bump(from, "n")
			_bump(from, "hp", one[0])
			_bump(from, "max_hit", 0)
			from.max_hit = maxf(from.max_hit, one[0])
			_lately.append([_clock, one[0]])
			_record(HURT, [one[0], roundi(one[1]), _word(source)])
			if alpha and one.size() > 4:
				alpha.took(one, source)
			if _roll:
				_roll.hit = true
			if one[2]:
				_bump(from, "downs")
				_fall_down(me, run, source, one)
		_hurts = []
	_lately = _lately.filter(func(one): return _clock - one[0] < 5.0) if _lately else _lately
	_hp = me.hp

func _fall_down(me: Player, run: Dictionary, source: String, last: Array) -> void:
	var at := me.global_position
	_record(DOWN, [roundi(at.x), roundi(at.z), _word(source)])
	_list(run, "deaths", {"t": int(_clock), "room": _room, "x": roundi(at.x), "z": roundi(at.z), "by": source, "hit": last[0], "hp": roundi(last[1]),
		"lost5": roundi(_lately.reduce(func(sum, one): return sum + one[1], 0.0)), "foes": _world.enemies.values().filter(func(foe): return not foe.is_dead()).size()}.merged({"code": last[3], "far": last[4], "foe": last[5]} if last.size() > 4 and last[3] else {}))
	_bump(run, "downs")
	if alpha:
		alpha.fell()

func _watch_ultimate(me: Player) -> void:
	if me.ult >= 1.0 and _ready_since < 0.0:
		_ready_since = _clock
	elif me.ult < 1.0 and _ready_since >= 0.0:
		_run_part().get_or_add("ult_wait", []).append(snappedf(_clock - _ready_since, 0.1))
		_ready_since = -1.0

## Called by Player whenever a roll starts; `row`: how many in a row.
func rolled(row: int) -> void:
	if not is_on() or not _running:
		return
	if _roll:
		_judge_roll()
	var me := _me()
	if me == null:
		return
	_roll = {"at": _clock, "row": row, "close": false, "hit": false, "warned": _marks.values().any(func(one): return not one.is_empty()),
		"near": _world.enemies.values().any(func(foe): return not foe.is_dead() and foe.global_position.distance_to(me.global_position) - foe.body_radius < 8.0)}

func _judge_roll() -> void:
	var how := "hit" if _roll.hit else "close" if _roll.close else "warned" if _roll.warned else "near" if _roll.near else "calm"
	var rolls: Dictionary = _run_part().get_or_add("rolls", {})
	_bump(rolls, "n")
	_bump(rolls, how)
	if _roll.row > 3:
		_bump(rolls, "short")
	_record(ROLL, [_roll.row, OUTCOMES.find(how)])
	_roll = {}

## For every warning you stand on: how long until you moved, and how it ended.
func _watch_marks(me: Player) -> void:
	for node in get_tree().get_nodes_in_group("foe_things"):
		var mark := node as FoeMark
		if mark == null or mark._done or _marks.has(mark.get_instance_id()) or not Diary.covers(mark, me.global_position):
			continue
		_marks[mark.get_instance_id()] = {"mark": mark, "shape": mark._shape, "owner": mark.get_meta("owner", 0), "had": mark.left(), "since": _clock, "moved": -1.0, "from": me.global_position, "rolled": false, "hurts": _hurt_count}
	for id in _marks.keys():
		var one: Dictionary = _marks[id]
		if one.is_empty():
			if not is_instance_id_valid(id):
				_marks.erase(id)
			continue
		var gone: float = _clock - one.since
		var there: bool = is_instance_valid(one.mark) and not one.mark._done
		one.rolled = one.rolled or me.state == Player.State.DODGE
		if one.moved < 0.0 and (me.state == Player.State.DODGE or me.global_position.distance_to(one.from) > 0.8):
			one.moved = gone
		if there and one.mark.left() < 0.06 and Diary.covers(one.mark, me.global_position):
			_full = [one.shape, _clock, one.owner]
		if there and not Diary.covers(one.mark, me.global_position):
			_judge_mark(id, "rolled" if one.rolled else "left")
		elif not there and gone > one.had + 0.15:
			_judge_mark(id, "hit" if _hurt_count > one.hurts else "rolled" if one.rolled else "stayed")

func _judge_mark(id: int, how: String) -> void:
	var one: Dictionary = _marks[id]
	var run := _run_part()
	_bump(run.get_or_add("marks", {}).get_or_add(one.shape, {}), how)
	if one.moved >= 0.0 and how != "hit":
		_bump(run.get_or_add("react", {}), "%.2f" % snappedf(one.moved, 0.05))
	if alpha:
		alpha.warned(one.shape, _kind_of(one.owner), one.moved, how)
	_marks[id] = {}      # once is enough

# --- Mistakes ------------------------------------------------------------------------

## Listens to the engine's own error messages, from every thread. The same one counts once.
class ErrorEar extends Logger:
	var _seen := {}
	var _new: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_WARNING:
			return
		var text := "%s:%d %s: %s" % [file.get_file(), line, function, rationale if rationale else code]
		_lock.lock()
		if _seen.size() < MOST.errors and not _seen.has(text):
			_seen[text] = true
			_new.append(text)
		_lock.unlock()

	func fetch() -> Array[String]:
		_lock.lock()
		var out := _new
		_new = []
		_lock.unlock()
		return out
