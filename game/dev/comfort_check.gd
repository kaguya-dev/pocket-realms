extends "res://dev/net_check.gd"
## Development only: the small comforts of 0.8.0. More builds, "is it better for me?", starting all over, the frame limit,
## pointing at a foe, the crown of a forgotten ultimate, and going on from the results, with a friend in a process of its own.
##   LIMIT=300 tools/run --headless res://dev/comfort_check.tscn -- --autopilot= --port=55000 [--parts=pages,saves,party]

const FILE := "user://comfort_check.json"

var parts := ["pages", "saves", "party"]

func _init() -> void: case = "comfort"

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--parts="): parts = Array(arg.get_slice("=", 1).split(","))
	super()

func start(extra: Array) -> int:
	var args := ["--headless", "--audio-driver", "Dummy", "--log-file", ProjectSettings.globalize_path("res://").path_join("../lab-out/friend.log"), "--path", ProjectSettings.globalize_path("res://"), "res://dev/comfort_check.tscn", "--", "--autopilot=", "--port=%d" % Net.PORT]
	var pid := OS.create_process(OS.get_executable_path(), args + extra)
	_pids.append(pid)
	return pid

func _my_view() -> Dictionary:
	var out := {"scene": scene(), "awake": false, "results": false, "world": ""}      # little, so nothing gets lost on the way
	if Net.world and Net.world.local_player():
		out.awake = Net.world.local_player().controls_enabled
		out.results = Net.world.hud._results != null
	if Net.world and Net.world.hud and Net.world.hud._pointers:
		out.marks = Net.world.hud._pointers._marks.duplicate(true)
		out.boss = Net.mission.boss
		out.ids = Net.world.enemies.values().map(func(e): return [e.id, e.state])
	return out

@rpc("authority", "call_remote", "reliable")
func order(what: String, data: Array) -> void:
	match what:
		"mark": Net.submit_mark.rpc_id(1, data[0], data[1])
		"vote": Net.world.hud._results._first.pressed.emit()
		_: super(what, data)

## The friend, not a bot.
func other() -> int: return Bots.people().filter(func(id): return id != 1).front()

func _exit_tree() -> void:
	if role == "guest": print("[guest] gone: ", Net.last_message)

func _comfort() -> void:
	_pace()
	if "saves" in parts: _saves()
	if "pages" in parts: await _pages()
	if "party" in parts: await _with_friend()

func _pace() -> void:
	ok(Settings.pace(60, true, 60) == 0 and Settings.pace(60, true, 59) == 0 and Settings.pace(60, true, 61) == 0, "60 on a screen of 60 is left to V-Sync")
	ok(Settings.pace(30, true, 60) == 30 and Settings.pace(60, true, 120) == 60 and Settings.pace(60, true, 0) == 60, "30, and 60 on a faster screen, are held")
	ok(Settings.pace(0, true, 120) == 0 and Settings.pace(0, false, 144) == 144 and Settings.pace(-1, false, 60) == 0, "off is off")

# --- Starting all over -------------------------------------------------------------------------------

func _clean() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("comfort_check"):
			DirAccess.remove_absolute("user://" + file)

