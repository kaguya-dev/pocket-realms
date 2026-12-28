class_name SkipVote
extends Node
## Voting to skip what the whole party waits for: story scenes, boss films, the results, and friends who
## are missing at the door of a room. More than half of the players present is enough; alone a press skips
## at once. Two have to agree, but after ten quiet seconds a film gives in, unless the other wants to see it.
## A part of Mission. The host looks at what is running, so nothing has to open or close a vote, and
## every one has a number of its own: a press that comes late never counts for the next film.
##   mission.vote.press()       votes, or takes the vote back
##   mission.vote.keep()        "keep watching", while the clock of two runs
##   mission.vote.now           what everybody knows, see on_event

signal changed

enum Say { BACK, YES, KEEP }
const TWO := 10.0             ## seconds until one of two is enough
const LONG := 30.0            ## the same for the results, which never end by themselves: nobody is stuck with sleepers
const GRACE := 500            ## ms before the vote's own key counts, like Cinema.PATIENCE
const LATE := 4000            ## ms somebody has to be missing at the door
const PACE := 100             ## ms between two messages about the same film, however wildly somebody presses

var mission: Mission
var world: Node
## {n, kind: "scene", "film", "results", "door", "prologue" or "", who: ids that voted, of: players, need, keeper: who may keep watching, or 0}
var now := {"n": 0, "kind": "", "who": [], "of": 1, "need": 1, "keeper": 0}

var _until := -1              ## when the clock ends on this PC, in ms; below 0: there is none
var _since := 0               ## when this vote came to this PC
var _mine := false            ## what this player wants; the host may not know yet
var _sign: SkipVoteSign

# Host only.
var _key := ""                ## what is running
var _count := 0
var _who := {}                ## peer id -> true
var _of := 1
var _kept := false            ## somebody wanted to keep watching
var _span := -1.0             ## how long the clock was that runs now
var _dirty := false
var _told := 0
var _door := 0                ## since when somebody is missing

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 41      # just above a film
	add_child(layer)
	_sign = SkipVoteSign.new(self)
	layer.add_child(_sign)

# --- Host ------------------------------------------------------------------------------------------

func _running() -> String:
	if Net.phase != "mission":
		return ""
	if world.over:
		return "results"
	if mission.scenes.on != "":
		return "scene " + mission.scenes.on
	if mission.films.holding():
		return "" if mission.state.film.over else "film %d" % mission.state.film.n
	if not mission.is_real():      # all of it, at any time
		return "" if (mission as Prologue)._left else "prologue"
	if mission.state.waiting == null or mission.state.fallen or mission.state.fight != -1:
		_door = 0
		return ""
	if _door == 0:
		_door = Time.get_ticks_msec()
	return "door %d" % mission.state.next if Time.get_ticks_msec() - _door > LATE else ""

func _process(_delta: float) -> void:
	if not Net.is_host():
		return
	_look()
	if _dirty and Time.get_ticks_msec() - _told >= PACE:
		_tell()

## Something else runs than before: everybody's vote is gone. Then counts who is there.
func _look() -> void:
	var key := _running()
	if key != _key:
		_key = key
		_count += 1
		_who.clear()
		_kept = false
		_stop_clock()
		_of = Bots.people().size()
		_tell()
	_decide()

func _decide() -> void:
	for id in _who.keys():
		if not Net.players.has(id):
			_who.erase(id)
			_dirty = true
	var people := Bots.people().size()      # bots don't vote
	if _of != people:
		_of = people
		_kept = false
		_dirty = true
	if _key == "":
		return
	if _who.size() >= needed(_of) or (_until >= 0 and Time.get_ticks_msec() >= _until):
		_end()
		return
	var span := _wanted_span()
	if span != _span:
		_span = span
		_until = Time.get_ticks_msec() + roundi(span * 1000.0) if span > 0.0 else -1
		_dirty = true

static func needed(of: int) -> int:
	@warning_ignore("integer_division")
	return of / 2 + 1

## How long the votes there are have to wait for more, or -1: forever.
func _wanted_span() -> float:
	if _who.is_empty() or _key.begins_with("door") or _key == "prologue":
		return -1.0
	if _of == 2 and not _kept:
		return TWO
	return LONG if _key == "results" else -1.0

func _stop_clock() -> void:
	_span = -1.0
	_until = -1

