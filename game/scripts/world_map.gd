class_name WorldMap
extends Node3D
## The map in the lobby: snow globes all over a craftsman's bench, joined by roads, and the party riding between
## them in one big ride. The host's choice (lobby.world_id) is all that travels over the network; everybody's
## toys ride there on their own PC, so whoever comes late simply sees them stand at the right place.
## Everybody looks around for themself (MapView). The card beside it is the Play page itself.

const PLACE := Vector3(300, 0, 0)      ## on the same workbench, but far from the stands
const AGAIN := 0.34            ## seconds until a held direction counts once more
const POINTS := 3.0            ## seconds a friend's finger stays
const FINGER := 34.0
const TRIGGER := 0.25          ## how far a trigger or stick has to be moved

var lobby: Node
var roads := MapRoads.new()
var party := MapParty.new()
var eye := MapView.new(roads)
var land: MapLand
var room: MapRoom
var life: MapLife
var is_open := false
var _stops := {}               ## world id -> MapStop
var _ways: Array[MapWay] = []
var _signs := {}               ## world id -> MapSign
var goal := MapGoal.new()
var _sheet: Control            ## what the signs lie on
signal built
var is_built := false
var _began := false
var _at := ""                  ## where the party goes or stands
var _held := 0.0
var _way_before := Vector2.ZERO
var _fingers := {}             ## finger -> where it is on the screen
var _last_pinch := -9999       ## ms
var _drag := Vector2.INF
var _dragged := 0.0
var _show: Tween               ## a world opens for the first time
var _looks_at := ""            ## the world that is shown meanwhile
var _waiting: Array = []       ## and those whose turn comes

func _init(the_lobby: Node) -> void:
	lobby = the_lobby
	position = PLACE
	visible = false
	party.stage = lobby.stage
	process_mode = Node.PROCESS_MODE_DISABLED

## Made behind the closed iris, one piece a frame.
func build() -> void:
	if _began:
		return
	_began = true
	land = MapLand.new(roads)
	add_child(land)
	room = MapRoom.new(lobby.stage.day)
	add_child(room)
	life = MapLife.new(roads, party, lobby.stage)
	life.night_paint = land.night_paint
	add_child(life)
	for part in land.parts() + room.parts() + life.parts():
		part.call()
		await _breath()
	for road in roads.roads:
		_ways.append(MapWay.new(road))
		add_child(_ways[-1])
	await _breath()
	for id: String in roads.stops:
		_stops[id] = MapStop.new(id, roads.stops[id].at, roads.stops[id].felt)
		add_child(_stops[id])
		await _breath()
	add_child(goal)
	party.roads = roads
	add_child(party)
	party.arrived.connect(_on_arrived)
	var to: Dictionary = Profile.progress.next_goal() if Net.is_host() else {}
	if to and GameData.enemies().has(to.gear) and DisplayServer.get_name() != "headless":
		TrophyFigure.of(to.gear)      # it takes a moment
	is_built = true
	built.emit()

func _breath() -> void:
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		await get_tree().process_frame

# --- Opening and closing -------------------------------------------------------------------------------

## `on`: the screen the signs belong to. `worlds`: what the host may enter.
func open(on: Control, worlds: Array) -> void:
	is_open = true
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	roads.open = worlds
	eye.pan = Vector3.ZERO
	eye.wide = MapView.last_wide
	_fingers.clear()
	_drag = Vector2.INF
	_way_before = Vector2.INF      # a direction that is held already doesn't count
	lobby.stage.lend(true)
	party.gather()
	_at = lobby.world_id
	party.park(lobby.difficulty)
	party.stand(_at)
	room.live(0.01, eye.wide)
	_light(true)
	put_signs(on)
	var fresh := _fresh()
	_lay_roads(fresh)
	refresh()
	lobby._pages.play.fold(not Settings.get_value("map_menu"))
	_look_from_afar()
	if fresh:
		_introduce(fresh)

func close() -> void:
	if not is_open:
		return
	_end_show()
	is_open = false
	lobby._pages.play.fold(false)
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	_light(false)
	party.give_back()
	for id in _stops:
		_stops[id].let_go()
	if is_instance_valid(_sheet):
		_sheet.queue_free()
	_signs.clear()
	lobby.stage.lend(false)

