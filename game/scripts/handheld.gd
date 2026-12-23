class_name Handheld
## Everything that is different on a phone or tablet: notches, finger-sized buttons, Wi-Fi manners.

const FINGER_MM := 9.0
static var _safe: Array[WeakRef] = []
static var _margins := Vector4.ZERO
static var _wifi_lock: Object = null

## `--phone` pretends, for tests on a PC.
static func is_phone() -> bool:
	return OS.has_feature("mobile") or "--phone" in OS.get_cmdline_user_args()

## Could a finger ever arrive? Also true for PCs with a touchscreen.
static func has_touch() -> bool:
	return is_phone() or DisplayServer.is_touchscreen_available()

# --- Screen --------------------------------------------------------------------------

## Space to leave free for notches and round corners, in interface units: left, top, right, bottom.
## Tests fake one with --safe=90,0,30,20 (in screen pixels).
static func safe_margins(window: Window) -> Vector4:
	var px := Vector4.ZERO
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--safe="):
			var n := arg.get_slice("=", 1).split_floats(",")
			px = Vector4(n[0], n[1], n[2], n[3])
	if OS.has_feature("mobile"):
		var free := Rect2(DisplayServer.get_display_safe_area())
		if free.has_area():
			px = Vector4(free.position.x, free.position.y, window.size.x - free.end.x, window.size.y - free.end.y)
	px = px.max(Vector4.ZERO)
	return px / units(window)

## How much of the screen the on-screen keyboard covers, in interface units. Tests fake one with --keyboard=500.
static func keyboard(window: Window) -> float:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--keyboard="):
			return float(arg.get_slice("=", 1)) / units(window)
	return DisplayServer.virtual_keyboard_get_height() / units(window) if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0.0

## Screen pixels per interface unit.
static func units(window: Window) -> float:
	return maxf(window.size.x / maxf(window.get_visible_rect().size.x, 1.0), 0.01)

## Keeps a full-screen control inside the safe part of the screen, also after the phone is turned round.
static func keep_safe(control: Control) -> void:
	_safe.append(weakref(control))
	control.ready.connect(func(): _place(control), CONNECT_ONE_SHOT)
	if control.is_node_ready():
		_place(control)

static func _place(control: Control) -> void:
	var m := safe_margins(control.get_window())
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.offset_left = m.x
	control.offset_top = m.y
	control.offset_right = -m.z
	control.offset_bottom = -m.w

## Turning a phone upside down moves the notch without changing the screen size, so this is asked regularly.
static func check_margins(window: Window) -> void:
	var m := safe_margins(window)
	if m.is_equal_approx(_margins):
		return
	_margins = m
	_safe = _safe.filter(func(s): return s.get_ref() != null)
	for s in _safe:
		if s.get_ref().is_inside_tree():
			_place(s.get_ref())

## How wide a button must be to suit a thumb, in interface units.
static func finger(window: Window) -> float:
	if not is_phone():
		return 96.0
	return clampf(DisplayServer.screen_get_dpi() * FINGER_MM / 25.4 / units(window), 84.0, 104.0)

# --- Wi-Fi ---------------------------------------------------------------------------

## Android drops broadcasts to save power unless somebody holds this lock. Only a host needs it, to
## hear searches; answers go straight to the asking phone. Without it, friends type the address.
static func hear_broadcasts(on: bool) -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	if _wifi_lock == null and on:
		var activity: Object = Engine.get_singleton("AndroidRuntime").getActivity()
		var wifi: Object = activity.getApplicationContext().getSystemService("wifi") if activity else null
		_wifi_lock = wifi.createMulticastLock("pocket_realms") if wifi else null
		if _wifi_lock:
			_wifi_lock.setReferenceCounted(false)
	if _wifi_lock:
		if on: _wifi_lock.acquire()
		else: _wifi_lock.release()