func _end() -> void:
	var kind := _key.get_slice(" ", 0)
	_who.clear()
	_stop_clock()
	match kind:
		"scene": mission.scenes._host_end()
		"film": mission.films.host_skip()
		"results": Net.return_to_lobby()
		"door": mission.host_fetch()
		"prologue": (mission as Prologue).host_leave()
	if kind == "door":
		_door = 0
	_look()

## Who of two hasn't voted, and may say no to the clock.
func _keeper() -> int:
	if _until < 0 or _of != 2 or _kept:
		return 0
	return Bots.people().filter(func(id): return not _who.has(id))[0]

func _tell() -> void:
	_dirty = false
	_told = Time.get_ticks_msec()
	Net.world_event.rpc("mission_vote", _news())

func _news() -> Array:
	return [_count, _key.get_slice(" ", 0), _who.keys(), _of, needed(_of), _keeper(), maxf((_until - Time.get_ticks_msec()) / 1000.0, 0.0) if _until >= 0 else -1.0]

## From Net, which knows for sure who sent it. `n` has to be the film that runs right now.
func host_heard(id: int, n: int, say: int) -> void:
	_look()
	if n != _count or _key == "" or not Net.players.has(id):
		return
	match say:
		Say.YES: _who[id] = true
		Say.BACK: _who.erase(id)
		Say.KEEP:
			if id == _keeper():
				_kept = true
		_: return
	_dirty = true
	_decide()

## Somebody came (back) in the middle.
func host_greet(id: int) -> void:
	if id != Net.my_id():
		Net.world_event.rpc_id(id, "mission_vote", _news())

# --- Everyone -------------------------------------------------------------------------------------------

func on_event(d: Array) -> void:
	var fresh: bool = d[0] != now.n
	var more: bool = d[2].size() > now.who.size()
	now = {"n": d[0], "kind": d[1], "who": d[2], "of": d[3], "need": d[4], "keeper": d[5]}
	if fresh:
		_mine = false
		_since = Time.get_ticks_msec()
	if not Net.is_host():
		_until = Time.get_ticks_msec() + roundi(d[6] * 1000.0) if d[6] >= 0.0 else -1
	if more and is_shared():
		Sound.play("ui_click", null, 0.35)
	changed.emit()

func is_open() -> bool: return now.kind != ""

## Something to agree on, with somebody to agree with.
func is_shared() -> bool: return is_open() and now.of > 1

## Did the player at this PC vote? True at once, even if the host is far away.
func is_mine() -> bool: return _mine

## Who voted, as far as this PC knows.
func voters() -> Array:
	var out: Array = now.who.filter(func(id): return id != Net.my_id() and Net.players.has(id))
	return ([Net.my_id()] if _mine else []) + out

## Seconds until it ends by itself, or -1.
func left() -> float: return maxf((_until - Time.get_ticks_msec()) / 1000.0, 0.0) if _until >= 0 else -1.0

## Only who really watches is asked.
func may_keep() -> bool:
	return is_shared() and now.keeper != 0 and now.keeper == Net.my_id() and not _mine and (Cinema.is_on() or world.over)

func press() -> void:
	if Net.is_host():
		_look()
	if not is_open():
		return
	_mine = not _mine
	Net.submit_vote.rpc_id(1, now.n, Say.YES if _mine else Say.BACK)
	changed.emit()

func keep() -> void:
	if may_keep():
		Net.submit_vote.rpc_id(1, now.n, Say.KEEP)

## True if the event was meant for the vote. A film asks first, because it swallows everything.
func hears(event: InputEvent) -> bool:
	if not is_open() or not event.is_pressed() or event.is_echo() or world.hud.pause_menu.visible:
		return false
	var ready_now := Time.get_ticks_msec() - _since >= GRACE
	if event.is_action_pressed("vote"):
		if ready_now:
			press()
		return true
	if may_keep() and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		keep()
		return true
	if not (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
		return false
	var on := _sign.what_is_at(event.position)
	if on == "":
		return false
	if event.device != InputEvent.DEVICE_ID_EMULATION and ready_now:      # a finger comes twice, the second time as a mouse
		if on == "keep":
			keep()
		else:
			press()
	return true

func _input(event: InputEvent) -> void:
	var screen := get_viewport()      # the last vote may end the mission
	if not Cinema.is_on() and hears(event):
		screen.set_input_as_handled()
