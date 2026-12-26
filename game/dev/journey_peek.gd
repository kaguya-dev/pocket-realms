extends "res://dev/bot_sim_check.gd"
## Development only: a whole mission with bots, played by the test player on a real picture, photographed all the way:
## every few seconds, each fall, each ultimate, the boss oftener, and the results.
##   LIMIT=170 tools/far tools/peek --fixed-fps 30 res://dev/journey_peek.tscn -- --autopilot= --port=N --dir=/abs/dir --who=expert --class=guard --level=12 --gear=2 --world=haunted --difficulty=1 --bots=2 --bot-level=2 --missions=1 [--every=5] [--portuguese]

var _dir := "/tmp"
var _apart := 5.0
var _due := 1.0
var _taken := 0
var _lying := {}
var _shooting := false

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		elif arg.begins_with("--every="): _apart = float(arg.get_slice("=", 1))
	if "--portuguese" in OS.get_cmdline_user_args():
		Settings.set_value("language", "pt_BR")
	Net.mission_over.connect(_results)
	super()

func _snap(what: String) -> void:
	if _shooting:
		return
	_shooting = true
	_taken += 1
	var called := "%s/%03d_%s.jpg" % [_dir, _taken, what]
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	picture.save_jpg(called, 0.88)
	_shooting = false

func _live(delta: float) -> void:
	super(delta)
	var state: Dictionary = _world.mission.state
	var boss: bool = int(state.get("boss", -1)) != -1
	for id in _world.sheets:
		var down: bool = _world.sheets[id].down
		if down and not _lying.get(id, false):
			_snap("down_%s" % ("me" if id == 1 else "friend"))
		_lying[id] = down
	_due -= delta
	if _due <= 0.0:
		_due = _apart * (0.5 if boss else 1.0)
		_snap("boss" if boss else "room%s%s" % [state.get("at", "x"), "_fight" if state.get("fight", -1) != -1 else ""])

func _results(victory: bool) -> void:
	for i in 5:
		await get_tree().create_timer(0.7).timeout
		_snap("end_%s" % ("won" if victory else "lost"))
