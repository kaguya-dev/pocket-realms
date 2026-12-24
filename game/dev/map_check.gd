extends "res://dev/net_check.gd"
## Development only: the map in the lobby. First alone, then with friends in real processes, one of whom
## joins while it is open. Its scene has the same root name as net_check, whose guests it extends.
##   LIMIT=150 tools/run --headless res://dev/map_check.tscn -- --autopilot= --port=42700 [--alone]

const ANA := "0123456789abcdef0123456789abcdea"
const RUI := "0123456789abcdef0123456789abcdeb"
const FILE := "user://map_check.json"

func _init() -> void: case = "map"

func start(extra: Array) -> int:
	var args := ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "res://dev/map_check.tscn", "--", "--autopilot=", "--port=%d" % Net.PORT]
	var pid := OS.create_process(OS.get_executable_path(), args + extra)
	_pids.append(pid)
	return pid

func lobby() -> Node: return get_tree().current_scene
func map() -> WorldMap: return lobby().map
func roads() -> MapRoads: return map().roads
func bring(token: String) -> int: return start(["--role=guest", "--token=" + token])
func at(token: String) -> int: return Net.comeback.peer_with(token)
func seen(token: String) -> Dictionary: return views.get(at(token), {})

func _my_view() -> Dictionary:
	var out := super()
	if out.scene == "Lobby":
		var here := map()
		out.map = here.is_open
		if here.is_open:
			out.stand = here.party.front().distance_to(roads().stops[lobby().world_id].at) < 0.5
			out.signs = here._signs.keys().filter(func(id): return here._signs[id]._lock.visible)
			out.pins = here.get_children().filter(func(c): return str(c.name).begins_with("Point")).map(func(c): return str(c.name))
	return out

func order(what: String, data: Array) -> void:
	match what:
		"point": map().press(data[0])
		"steer": await _press(data[0])
		"gear": lobby().open_page(data[0])
		"back": lobby()._back()
		_: await super(what, data)

func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func _press(code: Key) -> void:
	_key(code, true)
	await wait(0.12)
	_key(code, false)
	await wait(0.12)

func _map() -> void:
	Net.host()
	await until("the lobby", func(): return scene() == "Lobby" and lobby().page == "play" and map().is_built, 20.0)
	_plan()
	await _alone()
	await _locks()
	if not "--alone" in OS.get_cmdline_user_args():
		await _friends()
	await _start()
	Profile._path = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))

func _plan() -> void:
	var plan := MapRoads.new()
	ok(plan.stops.keys() == Array(GameData.WORLDS), "every world has a place on the map")
	ok(GameData.WORLDS.all(func(w): return not plan.path("forest", w, false).is_empty()), "and a road to it")
	var more: Array = Array(GameData.WORLDS) + ["somewhere"]
	var other := MapRoads.new(more)
	ok(other.stops.has("somewhere") and not other.path("forest", "somewhere", false).is_empty(), "so has one that map.json doesn't know")
	var apart := INF
	for a in plan.stops:
		for b in plan.stops:
			if a != b:
				apart = minf(apart, plan.stops[a].at.distance_to(plan.stops[b].at))
	ok(apart > 6.5, "none too close to another (%.1f m)" % apart)
	# Also those of worlds that are still to come.
	var land := MapLand.new(plan)
	var props: Array = GameData.map().between.duplicate()
	for id in GameData.map().stops:
		props += GameData.map().stops[id].props
	var bad := props.filter(func(prop):
		var kit := LevelKit.new()
		if land.has_method("_" + prop[0]):
			land._put(kit, prop, Vector3.ZERO, RandomNumberGenerator.new())
		return kit._verts.is_empty())
	ok(bad.is_empty(), "every thing on the table can be made (%d) %s" % [props.size(), bad])
	land.free()
	plan.open = Array(GameData.WORLDS)
	ok(plan.toward("forest", Vector2.RIGHT) == "haunted" and plan.toward("haunted", Vector2.LEFT) == "forest", "right and left go along the road")
	ok(plan.toward("future", Vector2.UP) == "frozen" and plan.toward("future", Vector2.DOWN) == "desert", "a fork goes up and down")
	ok(plan.toward("forest", Vector2.LEFT) == "", "and nothing lies where nothing is")
	for w in GameData.WORLDS:
		for next in plan.next_to(w):
			var to: Vector3 = plan.stops[next].at - plan.stops[w].at
			ok(plan.toward(w, Vector2(to.x, to.z)) == next, "%s leads to %s" % [w, next])

