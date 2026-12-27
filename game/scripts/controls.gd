extends Node
## Registers keyboard/mouse and gamepad controls, and starts what touchscreens need.

func _enter_tree() -> void:
	for action: String in KeyMap.STANDARD:
		InputMap.add_action(action, 0.25)
	KeyMap.apply({})      # the player's own keys follow with the settings
	for action: String in KeyMap.STICKS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
			InputMap.action_add_event(action, KeyMap.stick(action))
	# Godot's own menu actions know the D-pad and the stick, but no gamepad buttons.
	InputMap.action_add_event("ui_accept", KeyMap.to_event("pad:0"))
	InputMap.action_add_event("ui_cancel", KeyMap.to_event("pad:1"))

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
		var number := control.get_instance_id()      # the screen may be gone by then
		(func():
			var still := instance_from_id(number) as Control
			if still and still.has_focus(): still.grab_focus()).call_deferred()

## Android's back gesture does what Esc does.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		for down in [true, false]:
			var e := InputEventAction.new()
			e.action = "pause"
			e.pressed = down
			Input.parse_input_event(e)
