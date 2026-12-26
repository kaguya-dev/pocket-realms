class_name PhotoMode
extends CanvasLayer
## Taking pictures: a camera that flies around a little, poses, frames and stickers, saved to the user's
## pictures folder. Three places offer it when nobody can come to harm: on a mission you play alone (it
## stops the game), on the stage of the results, and in the lobby. Nobody else notices.

signal closed

const FRAMES := ["No frame", "Paper print", "Stitched cloth", "Snow globe", "Film strip"]
const STICKERS := ["heart", "star", "crown", "note", "key", "cog", "bolt", "tick", "tock"]
const EXTRA := {"proud": ["Stand proud", "2H_Melee_Idle"], "strike": ["Weapon up", "Idle"], "sit": ["Sit down", "Sit_Floor_Idle"], "lie": ["Lie down", "Lie_Idle"], "jump": ["In the air", "Jump_Idle"]}
const MOST := 24               ## stickers on one picture
const FLY := 5.0               ## metres per second
const TURN := 0.0045           ## radians per pixel

static var is_open := false     ## the pointer is a hand and not an aim meanwhile
static var folder := ""        ## tests save somewhere else

var toys: Array[CharacterVisual] = []
var cam: Camera3D
var middle := Vector3.ZERO     ## the camera looks at something near here
var reach := 7.0               ## how far from it
var far := 11.0
var swing := PI                ## how far to either side of the front it may turn
var front := 0.0

var _look := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.32
var _away := 6.0
var _stage: ResultsStage
var _before: Camera3D
var _stops := false            ## the game stands still behind it
var _root := Control.new()
var _sheet := PhotoSheet.new() ## frame and stickers: part of the picture
var _tools := Control.new()    ## and what is not
var _poses: Array = []
var _pose := 0
var _frame := 0
var _pose_words: Label
var _frame_words: Label
var _note: PanelContainer
var _snap: Button
var _fingers := {}
var _turning := false
var _busy := false
var _kept := {}                ## toy -> how it stood

# --- Where it can be used ----------------------------------------------------------------------

## Whether a mission may stop for a picture: only for one person (bots don't mind), and not in the middle of a film.
static func allowed(world: Node) -> bool:
	return Bots.people().size() == 1 and not world.over and not Cinema.is_on() and world.local_player() != null

static func in_mission(world: Node) -> PhotoMode:
	var out := PhotoMode.new()
	var me: Player = world.local_player()
	out.toys = [me.visual]
	out.middle = me.global_position + Vector3.UP * 1.2
	out._yaw = GameCamera.YAW
	out._stops = true
	return out

static func on_stage(stage: ResultsStage) -> PhotoMode:
	var out := PhotoMode.new()
	out._stage = stage
	out.cam = stage.cam
	out.toys = stage.toys()
	var many := out.toys.size() > 4      # some stand on a box behind, and all of them jump
	out.middle = Vector3(0, 2.0 if many else 1.5, 0.6)
	out.reach = 3.6
	out.far = 14.0 if many else 12.5
	out._away = 12.4 if many else 10.0
	out._pitch = 0.16
	out.swing = 0.95
	return out

static func in_lobby(stage: LobbyStage) -> PhotoMode:
	var out := PhotoMode.new()
	for slot in Net.MAX_PLAYERS:
		if stage.toy(slot):
			out.toys.append(stage.toy(slot))
	out.middle = Vector3(0, 1.7, 0.4)
	out.reach = 6.0
	out.far = 13.0
	out._away = 10.0
	out._pitch = 0.16
	out.swing = 0.8
	return out

func _init() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	is_open = true
	_look = middle
	front = _yaw
	_poses = [["", "As it was"]]
	for id in Emotes.ids():
		_poses.append([id, Emotes.title(id)])
	for id in EXTRA:
		_poses.append([id, EXTRA[id][0]])
	for toy in toys:
		_kept[toy] = [toy.process_mode, toy.rotation.y, toy._loop]
		toy.process_mode = Node.PROCESS_MODE_ALWAYS
	if _stage:
		_stage.held = true
	else:
		_before = get_viewport().get_camera_3d()
		cam = Camera3D.new()
		cam.fov = 38.0
		cam.far = 300.0
		cam.cull_mask &= ~Cinema.TAGS
		cam.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(cam)
		cam.make_current()
	if _stops:
		get_tree().paused = true
		RenderingServer.global_shader_parameter_set("hero_pos", Vector3(0, -100, 0))      # trees stay whole
		Net.players_changed.connect(_company)
	_build()
	_place(0.0)

