extends Node
## Development only: the small jokes stand where they should, answer to what they ask for, and the album,
## the collector's book, the title code and the new items work. Silent, with throwaway saves.
##   tools/run --headless res://dev/eggs_check.tscn -- --autopilot= --port=44020 --only=places,forest
## Part "party" starts a guest of its own, kills it, and lets it come back in the middle of the mission.

const SEEDS := 60
const PARTS := ["data", "places", "forest", "haunted", "future", "frozen", "desert", "table", "library", "circus", "die", "walk", "emotes", "album", "book", "items", "title", "lobby", "party"]

var failures := 0
var _only := ""
var w: Node
var eggs: Eggs
var me: Player
var told := {}               ## what the guest sees, a few times a second

func ok(good: bool, what: String) -> bool:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1
	return good

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func until(test: Callable, limit := 4.0) -> bool:
	var end := Time.get_ticks_msec() + limit * 1000
	while not test.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	return test.call()

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): _only = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--guest" in OS.get_cmdline_user_args():
		_be_guest()
		return
	for part in PARTS:
		if _only == "" or part in _only.split(","):
			print("--- ", part)
			if part in GameData.WORLDS or part == "table":
				await _world(part)
			else:
				await call("_" + part)
	print("EGGS CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

# --- Without a mission ------------------------------------------------------------------------

func _data() -> void:
	var stickers := Stickers.all()
	for world_id in GameData.eggs().worlds:
		var list: Array = GameData.eggs().worlds[world_id]
		ok(list.size() >= 3 and list[0].needs == "near" and list[2].where == "behind", "%s has one to pass, one for the curious and a hard one" % world_id)
		for egg in list:
			ok(stickers.has(egg.id) and stickers[egg.id].page == world_id, "%s has its sticker" % egg.id)
	for id in stickers:
		ok(StickerDrawings.new().has_method("_draw_" + id) and StickerDrawings.of(id).size() > 3, "%s is drawn" % id)
		ok(GameData.eggs().pages.has(stickers[id].page) and stickers[id].hint != "" and stickers[id].text != "", "%s has a page, words and a hint" % id)
	for egg in GameData.eggs().anywhere:
		ok(stickers.has(egg.id), "%s has its sticker" % egg.id)
	ok("table" in GameData.WORLDS or not "table" in Stickers.pages(), "no page for a world that isn't there")

## Everywhere, on many levels: on the island, clear of everything, the same on every PC.
func _places() -> void:
	for world_id: String in GameData.WORLDS + ["table"]:
		var list_from: String = world_id if world_id in GameData.WORLDS else "forest"
		var missing := 0
		var bad := 0
		var hidden := 0
		var total := 0
		for i in SEEDS:
			var plan := LevelPlan.new(i * 977 + 5, false, list_from, 3 + i % 5, 1.0 + 0.1 * (i % 5))
			var out := Eggs.lay(plan, world_id, i * 977 + 5, true)
			var again := Eggs.lay(LevelPlan.new(i * 977 + 5, false, list_from, 3 + i % 5, 1.0 + 0.1 * (i % 5)), world_id, i * 977 + 5, true)
			missing += 0 if out.size() == GameData.eggs().worlds[world_id].size() + 1 else 1
			bad += 0 if out.map(func(e): return [e.id, e.pos]) == again.map(func(e): return [e.id, e.pos]) else 1
			for egg in out:
				var island: Dictionary = plan.islands[egg.island]
				var at: Vector3 = egg.pos - island.center
				if LevelPlan.depth(island, at) < 0.7 or not LevelPlan.is_clear(island, at, egg.size) or island.kind in ["arena", "rest", "side"]:
					bad += 1
				if egg.where == "behind":
					total += 1
					hidden += 1 if at.distance_to(island.mark) < 5.5 and at.length() > island.mark.length() - 1.5 else 0
		ok(missing == 0, "%s: all of them find a place on %d levels (%d without)" % [world_id, SEEDS, missing])
		ok(bad == 0, "%s: on firm ground, clear and the same everywhere (%d wrong)" % [world_id, bad])
		ok(hidden >= total * 0.9, "%s: the hard one hides behind a landmark (%d of %d)" % [world_id, hidden, total])

# --- On a mission -----------------------------------------------------------------------------

func _begin(world_id: String, wanted := {}) -> void:
	Mission.wanted = {"helper": false, "lock": "", "surprise": "", "eggs": true}.merged(wanted, true)
	Profile.account.stickers = []
	Stickers.news.clear()
	Net.host()
	await until(func(): return _lobby_now() != null and "stage" in _lobby_now(), 20.0)
	await wait(0.6)
	Net.start_mission(0, world_id if world_id in GameData.WORLDS else "forest")
	await until(func(): return Net.world != null and Net.world.local_player() != null, 30.0)
	w = Net.world
	eggs = w.mission.eggs
	me = w.local_player()
	await wait(0.5)

func _end() -> void:
	Mission.wanted = {}
	Net.leave()
	await wait(0.6)

func _number(id: String) -> int:
	for i in eggs.all.size():
		if eggs.all[i].id == id:
			return i
	return -1

func go(pos: Vector3) -> void:
	me.global_position = pos + Vector3.UP * 0.1
	me.velocity = Vector3.ZERO
	w.sheets[1].pos = me.global_position

## A place beside an egg where you can stand, looking at it.
func _beside(i: int, far: float) -> void:
	var island: Dictionary = w.mission.plan.islands[eggs.all[i].island]
	var here: Vector3 = eggs.props[i].global_position
	for k in 24:
		var at := here + LevelPlan.toward(GameCamera.YAW + (k + 1) / 2 * (0.26 if k % 2 else -0.26)) * far
		if LevelPlan.depth(island, at - island.center) > 0.8 and LevelPlan.is_clear(island, at - island.center, 0.45):
			go(at)
			me.visual.rotation.y = atan2(here.x - at.x, here.z - at.z)
			return
	ok(false, "%s can be reached" % eggs.all[i].id)

## All of one world's jokes, each found the way it wants to be.
func _world(world_id: String) -> void:
	await _begin(world_id, {"eggs_of": world_id})
	ok(eggs.all.size() == GameData.eggs().worlds[world_id].size() + 1, "all of them stand there")
	w.mission.state.next = w.mission.plan.arena      # nobody starts a fight
	w.mission.state.closed = []
	w.sheets[1].safe_until = 1e9
	await until(func(): return w.now() > 3.2, 8.0)
	for i in eggs.all.size():
		var egg: Dictionary = eggs.all[i]
		if egg.id == "r_die":
			continue
		ok(not Stickers.has(egg.id) or egg.needs == "near", "%s isn't found from far away" % egg.id)
		_beside(i, minf(egg.reach - 0.35, 1.0) if egg.size == 0.0 else maxf(egg.size + 0.55, egg.reach - 0.6))
		await call("_do_" + egg.needs, i)
		ok(await until(func(): return Stickers.has(egg.id), 5.0), "%s: %s gives the sticker" % [egg.id, egg.needs])
		ok(egg.id in Stickers.news or w.hud.find_children("*", "StickerArt", true, false).size() > 0, "%s: and a small note" % egg.id)
		await wait(0.2)
	await wait(1.2)      # every little scene plays to its end
	var late: Eggs = Eggs.new()      # somebody who comes later sees the same
	late.mission = w.mission
	late.world = w
	w.add_child(late)
	late.show_state()
	ok(range(late.all.size()).all(func(i): return late.props[i].done == eggs.is_done(i)), "whoever comes later sees what was found")
	late.queue_free()
	_end()
	await wait(0.6)

func _do_near(_i: int) -> void: await wait(0.4)

func _do_touch(i: int) -> void:
	if eggs.all[i].kind == "box":
		var from := eggs.props[i].global_position
		var island: Dictionary = w.mission.plan.islands[eggs.all[i].island]
		for k in 24:      # some way off, with nothing in between, and looking the other way
			var way := GameCamera.YAW + k * TAU / 24.0
			if range(2, 7).all(func(m): return LevelPlan.depth(island, from + LevelPlan.toward(way) * m - island.center) > 1.2 and LevelPlan.is_clear(island, from + LevelPlan.toward(way) * m - island.center, 0.8)):
				go(from + LevelPlan.toward(way) * 6.0)
				w.sheets[1].yaw = way
				me.visual.rotation.y = way
				break
		ok(await until(func(): return eggs.props[i].global_position.distance_to(from) > 1.0, 6.0), "the box walks while nobody looks")
		await wait(1.0)
		go(eggs.props[i].global_position + Vector3(0.6, 0, 0.6))
	elif eggs.all[i].kind == "biter":
		ok(await until(func(): return w.enemies.values().any(func(e): return e.kind == "mimic"), 3.0), "the chest wakes up")
		var foe: Enemy = w.enemies.values().filter(func(e): return e.kind == "mimic")[0]
		ok(await until(func(): return foe.state == Enemy.State.WINDUP, 8.0), "and wants to bite")
		await wait(1.0)
		ok(not Stickers.has(eggs.all[i].id), "it has to be beaten first")
		foe._host_die()
	elif eggs.all[i].kind == "stage":
		ok(await until(func(): return Sound.tune() == "orla", 2.0), "her song begins")
		w.mission.state.fight = 1
		ok(await until(func(): return Sound.tune() != "orla", 2.0), "and stops when a fight begins")
		w.mission.state.fight = -1

func _do_wait(_i: int) -> void: await wait(3.5)

func _do_hit(i: int) -> void:
	for k in int(eggs.all[i].many):
		ok(not Stickers.has(eggs.all[i].id), "%d hits are not enough" % k)
		w.host_attack(1, 0, me.global_position, me.visual.rotation.y)
		await wait(0.75)

func _do_roll(i: int) -> void:
	for k in int(eggs.all[i].many):
		ok(not Stickers.has(eggs.all[i].id), "%d rolls are not enough" % k)
		w.sheets[1].state = Player.State.DODGE
		await get_tree().physics_frame
		await get_tree().physics_frame
		await wait(0.1)
		w.sheets[1].state = Player.State.IDLE
		await wait(0.15)

func _do_emote(i: int) -> void:
	Net.submit_emote.rpc_id(1, Emotes.ids().find("wave"))
	await wait(0.8)
	ok(not Stickers.has(eggs.all[i].id), "another emote does nothing")
	Net.submit_emote.rpc_id(1, Emotes.ids().find(eggs.all[i].emote))
	await wait(0.3)

func _die() -> void:
	for number: int in [1, 13, 20]:
		await _begin("forest", {"die": number})
		w.mission.state.next = w.mission.plan.arena
		w.mission.state.closed = []
		await wait(0.3)
		var before: Dictionary = Profile.run.duplicate(true)
		_beside(_number("r_die"), 1.45)
		ok(await until(func(): return Stickers.has("r_die"), 6.0), "the die rolls a %d" % number)
		await wait(0.3)
		var more: int = Profile.run.items.size() - before.items.size()
		ok(more == (1 if number == 20 else 0) and Profile.run.gold > before.gold, "and gives %d items and %d coins" % [more, Profile.run.gold - before.gold])
		if number == 20 and more:
			ok(Profile.run.items[-1].rarity >= 2, "a twenty is gilded at least")
		await wait(2.0)
		_end()
		await wait(0.6)

func _walk() -> void:
	await _begin("forest")
	var here := me.global_position
	me.visual.waddle = 1.0
	eggs.bang(here + me.visual.global_basis.z * 4.0)
	ok(not Stickers.has("r_walk"), "whoever looks gets nothing")
	me.visual.waddle = 0.0
	eggs.bang(here - me.visual.global_basis.z * 4.0)
	ok(not Stickers.has("r_walk"), "nor whoever stands about")
	me.visual.waddle = 1.0
	eggs.bang(here - me.visual.global_basis.z * 4.0)
	ok(Stickers.has("r_walk") and me.visual.has_meta("shades"), "walking away from a bang gives dark glasses")
	await wait(4.2)
	ok(not me.visual.has_meta("shades"), "for a moment")
	_end()
	await wait(0.6)

func _emotes() -> void:
	ok(range(12).all(func(i): return Emotes.ids()[i] in ["dance", "wave", "cheer", "clap", "flex", "laugh", "cry", "angry", "sleep", "power", "ribbons", "toast"]), "twelve emotes")
	await _begin("forest")
	for pair in [["power", "r_power"], ["ribbons", "r_ribbon"]]:
		me.visual.show_emote(pair[0])
		await wait(1.5)
		me.visual.stop_emote()
		await wait(0.8)
		ok(not Stickers.has(pair[1]) and me.visual.emote == null, "%s only counts to the end" % pair[0])
		me.visual.show_emote(pair[0])
		await wait(Emotes.KINDS[pair[0]][1] + 0.6)
		ok(Stickers.has(pair[1]), "%s to the end gives the sticker" % pair[0])
	me.visual.show_emote("toast")
	await wait(1.0)
	ok(not Stickers.has("r_toast"), "standing about with a toast is only breakfast")
	Input.action_press("move_up")
	Input.action_press("move_right")
	await wait(1.0)
	ok(me.visual.emote != null, "it stays in the mouth while you run")
	Input.action_release("move_up")
	Input.action_release("move_right")
	Input.action_press("move_left")
	Input.action_press("move_down")
	await wait(1.7)
	Input.action_release("move_left")
	Input.action_release("move_down")
	ok(Stickers.has("r_toast"), "running with it gives the sticker")
	me.visual.once("Cheer", 0.5)
	await wait(1.0)
	ok(me.visual.find_children("emote_*", "", true, false).is_empty() and me.visual.emote == null, "and it is gone when you do something else")
	_end()
	await wait(0.6)

func _lobby_now() -> Node: return get_tree().current_scene

func _open_lobby() -> void:
	Profile.account.stickers = []
	Stickers.news.clear()
	Net.host()
	await until(func(): return _lobby_now() != null and "stage" in _lobby_now(), 20.0)
	await wait(1.2)

func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame

func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame

func _album() -> void:
	await _open_lobby()
	var gems: int = Profile.account.gems
	for id in ["f_poster", "f_box"]:
		ok(Profile.find_sticker(id) and not Profile.find_sticker(id), "%s is found once" % id)
		ok(Stickers.gives_hints("forest") == (id == "f_box"), "hints come after two of three")
	var album := LobbyAlbum.new()
	_lobby_now().popup(album)
	await wait(0.3)
	ok(album._sheet.find_children("*", "StickerArt", true, false).size() == 3, "a page shows three stickers")
	ok(album._sheet.find_children("*", "StickerArt", true, false).filter(func(a): return a.shown).size() == 2, "and one of them only as a shape")
	album._tell("f_spoon")
	ok(album._said.text == Stickers.all().f_spoon.hint, "with a hint")
	album.show_page("haunted")
	album._tell("h_tv")
	ok(album._said.text != Stickers.all().h_tv.hint, "but not on an empty page")
	ok(not Stickers.claim("forest"), "no gems for half a page")
	Profile.find_sticker("f_spoon")
	album.show_page("forest")
	ok(Stickers.can_claim("forest"), "a full page pays")
	var pay: Array = album._sheet.find_children("*", "Button", true, false).filter(func(b): return b.text != "")
	pay[0].pressed.emit()
	ok(Profile.account.gems == gems + Stickers.reward("forest"), "its gems arrive")
	ok(not Stickers.claim("forest") and Profile.account.gems == gems + Stickers.reward("forest"), "and only once")
	var page := album._page
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	ok(album._page != page, "the shoulder buttons turn the pages")
	for i in 2:      # the lobby swallows the very first B of a session, in its other boxes too
		if is_instance_valid(album):
			await _pad(JOY_BUTTON_B)
			await wait(0.2)
	ok(not is_instance_valid(album), "and B closes it")
	_end()
	await wait(0.6)

func _book() -> void:
	var kinds := []
	for page: String in GameData.WORLDS + ["others"]:
		kinds += LobbyBook.on_page(page)
	var foes := GameData.enemies().keys().filter(func(k): return k != "snatchet_duel" and not GameData.enemies()[k].has("hidden"))      # he has one page for both, and who counts has none
	ok(foes.all(func(k): return k in kinds and GameData.book().foes.get(k, "") != ""), "everybody has a page and words")
	ok(kinds.size() == foes.size(), "and only once")
	Profile.account.met = {}
	await _begin("forest")
	var foe: Enemy = w.spawn_enemy("minion", me.global_position + Vector3(3, 0.2, 0))
	ok(LobbyBook.knows("minion") and Profile.account.met.minion == 0, "seeing one is enough for a page")
	var stamp := FileAccess.get_modified_time(Profile._path) if Profile._path != "" else 0
	w.host_strike(foe, 5.0, 1, Vector3.ZERO)
	ok(Profile.account.met.minion == 0, "a hit counts nothing")
	w.host_strike(foe, 9999.0, 1, Vector3.ZERO)
	ok(Profile.account.met.minion == 1, "beating it counts one")
	ok(Profile._path == "" or FileAccess.get_modified_time(Profile._path) == stamp, "without writing the save")
	Profile.collect({"gold": 0, "xp": 0, "items": [Loot.make("trusty_towel", 1, 3)], "consumables": []})
	ok(Profile.account.met.trusty_towel == 1, "things count when they arrive")
	ok(await until(func(): return Stickers.has("r_towel"), 2.0), "and the towel has its sticker")
	_end()
	await wait(0.8)
	Profile.data.bag.append(Loot.make("tin_sword", 0, 1))
	await _open_lobby()
	var book := LobbyBook.new()
	_lobby_now().popup(book)
	await wait(0.3)
	ok(LobbyBook.knows("tin_sword"), "what you already had is in it")
	for page: String in GameData.WORLDS + ["others", "things"]:
		book.show_page(page)
		for id in LobbyBook.on_page(page):
			Profile.met(id, 0)
			book._show(id, page == "things")
		await wait(0.1)
	ok(book._name.text != "Not met yet" and book._text.text != "", "every page opens and every toy can be shown")
	book.close()
	await wait(0.2)
	_end()
	await wait(0.6)

func _items() -> void:
	for id in ["market_leek", "trusty_towel"]:
		ok(GameData.items().has(id) and HudPathArt.new().has_method("_draw_" + id), "%s exists and has a drawing" % id)
	for rarity in 4:
		var plan := LookPlan.weapon({"id": "market_leek", "rarity": rarity})
		ok(plan.right.all(LookParts.has) and plan.right.size() == rarity + 1, "a leek of rarity %d has its parts" % rarity)
	ok(LookParts.has("charm_trusty_towel"), "the towel can hang from a belt")
	ok(range(400).any(func(_i): return Loot.item(5).id == "market_leek") and range(400).any(func(_i): return Loot.item(5).id == "trusty_towel"), "both drop")
	for item in [Loot.make("market_leek", 3, 5), Loot.make("trusty_towel", 2, 5)]:
		Profile.data.bag.append(item)
		Profile.build().equip[GameData.items()[item.id].slot] = item.uid
	Profile.account.stickers = []
	Stickers.note_things()
	ok(Stickers.has("r_leek") and Stickers.has("r_towel"), "what you own has its sticker")
	var shown := CharacterVisual.new()
	add_child(shown)
	shown.setup_hero(Loadout.clean(Profile.loadout()))
	ok(shown._held.size() == 1, "a toy holds the leek")
	shown.queue_free()

func _title() -> void:
	if not Profile.has_character():
		Profile.data = Profile.fresh("guard")
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await until(func(): return get_tree().current_scene != null and get_tree().current_scene.find_children("*", "TitleCode", true, false).size() == 1, 20.0)
	await wait(1.0)
	var code: TitleCode = get_tree().current_scene.find_children("*", "TitleCode", true, false)[0]
	for way in ["keys", "pad", "circles", "wrong"]:
		Profile.account.stickers = []
		match way:
			"keys", "wrong":
				for i in 8:
					await _key([KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_UP][i % 4 if way == "keys" else (i * 3) % 4])
			"pad":
				for i in 8:
					await _pad([JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP][i % 4])
			"circles":
				code._from = Vector2(400, 300)
				for i in 60:
					code.draw_to(Vector2(400, 380) + Vector2.from_angle(-PI / 2 + i * TAU / 28.0) * 80.0)
		ok((Profile.has_character() and Stickers.has("r_title")) == (way != "wrong"), "%s: %s" % [way, "the title winds up" if way != "wrong" else "nothing happens"])
	get_tree().current_scene.queue_free()
	get_tree().current_scene = null
	await wait(0.5)

func _lobby() -> void:
	await _open_lobby()
	var keep: LobbyKeepsakes = _lobby_now().find_children("*", "LobbyKeepsakes", true, false)[0]
	ok(keep._press.size() == 2 and keep._press.values().all(func(b): return b.visible), "cat and duck can be pressed")
	keep._cat.push()
	ok(await until(func(): return Stickers.has("r_cat"), 6.0), "the cat pushes something down, and whoever watches gets the sticker")
	Profile.data.level = 9
	Profile.data.talents = {}
	keep._press[keep._duck].pressed.emit()
	ok(Stickers.has("r_duck"), "the duck listens")
	ok(keep._duck.advice().size() == 2 and keep._duck.advice()[1] == Profile.talent_points_free(), "and has seen the free points: %s" % [keep._duck.advice()])
	_lobby_now().open_page("gear")
	await wait(0.3)
	ok(keep._press.values().all(func(b): return not b.visible) and not keep._signs.visible, "other pages have the room for themselves")
	_end()
	await wait(0.6)

# --- With a guest -----------------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable")
func _hear(seen: Dictionary) -> void: told = seen

@rpc("authority", "call_remote", "reliable")
func _stand(at: Vector3) -> void:
	me.global_position = at
	me.velocity = Vector3.ZERO

func _be_guest() -> void:
	Mission.wanted = {"helper": false, "lock": "", "surprise": "", "eggs": true}
	Profile.account.stickers = []
	Net.my_name = "Bo"
	Profile.account.token = "00112233445566778899aabbccddee01"
	Net.join("127.0.0.1")
	while true:
		await wait(0.25)
		if not Net.active and Net._join_timer <= 0.0:
			get_tree().quit()
			return
		w = Net.world
		me = w.local_player() if w else null
		if me:
			eggs = w.mission.eggs
			w.mission.state.next = w.mission.plan.arena
			w.mission.state.closed = []
			_hear.rpc_id(1, {"stickers": Profile.account.stickers, "met": Profile.account.met, "ids": eggs.all.map(func(e): return [e.id, e.pos]),
				"done": w.mission.state.eggs.done, "at": eggs.props.map(func(p): return p.position), "singing": eggs.props.any(func(p): return p.egg.kind == "stage" and p.singing())})

func _guest() -> int:
	told = {}
	return OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"),
		"res://dev/eggs_check.tscn", "--", "--autopilot=", "--port=%d" % Net.PORT, "--guest"])

