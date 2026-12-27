extends "res://dev/trailer_peek.gd"
## Development only: the README's pictures of the title, the workshop and the map, with a full party (so that no address
## is shown), and the page about what is new.
##   SIZE=1280x720 tools/far tools/peek res://dev/readme_peek.tscn -- --autopilot=none --port=N --dir=/abs/dir [--only=title,news,lobby,map] [--portuguese]

func _ready() -> void:
	var dir := ""
	var want := ["title", "news", "lobby", "map"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): want = Array(arg.get_slice("=", 1).split(","))
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--portuguese" in OS.get_cmdline_user_args(): Settings.set_value("language", "pt_BR")
	Pointer.visible = false
	Settings.set_value("news_seen", UpdateFilm.version())
	Profile.data = Profile.fresh("guard", "Ana")
	Profile.data.merge({"level": 12, "wins": 3, "look": HEROES[0].look, "gold": 1240}, true)
	Profile.account.characters[0] = Profile.data
	Profile.account.beaten = {"forest": 5, "haunted": 3, "future": 2, "frozen": 1}
	Profile.account.scenes = ["opening"]
	for id in GameData.WORLDS: Profile.saw_scene("map_" + id)
	if "title" in want or "news" in want:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
		await wait(6.0)
		await _keep(dir, "title")
		if "news" in want:
			var menu := get_tree().current_scene
			menu._open_about()
			menu._popup.show_page("news")
			await wait(1.0)
			await _keep(dir, "news_1")
			menu._popup._scroll.scroll_vertical = 420
			await wait(0.4)
			await _keep(dir, "news_2")
	if "lobby" in want or "map" in want:
		Net.my_name = "Ana"
		Net.host()
		await wait(3.0)
		for i in 6:
			var info: Dictionary = Net.players[1].duplicate(true)
			info.name = HEROES[i].name
			info.slot = i
			info.ready = true
			info.loadout = loadout(HEROES[i])
			info.loadout.rides = [["wagon"], ["starship", "beetle"], ["batcoach"], ["paperdragon", "sandship"], ["wolfsled"], ["warhorse"]][i]
			Net.players[i + 1] = info
		Net.players_changed.emit()
		while get_tree().current_scene == null or not "map" in get_tree().current_scene: await wait(0.5)
		await wait(4.0)
		for note in get_tree().root.find_children("*", "", true, false):
			if note is StickerNote: note.visible = false
		await _keep(dir, "lobby")
		if "map" in want:
			var lobby := get_tree().current_scene
			lobby.open_map()
			while not lobby.map.is_open: await wait(0.1)
			Net.choose_ride("sandship")
			await wait(4.0)
			await _keep(dir, "map")
	get_tree().quit()

func _keep(dir: String, called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(called + ".png"))
