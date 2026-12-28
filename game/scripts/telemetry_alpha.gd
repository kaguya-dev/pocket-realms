class_name TelemetryAlpha
extends Node
## What only private test versions write down (project setting application/config/alpha): pictures taken by
## themselves, and the fight in fine detail with the true source of every blow and every bit of healing.
## A child of Telemetry, which stays exactly as it is without this. The host's rules call host_... there.
## Sources come from the engine's own list of who called whom, so attacks and perks need no changes at all. An
## exported game only keeps that list with debug/settings/gdscript/always_track_call_stacks, see tools/sim/playtest.

const LIMIT := 10_000_000        ## bytes of the file, pictures and all
const WIDE := 640
const TARGET := 36_000           ## bytes; a busier picture is packed harder
const PAUSE := 4.0               ## seconds between two pictures, falls aside
const MOST := [40, 52, 60]       ## pictures a mission, by rank: so there is always room for falls
enum {QUIET, MOMENT, PRECIOUS}   ## ranks. When the file is full the quiet ones go first.
const WAITS := 6.0               ## a moment may come this much late,
const SOONER := {"big-blow": 1.0, "low-health": 4.5}      ## but these would show something else by then
const SLOW_ONES := 10            ## pictures of slow frames a mission
const LATEST := 1.0              ## real seconds a picture may take to arrive; after that it shows something else
const READY := 0.5               ## seconds between the small frames kept for a fall
const SLOW_FRAME := 120.0        ## ms
const STEP := 0.25               ## seconds between two rows in a fight
const HIDDEN := "user://rec-mark-hidden"

enum {FIGHT = 2, GAVE, TOOK, HEALED, WARNED, ARROW}      ## all fine detail, see TelemetryFile.STAYS
const SCHEMA := {
	FIGHT: ["fight", "n", "*+x", "*+z", "*+hp", "*far", "*@foe", "*+aim"],      ## x, z and far in tenths of a metre, aim in degrees
	GAVE: ["gave", "amount", "far", "flags", "@foe", "@source", "force"],      ## amount: health really lost; flags: 1 heavy, 2 beaten, 4 critical; force: of the whole blow
	TOOK: ["took", "amount", "hp", "far", "@seen", "@source", "@foe", "force"],      ## seen: as in "hurt"; source: the code that dealt it; foe: whose code
	HEALED: ["healed", "amount", "hp", "@source"],      ## amount in tenths
	WARNED: ["warned", "@shape", "@owner", "moved", "@how"],      ## hundredths of a second, -1: never moved
	ARROW: ["arrow", "draw", "perfect", "row", "far", "hits", "@foe"],      ## draw in ms, far in tenths of a metre: the first hit, or where it ended
}
## Who heals, by the code that does it. Anything else goes by the name of its code.
const HEALERS := {"world/host_consumable": "item", "healing/tick": "item", "gadgets/_play": "gadget: music_box", "world/host_help_up": "got up", "engineer/_oil": "gadget: oil_post", "perks/share": "perk: helping hands", "perks/landed": "perk: high_note", "perks/used_gadget": "perk: encore",
	"late_perks/hurt": "perk: second wind", "late_perks/landed": "perk: crescendo", "late_perks/beat": "kill (perk)", "party_finisher": "finisher", "ultimates": "ultimate", "archer_ults": "ultimate", "helper_bot": "found bot", "bot_brain": "bot, snack",
	"mission": "checkpoint", "haunted_twist": "event", "table_twist": "event", "frozen_twist": "event", "desert_twist": "event", "library_twist": "event", "future_twist": "event"}
## Which gadget a piece of gadgets.gd or gadget_bomb.gd belongs to; `_blast` there only passes it on.
const GADGETS := {"gadgets/_whirl": "whirl", "gadgets/_leap": "leap", "gadgets/_tick_traps": "leap", "gadget_bomb/_host_bang": "bomb", "gadgets/_play": "music_box", "gadgets/_tick_wound": "overwind", "gadgets/_pop": "bubble"}
const RULES := ["host_strike", "host_blast", "host_hurt_player", "host_hurt_area", "_host_lose_hp", "host_heal", "_host_revive"]      ## of world.gd and life.gd: they only pass it on

