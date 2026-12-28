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
		out.rides = Net.party_ride()
		if here.is_open:
			out.stand = here.party.is_at(lobby().world_id)
			out.signs = here._signs.keys().filter(func(id): return here._signs[id]._lock.visible)
			out.rides = here.party.ride.kind
			out.wide = here.eye.wide
			out.pins = here.get_children().filter(func(c): return str(c.name).begins_with("Point")).map(func(c): return str(c.name))
	return out

func order(what: String, data: Array) -> void:
	match what:
		"point": map().press(data[0])
		"steer": await _press(data[0])
		"zoom": map().eye.zoom(data[0])
		"unknown_ride": MapRide._data = {"": {}, "wagon": {"seats": [], "parts": [{"piece": "nobody_made_this", "at": [0, 0, 0]}]}}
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
	await _looking()
	await _folding()
	await _lanterns()
	await _rides()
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
	ok(apart > 8.4, "none too close to another (%.1f m)" % apart)
	# Also those of worlds that are still to come.
	var things := MapThings.new()
	var props: Array = GameData.map().between.duplicate()
	for id in GameData.map().stops:
		props += GameData.map().stops[id].props
	var bad := props.filter(func(prop):
		var kit := LevelKit.new()
		if MapThings.knows(prop[0]):
			things.put(kit, prop, Vector3.ZERO, RandomNumberGenerator.new())
		return kit._verts.is_empty())
	ok(bad.is_empty(), "every thing on the bench can be made (%d) %s" % [props.size(), bad])
	_ways(plan)
	plan.open = Array(GameData.WORLDS)
	ok(plan.toward("forest", Vector2.RIGHT) == "desert" and plan.toward("desert", Vector2.LEFT) == "forest", "right and left go along the road")
	ok(plan.toward("frozen", Vector2.DOWN) == "haunted" and plan.toward("haunted", Vector2.UP) == "frozen", "and where it turns, up and down")
	ok(plan.toward("forest", Vector2.LEFT) == "", "and nothing lies where nothing is")
	var travelled := ["forest"]
	for i in GameData.WORLDS.size() - 1: travelled.append(plan.toward(travelled[-1], Vector2.RIGHT))
	ok(travelled == Array(GameData.WORLDS), "always to the right leads through all of them in their order: %s" % [travelled])
	ok(plan.roads.map(func(r): return [r.from, r.to]) == range(1, GameData.WORLDS.size()).map(func(i): return [GameData.WORLDS[i - 1], GameData.WORLDS[i]]), "it is one road")
	for w in GameData.WORLDS:
		for next in plan.next_to(w):
			var to: Vector3 = plan.stops[next].at - plan.stops[w].at
			ok(plan.toward(w, Vector2(to.x, to.z)) == next, "%s leads to %s" % [w, next])

## The big ride can take every road in both directions: no sharp bends, no steep steps, nothing in the way.
func _ways(plan: MapRoads) -> void:
	var sharpest := 0.0
	var steepest := 0.0
	var where := ""
	var longest := 0.0
	for road in plan.roads:
		for ends in [[road.from, road.to], [road.to, road.from]]:
			for hard: int in [0, 4]:
				plan.open = Array(GameData.WORLDS)
				var end := MapRoads.park_angle(hard)
				var trip := plan.ride(ends[0], end, -1, ends[1], end)
				longest = maxf(longest, trip.long)
				var s := 0.9
				while s < trip.long - 0.9:
					var a := trip.at(s) - trip.at(s - 0.8)
					var b := trip.at(s + 0.8) - trip.at(s)
					if a.angle_to(b) > sharpest:
						sharpest = a.angle_to(b)
						where = "%s-%s" % ends
					steepest = maxf(steepest, absf(a.normalized().y))
					s += 0.2
				ok(trip.at(trip.long).distance_to(plan.on_ring(ends[1], end)) < 0.05, "%s to %s ends beside the globe, nose to the front" % ends)
	ok(sharpest < 0.85, "no bend is too sharp for it (%.0f degrees in 80 cm, %s)" % [rad_to_deg(sharpest), where])
	ok(steepest < 0.5, "no road is too steep (%.0f degrees)" % rad_to_deg(asin(steepest)))
	print("  the longest way to a neighbour is %.0f m" % longest)
	# Two countries, or two roads, never share a place.
	for road in plan.roads:
		for id in plan.stops:
			if not id in [road.from, road.to]:
				for p in road.points:
					if Vector2(p.x, p.z).distance_to(Vector2(plan.stops[id].at.x, plan.stops[id].at.z)) < MapRoads.RING + 1.9:
						ok(false, "the road from %s to %s keeps away from %s" % [road.from, road.to, id])
						break

