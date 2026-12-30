extends "res://dev/net_check.gd"
## Development only: voting to skip, with 1, 2, 3 and 6 players in real processes, some of them on a slow line.
## Its scene has the same root name as net_check, whose guests it extends.
##   LIMIT=400 tools/run --headless res://dev/vote_check.tscn -- --autopilot= --port=44100
##   ... --parts=alone,hands,two,ends,three,six,slow      only some of it

const PAGE := "before_forest"
const LATE := 200            ## ms each way on the slow line

var parts := ["alone", "hands", "two", "ends", "three", "six", "slow"]
var tokens := []             ## of the guests, in the order they came
var went_on := 0             ## how often the story said "what now?"
var news := 0                ## how many messages about votes came
var _slow_line := -1

func _init() -> void:
	case = "votes"
	Story.forced = true

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--parts="): parts = Array(arg.get_slice("=", 1).split(","))
		elif arg == "--films=off": Settings._data.scenes = "off"
		elif arg.begins_with("--line="): Net.PORT = int(arg.get_slice("=", 1))
	super()

func start(extra: Array) -> int:
	var args := ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "res://dev/vote_check.tscn", "--", "--autopilot=", "--port=%d" % Net.PORT]
	var pid := OS.create_process(OS.get_executable_path(), args + extra)
	_pids.append(pid)
	return pid

# --- What a guest shows and does -------------------------------------------------------------------

func _my_view() -> Dictionary:
	var out := super()
	out.film = Cinema.is_on()
	if Net.world:
		var v := vote()
		out.merge({"vote": v.now, "left": v.left(), "mine": v.is_mine(), "may_keep": v.may_keep(), "sign": v._sign.visible, "words": v._sign.words()})
	return out

@rpc("authority", "call_remote", "reliable")
func order(what: String, data: Array) -> void:
	match what:
		"key": key(data[0])
		"hand": hand(data[0], data[1], data[2])
		"say": Net.submit_vote.rpc_id(1, data[0], data[1])
		"hammer":
			for i in 300:
				vote().press()
		_: super(what, data)

func _exit_tree() -> void:
	if role == "guest":
		print("[guest] gone: ", Net.last_message)

func vote() -> SkipVote: return Net.world.mission.vote

## A real press, as from a keyboard or a gamepad.
func key(action: String) -> void:
	for on in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = on
		Input.parse_input_event(e)

## What a real device sends: a mouse click, a finger, a gamepad's button or a key, for `what`: "vote" and "keep"
## (mouse and finger on the sign), "attack" (the fight's own button, anywhere in the picture).
func hand(device: String, what: String, on: bool) -> void:
	var e: InputEvent
	if device in ["mouse", "finger"]:
		var at_ := Vector2(300, 300)
		if what != "attack":
			var sign_ := vote()._sign
			var box: Rect2 = sign_._plate if what == "vote" else sign_._keep
			at_ = sign_.get_global_transform_with_canvas() * box.get_center()
		e = InputEventMouseButton.new() if device == "mouse" else InputEventScreenTouch.new()
		e.position = get_tree().root.get_final_transform() * at_
		if device == "mouse":
			e.button_index = MOUSE_BUTTON_LEFT
	elif device == "pad":
		e = InputEventJoypadButton.new()
		e.button_index = {"vote": JOY_BUTTON_RIGHT_STICK, "keep": JOY_BUTTON_B, "attack": JOY_BUTTON_X}[what]
	else:
		e = InputEventKey.new()
		e.physical_keycode = {"vote": KEY_V, "keep": KEY_ESCAPE, "attack": KEY_SPACE}[what]
	e.pressed = on
	Input.parse_input_event(e)

# --- Helpers --------------------------------------------------------------------------------------------

func at(i: int) -> int: return Net.comeback.peer_with(tokens[i])

func seen(i: int) -> Dictionary: return views.get(at(i), {})

func tell_one(i: int, what: String, data := []) -> void: order.rpc_id(at(i), what, data)

func bring(extra := []) -> int:
	tokens.append("%032x" % (tokens.size() + 0xabc001))
	return start(["--role=guest", "--token=" + tokens[-1]] + extra)

