extends Node
## Registers keyboard/mouse and gamepad controls, and starts what touchscreens need.

func _enter_tree() -> void:
	_add("move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1)])
	_add("move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1)])
	_add("move_up", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1)])
	_add("move_down", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1)])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	_add("attack", [click, _pad(JOY_BUTTON_X)])
	_add("dodge", [_key(KEY_SPACE), _pad(JOY_BUTTON_A)])
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	_add("ability_1", [_key(KEY_Q), right, _pad(JOY_BUTTON_Y)])
	_add("ability_2", [_key(KEY_E), _pad(JOY_BUTTON_B)])
	_add("ultimate", [_key(KEY_R), _pad(JOY_BUTTON_RIGHT_SHOULDER)])
	_add("together", [_key(KEY_F), _axis(JOY_AXIS_TRIGGER_RIGHT, 1)])      # see PartyFinisher
	_add("map", [_key(KEY_M), _key(KEY_TAB), _pad(JOY_BUTTON_BACK)])
	_add("aim_left", [_axis(JOY_AXIS_RIGHT_X, -1)])
	_add("aim_right", [_axis(JOY_AXIS_RIGHT_X, 1)])
	_add("aim_up", [_axis(JOY_AXIS_RIGHT_Y, -1)])
	_add("aim_down", [_axis(JOY_AXIS_RIGHT_Y, 1)])
	for i in 4:
		_add("belt_%d" % (i + 1), [_key((KEY_1 + i) as Key), _pad([JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT][i])])
	_add("emote", [_key(KEY_G), _pad(JOY_BUTTON_LEFT_SHOULDER), _pad(JOY_BUTTON_LEFT_STICK)])      # see EmoteWheel
	_add("pause", [_key(KEY_ESCAPE), _pad(JOY_BUTTON_START)])
	# Godot's own menu actions know the D-pad and the stick, but no gamepad buttons.
	InputMap.action_add_event("ui_accept", _pad(JOY_BUTTON_A))
	InputMap.action_add_event("ui_cancel", _pad(JOY_BUTTON_B))

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	InputMode.begin(get_window())
	if Handheld.has_touch():
		add_child(TouchMenus.new())
	get_viewport().gui_focus_changed.connect(_light_up)
	add_to_group("input_mode")

func input_mode_changed() -> void:
	_light_up(get_viewport().gui_get_focus_owner())

## Screens choose their first button without lighting it up, which suits a mouse. With a gamepad
## nobody would know where they are.
func _light_up(control: Control) -> void:
	if InputMode.is_pad() and control and not control.has_focus(true):
		(func(): if is_instance_valid(control) and control.has_focus(): control.grab_focus()).call_deferred()

## Android's back gesture does what Esc does.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		for down in [true, false]:
			var e := InputEventAction.new()
			e.action = "pause"
			e.pressed = down
			Input.parse_input_event(e)

func _add(action: String, events: Array) -> void:
	InputMap.add_action(action, 0.25)
	for e in events:
		InputMap.action_add_event(action, e)

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e

func _pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e