## The signs are made anew when the language or the size of letters changes.
func put_signs(on: Control) -> void:
	if is_instance_valid(_sheet):
		_sheet.queue_free()
	_sheet = Control.new()
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(_sheet)
	on.move_child(_sheet, 0)
	_signs.clear()
	for id: String in roads.stops:
		_signs[id] = MapSign.new(id)
		_sheet.add_child(_signs[id])

	if is_open and not lobby.bar_shown():      # made anew while the card was folded away
		lobby._pages.play.fold(true)

## Something changed: friends, what the host picked, what is open.
func refresh(worlds := roads.open) -> void:
	if not is_open:
		return
	var more: bool = worlds.any(func(w): return not w in roads.open)
	roads.open = worlds
	if more:
		_lay_roads([])
	var rode := party.ride.kind
	party.gather()
	if party.ride.kind != rode:
		_tell_ride()
	party.park(lobby.difficulty)
	life.show_difficulty(lobby.world_id, lobby.difficulty)
	life.refresh()
	_show_goal()
	for id: String in _stops:
		var covered: bool = not roads.is_open(id) or id in _waiting
		var next: bool = covered and Net.is_host() and id == GearsPopup.next_closed()
		_signs[id].show_state(id == lobby.world_id, "" if not covered else _why(id), "%d/%d" % [Profile.progress.gears(), Progress.gears_needed(id)] if next else "")
		if _stops[id].is_covered() != covered or not is_showing():
			_stops[id].show_state(covered, MapSign.is_done(id))
	if lobby.world_id != _at:
		_go(lobby.world_id)

## Everybody reads what they sit in now, and whose it is.
func _tell_ride() -> void:
	Sound.play("ui_ready", null, 0.35)
	lobby.note(RidePopup.whose(party.ride.kind))

## Only the host can go on along their own road, so only the host is shown where.
func _show_goal() -> void:
	var to: Dictionary = Profile.progress.next_goal() if Net.is_host() and not is_showing() else {}
	if to and not roads.is_open(to.world):
		to = {}
	goal.show_goal(to, roads.stops[to.world].at if to else Vector3.ZERO, to.get("world", "") == lobby.world_id)

## The next closed world says what it asks for; those behind it only that they are closed. A press tells more.
func _why(id: String) -> String:
	if Net.is_host() and not Net.may_enter(id):
		return MapSign.missing(id) if id == GearsPopup.next_closed() else " "
	return " " if roads.is_open(id) else LobbyKit.t("%s hasn't opened it yet") % lobby.host_name()

func _lay_roads(hidden: Array) -> void:
	for way in _ways:
		var shut: bool = way.road.from in hidden or way.road.to in hidden
		way.unroll(1.0 if roads.is_road_open(way.road) and not shut else 0.0)

func _go(id: String) -> void:
	_at = id
	eye.pan = Vector3.ZERO
	party.go(id)

func _on_arrived() -> void:
	if is_open:
		lobby.map_arrived()

# --- A world that opens for the first time ----------------------------------------------------------------

## Open now, but never seen like that on this PC. Worlds that were always open have nothing to tell.
func _fresh() -> Array:
	var out := roads.open.filter(func(w): return Progress.lock(w) != "" and Profile.is_unlocked(w) and not "map_" + w in Profile.account.scenes)
	for id in out:
		Profile.saw_scene("map_" + id)
	return [] if Settings.get_value("scenes") == "off" else out

func is_showing() -> bool: return _show != null and _show.is_running()