func _saves() -> void:
	print("--- saves")
	_clean()
	Profile._path = FILE
	Profile._load()
	Profile.create_character(0, "archer", "Rosa", {})
	Profile.data.level = 17
	Profile.data.gold = 4321
	Profile.account.gems = 77
	Profile.account.bosses = ["f_boss"]
	Profile.save(true)
	var before := JSON.stringify(Profile._read(FILE).characters)
	ok(Profile.old_saves().is_empty() and StartOver.lines(func(_b): pass).size() == 1, "nothing to bring back yet")
	var sign := StartOver.new()
	add_child(sign)
	ok(sign._go.disabled and not sign.typed(), "without the word nothing happens")
	sign._start()
	ok(Profile.data.gold == 4321, "not even by force")
	sign.box.text = " fresh "
	sign.box.text_changed.emit(sign.box.text)
	ok(sign.typed() and not sign._go.disabled, "the word opens the button")
	sign.free()
	ok(Profile.start_over(), "it starts all over")
	Profile._load()
	ok(not Profile.has_character() and Profile.account.gems == 0 and Profile.account.bosses.is_empty(), "and everything is empty, after a restart, too")
	DirAccess.remove_absolute(FILE)
	Profile._load()
	ok(not Profile.has_character(), "the backup doesn't bring it back by accident")
	var old := Profile.old_saves()
	ok(old.size() == 1 and old[0].toys == [["Rosa", "archer", 17]], "the copy says who is in it: %s" % str(old))
	Profile.create_character(0, "guard", "Tim", {})
	ok(old.size() == 1 and Profile.undo_start_over(old[0].path), "the old save comes back")
	Profile._load()
	ok(Profile.data.name == "Rosa" and Profile.data.gold == 4321 and Profile.account.gems == 77 and JSON.stringify(Profile._read(FILE).characters) == before, "just as it was")
	ok(Profile.old_saves().size() == 2 and Profile.old_saves().any(func(s): return s.toys[0][0] == "Tim"), "and what was played since is kept, too")
	ok(not Profile.undo_start_over("user://comfort_check.nothing.json") and Profile.data.name == "Rosa", "a missing copy changes nothing")
	Profile.data.gold = 100000
	while Profile.buy_build(): pass
	Profile.rename_build("Só de Chefe")
	Profile.save(true)
	Profile._load()
	ok(Profile.data.builds.size() == 6 and Profile.data.build == 5 and Profile.build().name == "Só de Chefe", "six builds and their names are saved")
	Profile.data.builds.resize(1)
	Profile.data.builds[0].name = 7
	Profile.save(true)
	Profile._load()
	ok(Profile.data.builds.size() == 3 and Profile.data.build == 2 and Profile.data.builds[0].name == "Build 1" and Profile.data.builds[2].name == "Build 3", "a save with too few gets them back")
	_clean()
	Profile._path = ""
	Profile._load()

# --- Pages ------------------------------------------------------------------------------------------------

func _pages() -> void:
	print("--- pages")
	BuildPeek.dress("guard", 12)
	await _open()
	var lobby: Node = get_tree().current_scene
	Profile.data.gold = 100
	lobby.open_page("build")
	await wait(0.4)
	var page: LobbyBuild = lobby._pages.build
	page._flip.pressed.emit()
	ok(page._builds[0].button.visible and not page._builds[1].button.visible, "after three builds the next one is for sale")
	page._press_card(3)
	await wait(0.3)
	ok(lobby._popup is LobbyBuild.OneMore and lobby._popup.bar.get_child_count() == 1, "without the coins there is nothing to press")
	lobby._popup.close()
	Profile.data.gold = 50000
	var price := Profile.build_price()
	page._press_card(3)
	await wait(0.3)
	lobby._popup.bar.get_child(-1).pressed.emit()
	await wait(0.3)
	ok(Profile.data.builds.size() == 4 and Profile.data.build == 3 and Profile.data.gold == 50000 - price and lobby._popup is LobbyBuild.Rename, "it is bought once, in use, and gets a name")
	ok(Profile.build_price() > price and Profile.build().firm.is_empty() and Profile.build().talents == Profile.data.builds[0].talents, "the next one costs more; points came along and are free")
	lobby._popup.box.text = "  Boss killer  "
	lobby._popup._save()
	lobby._popup.close()
	await wait(0.2)
	ok(page._builds[0].name.text == "Boss killer" and page.first_focus() == page._builds[0].button, "the card has the name")
	Profile.data.builds[3].equip.charm = ""
	ok(not Profile.data.builds[0].equip.get("charm", "") == "" or Profile.data.builds[0].equip != Profile.data.builds[3].equip, "a copy, not the same one")
	Profile.use_build(1)
	await wait(0.2)
	ok(page._half == 0 and page._builds[1].button.visible, "the one in use is in sight")
	await _answers(lobby)
	Profile.use_build(0)
	Net.leave()
	await until("back in the menu", func(): return scene() == "Menu" and not Net.active)

func _thing(id: String, rarity: int, level: int) -> Dictionary:
	var item := Loot.make(id, rarity, level)
	item.affixes = []
	Profile.data.bag.append(item)
	return item

