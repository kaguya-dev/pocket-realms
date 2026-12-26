extends "res://dev/net_check.gd"
## Development only: boss films, results stage and photo mode without a window, with two real guests.
## Its scene has the same root name as net_check, whose guests it uses.
##   LIMIT=200 tools/run --headless res://dev/cinema_check.tscn -- --autopilot= --port=42600
##   ... --alone      only what needs no guests, about half a minute

const ANA := TOKEN
const RUI := "ffeeddccbbaa99887766554433221100"

func _init() -> void: case = "cinema"

func at(token: String) -> int: return Net.comeback.peer_with(token)

func bring(token: String) -> int: return start(["--role=guest", "--token=" + token])

func sees(what: String) -> bool: return [ANA, RUI].all(func(t): return views.get(at(t), {}).get(what, false))

func films() -> BossFilms: return Net.world.mission.films

func _cinema() -> void:
	PhotoMode.folder = ProjectSettings.globalize_path("user://photo_check")
	_words()
	await _open()
	await _alone()
	await _every_boss()
	await _photos()
	await _stages()
	await _sheets()
	if not "--alone" in OS.get_cmdline_user_args():
		await _party()

# --- Helpers ---------------------------------------------------------------------------------------

func _mission(boss := "boss") -> void:
	Autopilot.boss_id = boss
	if Net.world:
		Net.return_to_lobby()
		await until("back in the lobby", func(): return Net.world == null and scene() == "Lobby")
		await wait(0.4)
	Net.start_mission(0, "forest")
	await until("a mission starts", func(): return Net.world != null and Net.world.mission._running and Net.world.sheets.size() == Net.players.size(), 30.0)
	await wait(0.4)

## Straight to the door of the boss.
func _enter_arena() -> void:
	var w := Net.world
	var m: Mission = w.mission
	m.state.next = m.plan.arena
	m.state.at = m.plan.arena
	for id in w.sheets:
		w.sheets[id].safe_until = 0.0
		m._pull_in(id)
	# The guests' own PCs report where they stand a moment later.
	await until("everybody is in the arena, and the film begins", func(): return films().holding(), 8.0)

func _boss() -> Enemy: return Net.world.enemies.get(int(Net.world.mission.state.boss))

func _seconds(since: int) -> float: return (Time.get_ticks_msec() - since) / 1000.0

