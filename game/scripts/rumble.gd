class_name Rumble
## Short buzzes in a gamepad, only while one is used. How strong is up to the player.

## `strength` 0..1. What is felt most is what hits you, so big moments buzz longer, not only harder.
static func buzz(strength: float, seconds: float) -> void:
	var felt := clampf(strength, 0.0, 1.0) * float(Settings.get_value("vibration"))
	if InputMode.is_pad() and felt > 0.02:
		for pad in Input.get_connected_joypads():
			Input.start_joy_vibration(pad, felt, felt * 0.6, seconds)
