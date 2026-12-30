extends "res://dev/bot_sim_check.gd"
## Development only: a true mission with the controls of a phone on the screen, filmed in pieces, for the phone in
## the upright trailer:  SIZE=1600x720 tools/peek --fixed-fps 60 --disable-vsync res://dev/short08_play_peek.tscn -- --autopilot= --touch --film=/abs/dir --take=phone ...
var _tape := preload("res://dev/trailer07_tape.gd").new()
var _take := "phone"
var _piece := 0
var _rest := 0.0

func _choose() -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--film="): _tape.folder = arg.get_slice("=", 1)
		if arg.begins_with("--take="): _take = arg.get_slice("=", 1)
	_tape.to = "1600:720"
	Settings._data.language = "pt_BR"
	TranslationServer.set_locale("pt_BR")
	add_child(_tape)
	return super()

func _live(delta: float) -> void:
	super(delta)
	_rest += delta
	if _tape.busy or _world.living_enemies() < 4 or _rest < 2.0: return
	_rest = -5.0
	_piece += 1
	_tape.roll("%s_%d" % [_take, _piece], 5.0)
	if _piece > 4: get_tree().quit()