func _press(action: String, on: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	Input.parse_input_event(e)

## Nobody can hurt anybody.
func _peace(when: String) -> void:
	var w := Net.world
	var before: Array = w.sheets.values().map(func(s): return s.hp)
	var boss := _boss()
	var hp: float = boss.hp if boss else 0.0
	for id in w.sheets:
		w.sheets[id].safe_until = 0.0
		w.host_hurt_player(id, 40.0, Vector3.ZERO, 5.0)
		w.host_fell(id)
	if boss:
		boss.set("_safe", false)
		w.host_strike(boss, 500.0, 1, Vector3.ZERO)
		boss.set("_safe", true)
	ok(w.sheets.values().map(func(s): return s.hp) == before and (boss == null or boss.hp == hp), "nobody can be hurt, nor hurt the boss (%s)" % when)

func _strike_down() -> void:
	var boss := _boss()
	for i in 6:
		if not boss.is_dead():
			boss.set("_safe", false)
			Net.world.host_strike(boss, boss.max_hp, 1, Vector3.ZERO)

# --- Alone -------------------------------------------------------------------------------------------

func _words() -> void:
	var pt := TranslationServer.get_translation_object("pt_BR")
	var need: Array = BossFilms.MOODS.values() + PhotoMode.FRAMES + PhotoMode.EXTRA.values().map(func(e): return e[0]) + ["Hold to skip", "Skip", "Keep watching", "Fetch the others", "Vote to skip", "Photo mode", "Take the photo", "Saved in %s"]
	for world in GameData.WORLDS:
		need.append(GameData.enemies()[GameData.world(world).boss].get("text", "?"))
	var missing := need.filter(func(t): return pt.get_message(t) == "")
	ok(missing.is_empty(), "all the words exist in Portuguese: %s" % [missing])

func _alone() -> void:
	Profile.account.scenes = []
	await _mission()
	await until("the display comes back after the globe", func(): return is_equal_approx(Net.world.hud.root.modulate.a, 1.0), 5.0)
	await _enter_arena()
	var began := Time.get_ticks_msec()
	ok(films().is_playing() and Net.world.mission.state.film.full and not Net.world.local_player().controls_enabled, "the first entrance is a full film")
	await until("the boss lands", func(): return _boss() != null and _boss()._clock > 1.7, 6.0)
	_peace("entrance")
	await until("the fight begins", func(): return not films().holding(), 6.0)
	ok(_seconds(began) > 5.0 and _seconds(began) < 6.8 and not _boss()._safe, "after %.1f s, when the boss is ready" % _seconds(began))
	await wait(0.1)
	ok(not films().is_playing() and Net.world.local_player().controls_enabled and get_viewport().get_camera_3d() == Net.world.camera, "with the camera and the controls back")
	Net.world.host_strike(_boss(), 50.0, 1, Vector3.ZERO)
	ok(_boss().hp < _boss().max_hp, "and now it can be hurt")
	_strike_down()
	began = Time.get_ticks_msec()
	await wait(0.4)
	ok(Engine.time_scale < 0.5 and films().is_playing(), "the last hit is in slow motion")
	for i in 5:      # somebody hammers the attack button
		_press("attack", true)
		await wait(0.05)
		_press("attack", false)
		await wait(0.05)
	ok(films().is_playing() and not Net.world.over, "hammering a button skips nothing")
	await wait(1.4)
	ok(is_equal_approx(Engine.time_scale, 1.0), "then time runs again")
	_peace("defeat")
	await until("then come the results", func(): return Net.world.over and Net.world.hud._results != null, 12.0)
	ok(_seconds(began) > 7.5 and _seconds(began) < 10.0 and not Cinema.is_on(), "after the whole film: %.1f s" % _seconds(began))
	await _mission()
	await _enter_arena()
	began = Time.get_ticks_msec()
	ok(not Net.world.mission.state.film.full, "the second time it is short")
	await wait(0.8)
	_press("attack", true)
	await wait(0.8)
	_press("attack", false)
	ok(not films().is_playing() and films().holding(), "holding a button skips it, but the boss still has to land")
	_peace("skipped")
	await until("and then it fights, sooner than usual", func(): return not films().holding() and not _boss()._safe, 4.0)
	ok(_seconds(began) < 3.4, "%.1f s" % _seconds(began))
	_strike_down()
	began = Time.get_ticks_msec()
	await until("a short defeat", func(): return Net.world.over, 8.0)
	ok(_seconds(began) > 2.5 and _seconds(began) < 4.2 and is_equal_approx(Engine.time_scale, 1.0), "takes %.1f s" % _seconds(began))
	Settings._data.scenes = "off"
	await _mission()
	await _enter_arena()
	await until("without films the boss just comes", func(): return _boss() != null, 5.0)
	ok(not Cinema.is_on() and Net.world.local_player().controls_enabled, "and you keep your camera")
	_peace("off")
	await until("and fights", func(): return not films().holding(), 6.0)
	_strike_down()
	await wait(0.5)
	ok(not Cinema.is_on() and is_equal_approx(Engine.time_scale, 1.0), "no slow motion either")
	await until("then the results", func(): return Net.world.over, 9.0)
	Settings._data.scenes = "full"

## Every main boss and every variant gets a film from its data alone.
func _every_boss() -> void:
	await _mission()
	var plan: Dictionary = Net.world.realm.plan.world
	var kept: String = plan.boss
	var bad := []
	for id in GameData.WORLDS:
		for boss in GameData.bosses(id):
			plan.boss = boss
			var shots: Array = films()._entrance({"full": true, "left": 5.6})
			var card: Array = shots[-1].card
			if shots.size() != 3 or card[0] == "" or card[1] == "" or shots.slice(0, 2).any(func(s): return not s.from[0].is_finite() or s.from[0].y < 0.3):
				bad.append(boss)
	plan.boss = kept
	ok(bad.is_empty(), "every boss has an entrance with a name and a line: %s" % [bad])
	for hurt in [[0.1, 1.0, "close"], [1.0, 1.0, "again"], [1.0, 0.0, "clean"]]:
		Net.world.sheets[1].hp = Net.world.sheets[1].stats.max_hp * hurt[0]
		Net.mission.difficulty = 1
		Profile.account.beaten.forest = 1
		ok(films().host_mood(hurt[1]) == hurt[2], "the last line fits the run: %s" % hurt[2])
	Net.mission.difficulty = 0

func _photos() -> void:
	var w := Net.world
	ok(PhotoMode.allowed(w), "alone the photo mode is there")
	Net.players[2] = Net.players[1].duplicate(true)
	ok(not PhotoMode.allowed(w), "but not in the middle of a friend's mission")
	Net.players.erase(2)
	var before: float = w.now()
	w.hud.pause_menu._take_photo()
	var photo: PhotoMode = w.get_children().filter(func(c): return c is PhotoMode)[0]
	await wait(0.4)
	ok(get_tree().paused and w.now() - before < 0.1 and not w.hud.visible, "the game stands still and the display is gone")
	photo._look += Vector3(500, -80, 90)
	photo._away = 1e5
	photo._pitch = -3.0
	await wait(0.1)
	var eye := photo.cam.global_position
	ok(eye.distance_to(photo.middle) < photo.reach + photo.far + 4.0 and eye.y >= photo.middle.y - 0.95, "the camera stays near and above the floor")
	for i in photo._poses.size():
		photo._next_pose(1)
		await get_tree().process_frame
	for i in PhotoMode.MOST + 5:
		photo._sheet.add("star")
	ok(photo._pose == 0 and photo._sheet.stickers.size() == PhotoMode.MOST, "all poses work, stickers have a limit")
	var where := PhotoMode._write(Image.create(8, 8, false, Image.FORMAT_RGB8), "test.png")
	var kept := PhotoMode.folder
	PhotoMode.folder = ""
	ok(PhotoMode.place() == ProjectSettings.globalize_path("user://photos"), "a test never saves into the user's own pictures")
	PhotoMode.folder = kept
	ok(where == PhotoMode.folder and FileAccess.file_exists(where + "/test.png"), "a photo is saved where it says")
	DirAccess.remove_absolute(where + "/test.png")
	DirAccess.remove_absolute(where)
	ok(PhotoMode._write(null, "x.png") == "", "and no photo is no success")
	photo.close()
	await wait(0.2)
	ok(not get_tree().paused and w.hud.visible and get_viewport().get_camera_3d() == w.camera, "afterwards everything goes on")

## One to six players, won and lost.
func _stages() -> void:
	var w := Net.world
	for many in [1, 2, 4, 6]:
		while Net.players.size() < many:
			var info: Dictionary = Net.players[1].duplicate(true)
			info.slot = Net.players.size()
			Net.players[Net.players.size() + 1] = info
		var state := {"awards": {}, "star": many - 1}
		for i in many:
			state.awards[i] = Awards.SPARE.keys()[i]
		for won in [true, false]:
			var stage := ResultsStage.new()
			w.hud.root.add_child(stage)
			stage.open(won, state)
			var plates := stage.make_plates()
			await get_tree().process_frame
			var spots: Array = stage._spots.values()
			var apart := range(spots.size()).all(func(i): return range(i).all(func(j): return spots[i].distance_to(spots[j]) > 1.4))
			ok(spots.size() == many and plates.size() == many and apart and stage._star == many - 1, "%d on stage, %s" % [many, "won" if won else "lost"])
			stage.queue_free()
	for id in Net.players.keys():
		if id != 1:
			Net.players.erase(id)
	var tally := Tally.new()
	tally.add(1, "damage", 900)
	tally.add(2, "damage", 500)
	tally.add(2, "healed", 300)
	tally.add(2, "helped", 2)
	ok(Awards.star(tally, [1, 2]) == 2 and Awards.star(tally, [1]) == 1 and Awards.star(Tally.new(), []) == 0, "helping counts, not only hitting")

## The sheet on a normal, a 4:3 and a phone's screen, with what a good mission brings.
func _sheets() -> void:
	var w := Net.world
	Profile.begin_run()
	for i in 13:
		Profile.collect({"gold": 23, "xp": 14, "items": [Loot.make(GameData.items().keys()[(i * 5) % 19], [3, 2, 1, 0, 0, 1][i % 6], 1 + i % 3)], "consumables": [GameData.BELT[i % 4]]})
	w.mission.state.goals[0].done = true
	Profile.run.gems = 10
	Profile.data.level = Profile.run.level_before + 1      # the longest line of the sheet
	var before := get_tree().root.size
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(2400, 1080), Vector2i(1600, 720)]:
		for large in [false, true]:
			get_tree().root.size = size
			Settings.set_value("ui_size", "large" if large else "normal")
			await get_tree().process_frame
			var sheet := HudResults.new(true, w.hud.stage)
			w.hud.root.add_child(sheet)
			for i in 14:
				await get_tree().process_frame
			sheet.skip()
			await wait(0.8)
			var screen := sheet.get_viewport_rect().size
			var card := sheet._card.get_rect()
			var room: float = sheet._scroll.size.y - sheet._inside.get_combined_minimum_size().y
			ok(card.position.y >= 30.0 and card.end.y <= screen.y + 1.0 and card.end.x <= screen.x and room >= -1.0, "%s%s: the sheet fits without a scroll bar (screen %s, sheet %s, room %d)" % [size, " large" if large else "", screen, card, room])
			sheet.queue_free()
			await get_tree().process_frame
			for plate in w.hud.stage.plates():
				plate.free()
			w.hud.stage._plates.clear()
	get_tree().root.size = before
	Settings.set_value("ui_size", "normal")