func _alone() -> void:
	var here := map()
	lobby()._pages.play.map_button().pressed.emit()
	await wait(0.3)
	ok(here.is_open and here.party.is_at(lobby().world_id), "the map opens where the party was last")
	ok(get_viewport().gui_get_focus_owner() == lobby()._pages.play._big, "and Enter would start")
	ok(lobby().stage.toy(0).get_parent() == here.party.toy_at(0), "your own toy stands on it")
	var from: String = lobby().world_id
	await _press(KEY_RIGHT)
	ok(from == "forest" and lobby().world_id == "desert" and Net.mission.world == "desert", "a key goes one stop further")
	ok(get_viewport().gui_get_focus_owner() == lobby()._pages.play._big, "and leaves the start button alone")
	ok(here.party.is_riding(), "the toy rides")
	await until("and arrives", func(): return not here.party.is_riding(), 5.0)
	await wait(0.4)
	ok(here.party.is_at("desert"), "at the globe")
	await _press(KEY_D)
	await wait(0.15)
	await _press(KEY_A)
	ok(lobby().world_id == "desert" and here.party.is_riding(), "it can turn round halfway")
	await until("and comes back", func(): return not here.party.is_riding(), 5.0)
	ok(here.party.is_at("desert"), "to where it was")
	here.press("table")
	var began := Time.get_ticks_msec()
	ok(lobby().world_id == "table", "a press on a globe goes all the way")
	await wait(0.1)
	ok(here.party.is_riding(), "on wheels")
	await until("without a long wait", func(): return not here.party.is_riding(), 5.0)
	ok(Time.get_ticks_msec() - began < 4300, "(%d ms)" % (Time.get_ticks_msec() - began))
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = -1.0
	Input.parse_input_event(stick)
	await wait(0.15)
	stick = stick.duplicate()
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	ok(lobby().world_id in ["future", "haunted"], "a stick steers, too (%s)" % lobby().world_id)
	var hard: int = lobby().difficulty
	await _press(KEY_F)
	ok(lobby().difficulty == (hard + 1) % 5, "a key changes how hard it is")
	lobby()._pages.play._rule.pressed.emit()
	await wait(0.3)
	var stay: String = lobby().world_id
	await _press(KEY_LEFT)
	ok(lobby()._popup != null and lobby().world_id == stay, "nobody rides behind a popup")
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

## Where a point of the picture is in the window, which may have another size.
func _real(at: Vector2) -> Vector2: return get_viewport().get_screen_transform() * at

func _wheel(up: bool, at: Vector2) -> void:
	at = _real(at)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
		e.pressed = down
		e.factor = 1.0
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
	await wait(0.05)

func _pull(axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)

