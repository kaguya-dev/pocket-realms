class_name WorldMap
extends Node3D
## The map in the lobby: snow globes on the workbench, joined by roads, and the party walking between them.
## The host's choice (lobby.world_id) is all that travels over the network; everybody's toys walk there on
## their own PC, so whoever comes late simply sees them stand at the right place.
## The card beside it is the Play page itself.

const PLACE := Vector3(300, 0, 0)      ## on the same workbench, but far from the stands
const HIGH := 8.6              ## how much of the map fits into the height of the picture
const LIFT := 12.6             ## the camera looks down at it
const SLANT := 1.27            ## what the slant adds to its distance
const AGAIN := 0.34            ## seconds until a held direction counts once more
const POINTS := 3.0            ## seconds a friend's finger stays
const FINGER := 40.0

var lobby: Node
var roads := MapRoads.new()
var party := MapParty.new()
var is_open := false
var _stops := {}               ## world id -> MapStop
var _ways: Array[MapWay] = []
var _signs := {}               ## world id -> MapSign
var _sheet: Control            ## what the signs lie on
signal built
var is_built := false
var _began := false
var _at := ""                  ## where the party goes or stands
var _held := 0.0
var _way_before := Vector2.ZERO
var _pan := Vector2.ZERO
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
	var land := MapLand.new(roads)
	add_child(land)
	for part in land.parts():
		part.call()
		await _breath()
	for road in roads.roads:
		_ways.append(MapWay.new(road))
		add_child(_ways[-1])
	await _breath()
	for id: String in roads.stops:
		_stops[id] = MapStop.new(id, roads.stops[id].at)
		add_child(_stops[id])
		await _breath()
	add_child(party)
	party.position.y = MapWay.HIGH
	party.arrived.connect(_on_arrived)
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
	_pan = Vector2.ZERO
	_way_before = Vector2.INF      # a direction that is held already doesn't count
	lobby.stage.lend(true)
	party.gather()
	_at = lobby.world_id
	party.stand_at(roads.stops[_at].at)
	put_signs(on)
	var fresh := _fresh()
	_lay_roads(fresh)
	refresh()
	frame()
	lobby.stage.cam.jump()
	if fresh:
		_introduce(fresh)

func close() -> void:
	if not is_open:
		return
	_end_show()
	is_open = false
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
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

## Something changed: friends, what the host picked, what is open.
func refresh(worlds := roads.open) -> void:
	if not is_open:
		return
	var more: bool = worlds.any(func(w): return not w in roads.open)
	roads.open = worlds
	if more:
		_lay_roads([])
	party.gather()
	for id: String in _stops:
		var covered: bool = not roads.is_open(id) or id in _waiting
		_signs[id].show_state(id == lobby.world_id, "" if not covered else _why(id))
		if _stops[id].is_covered() != covered or not is_showing():
			_stops[id].show_state(covered, MapSign.is_done(id))
	if lobby.world_id != _at:
		_go(lobby.world_id)

func _why(id: String) -> String:
	if Net.is_host() and not Net.may_enter(id):
		return MapSign.missing(id)
	return " " if roads.is_open(id) else LobbyKit.t("%s hasn't opened it yet") % lobby.host_name()

func _lay_roads(hidden: Array) -> void:
	for way in _ways:
		var shut: bool = way.road.from in hidden or way.road.to in hidden
		way.unroll(1.0 if roads.is_road_open(way.road) and not shut else 0.0)

func _go(id: String) -> void:
	var from := _at
	_at = id
	_pan = Vector2.ZERO
	var way := roads.walk(from, id)
	if party.is_walking():
		way = _turn_round(from, id)
	party.walk(way)

## In the middle of a road: on to its end or back to its beginning, whichever is shorter.
func _turn_round(to: String, id: String) -> PackedVector3Array:
	var ahead := party.rest()
	var on := ahead.duplicate()
	on.append_array(roads.walk(to, id))
	var best: PackedVector3Array = on
	for other: String in roads.stops:
		var back := party.back_to(roads.stops[other].at)
		if back.is_empty():
			continue
		back.append_array(roads.walk(other, id))
		if MapRoads.length(back) < MapRoads.length(best):
			best = back
	return best

