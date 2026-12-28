extends "res://dev/bot_sim_check.gd"
## Development only: pictures of bots at work: the lobby with its signs, then a mission of the test player.
##   LIMIT=150 tools/peek res://dev/bots_peek.tscn -- --autopilot= --port=N --dir=/abs/dir --world=forest --difficulty=1 --level=10 --bots=3 [--lobby]

var _dir := "/tmp"
var _shots := 0
var _clock := 0.0

func _choose() -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
	return super()

func _one_mission() -> void:
	if "--lobby" in OS.get_cmdline_user_args():
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		await _lobby()
		return
	await super()

func _lobby() -> void:
	Profile.account.characters[1] = Profile.fresh("engineer", "Mimi")
	var lobby := get_tree().current_scene
	await Autopilot.wait(2.0)
	await _snap("lobby_alone")
	lobby.popup(BotPicker.new())
	await Autopilot.wait(1.0)
	await _snap("picker")
	lobby._popup.close()
	Bots.add({"class": "engineer", "level": 1})
	Bots.add({"class": "guard", "level": 2})
	await Autopilot.wait(1.5)
	await _snap("lobby_two")
	lobby.popup(BotPicker.new(Bots.ids()[0]))
	await Autopilot.wait(0.8)
	await _snap("picker_change")
	lobby._popup.close()
	for cls in ["tinker", "archer", "brawler"]:
		Bots.add({"class": cls, "level": 1})
	await Autopilot.wait(1.5)
	await _snap("lobby_full")

func _live(delta: float) -> void:
	super(delta)
	_clock += delta
	if _clock > 4.0:
		_clock = 0.0
		_shots += 1
		_snap("m_%02d" % _shots)

func _snap(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(called + ".png"))
