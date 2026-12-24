extends Node
## Development only: pictures of the small jokes, the three emotes, the album, the book and the animals.
##   tools/peek res://dev/eggs_peek.tscn -- --autopilot=none --port=44100 --dir=/abs --only=forest,emotes
## Parts: forest haunted future frozen desert table (before and after each is found) emotes wheel note items stickers lobby title
## On a phone: SIZE=2400x1080 ... --large --touch. In Portuguese: --portuguese

const PARTS := ["forest", "haunted", "future", "frozen", "desert", "table", "library", "emotes", "wheel", "note", "items", "stickers", "lobby", "title"]

var _dir := "/tmp"
var _only := ""
var w: Node
var eggs: Eggs
var me: Player

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func host() -> void:
	Net.host()
	while get_tree().current_scene == null or not "stage" in get_tree().current_scene:
		await get_tree().process_frame
	await wait(1.2)

func shot(what: String, audit := false) -> void:
	if audit:
		MenuAudit.report(get_tree().root, what)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, what])

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): _only = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.my_name = "Ana"
	for part in PARTS:
		if _only == "" or part in _only.split(","):
			if part in GameData.WORLDS or part == "table":
				await _world(part)
			else:
				await call("_" + part)
	get_tree().quit()

func _begin(world_id: String) -> void:
	Mission.wanted = {"helper": false, "lock": "", "eggs": true, "eggs_of": world_id}
	await host()
	Net.start_mission(0, world_id if world_id in GameData.WORLDS else "forest")
	while Net.world == null or not Net.world.local_player():
		await get_tree().process_frame
	w = Net.world
	eggs = w.mission.eggs
	me = w.local_player()
	await wait(2.5)
	w.mission.state.next = w.mission.plan.arena
	w.mission.state.closed = []

func _end() -> void:
	Net.leave()
	await wait(0.8)

func _world(world_id: String) -> void:
	await _begin(world_id)
	w.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	me.controls_enabled = false
	for i in eggs.all.size():
		var egg: Dictionary = eggs.all[i]
		if egg.id == "r_die" and world_id != "forest":
			continue
		var at := eggs.props[i].global_position
		w.set_physics_process(false)
		me.global_position = at + LevelPlan.toward(GameCamera.YAW + 1.1) * (egg.reach + 0.6) + Vector3.UP * 0.1
		RenderingServer.global_shader_parameter_set("bend_center", at)
		cam.position = at + LevelPlan.toward(GameCamera.YAW) * 7.4 + Vector3.UP * 5.6
		cam.look_at(at + Vector3.UP * 0.9)
		cam.make_current()
		await wait(0.5)
		await shot("%s_%d_%s_a" % [world_id, i, egg.kind])
		match egg.kind:
			"box": eggs.props[i].go(at, 1.2)
			"stage": eggs.props[i].sing()
			"die": eggs.props[i].roll(20)
			"mint", "phone":
				for k in 3: eggs.props[i].step(k + 1)
			_: eggs.props[i].finish(false)
		if egg.kind == "biter":
			w.spawn_enemy("mimic", at)
			me.global_position = at + LevelPlan.toward(GameCamera.YAW + 1.5) * 9.0
		await wait({"box": 0.55, "stage": 1.6, "die": 1.9, "spoon": 0.9}.get(egg.kind, 1.0))
		await shot("%s_%d_%s_b" % [world_id, i, egg.kind])
	w.camera.make_current()      # and one as the game shows it
	w.hud.visible = true
	me.global_position = eggs.props[0].global_position + LevelPlan.toward(GameCamera.YAW) * 2.6 + Vector3.UP * 0.1
	w.camera.snap()
	w.set_physics_process(true)
	await wait(0.8)
	await shot(world_id + "_game")
	cam.queue_free()
	await _end()

