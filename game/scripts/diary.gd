extends Node
## The play diary: what happens while you play, written to a file on this PC and nowhere else. Off unless
## the player turns it on (setting "diary"). It shows where people get stuck and how they really fight, and
## lets the test players be compared with them (tools/sim/report.py).
## One JSON list per line: [seconds since the start, what, details...]. No names, no addresses, nothing typed.
##   --diary=/abs/file.jsonl writes there, whatever the setting says (tests).

const FOLDER := "user://diary"
const KEEPS := 30              ## files; older ones go
const LONGEST := 24_000_000    ## letters in one file
const EVERY := 0.25            ## seconds between two looks at the fight
const ACTIONS := ["attack", "dodge", "ability_1", "ability_2", "ultimate", "together", "belt_1", "belt_2", "belt_3", "belt_4", "map", "emote", "pause"]
const NOTE_KEY := KEY_F8       ## "something is odd here"

var _file: FileAccess
var _path := ""
var _forced := ""
var _wrote := 0
var _clock := 0.0              ## seconds of play, also when a test runs faster than real time
var _next := 0.0
var _flush := 0.0
var _screen := ""
var _had := {}                 ## the toy, as last written
var _world: Node               ## the mission being watched
var _room := ""
var _hp := 0.0
var _ready_since := -1.0       ## since when the ultimate waits
var _marks := {}               ## warning on the floor -> what you did about it
var _frames := [0, 0.0, 0.0]   ## how many, all together, the worst (ms)
var _frame_from := 0.0
var _last_tick := 0
var _far_next := 0.0          ## the next look at everybody else
var _pointer := Vector2.ZERO

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 100
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--diary="):
			_forced = arg.get_slice("=", 1)
	Settings.changed.connect(_obey)
	Profile.changed.connect(_note_toy)
	Net.mission_over.connect(_on_over)
	_obey.call_deferred()

func is_on() -> bool: return _file != null

## Where the files are, for the settings.
func folder() -> String: return ProjectSettings.globalize_path(FOLDER)

func _obey() -> void:
	var wanted: bool = _forced != "" or Settings.get_value("diary") and not Autopilot.active
	if wanted == is_on():
		return
	if wanted:
		_open()
	else:
		_close()

func _open() -> void:
	_path = _forced
	if _path == "":
		DirAccess.make_dir_recursive_absolute(FOLDER)
		_tidy()
		_path = "%s/%s.jsonl" % [FOLDER, Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")]
	_file = FileAccess.open(_path, FileAccess.WRITE)
	if _file == null:
		return
	_wrote = 0
	_had = {}
	_screen = ""
	var how := {}
	for key: String in Settings.SHARED:
		how[key] = Settings.get_value(key)
	write("start", [ProjectSettings.get_setting("application/config/version"), OS.get_name(), RenderingServer.get_video_adapter_name(), OS.get_processor_count(), get_window().size.x, get_window().size.y, how])
	_note_toy()

func _close() -> void:
	write("end", [])
	_file = null

func _exit_tree() -> void:
	if is_on():
		_close()

func _tidy() -> void:
	var old := Array(DirAccess.get_files_at(FOLDER)).filter(func(f): return f.get_extension() in ["jsonl", "jpg"])
	old.sort()
	for file: String in old.slice(0, maxi(old.size() - KEEPS + 1, 0)):
		DirAccess.remove_absolute(FOLDER + "/" + file)

func write(what: String, details: Array) -> void:
	if _file == null or _wrote > LONGEST:
		return
	var line := JSON.stringify([snappedf(_clock, 0.01), what] + details)
	_wrote += line.length()
	_file.store_line(line)

# --- What you press -------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_on():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == NOTE_KEY:
		var picture := (_path if _path.is_absolute_path() else ProjectSettings.globalize_path(_path)).get_basename() + "_%d.jpg" % int(_clock)
		if DisplayServer.get_name() != "headless":
			get_viewport().get_texture().get_image().save_jpg(picture, 0.8)
		write("note", [_screen, _room, picture.get_file()])
		if _world and is_instance_valid(_world):
			_world.hud.toast("Noted in your play diary.")
		return
	if _in_mission():
		for action in ACTIONS:
			if event.is_action_pressed(action):
				write("press", [action, InputMode.is_mouse()])
			elif action == "attack" and event.is_action_released(action):
				write("let_go", [action])
	var on: Control = null
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		on = get_viewport().gui_get_hovered_control()
	elif event.is_action_pressed("ui_accept"):
		on = get_viewport().gui_get_focus_owner()
	if on is LineEdit:
		write("click", ["a text field", _screen])
	elif on is BaseButton:
		write("click", [_words_on(on), _screen, on.disabled])
	elif on == null and event is InputEventMouseButton and event.pressed and not _in_mission():
		write("click", ["", _screen, true])      # pressed on nothing: somebody expected a button there

## What a button says, without anybody's name or address.
func _words_on(button: Control) -> String:
	var out: String = button.text if button is Button else ""
	for label: Label in button.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text != "":
			out += (" / " if out else "") + label.text
	if out == "":
		out = button.tooltip_text
	for one in Net.players.values() + Profile.characters().filter(func(c): return c != null) + Net.games.values():
		if one is Dictionary and str(one.get("name", "")).length() > 1:
			out = out.replace(str(one.name), "<name>")
	return RegEx.create_from_string("\\d+\\.\\d+\\.\\d+\\.\\d+").sub(out, "<address>", true).left(80)

# --- Where you are and what you have --------------------------------------------------

func _notification(what: int) -> void:
	if is_on() and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN]:
		write("away" if what == NOTIFICATION_APPLICATION_FOCUS_OUT else "back", [])