var flying := ""                 ## the look or the source of the shot that hits right now, set by Shot
var flying_id := 0
var taken := 0                   ## pictures this session
var spent := 0                   ## microseconds of the main thread on pictures
var _t: Node                     ## Telemetry
var _tasks: Array[int] = []
# Pictures
var _last := -99.0
var _count := 0                  ## of this mission, or since the last one
var _due: Array = []             ## [when, why, rank, until]
var _frames: Array = []          ## [when, bytes, size], the last ones
var _next_frame := 0.0
var _small: SubViewport
var _wanting: Array = []         ## [asked at (real seconds), to, whether it counts]
var _asked := -9.0
var _page_since := 0.0
var _inside := false             ## a mission is there
var _pages := {}                 ## menu page -> pictures of it
var _minute := 0.0
var _low := false
var _slow := 0
var _boss := 0                   ## 0 none yet, 1 fighting, 2 past half, 3 beaten
# The fight
var _rows := _no_rows()
var _next_step := 0.0
var _cause := ""
var _took := ""
var _took_far := -1
var _took_foe := ""
var _took_lost := -1.0
var _given := -1.0
var _drawn := 0.0
var _mark := CanvasLayer.new()

func _init(telemetry: Node) -> void:
	_t = telemetry
	process_mode = PROCESS_MODE_ALWAYS

func _ready() -> void:
	_mark.layer = 120
	add_child(_mark)
	var words := UiKit.label("REC", 13, Color(1, 1, 1, 0.75))
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	words.offset_left += 16
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_theme_constant_override("outline_size", 4)
	words.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	words.draw.connect(func(): words.draw_circle(Vector2(-8, words.size.y / 2.0), 4.5, Color("e2574c", 0.9)))
	_mark.add_child(words)
	show_mark()

# --- The REC mark --------------------------------------------------------------------

func mark_hidden() -> bool: return FileAccess.file_exists(HIDDEN)

func hide_mark(hidden: bool) -> void:
	if hidden:
		FileAccess.open(HIDDEN, FileAccess.WRITE)
	else:
		DirAccess.remove_absolute(HIDDEN)
	show_mark()

func show_mark() -> void: _mark.visible = _t.is_on() and not mark_hidden()

# --- When something begins and ends --------------------------------------------------

func opened() -> void:
	_last = -99.0
	_count = 0
	_due = []
	_frames = []
	_pages = {}
	_next_frame = 0.0
	_rows = _no_rows()
	show_mark()

## Everything on its way into the file.
func wait() -> void:
	for task in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks = []

func closed() -> void:
	wait()
	_frames = []
	_mark.visible = false

func began() -> void:
	_count = 0
	_due = []
	_frames = []
	_minute = 0.0
	_low = false
	_slow = 0
	_boss = 0
	_next_step = 0.0
	_cause = ""
	_took = ""

func over(victory: bool) -> void:
	soon("won" if victory else "lost", MOMENT)
	soon("results", MOMENT, 6.0)
	_frames = []

# --- Pictures ------------------------------------------------------------------------

## A picture as soon as one is allowed, `wait` seconds from now at the earliest.
func soon(why: String, rank: int, wait_for := 0.0) -> void:
	if _t.is_on() and not _due.any(func(d): return d[1] == why):
		_due.append([_t._clock + wait_for, why, rank, _t._clock + wait_for + (SOONER.get(why, WAITS) if rank > QUIET else 0.6)])

## Whether the screen shows the game. A minimised window draws nothing.
func _sees() -> bool: return not _t._away and (DisplayServer.get_name() == "headless" or DisplayServer.window_can_draw())

func _take_due() -> void:
	if _due.is_empty() or not _sees():
		return
	_due = _due.filter(func(d): return _t._clock <= d[3])
	var best := []
	for d in _due:
		if _t._clock >= d[0] and (best.is_empty() or d[2] >= best[2]):
			best = d
	if best and _t._clock - _last >= PAUSE:
		_due.erase(best)
		_shoot(best[1], best[2])