func _on_arrived() -> void:
	if is_open:
		lobby.map_arrived()

# --- A world that opens for the first time ----------------------------------------------------------------

## Open now, but never seen like that on this PC. Worlds that were always open have nothing to tell.
func _fresh() -> Array:
	var out := roads.open.filter(func(w): return GameData.world(w).has("unlock") and Profile.is_unlocked(w) and not "map_" + w in Profile.account.scenes)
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
	if fresh or _held > AGAIN and not party.is_walking():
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

## Where a globe is on the screen, for the test bots.
func on_screen(id: String) -> Vector2: return lobby.stage.cam.unproject_position(_stops[id].middle())

## What no button wanted: a press on a globe goes there, dragging looks around.
func hear(event: InputEvent) -> bool:
	if event is InputEventMouseMotion and _drag != Vector2.INF and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_dragged += event.relative.length()
		if _dragged > LobbyLife.PRESS:
			_pan -= event.relative * HIGH / get_viewport().get_visible_rect().size.y * Vector2(1.0, 1.6)
		return true
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if event.pressed:
		_drag = event.position
		_dragged = 0.0
		return true
	var short := _drag != Vector2.INF and _dragged <= LobbyLife.PRESS
	_drag = Vector2.INF
	if short:
		press(stop_at(event.position))
	return short

func press(id: String) -> void:
	if id == "":
		return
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
	var high := MapStop.HIGH + MapStop.radius() + 0.3
	mark.position = roads.stops[id].at + Vector3((slot - 2.5) * 0.36, high, -MapStop.BACK)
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
	frame()
	var middle: float = lobby.stage.cam.now.focus.x
	for id in _stops:
		_stops[id].keep(middle, delta)
	_place_signs()

## The camera stays with the party, looks a little ahead, and stays where you drag it until the next walk.
func frame() -> void:
	var focus := party.front()
	if _looks_at != "":
		focus = roads.stops[_looks_at].at
	var high := HIGH
	if party.is_walking():
		focus += party.heading() * 1.1 * float(Settings.get_value("cam_lead"))
		if Settings.get_value("cam_sway"):
			high *= 1.05
	else:
		_hold_pan(focus)
		focus += Vector3(_pan.x, 0, _pan.y)
	var free: float = 1.0 - (lobby.card_width() + 24.0) / get_viewport().get_visible_rect().size.x
	lobby.stage.cam.view({"focus": PLACE + focus + Vector3(0, 0.9, -1.0), "height": high, "lift": LIFT, "free": 1.0 - (1.0 - free) * SLANT, "sharp": 9.0})

func _hold_pan(from: Vector3) -> void:
	var low := Vector2.INF
	var top := -Vector2.INF
	for id in roads.stops:
		low = low.min(Vector2(roads.stops[id].at.x, roads.stops[id].at.z))
		top = top.max(Vector2(roads.stops[id].at.x, roads.stops[id].at.z))
	_pan = _pan.clamp(low - Vector2(from.x, from.z), top - Vector2(from.x, from.z))

## Under the mats, inside the part of the screen the card leaves open.
func _place_signs() -> void:
	var cam: Camera3D = lobby.stage.cam
	var free: float = _sheet.size.x - lobby.card_width() - 24.0
	for id: String in _signs:
		var tag: MapSign = _signs[id]
		var at := cam.unproject_position(global_position + roads.stops[id].at + Vector3(0, 0, 1.35)) - _sheet.global_position
		tag.position = (at - Vector2(tag.size.x / 2.0, 0)).round()
		if at.x > 0.0 and at.x < free:      # its globe is in sight, so its name should be, too
			tag.position.x = clampf(tag.position.x, 4.0, maxf(free - tag.size.x, 4.0))
		tag.visible = at.x < free + 30.0 and at.x > 0.0 and tag.position.y < _sheet.size.y and tag.position.y > lobby.BEAM - 20.0