## The camera goes there, the road rolls out, the cloth flies off, and back to the party.
func _introduce(fresh: Array) -> void:
	_waiting = fresh.duplicate()
	refresh()
	_show = create_tween()
	_show.set_speed_scale(1.0 if fresh.size() == 1 else 1.6)      # whoever has everything already shouldn't wait
	_show.tween_interval(0.5)
	for id: String in fresh:
		_show.tween_callback(func(): _looks_at = id)
		_show.tween_interval(0.55)
		var ways := _ways.filter(func(way): return id in [way.road.from, way.road.to] and roads.is_road_open(way.road) and way.part() < 1.0)
		_show.tween_method(func(part: float):
			for way in ways:
				if not (way.road.from in _waiting and way.road.from != id or way.road.to in _waiting and way.road.to != id):
					way.unroll(part), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
		_show.tween_callback(func():
			_waiting.erase(id)
			_stops[id].uncover(MapSign.is_done(id))
			Sound.play("ui_ready", null, 0.6)
			_signs[id].show_state(id == lobby.world_id, ""))
		_show.tween_interval(1.0)
	_show.tween_callback(_end_show)

func _end_show() -> void:
	if _show:
		_show.kill()
		_show = null
	_looks_at = ""
	_waiting = []
	if is_open:
		_lay_roads([])
		refresh()

# --- Steering ----------------------------------------------------------------------------------------------

func _steers() -> bool:
	return is_open and Net.is_host() and lobby.can_steer() and not is_showing()

## Keys and sticks would move the light over the buttons of the card; here they move the toys.
func _input(event: InputEvent) -> void:
	if not is_open or not lobby.can_steer():
		return
	if is_showing():
		if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch):
			_end_show()
			_way_before = Vector2.INF
			get_viewport().set_input_as_handled()
	elif _touch(event) or _key(event):
		get_viewport().set_input_as_handled()
	elif Net.is_host() and not event is InputEventMouse and ["ui_left", "ui_right", "ui_up", "ui_down"].any(func(a): return event.is_action(a)):
		get_viewport().set_input_as_handled()

func _wish() -> Vector2:
	var way := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") + Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return way.normalized() if way.length() > 0.55 else Vector2.ZERO

func _read_steering(delta: float) -> void:
	var way := _wish()
	if _way_before == Vector2.INF:
		if way == Vector2.ZERO:
			_way_before = way
		return
	_held = _held + delta if way != Vector2.ZERO else 0.0
	var fresh := way != Vector2.ZERO and (_way_before == Vector2.ZERO or way.dot(_way_before) < 0.6)
	if fresh or _held > AGAIN and not party.is_riding():
		_held = 0.0
		step(way)
	if fresh or way == Vector2.ZERO:
		_way_before = way

## One stop further in this direction.
func step(way: Vector2) -> void:
	var to := roads.toward(lobby.world_id, way)
	if to == "":
		return
	if Net.may_enter(to):
		Sound.play("ui_click", null, 0.4)
		lobby.choose_world(to)
	else:
		_shrug(to)

func _shrug(id: String) -> void:
	_stops[id].shrug()
	LobbyKit.wiggle(_signs[id])
	Sound.play("ui_error", null, 0.4)

## The stop under a point of the screen, or "".
func stop_at(point: Vector2) -> String:
	var cam: Camera3D = lobby.stage.cam
	var best := ""
	var nearest := INF
	for id: String in _stops:
		var middle: Vector3 = _stops[id].middle()
		var on := cam.unproject_position(middle)
		var wide := on.distance_to(cam.unproject_position(middle + cam.global_basis.x * MapStop.radius() * 1.15))
		var far := on.distance_to(point)
		var tag: Control = _signs[id]
		if (far < maxf(wide, FINGER) or tag.visible and tag.get_global_rect().has_point(point)) and far < nearest:
			nearest = far
			best = id
	return best

## The small thing under a point: [node, height, radius, act], or [].
func thing_at(point: Vector2) -> Array:
	var cam: Camera3D = lobby.stage.cam
	for thing in room.things + life.things:
		if thing[0].is_visible_in_tree():
			var middle: Vector3 = thing[0].global_position + Vector3.UP * thing[1]
			var on := cam.unproject_position(middle)
			if on.distance_to(point) < maxf(on.distance_to(cam.unproject_position(middle + cam.global_basis.x * thing[2])), FINGER * 0.5):
				return thing
	return []