func _finger(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = _real(at)
	e.pressed = down
	Input.parse_input_event(e)

func _slide(index: int, from: Vector2, to: Vector2) -> void:
	for i in 5:
		var e := InputEventScreenDrag.new()
		e.index = index
		e.position = _real(from.lerp(to, (i + 1) / 5.0))
		e.relative = (to - from) / 5.0
		Input.parse_input_event(e)

func _click(at: Vector2) -> void:
	at = _real(at)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await wait(0.05)

func _button(which: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = which
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.08)

func _settle() -> void:
	map().frame()
	lobby().stage.cam.jump()
	map()._place_signs()

## Closer and further with everything that can do it.
func _looking() -> void:
	var here := map()
	lobby().open_map()
	await wait(0.2)
	here.eye.wide = 0.5
	_settle()
	var at := Vector2(620, 300)
	var spot := here.eye.ground(at)
	await _wheel(true, at)
	await _wheel(true, at)
	_settle()
	ok(is_equal_approx(here.eye.wide, 0.3), "the wheel goes closer (%.2f)" % here.eye.wide)
	ok(here.eye.ground(at).distance_to(spot) < 0.4, "and what is under the pointer stays there (%.2f m)" % here.eye.ground(at).distance_to(spot))
	ok(lobby().world_id == "forest", "without going anywhere")
	for i in 14:
		await _wheel(false, at)
	_settle()
	ok(here.eye.wide == 1.0, "far enough is far enough")
	var screen := get_viewport().get_visible_rect()
	ok(here._stops.keys().all(func(id): return screen.grow(-20).has_point(here.on_screen(id))), "all worlds are in the picture then")
	for i in 14:
		await _wheel(true, here.on_screen("forest"))
	_settle()
	ok(here.eye.wide == 0.0 and lobby().stage.cam.now.height < 7.0, "and close enough, too")
	_key(KEY_MINUS, true)
	await wait(0.4)
	_key(KEY_MINUS, false)
	var one := here.eye.wide
	ok(one > 0.1, "a held key goes further (%.2f)" % one)
	_key(KEY_EQUAL, true)
	await wait(0.2)
	_key(KEY_EQUAL, false)
	ok(here.eye.wide < one, "another one closer")
	one = here.eye.wide
	_pull(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await wait(0.4)
	_pull(JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(here.eye.wide > one + 0.1, "a trigger goes further")
	one = here.eye.wide
	_pull(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait(0.3)
	_pull(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await wait(0.1)
	ok(here.eye.wide < one, "the other one closer")
	here.eye.wide = 0.5
	here.eye.pan = Vector3.ZERO
	_settle()
	var a := Vector2(400, 380)
	var b := Vector2(520, 380)
	_finger(0, a, true)
	_finger(1, b, true)
	_slide(0, a, a - Vector2(100, 0))
	_slide(1, b, b + Vector2(100, 0))
	await wait(0.1)
	ok(here.eye.wide < 0.3, "two fingers apart go closer (%.2f)" % here.eye.wide)
	_finger(0, a - Vector2(100, 0), false)
	_finger(1, b + Vector2(100, 0), false)
	await wait(0.4)
	ok(lobby().world_id == "forest" and here._fingers.is_empty(), "and press nothing")
	here.eye.wide = 0.5
	here.eye.pan = Vector3.ZERO
	_pull(JOY_AXIS_RIGHT_X, 1.0)
	await wait(0.3)
	_pull(JOY_AXIS_RIGHT_X, 0.0)
	ok(here.eye.pan.x > 0.5, "the right stick looks around (%.1f m)" % here.eye.pan.x)
	here.eye.drag(Vector2(900, 300), Vector2(-90000, 300))
	ok(here.eye.follow.x + here.eye.pan.x < 24.0, "nobody gets lost beyond the bench")
	await _press(KEY_RIGHT)
	ok(here.eye.pan == Vector3.ZERO and here.party.is_riding(), "a ride brings the eye back")
	await until("it arrives", func(): return not here.party.is_riding(), 5.0)
	_signs_clear()
	lobby().choose_world("forest")
	await until("home again", func(): return here.party.is_at("forest"), 5.0)
	lobby().close_map()

## At every distance and every world: names are whole, on the screen, and on top of nothing.
func _signs_clear() -> void:
	var here := map()
	var play: LobbyPlay = lobby()._pages.play
	var bad := []
	var none := []
	var astray := []
	var least := 99
	for folded in [true, false]:
		play.fold(folded)
		play._ribbon.scale = Vector2.ONE
		for id in GameData.WORLDS:
			here._at = id
			here.party.stand(id)
			here.eye.pan = Vector3.ZERO
			for i in 11:
				here.eye.wide = i / 10.0
				_settle()
				var things := here.obstacles()
				var seen := 0
				for other in here._signs:
					var tag: MapSign = here._signs[other]
					if tag.visible:
						seen += 1
						var box := Rect2(tag.position + here._sheet.global_position, tag.get_combined_minimum_size())
						if things.any(func(r): return r.grow(-3.0).intersects(box)) or not get_viewport().get_visible_rect().grow(1.0).encloses(box):
							bad.append([other, id, i / 10.0, folded])
						if i == 10 and not things[here._stops.keys().find(other)].grow(10.0).intersects(box):
							astray.append([other, id, folded])
				if not here._signs[id].visible:
					none.append([id, i / 10.0, folded])
				if i == 10:
					least = mini(least, seen)
	here._at = lobby().world_id
	here.party.stand(here._at)
	ok(bad.is_empty(), "no name lies on a globe or a toy, or half outside %s" % [bad.slice(0, 6)])
	ok(none.is_empty(), "where the party stands there is always one %s" % [none.slice(0, 6)])
	ok(astray.is_empty(), "from far away every sign touches its own globe %s" % [astray.slice(0, 6)])
	ok(least == GameData.WORLDS.size(), "from far away all are readable (%d)" % least)

## Five lanterns beside every round road: they show how hard it is, and pick it.
func _lanterns() -> void:
	var here := map()
	lobby().choose_difficulty(1)
	lobby().open_map()
	await wait(0.3)
	var lit := func(world): return range(5).filter(func(i): return here.life.is_lit(world, i))
	ok(lit.call("forest") == [0, 1] and lit.call("haunted") == [], "as many burn as it is hard, where the party is")
	here.eye.wide = 0.3
	_settle()
	var spot := func(world, i): return lobby().stage.cam.unproject_position(here._stops[world].global_position + MapLife.lantern(i) + Vector3.UP * 0.6)
	ok(range(5).all(func(i): return here.lantern_at(spot.call("forest", i)) == ["forest", i]), "each can be pressed for itself")
	ok(here.lantern_at(here.on_screen("forest")) == [] and here.stop_at(here.on_screen("forest")) == "forest", "and none is in the way of the globe")
	var began := Time.get_ticks_msec()
	await _click(spot.call("forest", 3))
	ok(lobby().difficulty == 3 and not here.party.is_riding(), "a press picks it")
	await until("the ride rolls there", func(): return absf(here.party._along - here.party._goal) < 0.01, 2.0)
	ok(Time.get_ticks_msec() - began < 1100, "in no time (%d ms)" % (Time.get_ticks_msec() - began))
	ok(here.party.middle().distance_to(roads().on_ring("forest", MapRoads.park_angle(3))) < 0.05 and lit.call("forest") == [0, 1, 2, 3], "beside its lantern")
	await _press(KEY_F)
	await _press(KEY_F)
	ok(lobby().difficulty == 0, "a key steps through them")
	here.press("haunted")
	await wait(0.3)
	lobby().choose_difficulty(4)
	ok(here.party.is_riding(), "nobody waits for it")
	await until("on the way it can change, too", func(): return here.party.is_at("haunted"), 5.0)
	await wait(0.3)
	ok(here.party.middle().distance_to(roads().on_ring("haunted", MapRoads.park_angle(4))) < 0.05, "and it stops at the right one")
	here.eye.wide = 1.0
	_settle()
	ok(range(5).all(func(i): return here.lantern_at(spot.call("future", i)) == []), "from far away only the globes count")
	lobby().choose_difficulty(0)
	lobby().choose_world("forest")
	await until("home", func(): return here.party.is_at("forest"), 5.0)
	lobby().close_map()

## The card makes room, comes back, and Start is always there.
func _folding() -> void:
	var here := map()
	var play: LobbyPlay = lobby()._pages.play
	Settings.set_value("map_menu", true)
	lobby().open_map()
	await wait(0.2)
	ok(not play.folded and lobby().bar_shown(), "the card is there when the map opens")
	await _wheel(true, Vector2(400, 400))
	await wait(0.5)
	ok(play.folded and not lobby().bar_shown() and play._ribbon.visible and not play._frame.visible, "looking around folds it away")
	ok(get_viewport().gui_get_focus_owner() == play._go and play._go.is_visible_in_tree(), "Start is in the corner, and Enter would press it")
	ok(get_viewport().get_visible_rect().encloses(play.ribbon_rect()), "whole on the screen %s" % play.ribbon_rect())
	ok(play._ribbon_name.text == GameData.world(lobby().world_id).name, "with the name of the world")
	ok(Settings.get_value("map_menu"), "that alone is no decision to remember")
	await _press(KEY_M)
	await wait(0.5)
	ok(not play.folded and lobby().bar_shown() and play._frame.visible and absf(play._frame.position.x) < 1.0 and get_viewport().gui_get_focus_owner() == play._big, "a key brings it back")
	await _button(JOY_BUTTON_RIGHT_STICK)
	await wait(0.5)
	ok(play.folded and not Settings.get_value("map_menu"), "so does a stick, and it is remembered")
	var hard: int = lobby().difficulty
	await _press(KEY_F)
	ok(lobby().difficulty == (hard + 1) % 5 and play._ribbon_stars[lobby().difficulty].color == UiKit.GOLD, "how hard can be changed there")
	lobby().close_map()
	await wait(0.3)
	ok(not play.folded and lobby().bar_shown() and play._big.is_visible_in_tree(), "on the bench the card is always whole")
	lobby().open_map()
	await wait(0.4)
	ok(play.folded, "the map opens the way you left it")
	here.eye.wide = 0.7
	_settle()
	await _click(here.on_screen("haunted"))
	await wait(0.4)
	ok(lobby().world_id == "haunted" and not play.folded, "choosing a world opens the card (%s, %s, %s)" % [lobby().world_id, play.folded, here.on_screen("haunted")])
	lobby()._back()
	await wait(0.3)
	ok(not here.is_open and lobby().bar_shown(), "back is back")
	Settings.set_value("map_menu", true)
	lobby().choose_world("forest")

func _guest(slot: int, ride: String) -> void:
	var info: Dictionary = Net.players[1].duplicate(true)
	info.erase("ride")
	info.slot = slot
	info.name = "Nr. %d" % slot
	info.loadout.rides = [ride]
	info.loadout.look.ride = ride
	Net.players[100 + slot] = info

## One toy, six toys, all kinds of rides, and somebody who comes or goes on the way.
func _rides() -> void:
	var here := map()
	lobby().open_map()
	await wait(0.3)
	ok(here.party.size() == 1 and here.party.ride.kind == "wagon" and lobby().stage.toy(0)._loop == "Sit_Floor_Idle", "alone you sit in the wagon, in the first seat")
	var kinds := ["beetle", "batcoach", "starship", "sandship", "paperdragon"]
	for i in 3:
		_guest(i + 1, kinds[i])
	Net.players_changed.emit()
	await wait(0.15)
	ok(here.party.size() == 4 and not here.party.ride.is_settled(), "friends jump in")
	await wait(1.0)
	ok(here.party.ride.is_settled(), "and sit down")
	here.press("haunted")
	await wait(0.6)
	for i in range(3, 5):
		_guest(i + 1, kinds[i])
	Net.players_changed.emit()
	await until("two more join on the way", func(): return here.party.is_at("haunted") and here.party.size() == 6 and here.party.ride.is_settled(), 9.0)
	_seated("six have a seat each")
	for id in ["future", "frozen", "table", "library", "table", "desert", "future"]:
		if Net.may_enter(id):
			here.press(id)
			await until("to %s" % id, func(): return here.party.is_at(id), 5.0)
	_beside("and it stands beside the globe, clear of it")
	ok(Net.choose_ride("starship") and not Net.choose_ride("wolfsled"), "the host takes a ride a friend has, not one nobody has")
	await wait(0.2)
	ok(here.party.ride.kind == "starship" and here.party.ride.hovers > 0.0 and "Nr. 3" in RidePopup.whose("starship"), "it says whose it is: %s" % RidePopup.whose("starship"))
	for kind in MapRide.PLAIN:
		here.party.ride.show_ride(kind)
		here.party.ride.live(0.05, 0.2, 4.0, 0.5)
		_seated("six fit into %s" % kind)
	here.party.ride.show_ride("starship")
	Net.players.erase(103)
	Net._check_ride()
	Net.players_changed.emit()
	await wait(0.2)
	ok(here.party.ride._leaving.size() == 1 and here.party.ride._leaving[0][0].find_children("*", "MeshInstance3D", true, false).size() > 0, "who leaves hops out, still to be seen")
	await wait(1.7)
	ok(here.party.ride._leaving.is_empty(), "and is gone after a few steps")
	ok(here.party.size() == 5 and here.party.ride.kind == "wagon" and here.party.ride.is_settled(), "when its owner leaves, the wagon comes back and the others move up")
	here.party.ride.show_ride("something new")
	ok(here.party.ride._moving[0][0].mesh == MapRide._piece("ride_wagon_body")[0], "a ride nobody knows looks like the wagon")
	for entry in RidePopup.choices():
		var plan := MapRide.info(entry[0])
		ok(plan.seats.size() >= Net.MAX_PLAYERS and plan.parts.size() > 0, "%s has room for everybody" % entry[1])
	for i in 5:
		Net.players.erase(101 + i)
	Net.players_changed.emit()
	await wait(0.2)
	await _press(KEY_R)
	await wait(0.2)
	var sign: LobbyPopup = lobby()._popup
	ok(sign is RidePopup and sign._tiles.size() == RidePopup.choices().size(), "a key opens the choice of rides")
	if sign is RidePopup:
		var medals: Dictionary = Profile.account.medals.duplicate()
		sign._pick("beetle")
		await wait(0.2)
		ok(RidePopup.chosen() == "wagon", "one that isn't won stays where it is")
		Profile.account.medals[Profile.ride("beetle").boss] = 1
		Profile.changed.emit()
		Net.players[1].loadout = Loadout.clean(Profile.loadout())
		sign._pick("beetle")
		await wait(0.4)
		ok(RidePopup.chosen() == "beetle" and here.party.ride.kind == "beetle", "one that is won comes at once (%s, %s)" % [RidePopup.chosen(), here.party.ride.kind])
		sign._pick("wagon")
		Profile.account.medals = medals
		sign.close()
	await wait(0.3)
	lobby().close_map()
	await wait(0.2)
	ok(lobby().stage.toy(0)._loop == "Idle" and lobby().stage.toy(0).get_parent() == lobby().stage._stands[0], "at home everybody stands up again")
	lobby().choose_world("forest")

func _seated(what: String) -> void:
	var here := map()
	var good := true
	for a in here.party._riders:
		for b in here.party._riders:
			good = good and (a == b or here.party.toy_at(a).position.distance_to(here.party.toy_at(b).position) > 1.15)
	ok(good and here.party.size() == 6, what)

func _beside(what: String) -> void:
	var here := map()
	var stop: Vector3 = roads().stops[here.party.world].at
	var least := 9.0
	for x: float in [-1.7, 0.0, 1.7]:
		for z: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			var at := here.party.ride.to_global(Vector3(x, 0, z)) - here.global_position - stop
			least = minf(least, Vector2(at.x, at.z).length())
	ok(least > 1.6, "%s (%.2f m)" % [what, least])

func _locks() -> void:
	Profile._path = FILE
	Profile.account.medals = {}
	Profile.account.beaten = {}
	Profile.account.secrets = []
	Profile.account.scenes = []
	var here := map()
	lobby().open_map()
	await wait(0.2)
	ok(here._stops.keys().all(func(id): return here._stops[id].is_covered() == (id != "forest")), "locked globes wait under a cloth")
	ok(here._signs.desert._why.text.count("\n") == 1 and here._signs.desert._many.text == "0/4" and not here._signs.forest._lock.visible, "the next one says why: %s, %s" % [here._signs.desert._why.text.c_escape(), here._signs.desert._many.text])
	ok(here._signs.frozen._lock.visible and here._signs.frozen._why.text.strip_edges() == "", "those behind it are only locked")
	ok(here.goal.goal == {"world": "forest", "gear": "b_drum"} and here.goal._reel.visible and not here.goal.points(), "the boss that waits stands beside its globe")
	ok("Rattatat" in here._signs.forest._why.text, "and the sign says who it is: %s" % here._signs.forest._why.text)
	here.press("forest")
	await wait(0.1)
	here.step(Vector2.UP)
	here.step(Vector2.RIGHT)
	ok(lobby().world_id == "forest" and lobby()._popup == null, "steering at one only makes it shrug")
	here.press("desert")
	await wait(0.2)
	ok(lobby().world_id == "forest" and lobby()._popup != null, "a press tells what is missing")
	lobby()._popup.close()
	await wait(0.2)
	lobby().choose_world("table")
	ok(lobby().world_id == "forest", "no way round it")
	lobby().close_map()
	for boss in Progress.rungs("forest"): Profile.account.medals[boss] = 1
	lobby().open_map()
	ok(here.is_showing() and here._stops.desert.is_covered(), "a world that opens gets a small scene")
	await until("the road rolls out and the cloth is gone", func(): return not here.is_showing(), 6.0)
	ok(not here._stops.desert.is_covered() and here._ways.all(func(w): return w.part() == (1.0 if roads().is_road_open(w.road) else 0.0)), "and everything lies as it should")
	lobby().close_map()
	lobby().open_map()
	ok(not here.is_showing(), "only once")
	ok(here.goal.points() and here.goal.goal.world == "desert", "an arrow shows where the road goes on")
	lobby().choose_world("desert")
	await wait(0.2)
	ok(not here.goal.points(), "until the party goes there")
	lobby().choose_world("forest")
	lobby()._pages.play._gears.pressed.emit()
	await wait(0.2)
	ok(lobby()._popup is GearsPopup and lobby()._pages.play._gears_found.text == "4/7", "the card counts the gears and lists them")
	lobby()._popup.close()
	await wait(0.2)
	lobby().close_map()
	Profile.account.medals["d_pharaoh"] = 1
	Profile.account.beaten = {"forest": 4, "desert": 4}
	lobby().open_map()
	await wait(0.7)
	ok(here.is_showing(), "the next one")
	await _press(KEY_SPACE)
	ok(not here.is_showing() and not here._stops.frozen.is_covered() and Net.phase == "lobby", "can be skipped, and the key does nothing else")
	lobby().close_map()

func _friends() -> void:
	Profile.account.kept_open = ["forest", "desert", "frozen", "haunted", "future"]      # open as far as the future
	var ana := bring(ANA)
	await until("a friend joins", func(): return at(ANA) and seen(ANA).get("scene") == "Lobby", 30.0)
	lobby().open_map()
	await until("the friend sees the map with the host", func(): return seen(ANA).get("map", false), 6.0)
	ok("table" in seen(ANA).get("signs", []) and not "frozen" in seen(ANA).signs, "with the host's locks, not their own")
	map().press("forest")
	await until("and the walk", func(): return seen(ANA).world == "forest" and seen(ANA).get("stand", false) and not map().party.is_riding(), 6.0)
	order.rpc_id(at(ANA), "steer", [KEY_RIGHT])
	order.rpc_id(at(ANA), "point", ["future"])
	await until("a friend can point", func(): return map().get_children().any(func(c): return c.name == "Point1") and "Point1" in seen(ANA).get("pins", []), 4.0)
	await wait(0.5)
	ok(lobby().world_id == "forest", "but not steer")
	var mine := map().eye.wide
	order.rpc_id(at(ANA), "zoom", [0.4])
	await until("everybody looks around alone", func(): return seen(ANA).get("wide", 0.0) > 0.7, 4.0)
	ok(map().eye.wide == mine, "without moving the others")
	order.rpc_id(at(ANA), "unknown_ride", [])
	bring(RUI)
	map().press("haunted")
	await until("somebody joins while it is open", func(): return at(RUI) and seen(RUI).get("map", false), 30.0)
	await until("and stands where the party is", func(): return seen(RUI).get("world") == "haunted" and seen(RUI).get("stand", false), 4.0)
	ok(map().party.size() == 3, "three toys on the map")
	await until("everybody sees the same ride", func(): return seen(ANA).get("rides") == Net.party_ride() and seen(RUI).get("rides") == Net.party_ride(), 5.0)
	order.rpc_id(at(RUI), "back", [])
	await until("a friend may go back to the bench", func(): return not seen(RUI).get("map", true), 4.0)
	ok(seen(ANA).get("map", false) and map().is_open, "alone")
	order.rpc_id(at(ANA), "gear", ["gear"])
	await until("or look at their gear", func(): return not seen(ANA).get("map", true), 4.0)
	order.rpc_id(at(ANA), "gear", ["play"])
	await until("and find the map again", func(): return seen(ANA).get("map", false), 4.0)
	crash(ana)
	Net.players[at(RUI)].loadout.rides = ["batcoach"]
	ok(Net.choose_ride("batcoach"), "the host takes a friend's ride")
	await until("which the friend sees at once", func(): return seen(RUI).get("rides") == "batcoach", 4.0)
	await until("somebody vanishes", func(): return map().party.size() == 2, 25.0)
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
