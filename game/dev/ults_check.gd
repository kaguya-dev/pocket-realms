extends Node
## Development only: ultimates, team combos and the Big Wind-Up without a window.
##   tools/run --headless res://dev/ults_check.tscn -- --autopilot=none --port=41000
##   ... --case=ults|finisher|net     only one part; net starts a real guest who is called, joins, leaves and returns
## Also look for SCRIPT ERROR in what it prints: something left behind by a player who is gone shows up there.
const CLASSES := ["guard", "brawler", "tinker", "puppet", "maker"]
const TOKEN := "0123456789abcdef0123456789abcdef"
var failures := 0
var w: Node
var f: PartyFinisher
var _pid := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func until(what: String, test: Callable, limit := 20.0) -> void:
	var end := Time.get_ticks_msec() + limit * 1000
	while not test.call() and Time.get_ticks_msec() < end: await get_tree().process_frame
	ok(test.call(), what)

func _ready() -> void:
	var case := "all"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--case="): case = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--role=guest" in OS.get_cmdline_user_args():
		_be_guest()
		return
	if case in ["all", "ults"]: _paint()
	Net.host()
	await wait(0.4)
	if case == "net":
		await _net()
	else:
		await _enter()
		if case in ["all", "ults"]:
			await _warm()
			await _names()
			await _ultimates()
			await _gone_halfway()
		if case in ["all", "finisher"]:
			await _finisher()
	if _pid: OS.kill(_pid)
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

# --- Colours -------------------------------------------------------------------------------------

func _paint() -> void:
	ok(FriendMark.is_warning(FoeMark.DANGER) and FriendMark.is_warning(Color("ff7eb0")) and FriendMark.is_warning(Color("ff8a5c")), "red, pink and orange count as warnings")
	for cls in GameData.classes():
		ok(not FriendMark.is_warning(FriendMark.color(cls)), "%s marks the ground in a friendly colour" % cls)
	ok(not FriendMark.is_warning(FriendMark.color("somebody new")), "so does a class nobody knows yet")
	for file in ["ult_fx", "ult_guard", "ult_brawler", "ult_tinker", "ult_puppet", "ult_maker", "ultimates", "combos", "finisher_fx", "party_finisher"]:
		var text := FileAccess.get_file_as_string("res://scripts/%s.gd" % file)
		ok(not ("Fx.ring(" in text or "Fx.star(" in text or "FoeMark" in text), "%s.gd has no star bursts and no filled rings" % file)
	var sounds := {}
	for cls in GameData.classes():
		for id in GameData.classes()[cls].ultimates:
			var sound: String = "ult_music" if id == "maker" else "ult_" + id
			sounds[sound] = true
			if cls in CLASSES: ok(Sound.SOUNDS.has(sound) and not Sound._streams[sound].is_empty(), "%s has a sound" % id)
	ok(sounds.size() >= 15, "of its own")

# --- A party of five; only the first is real ---------------------------------------------------------

func _friend(id: int, cls: String) -> void:
	var loadout: Dictionary = Net.players[1].loadout.duplicate(true)
	loadout["class"] = cls
	loadout.ult = cls
	Net.players[id] = {"name": "Friend%d" % id, "slot": id - 1, "ready": true, "loadout": Loadout.clean(loadout)}

func _enter() -> void:
	for i in range(1, 5): _friend(i + 1, CLASSES[i])
	Net.start_mission(0)
	while Net.world == null: await get_tree().process_frame
	w = Net.world
	f = w.finisher
	w.mission._running = false
	w.mission.set_physics_process(false)
	await wait(0.5)
	for foe in w.enemies.values(): w._remove_enemy(foe.id)

func _home() -> Vector3: return w.realm.plan.islands[0].center

func _place(id: int, off: Vector3) -> void:
	w.sheets[id].pos = _home() + off
	w.players[id].global_position = _home() + off
	w.players[id]._interp = Interp.new()
	w.players[id]._interp.push(_home() + off, 0.0)

func _ready_up(id: int, ult := "") -> Dictionary:
	var s: Dictionary = w.sheets[id]
	s.merge({"ult": 1.0, "ult_rest": 0.0, "down": false, "hp": s.stats.max_hp, "safe_until": INF, "shield": 0.0, "bleed": 0.0}, true)
	if ult: s.ult_id = ult
	return s

func _foe(off: Vector3) -> Enemy:
	var foe: Enemy = w.spawn_enemy("minion", _home() + off + Vector3.UP * 0.1)
	foe.max_hp = 90000.0
	foe.hp = 90000.0
	foe.set_physics_process(false)
	return foe

func _clear() -> void:
	for foe in w.enemies.values(): w._remove_enemy(foe.id)
	w.ults._forts.clear()
	w.combos._moves.clear()