## The lantern under a point: [world, difficulty], or []. Only when they are big enough to be meant.
func lantern_at(point: Vector2) -> Array:
	var cam: Camera3D = lobby.stage.cam
	var apart := MapRoads.PARK_STEP * (MapRoads.RING + 1.0) / float(cam.now.height) * eye.screen.y
	if apart < 22.0:
		return []
	var out := []
	var nearest := clampf(apart * 0.5, 11.0, 26.0)
	for id: String in _stops:
		if roads.is_open(id):
			for i in GameData.DIFFICULTIES.size():
				var far := cam.unproject_position(_stops[id].global_position + MapLife.lantern(i) + Vector3.UP * 0.6).distance_to(point)
				if far < nearest:
					nearest = far
					out = [id, i]
	return out

## Goes there and makes it that hard, in one press.
func _press_lantern(id: String, difficulty: int) -> void:
	if not Net.may_enter(id):
		return
	Sound.play("ui_click", null, 0.4)
	lobby.choose_world(id)
	if lobby.difficulty != difficulty:
		lobby.choose_difficulty(difficulty)

## Where a globe is on the screen, for the test bots.
func on_screen(id: String) -> Vector2: return lobby.stage.cam.unproject_position(_stops[id].middle())

## What no button wanted: a press on a globe goes there, dragging looks around, the wheel goes closer.
func hear(event: InputEvent) -> bool:
	if event is InputEventMagnifyGesture:
		var under := eye.ground(event.position)
		eye.pinch(event.factor, event.position)
		_explore(event.position, under)
		return true
	if event is InputEventPanGesture:
		eye.drag(event.position + event.delta * 12.0, event.position)
		_explore()
		return true
	if event is InputEventMouseMotion and _drag != Vector2.INF and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_dragged += event.relative.length()
		if _dragged > LobbyLife.PRESS and _fingers.size() < 2 and not is_showing():
			eye.drag(event.position - event.relative, event.position)
			_explore()
		return true
	if not event is InputEventMouseButton:
		return false
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			var under := eye.ground(event.position)
			var notch: float = event.factor if event.factor > 0.0 else 1.0
			eye.zoom(MapView.STEP * notch * (1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0), event.position)
			_explore(event.position, under)
		return true
	if event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if event.pressed:
		_drag = event.position
		_dragged = 0.0
		return true
	var short := _drag != Vector2.INF and _dragged <= LobbyLife.PRESS and Time.get_ticks_msec() - _last_pinch > 250
	_drag = Vector2.INF
	if short:
		var light := lantern_at(event.position) if Net.is_host() else []
		if light:
			_press_lantern(light[0], light[1])
			return true
		var id := stop_at(event.position)
		var thing := thing_at(event.position) if id == "" else []
		if thing:
			Sound.play("ui_click", null, 0.25)
			thing[3].call(thing[0])
		press(id)
	return short

## Two fingers: apart is closer, and both together drag.
func _touch(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
		return false
	if not event is InputEventScreenDrag or not _fingers.has(event.index):
		return false
	var before := _fingers.values()
	_fingers[event.index] = event.position
	var now := _fingers.values()
	if now.size() != 2:
		return false
	_last_pinch = Time.get_ticks_msec()
	var middle: Vector2 = (now[0] + now[1]) / 2.0
	eye.pinch(maxf(now[0].distance_to(now[1]), 20.0) / maxf(before[0].distance_to(before[1]), 20.0), middle)
	eye.drag((before[0] + before[1]) / 2.0, middle)
	_explore()
	return true

## The keys that only the map has: the menu and the ride.
func _key(event: InputEvent) -> bool:
	if not event.is_pressed() or event.is_echo():
		return false
	var key: int = event.physical_keycode if event is InputEventKey else -1
	var button: int = event.button_index if event is InputEventJoypadButton else -1
	if key == KEY_M or button == JOY_BUTTON_RIGHT_STICK:
		lobby._pages.play.fold(not lobby._pages.play.folded, true)
		Sound.play("ui_click", null, 0.4)
	elif key == KEY_R or button == JOY_BUTTON_BACK:
		lobby._pages.play.choose_ride()
	else:
		return key in [KEY_EQUAL, KEY_MINUS, KEY_KP_ADD, KEY_KP_SUBTRACT, KEY_PAGEUP, KEY_PAGEDOWN]
	return true

## Held keys, triggers and the right stick.
func _look_around(delta: float) -> void:
	if not lobby.can_steer() or is_showing():
		return
	var by := 0.0
	for key in [KEY_EQUAL, KEY_KP_ADD, KEY_PAGEUP]:
		by -= float(Input.is_physical_key_pressed(key))
	for key in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN]:
		by += float(Input.is_physical_key_pressed(key))
	var stick := Vector2.ZERO
	for pad in Input.get_connected_joypads() if Input.get_connected_joypads() else [0]:
		for side in [[JOY_AXIS_TRIGGER_RIGHT, -1.0], [JOY_AXIS_TRIGGER_LEFT, 1.0]]:
			var pull := Input.get_joy_axis(pad, side[0])
			by += pull * side[1] if pull > TRIGGER else 0.0
		var push := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		stick += push if push.length() > TRIGGER else Vector2.ZERO
	if by != 0.0:
		eye.zoom(clampf(by, -1.0, 1.0) * MapView.HOLD * delta)
		_explore()
	if stick != Vector2.ZERO:
		var middle := eye.screen / 2.0
		eye.drag(middle, middle - stick.limit_length() * delta * eye.screen.y * 0.9)
		_explore()

