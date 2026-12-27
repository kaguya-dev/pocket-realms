extends "res://dev/bot_sim_check.gd"
## Development only: a true mission of the test player with its bots, filmed in pieces: --film=/abs/dir --take=name
var _tape := preload("res://dev/trailer07_tape.gd").new()
var _take := "play"
var _piece := 0
var _rest := 0.0

func _choose() -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--film="): _tape.folder = arg.get_slice("=", 1)
		if arg.begins_with("--take="): _take = arg.get_slice("=", 1)
	add_child(_tape)
	get_window().content_scale_size = Vector2i(1280, 720)
	return super()

func _live(delta: float) -> void:
	super(delta)
	_rest += delta
	if _tape.busy or _world.living_enemies() < 4 or _rest < 2.5: return
	_rest = -4.0
	_piece += 1
	_tape.roll("%s_%d" % [_take, _piece], 4.0)
	if _piece > 5: get_tree().quit()
