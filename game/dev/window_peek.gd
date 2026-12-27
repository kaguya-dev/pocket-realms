extends "res://dev/cut_check.gd"
## Development only: photographs only some windows.  tools/peek res://dev/window_peek.tscn -- --autopilot= --port=N --dir=/abs/dir
func _windows(lobby: Node) -> void:
	await _show(lobby, RulePopup.new("turbo", func(_id): pass), "rules_turbo")
	await _show(lobby, RidePopup.new(), "rides")
	await _show(lobby, LobbyGadgetSteps.new(lobby._pages.build.gadgets, "whirl"), "steps_whirl")
	await _show(lobby, BotPicker.new(), "bots")