func _in_mission() -> bool: return is_instance_valid(_world) and not _world.over

func _where() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return _screen
	var out := scene.scene_file_path.get_file().get_basename()
	if out == "lobby":
		out += ":" + str(scene.page)
	var popup: Variant = scene.get("_popup")
	if popup is Object and is_instance_valid(popup) and popup.get_script():
		out += ">" + popup.get_script().get_global_name()
	return out

func _note_toy() -> void:
	if not is_on() or not Profile.has_character():
		return
	var d := Profile.data
	var now := {"class": d["class"], "level": d.level, "xp": d.xp, "gold": d.gold, "gems": Profile.account.gems, "bag": d.bag.size(), "belt": d.consumables.duplicate(),
		"perks": Profile.build().talents.duplicate(), "paths": d.specs.duplicate(), "gadgets": Profile.build().abilities.duplicate(), "ult": Profile.build().ult, "gear": {}}
	for slot in Profile.build().equip:
		var item := Profile.equipped(slot)
		if item:
			now.gear[slot] = [item.id, item.rarity, item.level]
	var new := {}
	for key: String in now:
		if not _had.has(key) or _had[key] != now[key]:
			new[key] = now[key]
	if new:
		write("toy", [new])
		_had = now

# --- The fight ------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if not is_on():
		return
	var tick := Time.get_ticks_usec()
	var ms := (tick - _last_tick) / 1000.0
	_last_tick = tick
	_frames = [_frames[0] + 1, _frames[1] + ms, maxf(_frames[2], ms)]
	if _clock - _frame_from >= 5.0:
		write("pace", [snappedf(_frames[1] / _frames[0], 0.1), snappedf(_frames[2], 0.1), roundi(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), get_tree().get_node_count()])
		_frames = [0, 0.0, 0.0]
		_frame_from = _clock
	_flush += ms / 1000.0
	if _flush > 5.0:      # a crash must not take the best part with it
		_flush = 0.0
		_file.flush()

func _physics_process(delta: float) -> void:
	if not is_on():
		return
	_clock += delta
	if Net.world != _world:
		_world = Net.world
		_marks = {}
		_room = ""
		_ready_since = -1.0
		if _world:
			_begin.call_deferred()
	var me: Player = _world.local_player() if _in_mission() and _world.realm else null
	if me:
		_watch_health(me)
		_watch_marks(me)
		_watch_ultimate(me)
	if _clock < _next:
		return
	_next = _clock + EVERY
	var where := _where()
	if where != _screen:
		_screen = where
		write("screen", [where])
	if me and _world.mission.state.has("at"):
		_look_around(me)
		if _clock >= _far_next:
			_far_next = _clock + 1.0
			_look_far(me)
	elif not me and Pointer.at() != _pointer:      # which way the pointer wanders in the menus
		_pointer = Pointer.at()
		write("pointer", [roundi(_pointer.x), roundi(_pointer.y)])

func _begin() -> void:
	if not is_instance_valid(_world):
		return
	var m := Net.mission
	write("mission", [{"world": m.world, "difficulty": int(m.difficulty), "rule": m.get("modifier", ""), "boss": m.get("boss", ""), "seed": m.seed, "foes": m.get("level", 0), "party": Net.players.size(), "host": Net.is_host()}])
	_note_toy()
	_hp = 0.0

func _on_over(victory: bool) -> void:
	if is_on() and is_instance_valid(_world):
		write("over", [victory, _world.tally.all(Net.my_id()) if Net.is_host() else {}])

func _look_around(me: Player) -> void:
	var state: Dictionary = _world.mission.state
	var room := "%d %s%s" % [state.at, _world.realm.plan.islands[state.at].kind, "" if state.fight == -1 else " fight"]
	if room != _room:
		_room = room
		write("room", [room])
	var close := 0
	var nearest := INF
	var kind := ""
	for foe: Enemy in _world.enemies.values():
		if foe.is_dead():
			continue
		var far := foe.global_position.distance_to(me.global_position) - foe.body_radius
		close += int(far < 6.0)
		if far < nearest:
			nearest = far
			kind = foe.kind
	var flat := me.global_position
	write("at", [snappedf(flat.x, 0.1), snappedf(flat.z, 0.1), roundi(me.hp), me.state, close, snappedf(nearest, 0.1) if nearest < INF else -1, kind, snappedf(Vector2(me.velocity.x, me.velocity.z).length(), 0.1)])