## A friend is back: the game can't stand still any more.
func _company() -> void:
	if Bots.people().size() > 1:
		close()

## In the lobby somebody may leave, or change their toy, while you look around.
func _here() -> Array: return toys.filter(func(toy): return is_instance_valid(toy) and _kept.has(toy))

func close() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	closed.emit()

func _exit_tree() -> void:
	is_open = false
	for toy in _here():
		if _kept.has(toy):
			_strike(toy, "")
			toy.process_mode = _kept[toy][0]
			toy.rotation.y = _kept[toy][1]
	if _stage:
		_stage.held = false
	elif is_instance_valid(_before) and _before.is_inside_tree():
		_before.make_current()
	if _stops:
		get_tree().paused = false

# --- The camera ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta / Engine.time_scale, 0.05)
	if not _busy:
		_place(delta)
	for toy in _here():
		if _pose > 0 and Emotes.KINDS.has(_poses[_pose][0]) and toy.emote == null:
			toy.show_emote(_poses[_pose][0])      # again and again, until the picture is taken

func _place(delta: float) -> void:
	var held := _sheet.active()
	var walk := Vector2(_axis(JOY_AXIS_LEFT_X) + _key(KEY_D) - _key(KEY_A), _axis(JOY_AXIS_LEFT_Y) + _key(KEY_S) - _key(KEY_W))
	var spin := Vector2(_axis(JOY_AXIS_RIGHT_X), _axis(JOY_AXIS_RIGHT_Y))
	var lift := _key(KEY_E) - _key(KEY_Q) + _button(JOY_BUTTON_RIGHT_SHOULDER) - _button(JOY_BUTTON_LEFT_SHOULDER)
	var zoom := _axis(JOY_AXIS_TRIGGER_LEFT) - _axis(JOY_AXIS_TRIGGER_RIGHT)
	if held:      # a sticker in the hand moves instead
		_sheet.move(walk * delta * 420.0, 1.0 - zoom * delta * 1.4, (spin.x + lift) * delta * 2.0)
	else:
		_look += (Vector3(walk.x, 0, walk.y).rotated(Vector3.UP, _yaw) + Vector3.UP * lift * 0.6) * FLY * delta
		_yaw -= spin.x * delta * 1.8
		_pitch += spin.y * delta * 1.2
		_away *= 1.0 + zoom * delta * 1.2
	_settle()
	cam.global_position = _eye()
	cam.look_at(_look)

func _settle() -> void:
	_yaw = front + clampf(wrapf(_yaw - front, -PI, PI), -swing, swing) if swing < PI else _yaw
	_pitch = clampf(_pitch, -0.12, 1.25)
	_away = clampf(_away, 2.2, far)
	var off := _look - middle
	var flat := Vector3(off.x, 0, off.z).limit_length(reach)
	_look = middle + Vector3(flat.x, clampf(off.y, -0.9, 4.0), flat.z)

## Never under the floor, nor inside a wall or a tree.
func _eye() -> Vector3:
	var way := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	var eye := _look + way * _away
	if _stops:
		var hit := cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_look, eye, 1))
		if hit:
			eye = hit.position - way * 0.3
	eye.y = maxf(eye.y, middle.y - 0.9)
	return eye

static func _axis(which: JoyAxis) -> float:
	var v := Input.get_joy_axis(0, which)
	return v if absf(v) > 0.2 else 0.0

static func _button(which: JoyButton) -> float: return 1.0 if Input.is_joy_button_pressed(0, which) else 0.0

static func _key(which: Key) -> float: return 1.0 if Input.is_physical_key_pressed(which) else 0.0

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()      # the sticks fly; the cross walks through the buttons
	elif event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _sheet.active():
			_sheet.drop()
		else:
			Sound.play("ui_back")
			close()
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E]:
		get_viewport().set_input_as_handled()

