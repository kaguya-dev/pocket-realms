extends Node
## Development only: fills a party and a full bag, then photographs every lobby page.
##   tools/peek res://dev/lobby_peek.tscn -- --autopilot=none --port=25400 --dir=/abs/dir --only=gear,look
## The same on a phone: SIZE=2400x1080 tools/peek ... --large. Every picture is also audited, see menu_audit.gd.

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
	if _wants("create") or _wants("shelf"):
		if _wants("create"):
			await _create()
		else:
			await _shelf()
		get_tree().quit()
		return
	Net.host()
	if _wants("menu"):
		Profile.account.last_host = {"ip": "192.168.0.10", "name": "Maximilianooooo"}
		Net.leave()
		await _wait(1.6)
		await _shot("menu")
		Net.games["192.168.0.10"] = {"name": "Maximilianoooooo", "players": 2, "max": 4, "v": Net.PROTOCOL, "seen": Time.get_ticks_msec() + 9000, "phase": "mission"}
		Net.games["192.168.1.31"] = {"name": "Bia", "players": 4, "max": 4, "v": Net.PROTOCOL, "seen": Time.get_ticks_msec() + 9000}
		Net.games_changed.emit()
		await _wait(0.6)
		_expect(_menu_now()._again.visible, "offers to rejoin the party you know, once it is seen")
		await _shot("menu_parties")
		_menu_now().show_join(true)
		await _wait(0.6)
		await _shot("menu_join")
		_menu_now().show_address(true)
		_menu_now()._set_status("Joining…")
		await _wait(0.4)
		await _shot("menu_address")
		_menu_now().show_join(false)
		await _menu_keys()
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
	if _wants("hardcore"):
		get_tree().current_scene.open_page("play")
		await _wait(0.4)
		await _shot("play_soft")
		get_tree().current_scene.choose_difficulty(4)
		get_tree().current_scene.choose_hardcore(true)
		await _wait(0.4)
		await _shot("play_hardcore")
		get_tree().current_scene.open_map()
		await _wait(2.5)
		await _shot("map_hardcore")
		Hardcore.hang_up("boss", 4)
		return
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
	if _wants("emotes"):
		if lobby._popup:
			lobby._popup.close()
		lobby.open_page("play")
		await _wait(1.0)
		await _shot("emote_button")
		lobby._emote.pressed.emit()
		lobby._wheel.chosen = 4
		lobby._wheel._from = lobby._wheel.get_local_mouse_position()
		await _wait(0.4)
		await _shot("emote_wheel")
		lobby._wheel.pick(-1)
		for id in Net.players:
			Net.show_emote(id, [0, 2, 6, 4, 7, 8][int(Net.players[id].slot)])
		await _wait(1.0)
		await _shot("emotes_shown")
	if _wants("more"):
		await _more(lobby)
	if _wants("actions"):
		await _actions(lobby)
	if _wants("guest"):
		await _guest()
	get_tree().quit()

func _expect(ok: bool, what: String) -> void: print("PASS  " if ok else "FAIL  ", what)

## The build page's other tabs, naming a build, keeping, and tidying up a full bag.
func _more(lobby: Node) -> void:
	if lobby._popup:
		lobby._popup.close()
		await _wait(0.3)
	lobby.open_page("build")
	for tab in ["paths", "gadgets", "sum"]:
		lobby._pages.build._tabs.buttons[tab].pressed.emit()
		await _wait(0.8)
		await _shot("build_" + tab)
	lobby._pages.build.first_focus().pressed.emit()
	await _wait(0.6)
	await _shot("rename")
	lobby._popup.close()
	lobby.open_page("gear")
	await _wait(0.6)
	var gear: LobbyGear = lobby._pages.gear
	var plain: Dictionary = Profile.sellable(0)[0]
	gear.pick(plain.uid)
	await _key(KEY_F)
	_expect(Profile.is_kept(Profile.find(plain.uid)) and gear._sell.disabled, "F keeps a thing, and it can't be sold")
	await _wait(0.4)
	await _shot("kept")
	while Profile.data.bag.size() < Profile.BAG_SIZE:
		Profile.data.bag.append(Loot.make("tin_sword", 0, 1))
	lobby.open_page("shop")
	await _wait(0.8)
	await _shot("shop_full")
	lobby._pages.shop.pick("crate")
	_expect(lobby._pages.shop._tidy.visible, "a full bag leads from the shop to tidying up")
	lobby.open_page("gear")
	await _wait(0.4)
	await _key(KEY_T)
	await _wait(0.6)
	_expect(lobby._popup is LobbyGear.TidyUp, "T opens tidy up")
	await _shot("tidy")
	var before: int = Profile.data.bag.size()
	var selling := Profile.sellable(1).size()
	lobby._popup.bar.get_child(-1).pressed.emit()
	await _wait(0.4)
	_expect(selling > 0 and Profile.data.bag.size() == before - selling, "tidying sells just what it showed")
	_expect(Profile.is_kept(Profile.find(plain.uid)) and not Profile.equipped("weapon").is_empty(), "kept and worn things stay")
	var before_size: String = Settings.get_value("ui_size")
	Settings.set_value("ui_size", "normal" if before_size == "large" else "large")
	await _wait(0.6)
	lobby.popup(LobbyPopup.settings())
	await _wait(0.3)
	lobby._popup.close()
	await _wait(1.2)
	_expect(lobby.page == "gear" and lobby._made_for == lobby._wanted(), "changing the size makes the page again")
	await _shot("other_size")
	Settings.set_value("ui_size", before_size)

