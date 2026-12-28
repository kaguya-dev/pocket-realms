extends Node
## Development only: the results on their stage, the globe at the start and the photo mode.
##   tools/peek res://dev/stage_peek.tscn -- --autopilot=none --port=42510 --dir=/abs/folder --what=win|lose|guest|globe|photo|lobby [--party=6] [--loot=12] [--world=forest] [--portuguese] [--big]

var folder := ""
var what := "win"
var party := 4
var loot := 11
var where := "forest"

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [folder, what, called])

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--dir="): folder = value
		elif arg.begins_with("--what="): what = value
		elif arg.begins_with("--party="): party = int(value)
		elif arg.begins_with("--loot="): loot = int(value)
		elif arg.begins_with("--world="): where = value
	PhotoMode.folder = folder + "/photos"
	await get_tree().process_frame
	if what != "lobby":
		get_tree().current_scene = null
	Net.my_name = "Ana Fernandes"
	Profile.data.golden = false
	Net.host()
	await wait(1.2)
	if what == "lobby":
		get_tree().current_scene.take_photo()
		await _photo(get_tree().current_scene.get_children().filter(func(c): return c is PhotoMode)[0])
		get_tree().quit()
		return
	Net.start_mission(1, where)
	if what == "globe":
		await _globe()
	else:
		while Net.world == null or not Net.world.local_player():
			await get_tree().process_frame
		while Net.world.get_children().any(func(c): return c is GlobeIris):
			await get_tree().process_frame
		await wait(4.0)      # the name of the world has gone, too
		if what == "photo":
			Net.world.hud.toggle_pause()
			await wait(0.6)
			await shot("pause")
			Net.world.hud.pause_menu._take_photo()
			await _photo(Net.world.get_children().filter(func(c): return c is PhotoMode)[0])
		else:
			await _results()
	get_tree().quit()

func _globe() -> void:
	var sheet: Array[Image] = []
	while Net.world == null:
		await get_tree().process_frame
	var iris: GlobeIris = Net.world.get_children().filter(func(c): return c is GlobeIris)[0]
	await _add(sheet)
	while iris._opening < 0.0:
		await get_tree().process_frame
	for t in [0.15, 0.5, 0.8, 1.05, 1.3, 1.5, 1.7, 2.0]:
		while is_instance_valid(iris) and iris._opening < t:
			await get_tree().process_frame
		await _add(sheet)
	var all := Image.create(1920, 1080, false, sheet[0].get_format())
	for i in sheet.size():
		all.blit_rect(sheet[i], Rect2i(0, 0, 640, 360), Vector2i(i % 3 * 640, i / 3 * 360))
	all.save_png("%s/globe_%s.png" % [folder, where])

func _add(sheet: Array[Image]) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(640, 360)
	sheet.append(image)

func _results() -> void:
	var world := Net.world
	for i in party - 1:
		var info: Dictionary = Net.players[1].duplicate(true)
		info.name = ["Bartholomew Gw", "Rui", "Maximiliana WW", "Leo", "Ivy"][i]
		info.slot = i + 1
		info.loadout["class"] = ["brawler", "tinker", "puppet", "engineer", "guard"][i]
		info.loadout.look.top = ["barbarian", "mage", "rogue", "knight", "mage"][i]
		info.loadout.look.hat = ["barbarian", "mage", "none", "knight", "none"][i]
		Net.players[i + 2] = info
	if "--big" in OS.get_cmdline_user_args():
		for id in Net.players:
			load("res://dev/films_peek.gd").grow(Net.players[id])
	Net.players_changed.emit()
	for key in ["damage", "kills", "cliff", "downs", "gold", "crates", "healed", "ults"]:
		world.tally.add(randi() % party + 1, key, 500.0)
	for i in loot:
		Profile.collect({"gold": 23, "xp": 14, "items": [Loot.make(GameData.items().keys()[(i * 5) % 19], [3, 2, 1, 0, 0, 1][i % 6], 1 + i % 3)], "consumables": [GameData.BELT[i % 4]]})
	if loot > 10:
		for item in Profile.run.items.slice(0, 2): Profile._give_up(item)
		Profile.run.gems = 3
	world.mission.state.goals[0].merge({"done": true, "have": world.mission.state.goals[0].need}, true)
	if party > 3:
		Profile.run.opened = ["frozen"]
	for i in party:
		world.mission.state.awards[i] = Awards.SPARE.keys()[i]
	world.mission.state.star = 0
	if what == "guest":
		Net.active = false
		world._on_mission_over(true)
	else:
		Net.finish_mission(what == "win")
	await wait(0.5)
	await shot("a_curtain")
	await wait(1.6)
	await shot("b_stage")
	await wait(7.0)
	await shot("c_sheet")
	var out: Control = world.hud._results
	print("needs %s, has %s, sheet %s" % [out._inside.get_combined_minimum_size(), out._scroll.size, out._card.get_rect()])
	if what == "win":
		out._take_photo()
		await wait(0.8)
		out._photo._next_pose(3)
		out._photo._next_frame(1)
		await wait(1.0)
		await shot("d_photo")

func _photo(photo: PhotoMode) -> void:
	await wait(0.8)
	await shot("a_open")
	photo._next_pose(1)
	photo._yaw += 0.5
	photo._away = 5.0
	for i in [0, 2, 7]:
		photo._sheet.add(PhotoSheet.PAINT.keys()[i])
		photo._sheet.move(Vector2(-380 + i * 110, -120 + i * 12), 1.3, 0.1)
	for i in 4:
		photo._next_frame(1)
		await wait(0.7)
		await shot("b_frame%d" % (i + 1))
	photo.snap()
	await wait(1.5)
	await shot("c_saved")
	photo.close()
	await wait(0.4)
	await shot("d_back")
