extends Node
## Development only: pictures of the road through the worlds, half way: signs, medals, the arrow, what opens a world,
## the letter to old players, the looks of closed worlds and the Pioneer set.
##   [SIZE=2400x1080] LIMIT=170 tools/peek res://dev/map08_peek.tscn -- --autopilot=none --port=N --dir=/abs/folder [--pt] [--phone] [--only=map,letter,look]

const FILE := "user://map08_peek.json"

var folder := ""
var only := ["map", "letter", "look"]

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	if picture.get_width() > 1600: picture.resize(1600, 1600 * picture.get_height() / picture.get_width(), Image.INTERPOLATE_LANCZOS)
	picture.save_jpg("%s/%s.jpg" % [folder, called], 0.86)

func has(what: String) -> bool: return what in OS.get_cmdline_user_args()

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): folder = arg.get_slice("=", 1)
		elif arg.begins_with("--only="): only = Array(arg.get_slice("=", 1).split(","))
	DirAccess.make_dir_recursive_absolute(folder)
	if has("--pt"): TranslationServer.set_locale("pt_BR")
	if has("--phone"):
		InputMode.now = InputMode.Kind.TOUCH
		InputMode._forced = true
		Settings.set_value("ui_size", "large")
	else:
		Settings.set_value("ui_size", "normal")
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile._path = FILE
	Profile.data.merge({"level": 11, "gold": 2400, "name": "Bia"}, true)
	Profile.data.look = Loadout.look({"hair": "bob", "hat": "none", "top_color": "cream"})
	var a: Dictionary = Profile.account
	a.gems = 26
	for world in ["forest", "desert"]:
		for boss in Progress.rungs(world): a.medals[boss] = 2
	a.medals.i_globe = 2
	a.beaten = {"forest": 3, "desert": 2, "frozen": 2}
	a.secrets = ["forest"]
	a.looks_seen = ["desert"]
	a.scenes = ["opening", "cliffhanger"]
	for id in GameData.WORLDS: a.scenes.append("map_" + id)
	for id in Story.pages(): a.scenes.append(id)
	Settings.set_value("world", "desert")
	Net.my_name = "Bia"
	Net.host()
	while get_tree().current_scene == null or not "map" in get_tree().current_scene:
		await wait(0.5)
	var lobby := get_tree().current_scene
	await wait(3.0)
	if "map" in only: await _map(lobby)
	if "letter" in only: await _letters(lobby)
	if "look" in only: await _looks(lobby)
	Profile._path = ""
	DirAccess.remove_absolute(FILE)
	print("PEEKED")
	get_tree().quit()

func _map(lobby: Node) -> void:
	lobby.open_map()
	while not lobby.map.is_open: await wait(0.1)
	var map: WorldMap = lobby.map
	var play: LobbyPlay = lobby._pages.play
	await wait(1.8)
	await shot("1_card")
	play.fold(true)
	for at in [[1.0, "2_whole"], [0.62, "3_far"], [0.42, "4_usual"]]:
		map.eye.wide = at[0]
		await wait(1.6)
		await shot(at[1])
	for id in ["forest", "frozen"]:
		map.press(id)
		play.fold(true)
		map.eye.wide = 0.36
		await wait(4.4)
		await shot("5_" + id)
	map.eye.wide = 0.05
	await wait(1.5)
	await shot("6_close")
	map.press("haunted")
	await wait(0.8)
	await shot("7_locked")
	lobby._popup.close()
	await wait(0.4)
	play.fold(false)
	play._gears.pressed.emit()
	await wait(0.8)
	await shot("8_gears")
	lobby._popup.close()
	lobby.close_map()
	await wait(1.0)
	await shot("9_bench")

func _letters(lobby: Node) -> void:
	Profile.account.pioneer = {"since": "before the road", "shut": ["haunted", "future"], "gems": 30, "told": false}
	lobby.popup(RoadLetter.new())
	await wait(2.5)
	await shot("a_letter")
	lobby._popup.close()
	await wait(0.3)
	lobby.popup(AsidePopup.new({"file": "", "toys": 3, "level": 27, "date": {"day": 27, "month": 12, "year": 2026}}))
	await wait(0.8)
	await shot("b_aside")
	lobby._popup.close()
	await wait(0.3)

func _looks(lobby: Node) -> void:
	lobby.open_page("shop")
	await wait(2.0)
	await shot("c_shop")
	lobby._pages.shop._tabs.chosen = "mirror"
	lobby._pages.shop._show_tab("mirror")
	await wait(3.0)
	await shot("d_mirror")
	lobby._pages.shop._mirror._show_world("haunted")
	lobby._pages.shop._mirror.pick("hat", "pumpkin")
	await wait(3.0)
	await shot("e_shadow")
	for part in OldSaves.PARTS: Profile.set_look(part, OldSaves.PARTS[part])
	lobby.open_page("look")
	await wait(3.0)
	await shot("f_look")
	lobby._pages.look._editor.open_part("cape")
	await wait(3.0)
	await shot("g_cape")
	lobby._pages.look._editor.open_part("key")
	await wait(2.5)
	await shot("h_key")
