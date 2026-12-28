extends "res://dev/missions_check.gd"
## Development only: the script, who sees which scene and when, Snatchet's tricks and the duel. One PC, no window.
##   LIMIT=290 tools/run --headless res://dev/story_check.tscn -- --autopilot= --port=43100
## Friends, and somebody who comes back, are in story_party_check.

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("guard")
	Profile.data.level = 10
	_script()
	_progress()
	_places()
	Net.host()
	await wait(0.5)
	await _quiet()
	Story.forced = true
	await _scenes()
	await _order("full")
	await _order("short")
	await _order("off")
	await _cut_short()
	await _chest_caught()
	await _chest_away()
	await _bridge()
	await _taunt()
	await _duel()
	await _lobby()
	print("STORY CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func film() -> Cinema: return Cinema.running if Cinema.is_on() else null

## As if the host had held the button.
func skip() -> void:
	if film().skip_asked.is_valid():
		film().skip_asked.call()
	else:
		film().finish(true)

func forget(pages := []) -> void: Profile.account.scenes = pages.duplicate()

# --- The data ---------------------------------------------------------------------------------------------

func _script() -> void:
	var pt: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pt/story.json"))
	pt.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/pt/libextra.json")))
	pt.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/pt/bosses08.json")))
	pt.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/pt/prologue08.json")))
	pt.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/pt/circus08.json")))
	var good := true
	var shop := StoryShop.new("opening")
	for page in Story.pages():
		var seconds := 0.0
		for how in ["full", "short"]:
			ok(not Story.lines(page, how).is_empty(), "%s has lines when %s" % [page, how])
		var film_: StoryFilm = null if page in ["opening", "cliffhanger"] else StoryFilm.new(page, page.get_slice("_", 1), Vector3.ZERO, [], 5)
		for line in Story.lines(page):
			var act: String = line[2].trim_prefix("*")
			var stage: Node = shop if film_ == null else film_
			good = good and stage.has_method("_act_" + act) and stage.VIEWS.has(act) and (line[1] == "" or pt.has(line[1])) and line[1].length() < 75
			seconds += Story.seconds(line[1])
		good = good and pt.has(Story.page(page).title)
		if film_:
			seconds = film_._shots("full").reduce(func(sum, one): return sum + one.time, 0.0)
			ok(seconds <= 15.5, "%s takes %.1f s" % [page, seconds])
			film_._rival.free()
			film_.free()
		else:
			ok(seconds > 22.0 and seconds < 41.0, "%s takes %.1f s" % [page, seconds])
	shop._thief.free()
	shop.tic.free()
	shop.free()
	var evening := true
	var set_ := PrologueSet.new()
	for page: String in PrologueSet.pages():
		var long := 0.0
		for line in PrologueSet.lines(page, "full"):
			var act: String = line[2].trim_prefix("*")
			evening = evening and set_.has_method("_act_" + act) and (PrologueSet.SHOTS.has(act) or StoryShop.VIEWS.has(act)) and (line[1] == "" or pt.has(line[1]) and line[1].length() < 75)
			long += Story.seconds(line[1]) if line[1] != "" else 2.6
		ok(long < StoryScenes.SLOW - 3.0 and not PrologueSet.lines(page, "short").is_empty(), "the picture %s of the prologue takes %.1f s" % [page, long])
	for step: String in Story.data().prologue.say:
		evening = evening and pt.has(Story.data().prologue.say[step][1]) and PrologueSign.ASKS.has(step) and step in Prologue.STEPS
	set_._thief.free()
	set_.tic.free()
	set_.free()
	ok(evening and Story.data().prologue.say.size() == PrologueSign.ASKS.size(), "and so has everything in the prologue")
	ok(range(1, 6).all(func(n): return pt.has(Story.data().count[n][1]) and StoryFilm.VIEWS.has(Story.data().count[n][2])), "he counts in Portuguese, too")
	ok(good, "every line has its picture, its Portuguese, and is short")
	ok(Story.key_worlds().size() == StoryProps.PIECES.size(), "as many worlds with a piece as pieces")
	ok(Story.data().count.size() == Story.key_worlds().size() + 1, "and as many ways to count them")

## In every world there is room for his crank, and for a scene, wherever chance puts trees and rocks.
func _places() -> void:
	var cranks := 0
	var stages := 0
	var all := 0
	for world_id in GameData.WORLDS:
		for the_seed in 12:
			var plan := LevelPlan.new(the_seed * 77, false, world_id, 3 + the_seed % 5, 1.0 + 0.1 * (the_seed % 5))
			for i in plan.gates.size():
				if plan.gates[i].onward and plan.gates[i].island in range(1, plan.fights):
					all += 1
					cranks += 1 if Rival.crank_spot(plan, i) != Vector3.INF else 0
			var last: Dictionary = plan.islands[plan.fights]
			stages += 1 if StoryScenes.stage_of(last) != last.center or LevelPlan.is_clear(last, Vector3.ZERO, 1.6) else 0
	ok(cranks == all, "the crank fits beside %d of %d gates" % [cranks, all])
	ok(stages == GameData.WORLDS.size() * 12, "and the duel has a stage in %d of %d missions" % [stages, GameData.WORLDS.size() * 12])

func _progress() -> void:
	ok(not Story.is_told() and Story.mode() == "off" and not Story.opening_due(), "a save that is thrown away hears no stories")
	Story.forced = true
	forget()
	var toys: Array = Profile.account.characters.duplicate()
	Profile.account.characters.fill(null)
	ok(Story.prologue_due() and not Story.opening_due() and not Story.prologue_offer_due(), "a new account starts with the prologue")
	Settings._data.scenes = "off"
	ok(not Story.prologue_due() and not Story.prologue_offer_due(), "but not with scenes off")
	Settings._data.scenes = "full"
	Profile.account.characters[0] = Profile.data      # level 10
	ok(Story.opening_due() and not Story.prologue_due() and Story.prologue_offer_due() and not Story.cliffhanger_due() and Story.pieces() == 0, "an old one is only offered it")
	Profile.account.characters = toys
	forget(["opening"] + Story.key_worlds().slice(0, 3).map(func(id): return "after_" + id))
	ok(Story.pieces() == 3 and Story.duel_due() and not Story.opening_due(), "with three pieces he wants his duel")
	forget(Story.key_worlds().map(func(id): return "after_" + id))
	ok(Story.cliffhanger_due(), "five pieces, and it goes on")
	Profile.saw_scene("cliffhanger")
	ok(not Story.cliffhanger_due(), "once")
	var more := {}
	for kind in ["hello", "asleep", "wake"]:
		more[kind] = Story.tic_lines(kind).size()
	forget()
	ok(more.values().all(func(n): return n > 0) and Story.tic_lines("hello").is_empty(), "Tic has more to say the more you know: %s" % more)
	Story.forced = false

# --- Missions -----------------------------------------------------------------------------------------------

func _quiet() -> void:
	await _start(0, {})
	ok(m.rival.trick == "", "other tests meet no thief")
	await to_arena()
	await until("and get their boss at once", func(): return m.state.boss != -1, 4.0)
	ok(m.scenes.on == "", "without a scene")

func to_arena() -> void:
	m.state.next = m.plan.arena
	m.state.closed = []
	safe()
	go(m.plan.islands[m.plan.arena].center + Vector3(0, 0, 2))
	await until("the arena shuts", func(): return m.state.fight == m.plan.arena)

func _scenes() -> void:
	forget(["opening"])
	Profile.account.beaten = {"forest": 4}
	for boss in Progress.rungs("forest"): Profile.account.medals[boss] = 4
	await _again(0, {"rival": "none"})
	ok(Net.mission.boss == "boss", "who hasn't seen the story meets the great boss, even after four wins")
	await to_arena()
	await until("the scene before the boss", func(): return film() != null and m.scenes.on == "before_forest", 4.0)
	ok(m.state.boss == -1 and not me().controls_enabled, "he waits, and so do you")
	var s: Dictionary = w.sheets[1]
	s.safe_until = 0.0
	var before: float = s.hp + s.own
	w.host_hurt_player(1, 20.0)
	w.host_fell(1)
	ok(s.hp + s.own == before, "nobody can be hurt meanwhile")
	await wait(StoryScenes.HOLD + 0.6)
	skip()
	await until("skipped: the boss comes", func(): return m.state.boss != -1 and m.scenes.on == "", 6.0)
	await until("and you can move again", func(): return me().controls_enabled and film() == null and not m.films.holding(), 8.0)
	ok(Story.seen("before_forest") and not Story.seen("after_forest"), "it is in the book now")
	safe()
	await wait(4.0)
	w.enemies[m.state.boss]._host_die()
	await until("the scene after him", func(): return film() != null and m.scenes.on == "after_forest", 16.0)
	ok(not w.enemies[m.state.boss].visible, "he has left the stage")
	ok(not w.over, "the results wait")
	skip()
	await until("then the results", func(): return w.over, 4.0)
	ok(Story.has_piece("forest") and Story.pieces() == 1, "one piece")
	ok(not Story.needs_main_boss("forest") and Story.needs_main_boss("haunted"), "now any boss may come here")
	await _again(0, {"rival": "none"})
	Net.mission.boss = "boss"
	await to_arena()
	await until("the second time he comes at once", func(): return m.state.boss != -1, 4.0)
	ok(m.scenes.on == "", "without a scene")
	Settings._data.scenes = "off"
	forget(["opening"])
	await _again(0, {"rival": "none"})
	await to_arena()
	await until("with scenes off, too", func(): return m.state.boss != -1, 4.0)
	ok(film() == null and Story.seen("before_forest"), "but the book has it")
	Settings._data.scenes = "full"

## Nothing is skipped: every part comes once, in its order, and nobody is hurt before the fight or after it.
func _order(how: String) -> void:
	Settings._data.scenes = how
	forget(["opening"])
	await _again(0, {"rival": "none"})
	var seen := []
	var watch := func():
		var now: String = "results" if w.over else m.scenes.on if m.scenes.on != "" else m.state.film.kind if m.films.holding() and not m.state.film.over else "fight" if m.state.boss != -1 and not m.films.holding() else ""
		if now != "" and (seen.is_empty() or seen[-1] != now):
			seen.append(now)
	get_tree().process_frame.connect(watch)
	await to_arena()
	await until("%s: the fight begins" % how, func(): return seen.has("fight"), 30.0)
	ok(film() == null and me().controls_enabled, "with your hands free")
	w.enemies[m.state.boss]._host_die()
	var s: Dictionary = w.sheets[1]
	s.safe_until = 0.0
	var before: float = s.hp
	var end := Time.get_ticks_msec() + 45000
	while Time.get_ticks_msec() < end:
		w.host_hurt_player(1, 5.0)
		await wait(0.2)
		if seen.has("results"):
			break
	get_tree().process_frame.disconnect(watch)
	ok(s.hp >= before, "nobody is hurt after it")
	var wanted := ["entrance", "fight", "defeat", "results"] if how == "off" else ["before_forest", "entrance", "fight", "defeat", "after_forest", "results"]
	ok(seen == wanted, "%s: %s" % [how, " > ".join(seen)])
	ok(Story.has_piece("forest"), "and the piece is yours")
	await wait(0.6)
	ok(film() == null and is_equal_approx(Engine.time_scale, 1.0), "nothing goes on behind the results")
	Settings._data.scenes = "full"

## Everybody goes home in the middle of a scene.
func _cut_short() -> void:
	forget(["opening"])
	await _again(0, {"rival": "none"})
	await to_arena()
	await until("a scene again", func(): return m.scenes.on != "" and film() != null, 4.0)
	Net.return_to_lobby()
	await until("gone in the middle of it", func(): return Net.world == null and Net.phase == "lobby" and film() == null, 8.0)
	await wait(1.0)
	ok(Net.world == null and Net.phase == "lobby", "and no boss follows")

# --- Snatchet --------------------------------------------------------------------------------------------------

func open_chest() -> Array:
	for i in m.plan.chests.size():
		if m.plan.chests[i].island == 2 and not m.plan.chests[i].grand:
			return [i]
	return []

func _with(trick: String) -> void:
	await _again(0, {"rival": trick, "rival_at": 1, "lock": "chest"})
	await beat(1)

func _chest_caught() -> void:
	await _with("chest")
	await until("he runs in with something", func(): return is_instance_valid(m.rival.foe) or m.rival._actor != null, 5.0)
	if open_chest().is_empty():
		ok(m.rival._actor != null, "no chest on the next island: he only talks")
		return
	var i: int = open_chest()[0]
	ok(m.rival.has_taken(i) and not m._chests[i].visible, "the chest of the next island is gone")
	var gold: int = Profile.run.gold
	var things: int = w.tally.of(1, "chests")
	w.host_strike(m.rival.foe, 9999.0, 1, Vector3.ZERO)
	await until("caught: the loot is yours", func(): return Profile.run.gold > gold and w.tally.of(1, "chests") == things + 1, 5.0)
	ok(m.state.next == 2 and m.state.fight == -1 and m.state.closed.all(func(g): return m.plan.gates[g].island != 1), "nothing waits for him")

func _chest_away() -> void:
	await _with("chest")
	await until("again", func(): return is_instance_valid(m.rival.foe) or m.rival._actor != null, 5.0)
	if m.rival.foe == null:
		return
	m.rival.foe._left = 0.05
	await until("he gets away", func(): return m.state.rival.left != null, 4.0)
	await wait(1.0)
	ok(not is_instance_valid(m.rival.foe), "out of the globe")
	ok(m.plan.inside(m.plan.rest, m.state.rival.left, 0.5), "his loot waits at the rest stop")
	var gold: int = Profile.run.gold
	m.state.next = m.plan.arena
	go(m.state.rival.left)
	await until("with coins in it", func(): return m.state.rival.opened and Profile.run.gold > gold, 5.0)

func _bridge() -> void:
	await _with("bridge")
	await until("he cuts the bridge, or can't", func(): return m.state.rival.gate >= 0 or m.rival._actor != null, 5.0)
	if m.state.rival.gate < 0:
		ok(false, "the crank found a place")
		return
	var gate: int = m.state.rival.gate
	ok(gate in m.state.closed and m.plan.gates[gate].to == 2, "its gate is shut, so nobody can fall")
	await wait(2.6)
	ok(absf(m.rival._hang - Rival.DROP) < 0.05, "it hangs down")
	ok(m.plan.inside(1, m.state.rival.crank, 1.0), "the crank stands on this side")
	var home: Transform3D = m.rival._bridge_home
	go(m.state.rival.crank + Vector3(1.0, 0, 0))
	await until("standing by the crank mends it", func(): return m.state.rival.gate < 0, Rival.WIND + 1.5)
	ok(not gate in m.state.closed and m.state.goal == m._goal(2), "and the way is open")
	await wait(0.6)
	ok(m.rival._bridge.transform.is_equal_approx(home), "exactly where it was")
	await _with("bridge")
	await until("cut again", func(): return m.state.rival.gate >= 0, 5.0)
	m.host_skip_room()
	ok(m.state.rival.gate < 0, "a spring over the gap mends it, too")

func _taunt() -> void:
	await _with("taunt")
	await until("sometimes he only talks", func(): return is_instance_valid(m.rival._actor), 5.0)
	await wait(5.0)
	ok(not is_instance_valid(m.rival._actor), "and goes")

func _duel() -> void:
	forget(["opening"] + Story.key_worlds().slice(0, 3).map(func(id): return "after_" + id))
	await _again(0, {"lock": "chest"})
	ok(m.rival.trick == "duel", "three pieces: he is waiting")
	m.state.next = m.plan.fights
	m.state.closed = []
	safe()
	go(m.plan.islands[m.plan.fights].center)
	await until("the last fight", func(): return m.state.fight == m.plan.fights)
	var end := Time.get_ticks_msec() + 30000
	while film() == null and Time.get_ticks_msec() < end:
		clear()
		await wait(0.1)
	ok(m.scenes.on == "duel" and m.state.fight == m.plan.fights, "after the last wave the room stays shut")
	await wait(0.6)
	skip()
	await until("he fights", func(): return m.state.rival.duel != -1, 3.0)
	var foe: Enemy = m.rival.foe
	await wait(1.6)
	ok(not foe._safe, "and can be hit")
	safe()
	foe.host_damage(foe.max_hp * 0.4, Vector3.ZERO)
	ok(foe.phase == 1 and foe._hidden and foe.hp == foe.max_hp * 0.66, "at two thirds he hides under a cup")
	ok(not foe.host_damage(50.0, Vector3.ZERO) and foe.hp == foe.max_hp * 0.66, "where nothing hurts him")
	await until("the cups stand", func(): return foe._choosing, 8.0)
	m._smash_near(foe._spots[foe._right], 1.0, 1)
	await until("knocking on the right one finds him", func(): return not foe._hidden and foe.state == Enemy.State.STAGGER, 2.0)
	ok(foe.global_position.distance_to(foe._spots[foe._right]) < 1.0, "right there")
	foe.host_damage(foe.max_hp * 0.4, Vector3.ZERO)
	await until("a second time", func(): return foe._choosing, 9.0)
	m._smash_near(foe._spots[(foe._right + 1) % 3], 1.0, 1)
	await until("the wrong one lets him out angry", func(): return not foe._hidden and foe.state == Enemy.State.WINDUP, 2.0)
	foe.host_damage(9999.0, Vector3.ZERO)
	await until("beaten: he has something to say", func(): return m.scenes.on == "duel_after" and film() != null, 6.0)
	ok(m.state.rival.duel == -1, "his health is off the screen")
	skip()
	await until("the way to the rest stop is open", func(): return m.state.fight == -1 and m.state.next == m.plan.rest, 3.0)
	ok(Story.seen("duel_after") and not Story.duel_due(), "one duel is enough")

# --- Outside -----------------------------------------------------------------------------------------------------

func _lobby() -> void:
	forget(["opening"] + Story.key_worlds().map(func(id): return "after_" + id))
	Net.return_to_lobby()
	await until("back in the lobby", func(): return get_tree().current_scene != null and get_tree().current_scene.get("stage") != null)
	var lobby: Node = get_tree().current_scene
	var popup_first := func(): if lobby._popup: lobby._popup.close()
	await wait(0.5)
	popup_first.call()
	await until("the key is whole: the last scene", func(): return film() != null and not lobby.stage.visible, 6.0)
	skip()
	await until("and the lobby is back", func(): return lobby.stage.visible and lobby._main.visible and Story.seen("cliffhanger"), 3.0)
	lobby.popup(StoryBook.new(lobby))
	await wait(0.3)
	ok(lobby._popup is StoryBook, "the book opens")
	lobby._popup.close()
	lobby.watch("after_haunted")
	await until("and shows a scene again", func(): return film() != null, 3.0)
	await wait(0.5)
	skip()
	await until("then comes back", func(): return lobby._popup is StoryBook and lobby.stage.visible, 3.0)
