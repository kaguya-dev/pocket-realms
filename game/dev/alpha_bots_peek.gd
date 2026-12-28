extends Node
## Development only: how the private test version looks with bots, in the lobby and on a mission.
##   LIMIT=100 tools/far tools/peek res://dev/alpha_bots_peek.tscn -- --autopilot= --port=44670 --dir=/abs/dir [--portuguese]

const FILE := "user://alpha_bots_peek.prdata"
var _dir := ""

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp("%s/%s.webp" % [_dir, what], true, 0.85)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="):
			_dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("archer", "Flecha")
	Profile.data.level = 5
	Profile.account.characters[Profile.account.current] = Profile.data
	Settings.set_value("news_seen", UpdateFilm.version())
	Telemetry.set_alpha(true)
	Telemetry._forced = FILE
	Telemetry._obey()
	Net.host()
	await wait(4.0)
	await shot("lobby_empty")
	Bots.add({"class": "engineer", "level": 1})
	Bots.add({"class": "guard", "level": 1})
	await wait(2.5)
	await shot("lobby_bots")
	var picker := BotPicker.new(0)
	get_tree().current_scene.popup(picker)
	await wait(1.0)
	await shot("picker")
	get_tree().current_scene.start()
	await Autopilot.until(func(): return Telemetry._running, "the mission is noticed", 40.0)
	Autopilot.fight(14.0)
	await wait(9.0)
	await shot("mission")
	Telemetry._close("quit")
	DirAccess.remove_absolute(FILE)
	print("PEEK DONE")
	get_tree().quit()