## Everything ultimates put on the stage that is still there.
func _left() -> Array:
	return w.find_children("*", "", true, false).filter(func(n): return not n.is_queued_for_deletion() and (n is UltProp or n is FriendMark or n is UltFx.Held or n is UltMaker.Pennant or n is UltCut))

# --- Ready before the fight -------------------------------------------------------------------------

func _warm() -> void:
	for i in 3:
		for id in w.players: w.players[id].ult_id = GameData.classes()[w.players[id].cls].ultimates.keys()[i]
		var stage := Node3D.new()
		w.add_child(stage)
		UltFx.warm(w, stage)
		await get_tree().process_frame
		stage.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		var left := _left().filter(func(n): return n is UltProp)
		ok(left.is_empty(), "warming up leaves nothing behind")
	for id in w.players:
		ok(w.players[id].visual.visible and w.players[id].visual.position.y == 0.0, "player %d stands as before" % id)
	# With everything built, starting one must not cost a visible hitch.
	for by in [1, 2, 3, 4, 5]:
		for id: String in GameData.classes()[CLASSES[by - 1]].ultimates:
			var start := Time.get_ticks_usec()
			UltFx.show(w, w.players[by], id, _home(), Vector3(4, 0, 0))
			var took := (Time.get_ticks_usec() - start) / 1000.0
			ok(took < 25.0, "%s starts in %.1f ms" % [id, took])
	var began := Time.get_ticks_usec()
	FinisherFx.stage(w, w.players.keys().map(func(id): return [id, w.players[id].cls]), _home())
	ok(Time.get_ticks_usec() - began < 25000, "the giant starts in %.1f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	for n in _left(): n.queue_free()
	await wait(0.3)

# --- Names ---------------------------------------------------------------------------------------

func _names() -> void:
	await wait(1.5)      # frames are uneven right after the warm-up, and names that wait too long are dropped
	for i in range(2, 6): UltCut.play(w, i, CLASSES[i - 1])
	UltCut.play(w, 1, "guard")
	var most := 0
	var order := []
	for i in 400:
		var seen: Array = w.hud.root.get_children().filter(func(n): return n is UltCut and n.visible and not n.is_queued_for_deletion())
		most = maxi(most, seen.size())
		if seen and (order.is_empty() or order[-1] != seen[0]._words): order.append(seen[0]._words)
		if seen.is_empty(): break
		await get_tree().process_frame
		await wait(0.01)
	ok(most == 1, "never two names at once (%d)" % most)
	ok(order.size() == 5 and order[1] == "TOY FORTRESS!", "all five come one after the other, yours before the friends who wait (%s)" % [order])
	ok(Engine.time_scale == 1.0, "no slow motion with friends around")

# --- The fifteen -----------------------------------------------------------------------------------

func _ultimates() -> void:
	Engine.time_scale = 3.0
	for by in [1, 2, 3, 4, 5]:
		for id: String in GameData.classes()[CLASSES[by - 1]].ultimates:
			await _one(by, id)
	# The same seen as your own: the player at this PC tries one of each class.
	for id in ["brawler_top", "puppet_curtain", "tinker_train", "maker_march"]:
		await _one(1, id)
	Engine.time_scale = 1.0

func _one(by: int, id: String) -> void:
	for one in w.sheets: _place(one, LevelPlan.toward(one * TAU / 5) * 2.0)
	_place(by, Vector3.ZERO)
	await wait(0.3)
	var s := _ready_up(by, id)
	var foe := _foe(Vector3(2.5, 0, 0))
	var other := _foe(Vector3(3.5, 0, 1.0))
	s.hp = 40.0
	w.ults.host_use(by, s.pos, Vector3(2.5, 0, 0))
	ok(s.ult == 0.0, "%s is spent" % id)
	if id == "puppet": w.host_strike(foe, 100.0, by, Vector3.ZERO)
	await wait(0.2)
	ok(not _left().is_empty(), "%s shows something" % id)
	await wait(1.9)
	match id:
		"guard": ok(w.ults.taken(s.pos) < 1.0 and s.shield > 0.0, "guard protects")
		"maker": ok(s.hp <= 40.0 and s.shield > 0.0, "maker shields")
		"maker_march": ok(s.perk.march > w.now() and w.players[by].buffs & Player.MARCH, "maker_march drives on")
		"maker_lullaby": ok(foe.asleep_until > w.now() and s.hp <= 40.0 and s.shield > 0.0, "maker_lullaby puts to sleep")
		"puppet_strings": ok(foe.tied_until > w.now() and foe.hp < 90000.0, "puppet_strings ties up")
		_: ok(foe.hp < 90000.0 or other.hp < 90000.0, "%s hurts" % id)
	var end := 0.0
	while not _left().is_empty() and end < 14.0:
		await wait(0.2)
		end += 0.2
	await get_tree().process_frame
	var player: Player = w.players[by]
	ok(_left().is_empty(), "%s is gone again after %.1f s %s" % [id, end + 2.1, _left().slice(0, 3)])
	ok(player.visual.visible and player.visual.position.y == 0.0 and player.visual.rotation.x == 0.0, "%s leaves its toy as it was" % id)
	_clear()

func _gone_halfway() -> void:
	Engine.time_scale = 3.0
	for by in [2, 3, 4, 5]:
		for id: String in GameData.classes()[CLASSES[by - 1]].ultimates:
			_place(by, Vector3.ZERO)
			_ready_up(by, id)
			_foe(Vector3(2, 0, 0))
			w.ults.host_use(by, w.sheets[by].pos, Vector3(2.5, 0, 0))
			await wait(0.45)
			var info: Dictionary = Net.players[by]
			Net.players.erase(by)
			w._match_players()
			await wait(4.0)
			ok(_left().filter(func(n): return n is UltProp).is_empty(), "%s goes when its player leaves" % id)
			Net.players[by] = info
			w._match_players()
			await wait(0.2)
			_clear()
	Engine.time_scale = 1.0

# --- The Big Wind-Up -------------------------------------------------------------------------------

func _calm_down() -> void:
	f.call_now = {}
	f._rest = 0.0
	f._busy = 0.0
	for id in w.sheets:
		_ready_up(id).ult = 0.0
		_place(id, LevelPlan.toward(id * TAU / 5) * 2.0)
	await wait(0.2)

func _finisher() -> void:
	await _calm_down()
	_ready_up(1)
	await wait(0.2)
	f.host_press(1)
	ok(f.call_now.is_empty() and not f.offers(), "one ready ultimate is not enough")
	_ready_up(2)
	_place(2, Vector3(30, 0, 0))
	await wait(0.2)
	f.host_press(1)
	ok(f.call_now.is_empty() and not f.offers(), "nor a friend who is far away")
	_place(2, Vector3(2, 0, 0))
	await wait(0.6)
	ok(f.offers() and w.hud.together.visible, "two close together: the button shows")
	f.host_press(3)
	ok(f.call_now.is_empty(), "who isn't ready can't call")
	f.host_press(2)
	ok(f.call_now.by == 2 and f.offers(), "anybody ready can call, and you may join")
	await wait(0.1)
	ok(w.hud.together.sign_box.visible, "the call is on the screen")
	await wait(3.3)
	ok(f.call_now.is_empty() and w.sheets[2].ult == 1.0 and w.sheets[1].ult == 1.0, "nobody joined: called off, and nobody loses a charge")
	f.host_press(2)
	ok(f.call_now.is_empty(), "no new call right away")

	await _calm_down()
	for id in [1, 2, 3]: _ready_up(id)
	f.host_press(1)
	f.host_press(1)
	f.host_press(2)
	ok(f.call_now["in"] == [1, 2] and f.call_now.until > w.now() + 2.0, "one press each counts once, and the third gets time")
	w.sheets[2].down = true
	await wait(0.1)
	ok(f.call_now["in"] == [1], "who falls is out of the call")
	w.sheets[2].down = false
	f.host_press(2)
	var info: Dictionary = Net.players[2]
	Net.players.erase(2)
	w._match_players()
	await wait(0.1)
	ok(f.call_now["in"] == [1], "and so is who leaves")
	Net.players[2] = info
	w._match_players()
	_place(2, Vector3(2, 0, 0))
	_ready_up(2)
	w.sheets[1].down = true
	f.host_press(2)
	await wait(0.1)
	ok(f.call_now["in"] == [2], "the call lives on when the one who began it falls")
	w.sheets[1].down = false
	f.host_press(3)
	f.host_press(1)
	var foe := _foe(Vector3(4, 0, 0))
	await wait(0.6)
	ok(w.sheets[1].ult == 0.0 and w.sheets[2].ult == 0.0 and w.sheets[3].ult == 0.0 and f.call_now.is_empty(), "all in: it starts at once and takes three charges")
	ok(not f.offers(), "no second one while it runs")
	Net.players.erase(3)      # halfway through somebody's line drops
	w._match_players()
	await wait(FinisherFx.slam_time(3) + 0.2)
	ok(foe.hp < foe.max_hp * 0.999, "it lands without the one who left")
	_friend(3, "tinker")
	w._match_players()
	_clear()
	await wait(2.0)

	await _calm_down()
	for id in [1, 2]: _ready_up(id)
	f.host_press(1)
	var press := InputEventAction.new()
	press.action = "ultimate"
	press.pressed = true
	ok(f.wants(press), "the ultimate's own key belongs to the call while it is open")
	f.on_event("ult_calloff", [])
	ok(not f.wants(press), "and to the ultimate otherwise")
	for many in [2, 3, 4, 5]: await _strength(many)
	await _parts()

func _strength(many: int) -> void:
	await _calm_down()
	var foe := _foe(Vector3(4, 0, 0))
	for id in range(1, many + 1): _ready_up(id)
	for id in range(1, many + 1): f.host_press(id)
	await wait(0.5 + FinisherFx.slam_time(many) + 0.3)
	ok(foe.hp < 90000.0, "%d players: %d damage to each enemy near, %d per player" % [many, 90000.0 - foe.hp, (90000.0 - foe.hp) / many])
	await wait(2.5)
	ok(_left().is_empty(), "and the giant is gone %s" % [_left().slice(0, 3)])
	_clear()

## What each class adds to it.
func _parts() -> void:
	await _calm_down()
	var foe := _foe(Vector3(3, 0, 0))
	for id in [1, 4, 5]: _ready_up(id)
	w.sheets[2].merge({"down": true, "hp": 0.0, "revived": 0}, true)
	w.sheets[3].hp = 20.0
	for id in [1, 4, 5]: f.host_press(id)
	await wait(0.4 + FinisherFx.slam_time(3))
	ok(w.sheets[3].shield >= 50.0, "a Guard in it shields the party")
	ok(foe.tied_until > 0.0, "a Puppet ties everybody up")
	ok(not w.sheets[2].down and w.sheets[3].hp <= 30.0, "a Music Maker mends nobody who stands and gets the fallen up")
	ok(PartyFinisher.in_order([[1, "maker"], [2, "someone"], [3, "puppet"], [4, "guard"]]).map(func(one): return one[1]) == ["puppet", "someone", "guard", "maker"], "always the same order, with room for new classes")
	_clear()

# --- Over a real line -------------------------------------------------------------------------------

func _start_guest() -> void:
	_pid = OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "res://dev/ults_check.tscn", "--", "--autopilot=", "--role=guest", "--port=%d" % Net.PORT])

