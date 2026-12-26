extends CanvasLayer
## The game's own mouse pointer. Some desktops hide the system one while you type, and WASD is typing,
## so the game draws it: a wind-up arrow in menus, a glove over buttons, an aim ring in missions.
## Gone while a gamepad or fingers are used (InputMode), and during films.

const SIZES := {"small": 0.9, "normal": 1.2, "large": 1.7}
const ABOVE_ALL := 2000            ## popups and tooltips sit on layer 1024
const EDGE := 60.0                 ## a pointer that leaves from further inside was hidden, not moved out

var art := PointerArt.new()
var _inside := false
var _pixel := Vector2.ZERO         ## where the last mouse event was, in window pixels, so a resize keeps it in place
var _early := Vector2.ZERO         ## where the screen said the mouse was when this frame began
var _holding := false              ## dragging something that isn't a control
var _squash: Tween
var _told := ""                    ## the last state that went to the log
var _lines := 0
var _drawn := DisplayServer.get_name() != "headless"
var _in_pictures := _is_for_pictures()      ## test pictures have no hand on the mouse: the ring would sit in the middle, on somebody's face

## Where the mouse points, as the last mouse event told it. (Asking the window goes wrong when
## it was moved without the game hearing of it.)
func at() -> Vector2: return get_viewport().get_screen_transform().affine_inverse() * _pixel

func _ready() -> void:
	_pixel = get_viewport().get_screen_transform() * get_viewport().get_mouse_position()
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = -1000
	layer = ABOVE_ALL
	art.visible = false
	add_child(art)
	set_process(_drawn)
	if _drawn:
		RenderingServer.frame_pre_draw.connect(_follow)

static func _is_for_pictures() -> bool:
	var scene := " ".join(OS.get_cmdline_args())
	return "res://dev/" in scene and not "pointer_peek" in scene and not "--pointer=1" in " ".join(OS.get_cmdline_user_args())

func _exit_tree() -> void:
	if _drawn:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_MOUSE_ENTER: _inside = true
		NOTIFICATION_WM_MOUSE_EXIT:
			# Losing the pointer in the middle of the window means the desktop took it away. Keep ours.
			var view := get_viewport().get_visible_rect()
			_inside = view.grow(-EDGE).has_point(at())

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_make_way(event.position)
		_inside = true
		_pixel = get_viewport().get_screen_transform() * event.position
	if _drawn and event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_press(event.pressed)
		if event.button_index == MOUSE_BUTTON_LEFT:
			_holding = event.pressed and _can_grab()

## A tooltip lies over the things next to what it explains, and swallowed every press on them. It goes as soon as the
## pointer touches it. (It says presses go through it, but the engine only keeps that promise for real windows.)
func _make_way(at_: Vector2) -> void:
	for tip in get_viewport().get_embedded_subwindows():
		if tip.visible and tip.get_flag(Window.FLAG_MOUSE_PASSTHROUGH) and Rect2(tip.position, tip.size).has_point(at_):
			tip.hide()

func _press(down: bool) -> void:
	if _squash:
		_squash.kill()
	_squash = create_tween()
	if not down:
		_squash.tween_property(art, "squash", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	elif art.kind in ["aim", "calm"]:      # the ring pops outwards on every click
		art.squash = Vector2.ONE * 1.35
		_squash.tween_property(art, "squash", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT)
	else:
		_squash.tween_property(art, "squash", Vector2(0.94, 0.8), 0.05)

func _process(_delta: float) -> void:
	_early = DisplayServer.mouse_get_position()
	var ours := _inside and get_window().has_focus()
	var mode := Input.MOUSE_MODE_HIDDEN if ours else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode
	art.visible = ours and InputMode.is_mouse() and not _in_pictures and not OpeningLogo.showing and (not Cinema.is_on() or _votes())
	_note()
	if art.visible:
		art.show_kind(_kind(), _tint())

## The mouse sometimes stops on some desktops. The game's log then tells what it believed at that moment.
func _note() -> void:
	var state := "inside=%s focus=%s using=%s" % [_inside, get_window().has_focus(), InputMode.Kind.keys()[InputMode.now]]
	if state != _told and _lines < 300:
		_told = state
		_lines += 1
		print("Pointer at %d s: %s" % [Time.get_ticks_msec() / 1000, state])

## In a film there is something to click only while the party votes, and only for a hand on the mouse.
func _votes() -> bool:
	return Net.world != null and Net.world.mission.vote.is_shared() and Time.get_ticks_msec() - InputMode._mouse_moved < 2000

func _kind() -> String:
	if _aiming():
		return "aim" if Hud.shoots() else "calm"
	if _holding:
		return "fist"
	var over := get_viewport().gui_get_hovered_control()
	if over == null:
		return "hand" if _can_press() else "palm" if _can_grab() else "arrow"
	var usable: bool = not over.disabled if over is BaseButton else over.focus_mode == Control.FOCUS_ALL and not over is ScrollContainer
	return "hand" if usable else "arrow"

func _aiming() -> bool:
	return Net.world != null and not Cinema.is_on() and Net.world.is_inside_tree() and not Net.world.hud.has_menu() and not PhotoMode.is_open

func _can_grab() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.has_method("can_turn_toy") and scene.can_turn_toy() and get_viewport().gui_get_hovered_control() == null

func _can_press() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.has_method("can_press") and scene.can_press(at())

func _tint() -> Color:
	var mine: Dictionary = Net.players.get(Net.my_id(), {})
	return GameData.SLOT_COLORS[mine.get("slot", 0)]

## Runs right before the picture is drawn. The mouse moved on since the frame began, so that
## last bit is added: it takes most of the lag out.
func _follow() -> void:
	if not art.visible:
		return
	var stretch := get_viewport().get_screen_transform().get_scale().x
	var since := Vector2(DisplayServer.mouse_get_position()) - _early
	art.position = at() + since / stretch
	# Grows with the window, but never gets tiny in a small one.
	art.scale = art.squash * SIZES[Settings.get_value("pointer_size")] * maxf(1.0, 0.9 / stretch)