## Somebody looks around: the menu makes room, and what was under the pointer stays there.
func _explore(at := Vector2.INF, spot := Vector3.ZERO) -> void:
	if not lobby._pages.play.folded:
		lobby._pages.play.fold(true)
		frame()
		if at != Vector2.INF:
			eye.hold(at, spot)

func press(id: String) -> void:
	if id == "":
		return
	if Net.may_enter(id) if Net.is_host() else id == lobby.world_id:
		lobby._pages.play.fold(false)
	if not Net.is_host():
		lobby.point_at(id)
	elif Net.may_enter(id):
		if id != lobby.world_id:
			Sound.play("ui_click", null, 0.4)
		lobby.choose_world(id)
	else:
		_shrug(id)
		lobby.tell_locked(id)

# --- Friends point at things ----------------------------------------------------------------------------------

func show_point(slot: int, id: String) -> void:
	if not is_open or not _stops.has(id):
		return
	var old := get_node_or_null("Point%d" % slot)
	if old:
		old.name = "Gone"
		old.queue_free()
	var mark := _finger(GameData.SLOT_COLORS[slot])
	mark.name = "Point%d" % slot
	add_child(mark)
	var high: float = roads.stops[id].at.y + MapStop.HIGH + MapStop.radius() + 0.3
	mark.position = roads.stops[id].at * Vector3(1, 0, 1) + Vector3((slot - 2.5) * 0.4, high, 0)
	var tw := mark.create_tween()
	for i in 4:
		tw.tween_property(mark, "position:y", high + 0.35, POINTS / 8.0).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mark, "position:y", high, POINTS / 8.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mark, "scale", Vector3.ONE * 0.01, 0.15)
	tw.tween_callback(mark.queue_free)
	var toy: CharacterVisual = lobby.stage.toy(slot)
	if toy and toy.life:
		toy.life.feel("joy", 1.5)

## A drawing pin, point down, in the colour of whoever put it there.
static func _finger(color: Color) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = LevelKit.new().lathe([[0.0, 0.0, Color("c9d3e6")], [0.05, 0.4, Color("c9d3e6")], [0.3, 0.42, color], [0.24, 0.56, color], [0.17, 0.8, color.lightened(0.1)], [0.34, 0.92, color.lightened(0.15)], [0.3, 1.02, color.lightened(0.2)], [0.0, 1.04, color.lightened(0.2)]], 16).mesh()
	return out

# --- Every frame ------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_open:
		return
	if _steers():
		_read_steering(delta)
	else:
		_way_before = Vector2.INF
	_look_around(delta)
	frame()
	room.live(delta, eye.wide)
	life.live(delta)
	goal.live(delta, eye.wide)
	land.live(delta, eye.wide)
	for id in _stops:
		_stops[id].keep(_in_sight(_stops[id].middle()), id == _at and eye.wide < 0.35, delta, eye.wide > 0.75)
	_place_signs(delta)