## Presses the real buttons and checks what they did.
func _actions(lobby: Node) -> void:
	if lobby._popup:         # left open by the "popups" pictures
		lobby._popup.close()
		await _wait(0.3)
	lobby.open_page("play")
	await _wait(0.5)          # the page slides in
	lobby._pages.play.first_focus().grab_focus()
	for code in [KEY_UP, KEY_UP, KEY_UP]:
		await _key(code)
	await _shot("focus_map")
	await _key(KEY_ENTER)
	await _wait(0.5)
	await _key(KEY_RIGHT)
	await _shot("map")
	await _wait(1.6)
	await _key(KEY_ESCAPE)
	await _wait(0.12)
	await _shot("twirl_1")
	await _wait(0.2)
	await _shot("twirl_2")
	await _wait(1.3)
	await _shot("picked")
	var focus := get_viewport().gui_get_focus_owner()
	print("focus on ", focus, " world ", lobby.world_id)
	_expect(lobby.world_id != "forest" and not lobby.map.is_open and Net.mission.world == lobby.world_id, "arrow keys and enter pick a globe on the map")
	var hard: int = lobby.difficulty
	lobby._pages.play._harder.pressed.emit()
	_expect(lobby.difficulty == mini(hard + 1, 4), "one step harder")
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
	_expect(lobby.stage.is_trying(), "picking something tries it on")
	gear._show_it.pressed.emit()
	await _wait(0.3)
	_expect(Profile.data.look.hide.armor, "armour can be hidden")
	gear._show_it.pressed.emit()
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
	var shop: LobbyShop = lobby._pages.shop
	shop.pick("candy")
	shop._buy.pressed.emit()
	await _wait(0.2)
	_expect(Profile.count("candy") == had + 1, "shop sells candy")
	shop.pick("crate")
	shop._buy.pressed.emit()
	await _wait(0.4)
	shop._skip.pressed.emit()
	await _wait(2.0)
	_expect(lobby._popup != null, "mystery crate opens")
	await _key(KEY_ESCAPE)
	_expect(lobby._popup == null, "escape closes the crate")
	lobby.open_page("build")
	await _wait(0.2)
	var points := Profile.talent_points_free()
	var build: LobbyBuild = lobby._pages.build
	build.tree.press("shield_bash", true)
	build.show_tab("gadgets")
	build.gadgets.cards.bomb.keys[1].pressed.emit()
	lobby._pages.build.first_focus().pressed.emit()
	await _wait(0.4)
	lobby._popup.box.text = "Qeqe"
	await _key(KEY_Q)
	_expect(lobby.page == "build", "typing Q in a name doesn't turn the page")
	await _key(KEY_ENTER)
	_expect(Profile.talent_points_free() == points - 1 and Profile.build().abilities[1] == "bomb" and Profile.build().name.length() >= 4, "build edits stick (%d of %d points, %s, %s)" % [Profile.talent_points_free(), points, Profile.build().abilities, Profile.build().name])
	lobby._pages.build._builds[1].button.pressed.emit()
	await _wait(0.2)
	_expect(Profile.data.build == 1, "switches build")
	await _key(KEY_TAB)
	await _key(KEY_TAB)
	await _wait(0.4)
	await _shot("focus")
	lobby.open_page("look")
	lobby._pages.look._editor.open_part("legs")
	await _wait(0.9)
	await _shot("look_clothes")
	var look: Control = lobby._pages.look
	_expect(look.get_child(0).get_combined_minimum_size().y <= look.size.y + 0.5, "clothes fit with armour on")
	lobby._pages.look._editor.open_part("back")
	await _wait(0.9)
	await _shot("look_extras")
	lobby._pages.look._editor._pick("key_color", "bubblegum")
	await _wait(1.0)
	_expect(Profile.data.look.key_color == "bubblegum" and lobby.stage.looks_back(), "a new key shows its back")
	await _shot("look_key")
	for i in 12:
		lobby._pages.look._editor._shuffle()
	await _wait(0.4)
	await _key(KEY_ESCAPE)
	_expect(lobby.page == "play", "escape goes back to the first page")
	await _key(KEY_ESCAPE)
	_expect(lobby._popup != null, "escape then offers to leave")
	await _key(KEY_ESCAPE)
	lobby.start()
	_expect(Net.phase == "mission" and Net.mission.world != "forest", "start() starts at once, in the picked world")