# --- With friends ------------------------------------------------------------------------------------

func _party() -> void:
	Net.return_to_lobby()
	await until("the lobby again", func(): return scene() == "Lobby" and Net.world == null)
	Profile.account.scenes = []
	views.clear()
	var ana := bring(ANA)
	bring(RUI)
	await until("two friends join", func(): return at(ANA) and at(RUI) and views.size() == 2, 30.0)
	await _mission()
	await until("all three are there", func(): return sees("awake"), 30.0)
	await _enter_arena()
	await until("everybody sees the film", func(): return Cinema.is_on() and sees("filming"), 2.0)
	_peace("in a party")
	var old := at(ANA)
	crash(ana)
	ana = bring(ANA)
	await until("the fight begins for all together", func(): return not films().holding() and not Cinema.is_on() and not views.get(at(RUI), {}).get("filming", true), 8.0)
	await until("who crashed in the film is back in the fight", func(): return at(ANA) != old and at(ANA) and views.get(at(ANA), {}).get("awake", false), 40.0)
	for id in Net.world.sheets:
		Net.world.sheets[id].safe_until = 1e9
	_strike_down()
	await until("in slow motion", func(): return views[at(RUI)].pace < 0.5, 3.0)
	await until("everybody sees the defeat", func(): return Cinema.is_on() and sees("filming"), 3.0)
	await wait(1.0)
	films().host_skip()
	await until("the host skips, and all see the results", func(): return Net.world.over and sees("results"), 3.0)
	await until("at normal speed", func(): return [ANA, RUI].all(func(t): return is_equal_approx(views[at(t)].pace, 1.0)) and is_equal_approx(Engine.time_scale, 1.0), 2.0)
	ok(not Cinema.is_on() and not views[at(RUI)].filming, "with no film left")
	Net.return_to_lobby()
	await until("and all go home", func(): return [ANA, RUI].all(func(t): return views[at(t)].scene == "Lobby"), 20.0)
