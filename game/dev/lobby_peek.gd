extends Node
## Development only: fills a party and a full bag, then photographs every lobby page.
##   tools/peek res://dev/lobby_peek.tscn -- --autopilot=none --port=25400 --dir=/abs/dir --only=gear,look

var _dir := "/tmp"
var _only := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): _only = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--big" in OS.get_cmdline_user_args():
		get_window().size = Vector2i(1920, 1080)
	Net.my_name = "Wilhelminnaaaa"
	Net.host()
	if _wants("menu"):
		Profile.account.last_host = {"ip": "192.168.1.30", "name": "Maximilianooooo"}
		Net.leave()
		await _wait(1.6)
		await _shot("menu")
		get_tree().current_scene.show_join(true)
		Net.games["192.168.1.30"] = {"name": "Maximilianoooooo", "players": 2, "max": 4, "v": Net.PROTOCOL, "seen": Time.get_ticks_msec() + 9000, "phase": "mission"}
		Net.games["192.168.1.31"] = {"name": "Bia", "players": 4, "max": 4, "v": Net.PROTOCOL, "seen": Time.get_ticks_msec() + 9000}
		Net.games_changed.emit()
		await _wait(0.6)
		await _shot("menu_join")
		get_tree().quit()
		return
	await _wait(1.4)
	if _wants("alone"):
		await _shot("alone")
		await _page("shop", "shop_poor")
		await _page("build", "build_new")
		get_tree().current_scene.open_page("play")
	_enrich()
	_friends()
	await _wait(1.2)
	for page in ["play", "gear", "build", "look", "shop"]:
		if _wants(page):
			await _page(page, page)
	var lobby: Node = get_tree().current_scene
	if _wants("popups"):
		Profile.run = {"gold": 412, "xp": 380, "items": Profile.data.bag.slice(0, 18), "consumables": {"candy": 2, "oil_can": 1}, "level_before": 11}
		lobby._show_gains()
		await _wait(1.8)
		await _shot("gains")
		lobby._popup.close()
		lobby.popup(LobbyPopup.settings())
		await _wait(0.6)
		await _shot("settings")
		lobby._popup.close()
		lobby._ask_leave()
		await _wait(0.6)
		await _shot("leave")
		lobby._popup.close()
		lobby.popup(LobbyShop.Reveal.new(Loot.make("ruler_greatsword", 3, 12)))
		await _wait(1.8)
		await _shot("reveal")
	if _wants("actions"):
		await _actions(lobby)
	if _wants("guest"):
		await _guest()
	get_tree().quit()

func _expect(ok: bool, what: String) -> void: print("PASS  " if ok else "FAIL  ", what)

## Presses the real buttons and checks what they did.
func _actions(lobby: Node) -> void:
	lobby.open_page("play")
	lobby._pages.play._big.pressed.emit()
	await _wait(0.6)
	_expect(Net.phase == "lobby", "start warns first when a friend isn't ready")
	await _shot("warn")
	var gear: LobbyGear = lobby._pages.gear
	lobby.open_page("gear")
	var spare: Dictionary = LobbyItems.sorted(Profile.data.bag).filter(func(i): return LobbyItems.slot_of(i) == "armor" and not Profile.is_equipped_anywhere(i.uid))[0]
	gear.pick(spare.uid)
	await _wait(1.2)
	await _shot("compare")
	var gold: int = Profile.data.gold
	gear._sell.pressed.emit()
	await _wait(0.5)
	_expect(Profile.data.gold == gold, "rare items ask before selling")
	await _shot("sell_sure")
	gear._sell.pressed.emit()
	await _wait(0.3)
	_expect(Profile.data.gold == gold + Stats.sell_value(spare) and Profile.find(spare.uid).is_empty(), "second press sells")
	var gun: Dictionary = Profile.data.bag.filter(func(i): return i.id == "crayon_staff")[0]
	gear.pick(gun.uid)
	gear._equip.pressed.emit()
	await _wait(0.9)
	_expect(Profile.equipped("weapon").uid == gun.uid and Net.players[1].loadout.equip.weapon.id == "crayon_staff", "equipping reaches the party")
	await _shot("equipped")
	lobby.open_page("shop")
	await _wait(0.3)
	var had := Profile.count("candy")
	lobby._pages.shop._goods.candy.buy.pressed.emit()
	await _wait(0.2)
	_expect(Profile.count("candy") == had + 1, "shop sells candy")
	lobby._pages.shop._crate_buy.pressed.emit()
	await _wait(1.8)
	_expect(lobby._popup != null, "mystery crate opens")
	await _key(KEY_ESCAPE)
	_expect(lobby._popup == null, "escape closes the crate")
	lobby.open_page("build")
	await _wait(0.2)
	var points := Profile.talent_points_free()
	lobby._pages.build._talents.vigor.plus.pressed.emit()
	lobby._pages.build._slot = 1
	lobby._pages.build._gadgets.bomb.button.pressed.emit()
	lobby._pages.build._builds[0].box.grab_focus()
	lobby._pages.build._builds[0].box.text = "Qeqe"
	await _key(KEY_Q)
	_expect(lobby.page == "build", "typing Q in a name doesn't turn the page")
	await _key(KEY_ENTER)
	_expect(Profile.talent_points_free() == points - 1 and Profile.build().abilities[1] == "bomb" and Profile.build().name.length() >= 4, "build edits stick")
	lobby._pages.build._builds[1].button.pressed.emit()
	await _wait(0.2)
	_expect(Profile.data.build == 1, "switches build")
	await _key(KEY_TAB)
	await _key(KEY_TAB)
	await _wait(0.4)
	await _shot("focus")
	lobby.open_page("look")
	lobby._pages.look._keys[1].pressed.emit()
	await _wait(1.0)
	await _shot("look_key")
	for i in 40:
		lobby._pages.look._step("hat", 1)
		lobby._pages.look._randomise()
	await _wait(0.4)
	await _key(KEY_ESCAPE)
	_expect(lobby.page == "play", "escape goes back to the first page")
	await _key(KEY_ESCAPE)
	_expect(lobby._popup != null, "escape then offers to leave")
	await _key(KEY_ESCAPE)
	lobby.start()
	_expect(Net.phase == "mission", "start() starts at once")