func _shoot(why: String, rank: int) -> bool:
	if _count >= MOST[rank] or not _sees():
		return false
	_count += 1
	_last = _t._clock
	var about := _about(why)
	_look(func(bytes: PackedByteArray, size: Vector2i): _keep(about, rank, bytes, size), true)
	return true

func fell() -> void:
	if not _sees():
		return
	_due = _due.filter(func(d): return not SOONER.has(d[1]))      # the fall says it all
	var now: float = _t._clock
	var before := []      # the newest that is most of a second old
	for frame in _frames.filter(func(f): return now - f[0] < 2.0):
		if before.is_empty() or now - frame[0] >= 0.75:
			before = frame
	if before and _count < MOST[PRECIOUS] - 1:
		_count += 1
		var about := _about("before-fall")
		about.t = snappedf(before[0], 0.1)
		_keep(about, PRECIOUS, before[1], before[2])
	_shoot("fall", PRECIOUS)

## What stands beside a picture in the file.
func _about(why: String) -> Dictionary:
	var out := {"t": snappedf(_t._clock, 0.1), "run": _t._run if is_instance_valid(_t._world) else 0, "why": why, "in": _t._screen}
	if _t._running and _t._room:
		out["room"] = _t._room
	return out

func _keep(about: Dictionary, rank: int, bytes: PackedByteArray, size: Vector2i) -> void:
	if not _t.is_on() or bytes.is_empty():
		return
	taken += 1
	_t._bump(_t._sum, "pictures")
	_tasks.append(WorkerThreadPool.add_task(_pack.bind(_t.path, _t._session, about, rank, bytes, size), false, "keep a picture"))

## On a worker thread.
static func _pack(file: String, session: int, about: Dictionary, rank: int, bytes: PackedByteArray, size: Vector2i) -> void:
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8 if bytes.size() == size.x * size.y * 4 else Image.FORMAT_RGBAH, bytes)
	image.convert(Image.FORMAT_RGB8)
	var webp := PackedByteArray()
	for quality: float in [0.62, 0.45, 0.28, 0.12]:
		webp = image.save_webp_to_buffer(true, quality)
		if webp.size() <= TARGET:
			break
	TelemetryFile.append(file, TelemetryFile.pack_picture(session, about, webp, rank))

## Hands a small copy of the screen to `to` a few frames later. The graphics card shrinks it, and nobody waits for it.
func _look(to: Callable, counts := false) -> void:
	if DisplayServer.get_name() == "headless":
		to.call(_made_up(), Vector2i(WIDE, WIDE * 9 / 16))
		return
	_wanting.append([Time.get_ticks_msec() / 1000.0, to, counts])
	if _wanting.size() > 1 and Time.get_ticks_msec() / 1000.0 - _asked < 1.0:
		return      # already on its way, for both
	_asked = Time.get_ticks_msec() / 1000.0
	var start := Time.get_ticks_usec()
	var view := Vector2(get_tree().root.size)
	var size := Vector2i(WIDE, clampi(roundi(WIDE * view.y / maxf(view.x, 1.0)), 90, 1280))
	if _small == null:
		_small = SubViewport.new()
		_small.disable_3d = true
		_small.gui_disable_input = true
		var all := TextureRect.new()
		all.texture = get_tree().root.get_texture()
		all.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		all.set_anchors_preset(Control.PRESET_FULL_RECT)
		_small.add_child(all)
		add_child(_small)
	_small.size = size
	_small.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not RenderingServer.frame_post_draw.is_connected(_read_back):
		RenderingServer.frame_post_draw.connect(_read_back, CONNECT_ONE_SHOT)
	spent += Time.get_ticks_usec() - start