func _in_sight(spot: Vector3) -> bool:
	var on: Vector2 = lobby.stage.cam.unproject_position(spot)
	var edge: float = eye.screen.y * MapStop.radius() / maxf(lobby.stage.cam.now.height, 1.0) * 1.3
	return Rect2(Vector2.ZERO, eye.screen).grow(edge).has_point(on)

## The camera stays with the party and where you drag it until the next ride.
func frame() -> void:
	eye.screen = get_viewport().get_visible_rect().size
	eye.card = lobby.card_width() + 24.0 if lobby.card_width() > 0.0 else 0.0
	eye.top = lobby.BEAM if lobby.bar_shown() else 0.0
	eye.low = lobby._pages.play.ribbon_rect().size.y
	eye.follow = roads.stops[_at].at
	if _looks_at != "":
		eye.follow = roads.stops[_looks_at].at
	elif party.is_riding():
		eye.follow = party.middle() + party.heading() * float(Settings.get_value("cam_lead"))
	lobby.stage.cam.view(eye.camera(PLACE))
	_blur_near(eye.wide > 0.85)
	var sun: DirectionalLight3D = lobby.stage.day._sun
	if sun:      # no further than one can see from here
		sun.directional_shadow_max_distance = 78.0 if eye.wide > 0.62 else 48.0

## The first look is at everything; then the eye glides down to the party.
func _look_from_afar() -> void:
	var goes := eye.wide
	eye.wide = 1.0
	frame()
	lobby.stage.cam.jump()
	eye.wide = goes
	frame()
	if DisplayServer.get_name() == "headless":
		lobby.stage.cam.jump()

## Shadows reach further here, and what is right in front of the lens is out of focus.
func _light(on: bool) -> void:
	var sun: DirectionalLight3D = lobby.stage.day._sun
	if sun:
		sun.directional_shadow_max_distance = 78.0 if on else 48.0
	_blur_near(on)

func _blur_near(on: bool) -> void:
	var lens: CameraAttributesPractical = lobby.stage.cam.attributes
	on = on and Settings.get_value("blur")
	if lens.dof_blur_near_enabled != on:
		lens.dof_blur_near_enabled = on
	lens.dof_blur_near_distance = 27.0
	lens.dof_blur_near_transition = 5.0

# --- Signs ----------------------------------------------------------------------------------------------------

## What signs must not cover: globes, the train, the album and the lens.
func obstacles() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var cam: Camera3D = lobby.stage.cam
	var right := cam.global_basis.x
	for id: String in _stops:
		var middle: Vector3 = _stops[id].middle()
		var on := cam.unproject_position(middle)
		var r := on.distance_to(cam.unproject_position(middle + right * MapStop.radius()))
		var foot := cam.unproject_position(_stops[id].global_position + Vector3(0, MapStop.FOOT, 1.3))
		out.append(Rect2(on - Vector2(r, r), Vector2(2.0 * r, maxf(foot.y - on.y + r, 2.0 * r))))
	if party.ride:      # the ride with everybody in it
		var box := Rect2()
		for x: float in [-1.6, 1.6]:
			for y: float in [0.0, 3.6]:
				for z: float in [-2.7, 2.7]:
					var on := cam.unproject_position(party.ride.to_global(Vector3(x, y + party.ride.hovers, z)))
					box = box.expand(on) if box.has_area() or box.position != Vector2.ZERO else Rect2(on, Vector2.ONE)
		out.append(box.grow_individual(-box.size.x * 0.06, 0, -box.size.x * 0.06, 0))
	if goal.points():
		var low := cam.unproject_position(goal.global_position + goal.tip())
		var high := cam.unproject_position(goal.global_position + goal.tip() + Vector3.UP * 2.3)
		var half := (low.y - high.y) * 0.3
		out.append(Rect2(low.x - half, high.y, 2.0 * half, low.y - high.y))
	if LobbyKit.touch():
		out.append(lobby._emote.get_global_rect().grow(3.0))
	for shelf in lobby._main.get_children():
		if shelf is LobbyKeepsakes:
			for b: Control in shelf._signs.get_children():
				out.append(b.get_global_rect().grow(3.0))
	return out