func all_see(test: Callable) -> bool:
	return range(tokens.size()).all(func(i): return not Net.players.has(at(i)) or test.call(seen(i)))

func _mission() -> void:
	if Net.world:
		Net.return_to_lobby()
	await until("everybody is in the lobby", func(): return Net.world == null and scene() == "Lobby" and all_see(func(v): return v.get("scene") == "Lobby"), 30.0)
	await wait(0.4)
	Autopilot.boss_id = "boss"
	Net.start_mission(0, "forest")
	var many := Net.players.size()
	await until("a mission of %d" % many, func(): return Net.world != null and Net.world.mission._running and all_see(func(v): return v.get("awake", false)), 60.0)
	ok(Net.players.size() == many, "nobody got lost")
	await wait(1.0)
	safe()

func safe() -> void:
	for id in Net.world.sheets:
		Net.world.sheets[id].safe_until = 1e9

## A story scene, wherever the party is. Its last picture stays for a minute, so tests have time.
func film(long := true) -> void:
	Profile.account.scenes = []
	went_on = 0
	var m: Mission = Net.world.mission
	m.scenes.host_play(PAGE, func(): went_on += 1)
	if long and Cinema.is_on():
		Cinema.running._shots[-1].time = 60.0
		m.scenes._left = 90.0

func film_for_all(long := true) -> void:
	film(long)
	await until("a film for %d" % Net.players.size(), func(): return Cinema.is_on() and all_see(func(v): return v.get("film", false) and v.vote.n == vote().now.n), 5.0)
	await wait(0.6)

func no_film(what: String, limit := 3.0) -> void:
	await until(what, func(): return not Cinema.is_on() and Net.world.mission.scenes.on == "" and all_see(func(v): return not v.get("film", true)), limit)
	ok(went_on == 1, "and the mission goes on once")
	await wait(0.3)

func count(what: String, many: int, of: int) -> void:
	await until("%s: %d/%d for everybody" % [what, many, of], func():
		return Net.world != null and vote().now.who.size() == many and vote().now.of == of and all_see(func(v): return v.vote.who.size() == many and v.vote.of == of), 3.0)

# --- The checks ---------------------------------------------------------------------------------------------

func _votes() -> void:
	ok(range(1, 7).map(SkipVote.needed) == [1, 2, 2, 3, 3, 4], "more than half: 1 of 1, 2 of 2, 2 of 3, 3 of 4, 3 of 5, 4 of 6")
	_keys()
	await _open()
	if "alone" in parts:
		await _alone()
		await _home()
	if "hands" in parts: await _hands()
	if "two" in parts or "ends" in parts:
		bring()
		await until("a friend joins", func(): return Net.players.size() == 2 and seen(0).get("scene") == "Lobby", 40.0)
		if "two" in parts: await _two()
		if "ends" in parts: await _ends()
	if "three" in parts: await _three()
	if "six" in parts: await _six()
	if "slow" in parts: await _slow()
	if _slow_line > 0:
		OS.kill(_slow_line)

## A player who gave the new key to something else loses nothing.
func _keys() -> void:
	var mine := KeyMap.clean({"desk": {"dodge": "key:86", "map": "key:66"}, "pad": {"dodge": "pad:8"}})
	ok(mine.desk.get("dodge") == "key:86" and mine.desk.get("map") == "key:66" and mine.desk.get("vote") == "key:78" and mine.pad.get("vote") == "pad:7", "own keys survive the new one: %s" % mine)
	ok(KeyMap.clean({}).desk.is_empty(), "and nobody else notices")

func _alone() -> void:
	print("--- alone")
	await _mission()
	film()
	await wait(0.2)
	key("vote")
	await wait(0.2)
	ok(Cinema.is_on(), "a press from just before the film does not count")
	await wait(0.4)
	ok(not vote()._sign.visible and Cinema.running._hint.text != "", "no sign, only how to skip")
	key("vote")
	await no_film("the key skips at once", 0.5)
	film()
	await wait(0.7)
	Input.parse_input_event(_held("attack", true))
	await wait(0.8)
	Input.parse_input_event(_held("attack", false))
	await no_film("so does holding a button", 0.5)