func _read_back() -> void:
	var start := Time.get_ticks_usec()
	var size := _small.size
	var card := RenderingServer.get_rendering_device()
	if card:
		var from := RenderingServer.texture_get_rd_texture(_small.get_texture().get_rid())
		if from.is_valid():
			card.texture_get_data_async(from, 0, _arrived.bind(size))
	else:      # the old OpenGL way has nothing asynchronous
		var image := _small.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		_arrived(image.get_data(), size)
	spent += Time.get_ticks_usec() - start

func _arrived(bytes: PackedByteArray, size: Vector2i) -> void:
	var start := Time.get_ticks_usec()
	var all := _wanting
	_wanting = []
	for one in all:
		if start / 1e6 - one[0] <= LATEST:
			one[1].call(bytes, size)
		elif one[2]:
			_count = maxi(_count - 1, 0)
	spent += Time.get_ticks_usec() - start

## For tests without a screen: something that looks like something.
static func _made_up() -> PackedByteArray:
	var noise := Image.create(80, 45, false, Image.FORMAT_RGBA8)
	for y in 45:
		for x in 80:
			noise.set_pixel(x, y, Color.from_hsv(fmod(x * 0.0125 + (y / 9) * 0.13, 1.0), 0.5, 0.45 + 0.5 * fmod((x * 7 + y * 13) * 0.137, 1.0)))
	noise.resize(WIDE, WIDE * 9 / 16, Image.INTERPOLATE_CUBIC)
	return noise.get_data()

# --- Moments -------------------------------------------------------------------------

func slow_frame(ms: float) -> void:
	if _t._clock > 5.0 and _t._frame_place != "loading" and _slow < SLOW_ONES and _t._clock - _last >= PAUSE:
		_slow += 1
		soon("frame-%dms" % roundi(ms), QUIET)

## Every page the first time, once it has settled and a picture is allowed.
func _look_at_page() -> void:
	var name: String = _t._screen
	if name and name != "mission" and not _pages.has(name) and _t._clock - _page_since > 1.5 and _t._clock - _last >= PAUSE and _shoot("page", QUIET):
		_pages[name] = 1

func page() -> void: _page_since = _t._clock

## Two dead clicks of a page are enough to see what looked like a button.
func dead_click() -> void:
	if _pages.get(_t._screen, 0) in [1, 2]:
		_pages[_t._screen] += 1
		soon("dead-click", MOMENT)

func note() -> void: soon("note", PRECIOUS)

## Every step of the physics.
func step(me: Player) -> void:
	while _tasks and WorkerThreadPool.is_task_completed(_tasks[0]):
		WorkerThreadPool.wait_for_task_completion(_tasks.pop_front())
	if _inside != is_instance_valid(_t._world):
		_inside = not _inside
		if not _inside:
			_count = 0
	if not _sees():
		_frames = []
	_take_due()
	_look_at_page()
	if me == null or not _sees():
		return
	if _t._clock >= _next_frame:
		_next_frame = _t._clock + READY
		if DisplayServer.get_name() == "headless" or RenderingServer.get_rendering_device():
			var at: float = _t._clock
			_look(func(bytes, size):
				_frames.append([at, bytes, size])
				if _frames.size() > 4:
					_frames.pop_front())
	var part := me.hp / maxf(me.max_hp, 1.0)
	if part < 0.2 and part > 0.0 and not _low and not me.is_down():
		_low = true
		soon("low-health", MOMENT)
	elif part > 0.35 and _low:
		_low = false
		_due = _due.filter(func(d): return d[1] != "low-health")
	if _t._clock >= _next_step:
		_next_step = _t._clock + STEP
		_add_row(me)

## Twice a second, beside Telemetry's own look.
func looked(calm: bool) -> void:
	if not calm:
		_minute += _t.LOOK
		if _minute >= 60.0:
			_minute = 0.0
			soon("minute", QUIET)
	var id := int(_t._world.mission.state.get("boss", -1))
	if id == -1 or _boss == 3:
		return
	var boss: Enemy = _t._world.enemies.get(id)
	if boss == null or boss.is_dead():
		if _boss > 0:
			_boss = 3
			soon("boss-beaten", MOMENT)
	elif _boss == 0 and not _t._world.mission.films.holding():
		_boss = 1
		soon("boss", MOMENT, 0.5)
	elif _boss == 1 and boss.hp < boss.max_hp * 0.5:
		_boss = 2
		soon("boss-half", MOMENT)