func _answers(lobby: Node) -> void:
	Profile.use_build(0)
	Profile.data.bag = []
	var sword := _thing("tin_sword", 1, 12)
	var vest := _thing("felt_vest", 1, 12)
	var better := _thing("felt_vest", 3, 12)
	var worse := _thing("felt_vest", 0, 1)
	var far := _thing("felt_vest", 3, 30)
	var spare := _thing("tin_sword", 0, 3)
	for b in Profile.data.builds: b.equip = {"weapon": sword.uid, "armor": vest.uid, "hat": "", "charm": ""}
	Profile.data.gold = 5000
	Profile.save()
	ok(ForMe.of(better).kind == "better" and ForMe.of(better).numbers and ForMe.of(better).numbers[0][2], "a masterwork is better: " + ForMe.line(better))
	ok(ForMe.of(worse).kind == "worse" and not ForMe.of(worse).numbers[0][2], "an old one is worse: " + ForMe.line(worse))
	ok(ForMe.of(far).kind == "locked" and ForMe.of(vest).kind == "worn", "too high and worn say so: " + ForMe.line(far))
	var wrong := []
	for id in GameData.items():
		for level in [8, 12, 14]:
			for rarity in 4:
				var item := Loot.make(id, rarity, level)
				var answer := ForMe.of(item)
				if (answer.kind == "better") != Profile.better(item) or (answer.kind == "later") != Profile.later(item) or answer.numbers.size() > 2 or answer.kind == "better" and not (answer.numbers and answer.numbers[0][2]):
					wrong.append([id, level, rarity, answer])
	ok(wrong.is_empty(), "the answer is the same as the arrow in the bag, and its first number agrees %s" % str(wrong.slice(0, 3)))
	lobby.open_page("gear")
	await wait(0.5)
	var gear: LobbyGear = lobby._pages.gear
	gear.pick(sword.uid)
	ok(gear._equip.visible and not gear._equip.disabled, "the weapon in the hand has a button, too")
	gear._equip.pressed.emit()
	ok(gear._why.visible and gear._why.text != "" and Profile.equipped("weapon").uid == sword.uid, "which says why it stays")
	gear.pick(spare.uid)
	gear._sell.pressed.emit()
	ok(Profile.find(spare.uid).is_empty() and Profile._is_free(Profile.find(gear._picked)), "after a sale the next thing can go, too")
	for i in 2: _thing("bear_hood", 0, 5)
	for i in 2: _thing("chef_hat", 0, 5)
	gear.show_corner("bench")
	gear.bench.pick("bear_hood:0")
	gear.bench._go.pressed.emit()
	await wait(0.2)
	ok(gear.bench._go.visible and not gear.bench._go.disabled, "the button stays under the pointer while the hammer knocks")
	gear.bench._go.pressed.emit()
	await wait(0.5)
	ok(not gear.bench._busy and gear.bench._made.get("id") == "bear_hood", "and pressing it again hurries the hammer")
	await wait(0.5)
	gear.bench._go.pressed.emit()
	ok(gear.bench._picked != "", "then it brings the next pair: " + gear.bench._picked)
	var coins: int = Profile.data.gold
	lobby.open_page("shop")
	await wait(0.6)
	var shop: LobbyShop = lobby._pages.shop
	Profile.data.consumables.candy = int(GameData.consumables().candy.stack)
	shop.pick("candy")
	shop._buy.pressed.emit()
	ok(not shop._buy.disabled and shop._why.visible and Profile.data.gold == coins and shop._bubble.visible, "\"Full\" says why: " + shop._why.text)

# --- With a friend and two bots --------------------------------------------------------------------

func _with_friend() -> void:
	print("--- party")
	Settings._data.scenes = "off"
	await _open()
	for cls in ["guard", "archer"]: Bots.add({"class": cls, "level": 1})
	view = {}
	start(["--role=guest"])
	await until("a friend arrives", func(): return Bots.people().size() == 2 and view.get("scene") == "Lobby", 150.0)
	get_tree().current_scene.start()
	await until("a mission", func(): return Net.world != null and Net.world.mission._running and view.get("awake", false), 150.0)
	await wait(1.0)
	for id in Net.world.sheets: Net.world.sheets[id].safe_until = 1e9
	var m: Mission = Net.world.mission
	both_go()
	await until("a fight", func(): return m.state.fight != -1, 30.0)
	await until("with foes", func(): return Net.world.living_enemies() > 1, 20.0)
	await _marks()
	await _crown()
	await _finger()
	await _go_on()