## Touching its globe: above it, at its foot or beside it; from close by it may also hang in front of the country.
## Where names don't fit that near, and on phones wherever the whole bench is seen, the number alone stays there.
func _place_signs(delta := 1.0) -> void:
	var cam: Camera3D = lobby.stage.cam
	var open := Rect2(4.0, eye.top + 6.0, _sheet.size.x - (lobby.card_width() + 24.0 if lobby.card_width() > 0.0 else 0.0) - 8.0, 0)
	open.size.y = _sheet.size.y - open.position.y - (12.0 if LobbyKit.touch() else 44.0)
	var things := obstacles()
	var ribbon: Rect2 = lobby._pages.play.ribbon_rect()
	if ribbon.has_area():
		things.append(ribbon)
	var taken: Array[Rect2] = []
	var order := _signs.keys()
	order.sort_custom(func(a, b): return int(a == lobby.world_id) > int(b == lobby.world_id))
	var far: bool = float(cam.now.height) > 15.0
	var short: bool = LobbyKit.touch() and eye.wide > 0.72
	for id: String in order:
		var tag: MapSign = _signs[id]
		var chosen: bool = id == lobby.world_id
		tag.brief = far and not chosen
		var ball: Rect2 = things[_stops.keys().find(id)]
		var best := []
		if open.grow(20.0).intersects(ball):
			tag.again -= delta
			for tiny: bool in ([true] if short and not chosen else [true, false, true] if tag.tiny and tag.again > 0.0 else [false, true]):
				if tiny and not tag.tiny:
					tag.again = 0.6
				tag.tiny = tiny
				best = _hang(tag, ball, open, things, taken, far)
				if best:
					break
		if best:
			var jumps: bool = best[0] != tag.spot and tag.visible
			tag.spot = best[0]
			if jumps:
				tag.modulate.a = 0.0
			tag.position = best[1].position
			taken.append(best[1])
		tag.visible = not best.is_empty()
		tag.modulate.a = move_toward(tag.modulate.a, 1.0, delta * 5.0) if best else 0.0

## [which spot, where] for a sign, or [] if it would cover something everywhere.
func _hang(tag: MapSign, ball: Rect2, open: Rect2, things: Array[Rect2], taken: Array[Rect2], far: bool) -> Array:
	var cam: Camera3D = lobby.stage.cam
	var stop: Vector3 = _stops[tag.world_id].global_position
	var size := tag.get_combined_minimum_size()
	var middle := ball.get_center().x - size.x / 2.0
	var side := size.x / 2.0 - ball.size.x * 0.3      # still over the glass, but moved to the left or right
	var above := ball.position.y - size.y - 4.0
	var below := ball.end.y + 3.0
	var high := cam.unproject_position(stop + Vector3(0, MapStop.HIGH, 0)).y - size.y / 2.0
	var where: Array[Vector2] = [Vector2(middle, above), Vector2(middle, below), Vector2(middle - side, above), Vector2(middle + side, above),
		Vector2(middle - side, below), Vector2(middle + side, below), Vector2(ball.position.x - size.x - 5.0, high), Vector2(ball.end.x + 5.0, high)]
	if not far:
		var front := cam.unproject_position(stop + Vector3(0, 0, MapLand.PLACE + 0.1))
		where.append_array([front - Vector2(size.x / 2.0, 0), front + Vector2(-size.x / 2.0, 34.0), front - Vector2(size.x, -8.0), front + Vector2(0, 8.0)])
	for k in [tag.spot] + range(where.size()):      # where it hangs already is best
		if k >= where.size():
			continue
		var box := Rect2(_inside(where[k], size, open).round(), size)
		if far and not box.grow(9.0).intersects(ball):      # pushed away from it by the edge of the screen
			continue
		if not things.any(func(r): return r.grow(-2.0).intersects(box)) and not taken.any(func(r): return r.grow(3.0).intersects(box)):
			return [k, box]
	return []

static func _inside(at: Vector2, size: Vector2, open: Rect2) -> Vector2:
	return at.clamp(open.position, (open.end - size).max(open.position))