# --- The fight, four times a second --------------------------------------------------

static func _no_rows() -> Array: return range(6).map(func(_i): return PackedInt32Array())

func _add_row(me: Player) -> void:
	var best: Enemy = null
	var near := 15.0
	for foe: Enemy in _t._world.enemies.values():
		var far := foe.global_position.distance_to(me.global_position) - foe.body_radius
		if far < near and not foe.is_dead():
			near = far
			best = foe
	if best == null:
		write_rows()      # a gap shows
		return
	var at := me.global_position
	var row := [roundi(at.x * 10.0), roundi(at.z * 10.0), roundi(me.hp), roundi(near * 10.0), _t._word(best.kind), roundi(rad_to_deg(me.visual.rotation.y))]
	for i in row.size():
		_rows[i].append(row[i])

func write_rows() -> void:
	if _rows[0].is_empty():
		return
	var numbers := [_rows[0].size()]
	for i in _rows.size():
		var last := 0
		for value in _rows[i]:
			numbers.append(value - last)
			last = value if i < 3 or i == 5 else 0
	_t._record(FIGHT, numbers)
	_rows = _no_rows()

# --- What the host knows -------------------------------------------------------------

## Whose doing this is: "ultimates/_rockets", "shot/dart_gold", "world/host_attack". "" if the engine keeps no list.
func _source() -> String:
	for list in Engine.capture_script_backtraces(false):
		for i in list.get_frame_count():
			var file := list.get_frame_file(i).get_file().get_basename()
			var does := list.get_frame_function(i)
			if file == "life":
				file = "world"      # its rules were there once, and recordings know them by that name
			if file in ["telemetry", "telemetry_alpha"] or file == "world" and does in RULES or file == "gadgets" and does == "_blast":
				continue
			return "shot/" + flying if file == "shot" else file + "/" + (does if not "lambda" in does else "lambda")
	return ""

func gives(lost: float) -> void:
	_given = lost
	_cause = _source()
	if GADGETS.has(_cause):
		_cause = "gadget/" + GADGETS[_cause]

func hurts(from: Vector3, lost: float) -> void:
	_took = _source()
	_took_lost = lost
	_took_foe = _attacker(_took.get_slice("/", 0), from)
	var me: Player = _t._me()
	_took_far = roundi(from.distance_to(me.global_position) * 10.0) if me and from.is_finite() else -1

## The kind of enemy whose code it was: the one that fired the shot, the nearest that runs this script, or the owner
## of a thing on the ground. "" for what belongs to nobody.
func _attacker(file: String, from: Vector3) -> String:
	if file == "shot":
		return _t._shots.get(flying_id, ["", ""])[1]
	var me: Player = _t._me()
	var at := from if from.is_finite() or me == null else me.global_position
	var near := INF
	var out := ""
	for foe: Enemy in _t._world.enemies.values():
		var far := foe.global_position.distance_squared_to(at)
		if far < near and (_runs(foe, file) or file == "champion" and foe.champion):
			near = far
			out = foe.kind
	if out == "":
		for node in get_tree().get_nodes_in_group("foe_things"):
			if node is Node3D and _runs(node, file) and node.global_position.distance_squared_to(at) < near:
				near = node.global_position.distance_squared_to(at)
				out = _t._kind_of(node.get_meta("owner", 0))
	return out

static func _runs(node: Node, file: String) -> bool:
	var script: Script = node.get_script()
	while script:
		if script.resource_path.get_file().get_basename() == file:
			return true
		script = script.get_base_script()
	return false