func _marks() -> void:
	var w := Net.world
	for f: Enemy in w.enemies.values():
		f.max_hp = 1e6
		f.hp = 1e6
	var foe: Enemy = w.enemies.values().filter(func(e): return not e.is_dead()).back()
	tell("mark", [foe.global_position, foe.id])
	var pointers: HudPointers = w.hud._pointers
	await until("a friend's mark is seen by the host", func(): return pointers._marks.get(other(), {}).get("foe") == foe.id, 3.0)
	await until("and by the friend", func(): return view.get("marks", {}).get(other(), {}).get("foe") == foe.id, 3.0)
	if failures: print("friend sees ", view.get("marks"), " foes ", view.get("ids"), ", heard ", Time.get_ticks_msec() - heard, " ms ago, wanted ", other(), " on ", foe.id, " dead ", foe.is_dead())
	ok(w.crew.brains.values().all(func(b): return b.order == "attack" and b.order_foe == foe.id), "the bots heard it")
	await until("and go for it", func(): return w.crew.brains.values().any(func(b): return b.foe == foe), 4.0)
	await wait(0.6)
	tell("mark", [Vector3(9999, 0, 0), 0])
	tell("mark", [Vector3(NAN, 0, 0), 0])
	await wait(0.5)
	ok(pointers._marks.get(other(), {}).get("foe", foe.id) == foe.id, "nonsense is not shown")
	pointers._marks.clear()
	var me: Player = w.local_player()
	Input.parse_input_event(_press("mark", true))
	Input.parse_input_event(_press("mark", false))
	await until("the key marks something, for the friend, too", func(): return pointers._marks.has(1) and view.get("marks", {}).has(1), 3.0)
	await until("it goes away by itself", func(): return pointers._marks.is_empty(), HudPointers.MARK_STAYS + 8.0)
	ok(me != null and pointers._drawn in [true, false], "and nothing broke")

func _press(action: String, on: bool) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	return e

func _crown() -> void:
	var w := Net.world
	var me: Player = w.local_player()
	var foe: Enemy = w.enemies.values().filter(func(e): return not e.is_dead()).front()
	var near := func(): me_go(foe.global_position + Vector3(1.5, 0.2, 0))
	near.call()
	w.sheets[1].ult = 0.0
	await until("the ultimate is empty", func(): return me.ult < 1.0, 3.0)
	await wait(0.5)
	ok(w.hud._pointers._crown == 0.0, "no crown without an ultimate")
	w.sheets[1].ult = 1.0
	await until("the ultimate is full", func(): return me.ult >= 1.0, 3.0)
	await wait(1.0)
	ok(w.hud._pointers._crown == 0.0, "it isn't shown at once")
	var end := Time.get_ticks_msec() + 9000
	while w.hud._pointers._crown < 1.0 and Time.get_ticks_msec() < end:
		near.call()
		await wait(0.2)
	ok(w.hud._pointers._crown >= 1.0, "after a while of fighting the crown is over the toy")
	w.sheets[1].ult = 0.0
	await until("and gone when it is used", func(): return w.hud._pointers._crown == 0.0, 3.0)

func _touch_at(at: Vector2, on: bool, moved := false) -> void:
	var e: InputEvent = InputEventScreenDrag.new() if moved else InputEventScreenTouch.new()
	e.index = 0
	e.position = at * Handheld.units(get_window())
	if not moved:
		e.pressed = on
	Input.parse_input_event(e)

