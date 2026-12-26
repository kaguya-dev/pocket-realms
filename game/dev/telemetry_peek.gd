extends Node
## Development only: photographs the question about play data and its page in the settings.
##   LIMIT=60 tools/peek res://dev/telemetry_peek.tscn -- --autopilot= --port=44640 --dir=/abs/dir [--portuguese] [--large] [--phone --touch]

var _dir := ""
var _n := 0

func shot(what: String) -> void:
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	_n += 1
	get_viewport().get_texture().get_image().save_png("%s/%d-%s%s.png" % [_dir, _n, what, "-pt" if TranslationServer.get_locale() == "pt_BR" else ""])

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="):
			_dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("guard", "Ana")
	Profile.account.characters[Profile.account.current] = Profile.data
	Settings.set_value("news_seen", UpdateFilm.version())
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await get_tree().create_timer(4.0).timeout
	var menu: Node = get_tree().current_scene
	menu._ask_playtest()
	await shot("question")
	(menu._popup.bar.get_child(1) as Button).pressed.emit()
	await shot("answered")
	menu._open_settings()
	await get_tree().create_timer(0.3).timeout
	menu._popup._scroll.scroll_vertical = 9999
	await shot("settings")
	menu._popup._open_over(TelemetryPopup.new())
	await shot("page-empty")
	menu._popup._over.close()
	Telemetry._forced = "user://telemetry_peek.prdata"
	Telemetry._obey()
	Telemetry.flush(true)
	menu._popup._open_over(TelemetryPopup.new())
	menu._popup._over._delete.pressed.emit()
	await shot("page-on")
	Telemetry._close("quit")
	DirAccess.remove_absolute("user://telemetry_peek.prdata")
	get_tree().quit()