func _party() -> void:
	Mission.wanted = {"helper": false, "lock": "", "surprise": "", "eggs": true}
	Profile.account.stickers = []
	Net.host()
	await until(func(): return _lobby_now() != null and "stage" in _lobby_now(), 20.0)
	await wait(0.6)
	var pid := _guest()
	ok(await until(func(): return Net.players.size() == 2, 30.0), "a guest comes in")
	await wait(1.0)
	Net.start_mission(0, "future")
	await until(func(): return Net.world != null and Net.world.local_player() != null, 30.0)
	w = Net.world
	eggs = w.mission.eggs
	me = w.local_player()
	w.mission.state.next = w.mission.plan.arena
	w.mission.state.closed = []
	ok(await until(func(): return not told.is_empty(), 20.0), "and is on the mission")
	ok(told.ids == eggs.all.map(func(e): return [e.id, e.pos]), "everything stands in the same places for both")
	await wait(3.0)
	var orla := _number("n_orla")
	var screen := _number("n_screen")
	var guest: int = Net.players.keys().filter(func(id): return id != 1)[0]
	_stand.rpc_id(guest, eggs.props[orla].global_position + LevelPlan.toward(GameCamera.YAW) * (eggs.all[orla].reach - 0.4) + Vector3.UP * 0.1)
	ok(await until(func(): return told.singing, 6.0) and eggs.props[orla].singing(), "a guest steps up and Orla sings for both")
	ok(await until(func(): return "n_orla" in told.stickers, 3.0), "the guest gets the sticker")
	ok(not Stickers.has("n_orla") and Sound.tune() != "orla", "the host is too far away for both sticker and song")
	_beside(orla, eggs.all[orla].reach + 0.5)
	ok(await until(func(): return Stickers.has("n_orla") and Sound.tune() == "orla", 4.0), "but gets both by walking up later")
	_beside(screen, 1.6)
	_stand.rpc_id(guest, me.global_position + LevelPlan.toward(GameCamera.YAW) * 1.0)
	await wait(0.6)
	for i in int(eggs.all[screen].many):
		eggs._hit.clear()
		eggs.host_hit(eggs.props[screen].global_position, 1.0, 1)
		await wait(0.2)
	ok(await until(func(): return screen in told.done and "n_screen" in told.stickers, 4.0) and Stickers.has("n_screen"), "one hits, everybody near finds it")
	w.spawn_enemy("f_bot", me.global_position + Vector3(4, 0.2, 0))
	ok(await until(func(): return told.met.has("f_bot"), 4.0), "the guest's book gets a page as well")
	OS.kill(pid)
	await until(func(): return w.players.size() == 1, 40.0)
	pid = _guest()
	ok(await until(func(): return not told.is_empty(), 40.0), "the guest comes back in the middle of it")
	ok(orla in told.done and screen in told.done, "and sees what was found")
	OS.kill(pid)
	_end()
	await wait(0.6)