func _finger() -> void:
	var w := Net.world
	_touch_at(Vector2(640, 300), true)
	_touch_at(Vector2(640, 300), false)
	await until("fingers take over", func(): return w.hud._touch != null, 3.0)
	await wait(0.3)
	var touch: TouchControls = w.hud._touch
	var from := touch.spot("emote")
	_touch_at(from, true)
	await wait(0.1)
	_touch_at(from, false)
	await wait(0.4)
	ok(w.hud.emotes.open, "a tap on the face opens the emotes")
	w.hud.emotes.close()
	w.hud._pointers._marks.clear()
	await wait(0.3)
	var foe: Enemy = w.enemies.values().filter(func(e): return not e.is_dead() and w.hud._pointers._on_screen(w.hud._pointers._spot(e.global_position))).front()
	if ok(foe != null, "a foe is in the picture"):
		_touch_at(from, true)
		await wait(0.1)
		for i in 5:
			_touch_at(from.lerp(w.hud._pointers._spot(foe.global_position + Vector3.UP * 0.5) + Vector2(0, 46), (i + 1) / 5.0), true, true)
			await wait(0.05)
		_touch_at(w.hud._pointers._spot(foe.global_position + Vector3.UP * 0.5) + Vector2(0, 46), true, true)
		await get_tree().process_frame
		_touch_at(w.hud._pointers._spot(foe.global_position + Vector3.UP * 0.5) + Vector2(0, 46), false)
		await until("the face dragged onto a foe marks it", func(): return w.hud._pointers._marks.get(1, {}).get("foe", 0) != 0, 3.0)
		ok(not w.hud.emotes.open, "without opening the emotes")
	w.hud._pointers._marks.clear()
	await wait(0.6)
	_touch_at(from, true)
	await wait(0.1)
	_touch_at(from + Vector2(90, -90), true, true)
	await wait(0.1)
	_touch_at(from, true, true)
	await wait(0.1)
	_touch_at(from, false)
	await wait(0.5)
	ok(not w.hud._pointers._marks.has(1) and not w.hud.emotes.open, "dragged back, it is called off")

func _results_open() -> bool: return Net.world != null and Net.world.hud._results != null and Net.world.hud._results._buttons_row != null and view.get("results", false)

func _next_button() -> Button: return Net.world.hud._results._buttons_row.get_child(-1)

func _go_on() -> void:
	var first: String = Net.mission.boss if Net.mission.boss != "" else Net.world.realm.plan.world.boss
	Net.finish_mission(true)
	await until("the results, for both", _results_open, 90.0)
	await wait(1.0)
	var on := _next_button()
	ok(on.text in ["Next boss", "Next world"], "after a win: " + on.text)
	on.pressed.emit()
	await wait(0.5)
	ok(Net.world != null and not NextMission.wish.is_empty(), "the host alone doesn't drag the friend along")
	on.pressed.emit()
	ok(NextMission.wish.is_empty(), "a second press takes it back")
	on.pressed.emit()
	tell("vote")
	await until("both want to go on: the lobby", func(): return scene() == "Lobby" and Net.phase == "lobby", 20.0)
	await until("with the sign that counts down", func(): return get_tree().current_scene._popup is NextMission, 5.0)
	ok(NextMission.wish.is_empty(), "and the wish is used up")
	await until("the next mission begins by itself", func(): return Net.phase == "mission" and Net.world != null and Net.world.mission._running, NextMission.WAIT + 40.0)
	await until("for the friend, too", func(): return view.get("awake", false), 30.0)
	var second: String = Net.mission.boss if Net.mission.boss != "" else Net.world.realm.plan.world.boss
	ok(first != second, "against another boss: %s, then %s" % [first, second])
	Net.finish_mission(false)
	await until("the results of a defeat", _results_open, 90.0)
	await wait(1.0)
	ok(_next_button().text == "Once more", "after a defeat: " + _next_button().text)
	_next_button().pressed.emit()
	tell("vote")
	await until("back again", func(): return scene() == "Lobby" and get_tree().current_scene._popup is NextMission, 25.0)
	ok(get_tree().current_scene.boss == second or Profile.progress.next_boss(get_tree().current_scene.world_id) == second, "the same boss waits")
	get_tree().current_scene._popup.bar.get_child(0).pressed.emit()
	await wait(NextMission.WAIT + 1.5)
	ok(Net.phase == "lobby" and get_tree().current_scene._popup == null, "\"Stay here\" stops it")
	get_tree().current_scene.start()
	await until("a third mission", func(): return Net.world != null and Net.world.mission._running and view.get("awake", false), 150.0)
	Net.finish_mission(false)
	await until("its results", _results_open, 90.0)
	await wait(1.0)
	Net.world.hud._results._first.pressed.emit()
	tell("vote")
	await until("the ordinary way back", func(): return scene() == "Lobby", 25.0)
	await wait(1.0)
	ok(get_tree().current_scene._popup is not NextMission, "asks for nothing")