## Where everybody else is, so a fight can be drawn again later. Friends are only a number.
func _look_far(me: Player) -> void:
	var foes := []
	for foe: Enemy in _world.enemies.values():
		if not foe.is_dead():
			foes.append([foe.id, foe.kind, snappedf(foe.global_position.x, 0.1), snappedf(foe.global_position.z, 0.1), snappedf(foe.hp / maxf(foe.max_hp, 1.0), 0.01)])
	var friends := []
	for one: Player in _world.players.values():
		if one != me:
			friends.append([one.slot, one.cls, snappedf(one.global_position.x, 0.1), snappedf(one.global_position.z, 0.1), roundi(one.hp), one.state])
	var aim := me.aim_hint if me.aim_override == Vector3.ZERO else me.aim_override.normalized()
	write("all", [foes, friends, [snappedf(aim.x, 0.01), snappedf(aim.z, 0.01)], [snappedf(me.ability_wait[0], 0.1), snappedf(me.ability_wait[1], 0.1)], snappedf(me.ult, 0.01), roundi(me.shield), me.buffs, get_tree().get_nodes_in_group("foe_things").size()])

## Every event of the mission passes by here, see World.on_event.
func heard(kind: String, d: Array) -> void:
	if not is_on():
		return
	match kind:
		"hit":
			if d[2] == Net.my_id() and _world and _world.enemies.has(d[0]):
				write("hit", [_world.enemies[d[0]].kind, d[1], d[3], d[4], d[5], snappedf(d[6], 0.1)])      # heavy, killed, crit, suits
		"ability", "used", "heal", "revive", "down", "last_stand", "ult":
			if d[0] == Net.my_id():
				write("did" if kind in ["ability", "used"] else kind, [str(d[1]) if d.size() > 1 else ""])
			elif kind in ["down", "revive", "ult"] and Net.players.has(d[0]):
				write("friend", [kind, int(Net.players[d[0]].slot)])
		"close_call":
			if d[0] == Net.my_id():
				write("close_call", [])
		"loot":
			write("found", [int(d[1].get("gold", 0)), int(d[1].get("xp", 0)), d[1].get("items", []).map(func(i): return [i.id, i.rarity, i.level]), d[1].get("consumables", [])])
		_:
			if kind.begins_with("mission_") and not kind in ["mission_scene"] or kind.begins_with("twist_"):
				write("event", [kind, str(d).left(80)])

func _watch_health(me: Player) -> void:
	if me.hp < _hp - 0.4:
		var foe := Autopilot.nearest_foe()
		write("hurt", [snappedf(_hp - me.hp, 0.1), roundi(me.hp), roundi(me.max_hp), foe.kind if foe else ""])
	_hp = me.hp

func _watch_ultimate(me: Player) -> void:
	if me.ult >= 1.0 and _ready_since < 0.0:
		_ready_since = _clock
	elif me.ult < 1.0 and _ready_since >= 0.0:
		write("ult_waited", [snappedf(_clock - _ready_since, 0.1)])
		_ready_since = -1.0

## For every warning you stand on: how long you had, when you began to leave, and how it ended.
## ["mark", shape, seconds you had, seconds until you moved (-1: never), seconds until you were out (-1), "left" / "rolled" / "hit" / "stayed"]
func _watch_marks(me: Player) -> void:
	for node in get_tree().get_nodes_in_group("foe_things"):
		var mark := node as FoeMark
		if mark == null or mark._done or _marks.has(mark.get_instance_id()) or not covers(mark, me.global_position):
			continue
		_marks[mark.get_instance_id()] = {"mark": mark, "shape": mark._shape, "had": mark._time - mark._age, "since": _clock, "moved": -1.0, "from": me.global_position, "hp": me.hp, "rolled": false}
	for id in _marks.keys():
		var one: Dictionary = _marks[id]
		if one.is_empty():
			continue
		var gone: float = _clock - one.since
		var there: bool = is_instance_valid(one.mark) and not one.mark._done
		one.rolled = one.rolled or me.state == Player.State.DODGE
		if one.moved < 0.0 and (me.state == Player.State.DODGE or me.global_position.distance_to(one.from) > 0.8):
			one.moved = gone
		if there and not covers(one.mark, me.global_position):
			_judge(id, gone, "rolled" if one.rolled else "left")
		elif not there and gone > one.had + 0.15:
			_judge(id, -1.0, "hit" if me.hp < one.hp - 0.4 else "rolled" if one.rolled else "stayed")

func _judge(id: int, out: float, how: String) -> void:
	var one: Dictionary = _marks[id]
	write("mark", [one.shape, snappedf(one.had, 0.01), snappedf(one.moved, 0.01), snappedf(out, 0.01), how])
	_marks[id] = {}      # once is enough

## Whether somebody at `pos` stands on this warning.
static func covers(mark: FoeMark, pos: Vector3) -> bool:
	var p := mark.to_local(pos) * Vector3(1, 0, 1)
	match mark._shape:
		"circle": return p.length() < mark._a
		"fan": return p.length() < mark._a and absf(rad_to_deg(atan2(p.x, p.z))) < mark._b / 2.0
		"lane": return p.z > 0.0 and p.z < mark._a and absf(p.x) < mark._b / 2.0
	return false