func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame

## What a guest sees, without a real connection.
func _guest() -> void:
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", Net.PORT + 9)
	multiplayer.multiplayer_peer = peer
	Net.players = {1: Net.players[2], Net.my_id(): Net.players[1]}
	Net.players[1].slot = 0
	Net.players[Net.my_id()].slot = 1
	Net.phase = "lobby"
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await _wait(1.6)
	get_tree().current_scene._tell_difficulty(2)
	await _wait(0.3)
	await _shot("guest")
	Net.players[Net.my_id()].ready = true
	Net.players_changed.emit()
	await _wait(0.3)
	await _shot("guest_ready")

func _wants(what: String) -> bool: return _only == "" or what in _only.split(",")

func _page(id: String, file: String) -> void:
	get_tree().current_scene.open_page(id)
	await _wait(1.3)
	var page: Control = get_tree().current_scene._pages[id]
	if page.get_child(0).size.y > page.size.y + 0.5:
		print("TOO TALL ", id, " by ", page.get_child(0).size.y - page.size.y)
	await _shot(file)

func _enrich() -> void:
	Profile.data.level = 12
	Profile.data.gold = 12480
	Profile.data.xp = 333
	var ids: Array = GameData.items().keys()
	for i in 56:
		Profile.data.bag.append(Loot.make(ids[i % ids.size()], 3 if i % 2 else i % 4, 1 + i % 14))
	var best := Loot.make("patchwork_robe", 3, 13)
	Profile.data.bag[-1] = best
	Profile.build().equip.armor = best.uid
	Profile.data.bag[-2] = Loot.make("marble_heart", 3, 12)
	Profile.build().equip.charm = Profile.data.bag[-2].uid
	Profile.build().talents.might = 6
	Profile.build().name = "Wobbly Thumper"
	Profile.data.look.merge({"head": 1, "hat": 2, "cape": 3, "dye": 4}, true)
	Profile.save()

func _friends() -> void:
	var looks := [{"head": 1, "body": 1, "legs": 1, "hat": 1, "cape": 1, "dye": 2, "key": 1}, {"head": 2, "body": 2, "legs": 2, "hat": 2, "cape": 2, "dye": 0, "key": 2},
		{"head": 3, "body": 3, "legs": 0, "hat": -1, "cape": 3, "dye": 5, "key": 3}]
	var guns := ["crate_cleaver", "crayon_staff", "letter_openers"]
	for i in 3:
		Net.players[i + 2] = {"name": ["Maximilianoooo", "Bia", "Rui Pedro"][i], "slot": i + 1, "ready": i != 1,
			"loadout": Loadout.clean({"look": looks[i], "level": 3 + i * 4, "equip": {"weapon": Loot.make(guns[i], i, 4)}})}
	Net.players_changed.emit()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))