## What no button took: turning, zooming, moving a sticker.
func _on_canvas(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
		if event.pressed and _fingers.size() == 1:
			_sheet.pick(event.position)
	elif event is InputEventScreenDrag:
		_drag_finger(event)
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton:
		var turn := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0.0
		if turn and event.pressed:
			if _sheet.active():
				_sheet.move(Vector2.ZERO, 1.0 + turn * 0.1, 0.0)
			else:
				_away *= 1.0 - turn * 0.09
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_turning = event.pressed
			if event.pressed:
				_sheet.pick(event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_sheet.remove(event.position)
	elif event is InputEventMouseMotion and _turning:
		_drag(event.relative)

func _drag(by: Vector2) -> void:
	if _sheet.active():
		_sheet.move(by, 1.0, 0.0)
	else:
		_yaw -= by.x * TURN
		_pitch += by.y * TURN

## One finger turns, two zoom and move.
func _drag_finger(event: InputEventScreenDrag) -> void:
	if _fingers.size() < 2 or not _fingers.has(event.index):
		_drag(event.relative)
		_fingers[event.index] = event.position
		return
	var other: Vector2 = _fingers[_fingers.keys().filter(func(i): return i != event.index)[0]]
	var was: Vector2 = _fingers[event.index]
	var grown := other.distance_to(event.position) / maxf(other.distance_to(was), 20.0)
	_fingers[event.index] = event.position
	if _sheet.active():
		_sheet.move(Vector2.ZERO, grown, (event.position - other).angle() - (was - other).angle())
		return
	_away /= clampf(grown, 0.8, 1.25)
	var by := event.relative * 0.5 * _away * 0.0016
	_look += Vector3(-by.x, 0, 0).rotated(Vector3.UP, _yaw) + Vector3.UP * by.y

# --- Tools -----------------------------------------------------------------------------------------

func _build() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = LobbyKit.theme()
	_root.gui_input.connect(_on_canvas)
	add_child(_root)
	_root.add_child(_sheet)
	Handheld.keep_safe(_tools)
	_tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_tools)
	var desk := LobbyKit.board(LobbyKit.DARK_OAK, 10, 18)
	_tools.add_child(desk)
	desk.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	desk.grow_horizontal = Control.GROW_DIRECTION_BOTH
	desk.grow_vertical = Control.GROW_DIRECTION_BEGIN
	desk.offset_bottom = -10
	var rows := LobbyKit.column(8)
	desk.add_child(rows)
	var top := LobbyKit.row(16)
	rows.add_child(top)
	_pose_words = _chooser(top, "Pose", _next_pose)
	_frame_words = _chooser(top, "Frame", _next_frame)
	_snap = LobbyKit.go_button("Take the photo", 22)
	_snap.pressed.connect(snap)
	top.add_child(_snap)
	var back := LobbyKit.sign_button("back", UiKit.SAND, 52.0, "Back", "ui_back")
	back.pressed.connect(close)
	top.add_child(back)
	var line := LobbyKit.row(5)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(line)
	for kind in STICKERS:
		var b := LobbyKit.button("", UiKit.CREAM, 16)
		b.custom_minimum_size = Vector2.ONE * LobbyKit.tap(46)
		var picture := Control.new()
		LobbyKit.fill(b, picture, Vector4.ZERO)
		picture.draw.connect(func(): PhotoSheet.sticker(picture, kind, picture.size / 2.0, picture.size.y * 0.3, 0.0))
		b.pressed.connect(func(): _sheet.add(kind))
		line.add_child(b)
	var off := LobbyKit.sign_button("cross", UiKit.CORAL, 46.0, "Take the last sticker off")
	off.pressed.connect(_sheet.undo)
	line.add_child(off)
	_say(_help())
	_show_words()
	_snap.grab_focus.call_deferred(InputMode.is_touch())

func _help() -> String:
	if InputMode.is_touch():
		return "Drag to look around, pinch to come closer."
	if InputMode.is_pad():
		return "Sticks fly and turn, triggers zoom."
	return "Drag to turn, scroll to zoom, WASD to fly."

func _chooser(line: HBoxContainer, what: String, turn: Callable) -> Label:
	var left := LobbyKit.sign_button("left", UiKit.SAND, 46.0)
	left.pressed.connect(turn.bind(-1))
	line.add_child(left)
	var col := LobbyKit.column(-4)
	col.custom_minimum_size.x = 128
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var head := UiKit.label(what, UiKit.SMALL, Color(UiKit.CREAM, 0.75))
	var words := UiKit.sign_text("", 19, UiKit.CREAM)
	for label: Label in [head, words]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(label)
	line.add_child(col)
	var right := LobbyKit.sign_button("right", UiKit.SAND, 46.0)
	right.pressed.connect(turn.bind(1))
	line.add_child(right)
	return words

func _show_words() -> void:
	_pose_words.text = _poses[_pose][1]
	_frame_words.text = FRAMES[_frame]

func _next_pose(by: int) -> void:
	_pose = posmod(_pose + by, _poses.size())
	for toy in _here():
		_strike(toy, _poses[_pose][0])
	_show_words()

func _next_frame(by: int) -> void:
	_frame = posmod(_frame + by, FRAMES.size())
	_sheet.frame = _frame
	_show_words()

## Everybody turns to the camera and holds the pose.
func _strike(toy: CharacterVisual, id: String) -> void:
	toy.emote = null
	toy._lay_down(false)
	toy._body.rotation.y = 0.0
	toy._busy = false
	var base: String = EXTRA[id][1] if EXTRA.has(id) else "Idle" if id != "" else _kept[toy][2]
	toy._loop = ""
	toy.loop(base if base != "" else "Idle")
	if id != "" and cam:
		var to := cam.global_position - toy.global_position
		toy.global_rotation.y = atan2(to.x, to.z)
	if id == "strike":
		ResultsStage.stop_at(toy, "1H_Melee_Attack_Chop", 0.3)
	elif Emotes.KINDS.has(id):
		toy.show_emote(id)

func _say(words: String, stay := 5.0) -> void:
	if is_instance_valid(_note):
		_note.queue_free()
	_note = LobbyKit.paper(LobbyKit.PAPER, 10)
	var label := UiKit.label(words, UiKit.BODY)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_child(label)
	LobbyKit.ignore_mouse(_note)
	_tools.add_child(_note)
	_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note.offset_top = 14
	var tw := _note.create_tween()
	tw.tween_interval(stay)
	tw.tween_property(_note, "modulate:a", 0.0, 0.5)

# --- The picture -------------------------------------------------------------------------------------

## The user's own pictures folder, or the game's when that can't be written to.
static func place() -> String:
	if folder != "":
		return folder
	var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) if Settings._keep else ""      # test players leave nothing behind
	return pictures.path_join("Pocket Realms") if pictures != "" else ProjectSettings.globalize_path("user://photos")