func _emotes() -> void:
	await _begin("forest")
	w.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 28
	add_child(cam)
	cam.position = me.global_position + LevelPlan.toward(GameCamera.YAW) * 7.0 + Vector3.UP * 3.0
	cam.look_at(me.global_position + Vector3.UP * 1.3)
	cam.make_current()
	me.visual.rotation.y = GameCamera.YAW
	for pair in [["power", [1.4, 3.2]], ["ribbons", [1.6, 4.1]], ["toast", [0.8]]]:
		me.visual.show_emote(pair[0])
		var before := 0.0
		for t: float in pair[1]:
			await wait(t - before)
			before = t
			await shot("emote_%s_%d" % [pair[0], int(t * 10)])
		me.visual.stop_emote()
		await wait(0.6)
	var bodies := [{"height": "short", "shape": "chunky", "head_size": "big", "neck": "bell"}, {"height": "tall", "shape": "slim", "head_size": "small"}, {"hat": "mage", "hair": "long"}, {"hair": "pigtails", "neck": "float", "head_size": "big"}]
	var toys := []
	for i in bodies.size():
		var toy := CharacterVisual.new()
		w.add_child(toy)
		toy.setup_hero({"look": Loadout.default_look().merged(bodies[i], true), "equip": {"armor": {"id": ["acorn_plate", "ribbon_cloak", "patchwork_robe", "button_mail"][i], "rarity": 3, "level": 1, "affixes": [], "uid": ""}}, "class": "guard"})
		toy.global_position = me.global_position + LevelPlan.toward(GameCamera.YAW + PI / 2) * (i - 1.5) * 2.5
		toy.rotation.y = GameCamera.YAW
		toy.loop("Idle")
		toys.append(toy)
	me.visual.visible = false
	cam.position += LevelPlan.toward(GameCamera.YAW) * 6.0 + Vector3.UP
	cam.look_at(me.global_position + Vector3.UP * 1.3)
	await wait(1.5)
	for pair in [["power", [1.2, 3.4]], ["ribbons", [2.0, 4.2]], ["toast", [1.0]]]:
		for toy in toys:
			toy.show_emote(pair[0])
		var before := 0.0
		for t: float in pair[1]:
			await wait(t - before)
			before = t
			await shot("bodies_%s_%d" % [pair[0], int(t * 10)])
		for toy in toys:
			toy.stop_emote()
		await wait(0.8)
	for toy in toys:
		toy.queue_free()
	me.visual.visible = true
	cam.position -= LevelPlan.toward(GameCamera.YAW) * 6.0 + Vector3.UP
	cam.look_at(me.global_position + Vector3.UP * 1.3)
	Shades.put_on(me.visual)
	me.visual.loop("Running_A")
	await wait(0.9)
	await shot("emote_shades")
	cam.queue_free()
	await _end()

func _wheel() -> void:
	await _begin("forest")
	w.hud.emotes.show_wheel(get_viewport().get_visible_rect().size / 2.0)
	w.hud.emotes.chosen = 9
	await wait(0.5)
	await shot("wheel")
	w.hud.emotes.close()
	await _end()

func _note() -> void:
	await _begin("forest")
	Stickers.news.append("f_poster")
	await wait(1.8)
	await shot("note", true)
	await _end()

func _items() -> void:
	await host()
	Profile.data.level = 12
	for id in ["market_leek", "trusty_towel"]:
		for rarity in 4:
			Profile.data.bag.append(Loot.make(id, rarity, 5))
			Profile.build().equip[GameData.items()[id].slot] = Profile.data.bag[-1].uid
	Profile.changed.emit()
	var lobby := get_tree().current_scene
	lobby._changed()
	lobby.open_page("gear")
	await wait(2.0)
	await shot("items")
	await _end()

func _stickers() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var paper := ColorRect.new()
	paper.color = Color("fdf0cf")
	paper.size = Vector2(1280, 720)
	layer.add_child(paper)
	var grid := GridContainer.new()
	grid.columns = 9
	layer.add_child(grid)
	for id in Stickers.all():
		grid.add_child(StickerArt.new(id, 136))
	await wait(0.4)
	await shot("stickers")
	layer.queue_free()

func _lobby() -> void:
	await host()
	await wait(1.2)
	var lobby := get_tree().current_scene
	await shot("lobby", true)
	var keep: LobbyKeepsakes = lobby.find_children("*", "LobbyKeepsakes", true, false)[0]
	keep._cat.push()
	keep._press[keep._duck].pressed.emit()
	await wait(2.6)
	await shot("lobby_animals")
	for id in Stickers.all():
		if id != "f_spoon" and not id in ["h_tea", "h_tv"]:
			Profile.find_sticker(id)
	lobby.popup(LobbyAlbum.new())
	await wait(0.5)
	await shot("album_claim", true)
	lobby._popup.show_page("forest")
	lobby._popup._tell("f_spoon")
	await wait(0.2)
	await shot("album_forest", true)
	lobby._popup.show_page("library")
	await wait(0.4)
	await shot("album_library")
	lobby._popup.show_page("rest")
	await wait(0.2)
	await shot("album_rest", true)
	lobby._popup.close()
	for id in ["minion", "rogue", "warrior", "b_drum", "b_chef", "mimic", "piggy", "market_leek", "tin_sword", "trusty_towel", "loaded_die"]:
		Profile.met(id, 7)
	Profile.met("mage", 0)
	lobby.popup(LobbyBook.new())
	await wait(0.6)
	await shot("book_forest", true)
	for pair in [["forest", "b_chef"], ["others", "mimic"], ["things", "market_leek"]]:
		lobby._popup.show_page(pair[0])
		lobby._popup._show(pair[1], pair[0] == "things")
		await wait(0.5)
		await shot("book_" + pair[1], true)
	lobby._popup.close()
	await _end()

func _title() -> void:
	Profile.data = Profile.fresh("guard")
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	while get_tree().current_scene == null or not "_globe" in get_tree().current_scene:
		await get_tree().process_frame
	await wait(2.5)
	var code: TitleCode = get_tree().current_scene.find_children("*", "TitleCode", true, false)[0]
	for i in 8:
		code.turn(TitleCode.TURNS[i % 4])
	await wait(1.8)
	await shot("title")
