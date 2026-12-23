class_name InputMode
## What the player is using right now: mouse and keyboard, a gamepad, or their fingers.
##   InputMode.now / is_touch() / is_pad() / is_mouse()
## Nodes in the group "input_mode" get input_mode_changed() called when it switches.
## `--touch` keeps it on touch, for tests on a PC; the mouse then counts as a finger.

enum Kind { MOUSE, PAD, TOUCH }
const PAD_WAIT := 400      ## a drifting stick can't take over from a mouse that just moved, in ms

static var now := Kind.MOUSE
static var _forced := false
static var _mouse_moved := -PAD_WAIT

static func is_mouse() -> bool: return now == Kind.MOUSE
static func is_pad() -> bool: return now == Kind.PAD
static func is_touch() -> bool: return now == Kind.TOUCH

## Called once at the start, before any scene exists.
static func begin(window: Window) -> void:
	_forced = "--touch" in OS.get_cmdline_user_args()
	if _forced:
		Input.emulate_touch_from_mouse = true
	if _forced or Handheld.is_phone():
		now = Kind.TOUCH
	window.window_input.connect(_heard.bind(window.get_tree()))      # hears everything, even what menus swallow

static func _heard(event: InputEvent, tree: SceneTree) -> void:
	var kind := kind_of(event)
	if kind == Kind.MOUSE and event is InputEventMouse:
		_mouse_moved = Time.get_ticks_msec()
	elif event is InputEventJoypadMotion and Time.get_ticks_msec() - _mouse_moved < PAD_WAIT:
		return
	if kind == now or kind == -1 or (_forced and kind != Kind.TOUCH):
		return
	now = kind as Kind
	tree.call_group("input_mode", "input_mode_changed")

## Which device an event speaks for, or -1 if it says nothing about that.
static func kind_of(event: InputEvent) -> int:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		return Kind.TOUCH
	if event.device == InputEvent.DEVICE_ID_EMULATION:      # the mouse events a finger makes for buttons
		return -1
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		return Kind.PAD
	if event is InputEventKey:
		# The keyboard on the screen sends keys, too.
		return -1 if Handheld.is_phone() and not DisplayServer.has_hardware_keyboard() else Kind.MOUSE
	return Kind.MOUSE if event is InputEventMouse else -1