func snap() -> void:
	if _busy:
		return
	_busy = true
	_sheet.drop()
	_tools.visible = false
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	var image := get_viewport().get_texture().get_image()
	_tools.visible = true
	Sound.play("ui_click")
	_flash()
	var file := "Pocket Realms %s.png" % Time.get_datetime_string_from_system(false, true).replace(":", ".")
	var told := [""]
	# Writing takes longer than a frame, so not on the main thread.
	var job := WorkerThreadPool.add_task(func(): told[0] = _write(image, file))
	while not WorkerThreadPool.is_task_completed(job):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(job)
	_busy = false
	if not is_inside_tree():
		return
	_say(LobbyKit.t("Saved in %s") % told[0] if told[0] != "" else "The photo could not be saved.", 6.0)
	_snap.grab_focus(InputMode.is_touch())

static func _write(image: Image, file: String) -> String:
	if image == null:
		return ""
	for where in [place(), ProjectSettings.globalize_path("user://photos")]:
		if DirAccess.make_dir_recursive_absolute(where) == OK and image.save_png(where.path_join(file)) == OK:
			return where
	return ""

## A soft blink, not a bang.
func _flash() -> void:
	var white := ColorRect.new()
	white.color = Color(1, 1, 1, 0.45)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(white)
	var tw := white.create_tween()
	tw.tween_property(white, "color:a", 0.0, 0.35)
	tw.tween_callback(white.queue_free)