func _held(action: String, on: bool) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	return e

## One press of a device, by the host (-1) or a guest.
func press_by(who: int, device: String, what := "vote", long := 0.1) -> void:
	for on in [true, false]:
		if who < 0:
			hand(device, what, on)
		else:
			tell_one(who, "hand", [device, what, on])
		await wait(long)

const DEVICES := ["key", "mouse", "finger", "pad"]

func _hands() -> void:
	print("--- real devices, alone")
	await _mission()
	for device in DEVICES:
		await _held_from_fight(device)
		await press_by(-1, device, "attack", 0.15)
		ok(Cinema.is_on(), "%s: a short press skips nothing" % device)
		await press_by(-1, device, "vote" if device in ["key", "pad"] else "attack", 0.1 if device in ["key", "pad"] else 0.8)
		await no_film("%s: skips" % device, 0.5)
	await _home()
	print("--- real devices, two; the friend on a phone")
	bring(["--phone", "--safe=90,0,30,40"])
	await until("a friend joins", func(): return Net.players.size() == 2 and seen(0).get("scene") == "Lobby", 40.0)
	await _mission()
	for device in DEVICES:
		await _held_from_fight(device)
		for who in [-1, 0]:
			var name_ := "%s, %s" % [device, "host" if who < 0 else "friend"]
			await press_by(who, device)
			await count(name_ + " votes", 1, 2)
			ok(vote().now.who == [1 if who < 0 else at(0)], "and it is theirs")
			await press_by(who, device, "vote", 0.9)      # long, so it would count twice if the film heard it, too
			await count(name_ + " takes it back", 0, 2)
		var asked := -1 if device in ["mouse", "pad"] else 0      # who is asked takes turns
		await press_by(-1 - asked, device)
		await count("the other votes", 1, 2)
		await until("a clock, and a question", func(): return (vote().may_keep() if asked < 0 else seen(0).may_keep) and vote().left() > 0.0, 2.0)
		await press_by(asked, device, "keep")
		await until("%s: keep watching" % device, func(): return vote().left() < 0.0 and seen(0).left < 0.0, 2.0)
		ok(Cinema.is_on() and seen(0).film and vote().now.who.size() == 1 and not Net.world.hud.pause_menu.visible, "the film goes on, and no menu opens")
		await press_by(asked, device)
		await no_film("%s: both agree" % device)
	tell_one(0, "leave")
	await until("the friend goes", func(): return Net.players.size() == 1, 5.0)
	views.clear()
	tokens.clear()
	await _home()

## The attack button is down when the film begins, and stays down.
func _held_from_fight(device: String) -> void:
	hand(device, "attack", true)
	if Net.players.size() > 1:
		tell_one(0, "hand", [device, "attack", true])
	await wait(0.2)
	await film_for_all()
	await wait(1.4)
	ok(Cinema.is_on() and vote().now.who.is_empty() and all_see(func(v): return not v.mine), "%s: an attack held since the fight casts nothing" % device)
	hand(device, "attack", false)
	if Net.players.size() > 1:
		tell_one(0, "hand", [device, "attack", false])
	await wait(0.3)
	ok(Cinema.is_on() and vote().now.who.is_empty() and all_see(func(v): return not v.mine), "nor does letting go")

