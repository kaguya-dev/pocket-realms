extends Node
## Development only: photographs of the trophy cabinet, the hours of the day in the lobby, and pets on a mission.
##   tools/peek res://dev/toys_peek.tscn -- --autopilot=none --port=43520 --dir=/abs/dir --only=day,shelf,pets

var _dir := "/tmp"
var _only := "day,shelf,pets"

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): _only = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.my_name = "Mabel"
	Profile.account.medals = {"boss": 3, "b_drum": 5, "b_chef": 1, "h_count": 2, "h_moth": 5, "f_boss": 4, "f_claw": 2, "i_maestro": 1, "d_knight": 5, "d_genie": 3}
	LobbyDay.fixed = 17.0
	Net.host()
	await _wait(1.0)
	for i in 2:
		Net.players[200 + i] = {"name": ["Bia", "Otto"][i], "slot": i + 1, "ready": i == 0, "loadout": Loadout.clean({"class": ["brawler", "tinker"][i], "look": {"pet": ["seal", "teapot"][i]}})}
	Net.players_changed.emit()
	await _wait(3.0)
	var lobby: Node = get_tree().current_scene
	if "day" in _only:
		for hour: float in [7.5, 12.0, 17.0, 19.2, 22.5]:
			LobbyDay.fixed = hour
			lobby.stage.day.apply(hour)
			await _wait(1.0)
			await _shot("day_%02d" % int(hour))
	if "shelf" in _only:
		LobbyDay.fixed = 12.0
		lobby.stage.day.apply(12.0)
		lobby.show_trophies()
		await _wait(1.8)
		await _shot("trophies")
		lobby._view._buttons[2].grab_focus()
		await _wait(1.0)
		await _shot("trophies_missing")
		lobby._view.close()
	if "pets" in _only:
		Net.start_mission(0)
		while Net.world == null or not Net.world.local_player():
			await get_tree().process_frame
		await _wait(3.0)
		await _shot("mission")
	get_tree().quit()

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, name_])
	print("saved ", name_)