func _guest() -> int:
	for id in w.sheets if w else Net.players:
		if id != 1: return id
	return 0

func _net() -> void:
	_start_guest()
	await until("a guest comes", func(): return Net.players.size() == 2)
	Net.start_mission(0)
	while Net.world == null: await get_tree().process_frame
	w = Net.world
	f = w.finisher
	w.mission._running = false
	await until("both are in the world", func(): return w.sheets.size() == 2 and not Net.comeback.is_loading(_guest()))
	await wait(3.0)
	for id in w.sheets: _ready_up(id)
	await until("the guest sees the button and calls", func(): return not f.call_now.is_empty() and f.call_now.by == _guest(), 15.0)
	f.host_press(1)
	await until("both spend their charge", func(): return w.sheets[1].ult < 1.0 and w.sheets[_guest()].ult < 1.0)
	await until("the guest has seen the giant", func(): return w.sheets[_guest()].level > 0 and _seen.has("giant"))
	await wait(4.5)
	_ready_up(1)
	_ready_up(_guest())
	_seen.clear()
	await wait(0.2)
	f._rest = INF      # so the guest can't open the next one
	f.call_now = {}
	f._rest = 0.0
	f.host_press(1)
	if f.call_now.is_empty(): f.host_press(1)
	ok(not f.call_now.is_empty(), "a call is open")
	OS.kill(_pid)
	f.call_now.until = w.now() + 40.0
	await until("the guest is gone, the call goes on", func(): return w.sheets.size() == 1 and not f.call_now.is_empty(), 25.0)
	_start_guest()
	await until("the guest is back in the middle of it", func(): return w.sheets.size() == 2 and _seen.has("call"), 25.0)
	ok(_guest() != 0 and w.sheets[_guest()].ult == 1.0, "with the charge it had")
	await until("and joins", func(): return w.sheets[1].ult < 1.0, 15.0)

var _seen := {}

@rpc("any_peer", "call_remote", "reliable")
func saw(what: String) -> void: _seen[what] = true

func _be_guest() -> void:
	Profile.account.token = TOKEN
	Net.my_name = "Guest"
	Net.join("127.0.0.1")
	var told := {}
	while true:
		await wait(0.25)
		if not Net.active and Net._join_timer <= 0.0: get_tree().quit()
		if Net.world == null or Net.world.local_player() == null: continue
		var fin: PartyFinisher = Net.world.finisher
		var now := {"call": not fin.call_now.is_empty(), "giant": Net.world.get_children().any(func(n): return n is FinisherFx)}
		for what in now:
			if now[what] and not told.get(what, false): saw.rpc_id(1, what)
			told[what] = now[what]
		if fin.offers():
			var key := InputEventKey.new()
			key.physical_keycode = KEY_F
			key.pressed = true
			Input.parse_input_event(key)
			await wait(0.05)
			key = key.duplicate()
			key.pressed = false
			Input.parse_input_event(key)