func _two() -> void:
	print("--- two")
	await _mission()
	await film_for_all()
	ok(vote()._sign.visible and seen(0).sign and vote()._sign.words() == "Skip 0/2", "both see the sign")
	tell_one(0, "key", ["vote"])
	await count("the friend votes", 1, 2)
	ok(vote().left() > 8.5 and seen(0).left > 8.5 and vote().may_keep() and not seen(0).may_keep, "ten quiet seconds for both, and only the other may keep watching")
	ok(Cinema.is_on() and went_on == 0, "one of two is not enough")
	tell_one(0, "key", ["vote"])
	await count("and takes it back", 0, 2)
	ok(vote().left() < 0.0 and seen(0).left < 0.0, "the clock is gone")
	key("vote")
	await count("the host votes", 1, 2)
	await until("the friend is asked", func(): return seen(0).may_keep, 1.0)
	tell_one(0, "key", ["pause"])
	await until("and keeps watching", func(): return vote().left() < 0.0 and seen(0).left < 0.0, 1.0)
	key("vote")
	await count("asking again", 0, 2)
	key("vote")
	await count("asking again", 1, 2)
	ok(vote().left() < 0.0 and Cinema.is_on() and seen(0).film, "starts no second clock")
	tell_one(0, "key", ["vote"])
	await no_film("until both agree")

	await film_for_all()
	ok(vote().now.who.is_empty() and not seen(0).mine and vote().left() < 0.0, "the next film begins without votes")
	key("vote")
	var began := Time.get_ticks_msec()
	await until("nobody says no", func(): return not Cinema.is_on(), 12.0)
	ok(absf((Time.get_ticks_msec() - began) / 1000.0 - SkipVote.TWO) < 0.5, "ends after ten seconds")
	await no_film("for both")

	print("--- the end and a vote in one frame")
	await film_for_all()
	key("vote")
	await count("one vote", 1, 2)
	var old: int = vote()._count
	Net.world.mission.scenes._host_end()
	vote().host_heard(at(0), old, SkipVote.Say.YES)
	await no_film("the film ends, then the vote comes")
	await film_for_all()
	key("vote")
	await count("one vote", 1, 2)
	old = vote()._count
	vote().host_heard(at(0), old, SkipVote.Say.YES)
	Net.world.mission.scenes._host_end()
	await no_film("the vote comes, then the film ends")
	film(true)
	went_on = 0
	var m: Mission = Net.world.mission
	m.scenes._then = func():
		went_on += 1
		Profile.account.scenes = []
		m.scenes.host_play("after_forest", func(): went_on += 1)
	await wait(0.8)
	old = vote()._count
	key("vote")
	tell_one(0, "key", ["vote"])
	await until("one film right after the other", func(): return m.scenes.on == "after_forest" and seen(0).vote.n != old, 3.0)
	tell_one(0, "say", [old, SkipVote.Say.YES])
	tell_one(0, "say", [old + 50, SkipVote.Say.YES])
	tell_one(0, "say", [vote()._count, 77])
	await wait(0.5)
	ok(vote().now.who.is_empty() and Cinema.is_on() and seen(0).film and vote()._until < 0, "no vote is carried over, nor one for another film, nor nonsense")
	await wait(0.3)
	key("vote")
	for i in 3:
		tell_one(0, "say", [vote()._count, SkipVote.Say.BACK])
	await count("the friend can't take back the host's", 1, 2)
	tell_one(0, "key", ["vote"])
	await until("over", func(): return went_on == 2 and not Cinema.is_on() and not seen(0).film, 3.0)