func _alone() -> void:
	var here := map()
	lobby()._pages.play.map_button().pressed.emit()
	await wait(0.3)
	ok(here.is_open and here.party.front().distance_to(roads().stops[lobby().world_id].at) < 0.4, "the map opens where the party was last")
	ok(get_viewport().gui_get_focus_owner() == lobby()._pages.play._big, "and Enter would start")
	ok(lobby().stage.toy(0).get_parent() == here.party.toy_at(0), "your own toy stands on it")
	var from: String = lobby().world_id
	await _press(KEY_RIGHT)
	ok(from == "forest" and lobby().world_id == "haunted" and Net.mission.world == "haunted", "a key goes one stop further")
	ok(get_viewport().gui_get_focus_owner() == lobby()._pages.play._big, "and leaves the start button alone")
	ok(here.party.is_walking(), "the toy walks")
	await until("and arrives", func(): return not here.party.is_walking(), 4.0)
	await wait(0.4)
	ok(here.party.front().distance_to(roads().stops.haunted.at) < 0.4, "at the globe")
	await _press(KEY_D)
	await wait(0.15)
	await _press(KEY_A)
	ok(lobby().world_id == "haunted" and here.party.is_walking(), "it can turn round halfway")
	await until("and comes back", func(): return not here.party.is_walking(), 4.0)
	ok(here.party.front().distance_to(roads().stops.haunted.at) < 0.4, "to where it was")
	here.press("table")
	var began := Time.get_ticks_msec()
	ok(lobby().world_id == "table", "a press on a globe goes all the way")
	await wait(0.1)
	ok(here.party.is_walking(), "on foot")
	await until("without a long wait", func(): return not here.party.is_walking(), 4.0)
	ok(Time.get_ticks_msec() - began < 2600, "(%d ms)" % (Time.get_ticks_msec() - began))
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = -1.0
	Input.parse_input_event(stick)
	await wait(0.15)
	stick = stick.duplicate()
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	ok(lobby().world_id in ["frozen", "desert"], "a stick steers, too (%s)" % lobby().world_id)
	var hard: int = lobby().difficulty
	await _press(KEY_F)
	ok(lobby().difficulty == (hard + 1) % 5, "a key changes how hard it is")
	lobby()._pages.play._rule.pressed.emit()
	await wait(0.3)
	var stay: String = lobby().world_id
	await _press(KEY_LEFT)
	ok(lobby()._popup != null and lobby().world_id == stay, "nobody walks behind a popup")
	lobby()._popup.close()
	await wait(0.3)
	lobby()._back()
	await wait(0.2)
	ok(not here.is_open and lobby()._popup == null and lobby().stage.toy(0).get_parent() == lobby().stage._stands[0], "back leads to the bench, and the toy is there again")
	ok(is_equal_approx(lobby().stage.toy(0).position.y, LobbyStage.STAND) and lobby().stage.toy(0).scale.is_equal_approx(Vector3.ONE), "in its usual size")
	lobby().open_map()
	lobby().open_page("gear")
	await wait(0.2)
	ok(not here.is_open and lobby().page == "gear", "another page closes the map")
	lobby().open_page("play")
	lobby().choose_world("forest")