func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame

## The whole title screen without a mouse.
func _menu_keys() -> void:
	_menu_now()._host_button.grab_focus()
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.4)
	_expect(_menu_now()._join_page.visible and _menu_now()._join_back.has_focus(), "keys open the list of parties")
	await _key(KEY_ESCAPE)
	_expect(_menu_now()._main_page.visible and _menu_now()._join_button.has_focus(), "escape goes back to where you were")
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	await _wait(0.8)
	var shelf: LobbyShelf = _menu_now()._shelf
	_expect(shelf != null, "keys open the shelf")
	await _shot("shelf_keys")
	await _key(KEY_ENTER)
	await _wait(0.3)
	_expect(_menu_now()._shelf == null, "pressing the picked toy again plays it")
	_menu_now()._open_settings()
	await _wait(0.5)
	var sign: SettingsPopup = _menu_now()._popup
	await _key(KEY_E)
	_expect(sign._shown == "picture", "E turns to the next page of the settings")
	await _key(KEY_Q)
	Settings.set_value("ui_size", "normal" if LobbyKit.large() else "large")
	await _wait(0.5)
	await _shot("size_changed")
	await _key(KEY_ESCAPE)
	await _wait(1.5)
	await _shot("menu_resized")
	Settings.set_value("ui_size", "normal" if LobbyKit.large() else "large")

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
	get_tree().current_scene._tell_choice(2, "future", "", "--hard" in OS.get_cmdline_user_args())
	await _wait(0.3)
	await _shot("guest")
	Net.players[Net.my_id()].ready = true
	Net.players_changed.emit()
	await _wait(0.3)
	await _shot("guest_ready")

## First start: class, look, name.
func _create() -> void:
	Profile.account.characters[0] = null
	await _menu()
	var shelf: LobbyShelf = _menu_now()._shelf
	_expect(shelf != null and shelf._create != null, "first start goes straight to making a toy")
	await _shot("create_class")
	for cls in ["brawler", "tinker", "puppet", "engineer"]:
		shelf._create._classes.pick(cls)
		await _wait(0.4)
		var panel: Control = shelf._create._panel
		if panel.get_combined_minimum_size().y > get_viewport().get_visible_rect().size.y - 16:
			print("TOO TALL class ", cls, " ", panel.size.y)
	await _wait(0.4)
	await _shot("create_class_engineer")
	shelf._create._next()
	for group in ["hair", "hat", "legs", "body"]:
		shelf._create._editor.open_part(group)
		await _wait(1.1)
		if shelf._create._panel.get_combined_minimum_size().y > get_viewport().get_visible_rect().size.y - 16:
			print("TOO TALL group ", group, " ", shelf._create._panel.size.y)
		await _shot("create_" + group)
	shelf._create._next()
	await _wait(0.2)
	_expect(not Profile.has_character(), "a toy needs a name first")
	shelf._create._name.text = "Mabel"
	shelf._create._next()
	await _wait(1.6)
	_expect(Profile.has_character() and Profile.data["class"] == "engineer" and _menu_now()._shelf == null, "a new toy is ready to play")
	await _shot("menu_new")