## Boss films, a friend who lies on the floor or has films off, the door and the results.
func _ends() -> void:
	print("--- boss, door, results")
	await _mission()
	var m: Mission = Net.world.mission
	me_go(m._goal(1))
	await until("the host waits at the door", func(): return m.state.waiting != null, 5.0)
	ok(not vote().is_open(), "nobody is hurried")
	await until("then a vote opens", func(): return vote().now.kind == "door" and seen(0).vote.kind == "door", 6.0)
	await wait(0.6)
	key("vote")
	await count("the host would like to begin", 1, 2)
	ok(vote().left() < 0.0, "nobody is fetched without wanting it")
	tell_one(0, "key", ["vote"])
	await until("the friend is fetched and the fight begins", func(): return m.state.fight == 1, 4.0)
	await until("no vote in a fight", func(): return not vote().is_open() and seen(0).vote.kind == "", 2.0)
	for foe: Enemy in Net.world.enemies.values():
		foe.queue_free()
	Net.world.enemies.clear()
	m.waves.foes.clear()
	m.waves.queue.clear()
	m.state.fight = -1
	m.state.next = m.plan.arena
	m.state.at = m.plan.arena
	Profile.account.scenes = Story.pages().duplicate()
	m.scenes._others = {}
	safe()
	for id in Net.world.sheets:
		m._pull_in(id)
	await until("the entrance", func(): return m.films.holding() and Cinema.is_on() and seen(0).film, 10.0)
	await wait(0.7)
	key("vote")
	tell_one(0, "key", ["vote"])
	await until("is skipped by two", func(): return not Cinema.is_on() and not seen(0).film, 2.0)
	await until("and the fight begins", func(): return not m.films.holding() and seen(0).awake, 6.0)
	Net.world.sheets[at(0)].down = true
	var boss: Enemy = Net.world.enemies[m.state.boss]
	boss._host_die()
	await until("the defeat", func(): return m.films.holding() and Cinema.is_on() and seen(0).film, 5.0)
	Net.world.sheets[at(0)].down = true
	await wait(0.7)
	tell_one(0, "key", ["vote"])
	await count("somebody on the floor votes", 1, 2)
	key("vote")
	await until("then the results", func(): return Net.world.over and seen(0).results and not Cinema.is_on(), 4.0)
	ok(is_equal_approx(Engine.time_scale, 1.0), "at normal speed")
	await wait(3.0)
	key("vote")
	await count("the host is ready to go", 1, 2)
	await until("the friend may stay", func(): return seen(0).may_keep and Net.world.hud._results._votes.visible, 2.0)
	tell_one(0, "key", ["pause"])
	await until("a bit longer, but not forever", func(): return vote().left() > 25.0 and seen(0).left > 25.0, 2.0)
	tell_one(0, "key", ["vote"])
	await until("both go home", func(): return Net.world == null and scene() == "Lobby" and seen(0).scene == "Lobby", 10.0)

func _three() -> void:
	print("--- three, one with films off")
	while Net.players.size() < 2:
		bring()
		await until("a friend joins", func(): return Net.players.size() == 2, 40.0)
	bring(["--films=off"])
	await until("a third", func(): return Net.players.size() == 3 and seen(tokens.size() - 1).get("scene") == "Lobby", 40.0)
	var b := tokens.size() - 1
	var a := b - 1
	await _mission()
	film()
	await until("two watch, one waits and sees the sign", func(): return Cinema.is_on() and seen(a).film and not seen(b).film and seen(b).get("sign", false), 4.0)
	await wait(0.6)
	key("vote")
	await count("one of three", 1, 3)
	ok(vote().left() < 0.0, "no clock: a majority decides")
	tell_one(b, "key", ["vote"])
	await no_film("two of three, one of them without the film")
	film()
	await wait(0.9)
	tell_one(a, "key", ["vote"])
	await count("one votes", 1, 3)
	tell_one(a, "leave")
	await count("and leaves, with the vote", 0, 2)
	start(["--role=guest", "--token=" + tokens[a]])
	await until("comes back in the middle", func(): return Net.players.size() == 3 and seen(a).get("vote", {}).get("of", 0) == 3 and vote().is_shared(), 30.0)
	ok(Cinema.is_on() and vote().now.who.is_empty() and not seen(a).mine, "and counts without a vote")
	await wait(0.6)      # a press right after a film appears never counts, see SkipVote.GRACE
	key("vote")
	await count("the host votes", 1, 3)
	tell_one(a, "key", ["vote"])
	await no_film("who came back votes, too: over")
	film()
	await wait(0.9)
	key("vote")
	await count("one of three", 1, 3)
	tell_one(a, "leave")
	await until("somebody else leaves: now two have ten seconds", func(): return vote().now.of == 2 and vote().left() > 8.0 and seen(b).left > 8.0, 3.0)
	tell_one(b, "leave")
	await until("the last friend leaves: one of one", func(): return not Cinema.is_on() and went_on == 1, 3.0)
	views.clear()
	tokens.clear()
	await _home()

## Guests can only join a party that is not on a mission.
func _home() -> void:
	Net.return_to_lobby()
	await until("home", func(): return Net.world == null and scene() == "Lobby")