func _locks() -> void:
	Profile._path = FILE
	Profile.account.beaten = {}
	Profile.account.secrets = []
	Profile.account.scenes = []
	var here := map()
	lobby().open_map()
	await wait(0.2)
	ok(here._stops.keys().filter(func(id): return here._stops[id].is_covered()) == ["frozen", "desert", "table"].filter(func(w): return w in GameData.WORLDS) + here._stops.keys().filter(func(w): return not w in ["forest", "haunted", "future", "frozen", "desert", "table"] and not Net.may_enter(w)), "locked globes wait under a cloth")
	ok(here._signs.frozen._why.text != "" and not here._signs.forest._lock.visible, "and say why: %s" % here._signs.frozen._why.text)
	here.press("future")
	await wait(0.1)
	here.step(Vector2.UP)
	ok(lobby().world_id == "future" and lobby()._popup == null, "steering at one only makes it shrug")
	here.press("frozen")
	await wait(0.2)
	ok(lobby().world_id == "future" and lobby()._popup != null, "a press tells what is missing")
	lobby()._popup.close()
	await wait(0.2)
	lobby().choose_world("table")
	ok(lobby().world_id == "future", "no way round it")
	lobby().close_map()
	Profile.account.beaten = {"forest": 1, "haunted": 2, "future": 1}
	lobby().open_map()
	ok(here.is_showing() and here._stops.frozen.is_covered(), "a world that opens gets a small scene")
	await until("the road rolls out and the cloth is gone", func(): return not here.is_showing(), 6.0)
	ok(not here._stops.frozen.is_covered() and here._ways.all(func(w): return w.part() == (1.0 if roads().is_road_open(w.road) else 0.0)), "and everything lies as it should")
	lobby().close_map()
	lobby().open_map()
	ok(not here.is_showing(), "only once")
	lobby().close_map()
	Profile.account.secrets = ["forest", "haunted", "future"]
	lobby().open_map()
	await wait(0.7)
	ok(here.is_showing(), "the next one")
	await _press(KEY_SPACE)
	ok(not here.is_showing() and not here._stops.desert.is_covered() and Net.phase == "lobby", "can be skipped, and the key does nothing else")
	lobby().close_map()

func _friends() -> void:
	var ana := bring(ANA)
	await until("a friend joins", func(): return at(ANA) and seen(ANA).get("scene") == "Lobby", 30.0)
	lobby().open_map()
	await until("the friend sees the map with the host", func(): return seen(ANA).get("map", false), 6.0)
	ok("table" in seen(ANA).get("signs", []) and not "frozen" in seen(ANA).signs, "with the host's locks, not their own")
	map().press("forest")
	await until("and the walk", func(): return seen(ANA).world == "forest" and seen(ANA).get("stand", false) and not map().party.is_walking(), 6.0)
	order.rpc_id(at(ANA), "steer", [KEY_RIGHT])
	order.rpc_id(at(ANA), "point", ["future"])
	await until("a friend can point", func(): return map().get_children().any(func(c): return c.name == "Point1") and "Point1" in seen(ANA).get("pins", []), 4.0)
	await wait(0.5)
	ok(lobby().world_id == "forest", "but not steer")
	bring(RUI)
	map().press("haunted")
	await until("somebody joins while it is open", func(): return at(RUI) and seen(RUI).get("map", false), 30.0)
	await until("and stands where the party is", func(): return seen(RUI).get("world") == "haunted" and seen(RUI).get("stand", false), 4.0)
	ok(map().party._walkers.size() == 3, "three toys on the map")
	order.rpc_id(at(RUI), "back", [])
	await until("a friend may go back to the bench", func(): return not seen(RUI).get("map", true), 4.0)
	ok(seen(ANA).get("map", false) and map().is_open, "alone")
	order.rpc_id(at(ANA), "gear", ["gear"])
	await until("or look at their gear", func(): return not seen(ANA).get("map", true), 4.0)
	order.rpc_id(at(ANA), "gear", ["play"])
	await until("and find the map again", func(): return seen(ANA).get("map", false), 4.0)
	crash(ana)
	await until("somebody vanishes", func(): return map().party._walkers.size() == 2, 25.0)
	lobby().close_map()
	lobby().open_map()
	await until("the map calls everybody again", func(): return seen(RUI).get("map", false), 4.0)

func _start() -> void:
	if not map().is_open:
		lobby().open_map()
	map().press("future")
	await wait(0.1)
	lobby()._pages.play._big.pressed.emit()
	if Net.players.size() > 1:
		await wait(0.2)
		ok(Net.phase == "lobby", "the button warns when friends aren't ready")
		lobby()._pages.play._big.pressed.emit()
	await until("the mission starts from the map, even while they walk", func(): return Net.phase == "mission" and Net.world != null and Net.world.realm.world_id == "future", 20.0)
	Net.return_to_lobby()
	await until("and home again", func(): return scene() == "Lobby" and Net.world == null and map().is_built, 20.0)
	lobby().open_map()
	ok(map().is_open and map()._at == "future", "the map remembers")
	await wait(0.3)