## An old save, the shelf, throwing away and switching, from the menu and the lobby.
func _shelf() -> void:
	var first: Dictionary = Profile.data
	Profile.account.characters[0] = Profile.fresh("engineer", "Mabel", LobbyEditor.random_look())
	first["class"] = ""
	first.level = 7
	first.gold = 640
	Profile.account.characters[1] = first
	Profile.account.current = 1
	Profile.data = first
	await _menu()
	var shelf: LobbyShelf = _menu_now()._shelf
	_expect(shelf != null and shelf._create.only_class, "an old toy is asked for its class")
	await _shot("old_save")
	await _key(KEY_ESCAPE)
	_expect(shelf._create != null, "the class question can't be skipped")
	shelf._create._classes.pick("puppet")
	shelf._create._next()
	await _wait(0.5)
	await _shot("old_save_sure")
	shelf._popup.bar.get_child(-1).pressed.emit()
	await _wait(1.5)
	_expect(Profile.data["class"] == "puppet" and Profile.data.level == 7 and Profile.data.gold == 640, "it keeps its things")
	Profile.account.characters[3] = Profile.fresh("brawler", "Maximilianoooo", LobbyEditor.random_look())
	Profile.account.characters[3].level = 30
	Profile.account.characters[3].gold = 1234567
	_menu_now().open_shelf()
	shelf = _menu_now()._shelf
	await _wait(1.0)
	await _shot("shelf")
	shelf.pick(3)
	await _wait(0.7)
	await _shot("shelf_picked")
	shelf._throw.pressed.emit()
	await _wait(0.5)
	var field: LineEdit = shelf._popup.body.get_child(2)
	var sure: Button = shelf._popup.bar.get_child(-1)
	_expect(sure.disabled, "throwing away needs the name")
	field.text = "maximilianoooo"
	field.text_changed.emit(field.text)
	await _shot("throw_away")
	sure.pressed.emit()
	await _wait(0.4)
	_expect(Profile.characters()[3] == null and Profile.characters()[1] != null, "only that toy is gone")
	shelf.pick(0)
	shelf._play_picked()
	await _wait(0.4)
	_expect(Profile.data.name == "Mabel", "switches toy")
	# The same shelf from the lobby, with the party still there.
	_menu_now().host()
	await _wait(1.4)
	var lobby: Node = get_tree().current_scene
	_friends()
	Net.set_ready(true)
	await _wait(0.4)
	lobby.change_character()
	await _wait(0.8)
	await _shot("shelf_lobby")
	_expect(lobby._shelf._throw.disabled, "the toy in the party can't be thrown away")
	lobby._shelf.pick(1)
	lobby._shelf._play_picked()
	await _wait(0.8)
	_expect(Net.players[1].loadout["class"] == "puppet" and not Net.players[1].ready and Net.players.size() == 4, "the party sees the new toy, not ready yet")
	await _shot("lobby_switched")
	_expect(lobby.difficulty == 2, "a level 7 toy starts at what fits it")
	lobby.choose_difficulty(1)
	Profile.data.difficulty = 1      # as start() remembers it
	lobby.change_character()
	lobby._shelf.pick(0)
	lobby._shelf._play_picked()
	await _wait(0.5)
	_expect(lobby.difficulty == 0, "a new toy doesn't meet the old one's enemies")
	lobby.change_character()
	lobby._shelf.pick(1)
	lobby._shelf._play_picked()
	await _wait(0.5)
	_expect(lobby.difficulty == 1, "every toy remembers how hard it played")

func _menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await _wait(1.8)

func _menu_now() -> Node: return get_tree().current_scene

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
	Profile.build().talents = {"might": 4, "thick_tin": 2, "last_stand": 1}
	Profile.build().name = "Wobbly Thumper"
	Profile.data.look.merge({"top": "barbarian", "hat": "mage", "cape": "rogue"}, true)
	Profile.save()

func _friends() -> void:
	var looks := [{"top": "barbarian", "legs": "barbarian", "hat": "barbarian", "cape": "barbarian"}, {"top": "mage", "legs": "mage", "hat": "mage", "cape": "mage"},
		{"top": "rogue", "cape": "rogue", "key_color": "sky"}]
	var classes := ["brawler", "tinker", "puppet"]
	var guns := ["crate_cleaver", "crayon_staff", "letter_openers"]
	for i in 5 if "--six" in OS.get_cmdline_user_args() else 3:
		Net.players[i + 2] = {"name": ["Maximilianoooo", "Bia", "Rui Pedro", "Leo", "Wilhelminaaaaa"][i], "slot": i + 1, "ready": i != 1,
			"loadout": Loadout.clean({"class": classes[i % 3], "look": looks[i % 3], "level": 3 + i * 4, "equip": {"weapon": Loot.make(guns[i % 3], i % 3, 4)}})}
	Net.players_changed.emit()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _shot(file: String) -> void:
	MenuAudit.report(get_tree().root, file)
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))