func heals(amount: float, why: String, healer: int) -> void:
	if amount < 0.05:
		return
	if why == "":
		var from := _source()
		why = HEALERS.get(from, HEALERS.get(from.get_slice("/", 0), from if from else "?"))
		if healer != 0 and healer != Net.my_id():
			why = ("bot, " if Bots.is_id(healer) else "friend, ") + why
	var to: Dictionary = _t._run_part().get_or_add("heals", {}).get_or_add(why, {})
	_t._bump(to, "n")
	_t._bump(to, "hp", amount)
	_t._record(HEALED, [roundi(amount * 10.0), roundi(_t._hp), _t._word(why)])

## A blow of yours, as everybody hears of it.
func gave(foe: Enemy, d: Array) -> void:
	var me: Player = _t._me()
	var source := _cause if _cause else "?"
	_cause = ""
	var lost := _given if _given >= 0.0 else float(d[1])
	_given = -1.0
	var by: Dictionary = _t._run_part().get_or_add("given", {}).get_or_add(source, {})
	_t._bump(by, "n")
	_t._bump(by, "hp", lost)
	_t._record(GAVE, [roundi(lost), roundi(foe.global_position.distance_to(me.global_position) * 10.0) if me else -1, int(d[3]) + 2 * int(d[4]) + 4 * int(d[5]), _t._word(foe.kind), _t._word(source), d[1]])

func big_blow(amount: float) -> void:
	var me: Player = _t._me()
	if me and amount > me.max_hp / 3.0:
		soon("big-blow", MOMENT)

## `one`: [force, health before, fell, and what take_cause said]. Only the host knows the code; a guest's is a guess.
func took(one: Array, seen: String) -> void:
	var source: String = one[3] if one[3] else "guess: " + seen
	var amount: float = one[6] if one[6] >= 0.0 else minf(one[0], one[1])
	var by: Dictionary = _t._run_part().get_or_add("taken", {}).get_or_add(source, {})
	_t._bump(by, "n")
	_t._bump(by, "hp", amount)
	_t._record(TOOK, [roundi(amount), roundi(one[1]), one[4], _t._word(seen), _t._word(source), _t._word(one[5]), one[0]])

## What hurts() has just learned, for the blow everybody hears of now.
func take_cause() -> Array:
	var out := [_took, _took_far, _took_foe, _took_lost]
	_took = ""
	_took_far = -1
	_took_foe = ""
	_took_lost = -1.0
	return out

func warned(shape: String, owner_kind: String, moved: float, how: String) -> void:
	_t._record(WARNED, [_t._word(shape), _t._word(owner_kind), roundi(moved * 100.0) if moved >= 0.0 else -1, _t._word(how)])

# --- The Archer's shots --------------------------------------------------------------

func drew(held: float) -> void: _drawn = held

## Goes along with a dart and comes back with what it did.
func arrow(perfect: bool, row: int, from: Vector3) -> Dictionary:
	return {"draw": _drawn, "perfect": perfect, "row": row, "from": from, "far": -1.0, "hits": 0, "foe": "", "run": _t._run}

func arrow_hit(note: Dictionary, foe: Enemy) -> void:
	note.hits += 1
	if note.hits == 1:
		note.far = foe.global_position.distance_to(note.from)
		note.foe = foe.kind

func arrow_ended(note: Dictionary, at: Vector3) -> void:
	if note.run != _t._run or not _t._running:
		return
	var sums: Dictionary = _t._run_part().get_or_add("arrows", {})
	_t._bump(sums, "n")
	_t._bump(sums, "draw_s", note.draw)
	_t._bump(sums, "hit", int(note.hits > 0))
	_t._bump(sums, "perfect", int(note.perfect))
	_t._bump(sums, "perfect_hit", int(note.perfect and note.hits > 0))
	sums["max_row"] = maxi(sums.get("max_row", 0), note.row)
	var far: float = note.far if note.hits else at.distance_to(note.from)
	var by: Dictionary = sums.get_or_add("far", {}).get_or_add(str(int(far / 3.0) * 3), {})      # in steps of three metres
	_t._bump(by, "n")
	_t._bump(by, "hit", int(note.hits > 0))
	_t._record(ARROW, [roundi(note.draw * 1000.0), int(note.perfect), note.row, roundi(far * 10.0), note.hits, _t._word(note.foe)])