func _six() -> void:
	print("--- six")
	while tokens.size() < 5:
		bring()
	await until("a full party", func(): return Net.players.size() == 6 and all_see(func(v): return v.get("scene") == "Lobby"), 90.0)
	await _mission()
	await film_for_all()
	for i in 3:
		tell_one(i, "key", ["vote"])
	await count("three of six", 3, 6)
	await wait(0.5)
	ok(Cinema.is_on(), "are not enough")
	news = 0
	var hear := func(): news += 1
	vote().changed.connect(hear)
	tell_one(3, "hammer")
	await wait(1.0)
	vote().changed.disconnect(hear)
	ok(news <= 12 and vote().now.who.size() == 3 or news <= 12 and not Cinema.is_on(), "300 presses by one make %d messages" % news)
	if Cinema.is_on():
		key("vote")
	await no_film("four are")
	film()
	await wait(0.9)
	for i in 3:
		tell_one(i, "key", ["vote"])
	await count("three of six", 3, 6)
	tell_one(4, "leave")
	await no_film("one of the others leaves: three of five")
	await _go_home("results of five")

## The results with votes from more than two.
func _go_home(what: String) -> void:
	Net.finish_mission(true)
	await until(what, func(): return Net.world.over and all_see(func(v): return v.get("results", false) and v.vote.kind == "results"), 5.0)
	await wait(2.5)
	key("vote")
	await count("one is ready", 1, Net.players.size())
	await until("nobody has to wait forever for sleepers", func(): return Net.world != null and vote().left() > 25.0 and all_see(func(v): return v.left > 25.0 and not v.may_keep), 2.0)
	for i in SkipVote.needed(Net.players.size()) - 1:
		tell_one(i, "key", ["vote"])
	await until("the majority goes home with all", func(): return Net.world == null and all_see(func(v): return v.get("scene") == "Lobby"), 12.0)

func _slow() -> void:
	print("--- two on slow lines")
	for i in tokens.size():
		if at(i) in Net.players:
			tell_one(i, "leave")
	await until("an empty lobby", func(): return Net.players.size() == 1 and scene() == "Lobby", 15.0)
	tokens.clear()
	views.clear()
	var front := Net.PORT + 20
	_slow_line = OS.create_process("python3", [ProjectSettings.globalize_path("res://").path_join("../tools/sim/slow_line.py"), str(front), str(Net.PORT), str(LATE), "300"])
	await wait(0.5)
	bring(["--line=%d" % front])
	bring()
	await until("one far away, one near", func(): return Net.players.size() == 3 and all_see(func(v): return v.get("scene") == "Lobby"), 60.0)
	await _mission()
	await film_for_all()
	for i in 3:      # there, back and there again, faster than the line
		tell_one(0, "key", ["vote"])
	await count("three quick presses from far away", 1, 3)
	await wait(1.0)
	ok(seen(0).mine and vote().now.who == [at(0)], "count as the last one")
	key("vote")
	await no_film("the film ends for all, wherever they are", 2.0)
	film()
	await until("the next film is there", func(): return seen(0).film and seen(0).vote.n == vote()._count, 4.0)
	await wait(0.6)
	tell_one(0, "key", ["vote"])
	await wait(LATE / 1000.0 + 0.1)      # the vote is on its way back when the film ends by itself
	Net.world.mission.scenes._host_end()
	await no_film("a vote that comes too late changes nothing")
	film()
	await until("and is not in the next film", func(): return seen(0).film and seen(0).vote.n == vote()._count, 4.0)
	await wait(1.0)
	ok(vote().now.who.is_empty() and not seen(0).mine, "nobody voted yet")
	tell_one(1, "leave")
	await until("two are left", func(): return vote().now.of == 2 and seen(0).vote.of == 2, 4.0)
	key("vote")
	await until("the far one gets the clock", func(): return seen(0).left > 8.0 and seen(0).may_keep, 3.0)
	ok(absf(seen(0).left - vote().left()) < 1.2, "nearly the same number on both")
	tell_one(0, "key", ["pause"])
	await until("and may keep watching", func(): return vote().left() < 0.0 and seen(0).left < 0.0, 3.0)
	tell_one(0, "key", ["vote"])
	await no_film("or agree")
