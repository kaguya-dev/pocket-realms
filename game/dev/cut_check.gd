class_name CutCheck
extends Node
## Development only: every page, sign and state of the menus, on every size of screen, looked over by MenuAudit. Nothing
## may be cut off. With a folder it also photographs them, and looks whether a thumbnail touches the edge of its picture.
##   LIMIT=400 tools/run --headless res://dev/cut_check.tscn -- --autopilot= --port=N      (none would stop it after 140 s)
##   [--sizes=1280x720,phone] [--ui=normal,large] [--locale=en,pt_BR] [--only=menu,look,gear,...] [--dir=/abs/dir]

const SIZES := {"1024x640": Vector2i(1024, 640), "1280x720": Vector2i(1280, 720), "1366x768": Vector2i(1366, 768), "1920x1080": Vector2i(1920, 1080), "2560x1080": Vector2i(2560, 1080), "phone": Vector2i(2400, 1080)}
const PARTS := ["menu", "play", "gear", "build", "look", "toy", "shop", "signs", "create"]

var dir := ""
var only: Array = PARTS
var where := ""
var problems := {}             ## what is wrong -> where it was seen
var seen := 0
var _first := true

func _ready() -> void:
	if get_parent() != get_tree().root:      # another check uses it
		return
	var args := {}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	dir = args.get("--dir", "")
	if args.has("--only"):
		only = Array(args["--only"].split(","))
	await get_tree().process_frame
	get_tree().current_scene = null
	for size: String in args.get("--sizes", ",".join(SIZES.keys())).split(","):
		for ui: String in args.get("--ui", "normal,large").split(","):
			for locale: String in args.get("--locale", "en,pt_BR").split(","):
				if size == "phone" and ui == "normal":
					continue
				await look_over(size, ui, locale)
	for part: String in GameData.looks().parts:
		for choice in GameData.looks().parts[part]:
			_check_photo(part, choice[0])
	report()
	get_tree().quit(1 if problems else 0)

func report() -> void:
	for problem in problems:
		print("CUT  %s   [%d times, %s]" % [problem, problems[problem].size(), ", ".join(problems[problem].slice(0, 3))])
	print("CUT CHECK %s, %d views, %d problems" % ["FAIL" if problems else "PASS", seen, problems.size()])

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func note(problem: String, at: String) -> void:
	if not problems.has(problem):
		problems[problem] = []
		print("  new: %s   [%s]" % [problem, at])
	problems[problem].append(at)

## Looks at the screen as it is now.
func see(what: String) -> void:
	await wait(1.1 if dir else 0.3)
	if dir == "" and get_tree().root.find_children("*", "Control", true, false).any(func(n): return n is LobbyPopup):
		await wait(0.35)      # signs swell as they open
	seen += 1
	var found := {}
	MenuAudit._walk(get_tree().root, get_tree().root.get_visible_rect(), found)
	MenuAudit._check_heaps(get_tree().root, found)
	for problem in found:
		note(problem, "%s %s" % [where, what])
	if dir:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s.png" % [where.replace(" ", "_"), what]))

func look_over(size: String, ui: String, locale: String) -> void:
	where = "%s %s %s" % [size, ui, locale]
	Settings.set_value("ui_size", ui)
	TranslationServer.set_locale(locale)
	get_window().size = SIZES[size]
	if Net.active:
		Net.leave()
		await wait(0.5)
	_fill()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(0.8)
	if "menu" in only:
		await _menu(get_tree().current_scene)
	Net.host()
	await wait(1.2)
	var lobby: Node = get_tree().current_scene
	for part in ["play", "gear", "build", "look", "toy", "shop", "signs"]:
		if part in only:
			await call("_" + part, lobby)
	if "create" in only:
		await _create()

## A full bag, long names, large numbers.
func _fill() -> void:
	Net.my_name = "Wilhelminnaaaa"
	BuildPeek.dress("maker", 30)
	Profile.data.gold = 1234567
	Profile.account.gems = 888
	Profile.data.xp = 5000
	var ids: Array = GameData.items().keys()
	while Profile.data.bag.size() < Profile.BAG_SIZE:
		var i: int = Profile.data.bag.size()
		Profile.data.bag.append(Loot.make(ids[i % ids.size()], i % 4, 20 + i % 14))
	Profile.data.look.merge({"hat": "top_hat", "cape": "rogue", "back": "none", "pet": "beetle"}, true)
	Profile.data.look.hide = {"hat": true, "armor": false, "charm": false}

func _menu(menu: Node) -> void:
	await see("title")
	Net.games["192.168.0.10"] = {"name": "Maximilianoooooo", "players": 2, "max": 6, "v": Net.PROTOCOL, "seen": Time.get_ticks_msec() + 9000, "phase": "mission"}
	Net.games["192.168.1.31"] = {"name": "Bia", "players": 6, "max": 6, "v": Net.PROTOCOL, "seen": Time.get_ticks_msec() + 9000}
	Net.games_changed.emit()
	menu.show_join(true)
	await see("join")
	menu.show_address(true)
	await see("address")
	menu.show_join(false)
	menu._open_settings()
	for page in SettingsPopup.TABS:
		menu._popup.show_page(page[0])
		await see("settings_" + page[0])
	menu._popup.close()
	await wait(0.2)
	menu._open_about()
	for tab in AboutPopup.TABS:
		menu._popup._tabs.chosen = tab[0]
		menu._popup.show_page(tab[0])
		await see("about_" + tab[0])
	menu._popup.close()
	await wait(0.2)
	menu.open_shelf()
	await see("shelf")
	menu._shelf.done.emit()
	await wait(0.4)

func _party(lobby: Node, many: int) -> void:
	for i in range(1, many):
		Net.players[i + 1] = {"name": ["Maximilianoooo", "Bia", "Rui Pedro", "Leo", "Bartholomewwww"][i - 1], "slot": i, "ready": i != 2,
			"loadout": Loadout.clean({"class": GameData.classes().keys()[i], "level": 50, "look": {"hat": ["top_hat", "chef", "mage", "dish", "knight"][i - 1], "back": ["wings", "balloon", "surfboard", "ghost", "none"][i - 1], "height": "tall"}, "equip": {}})}
	for id in Net.players.keys():
		if id > many:
			Net.players.erase(id)
	Net.players_changed.emit()
	await wait(0.7)

func _play(lobby: Node) -> void:
	lobby.open_page("play")
	await see("play")
	for many in [4, 6]:
		await _party(lobby, many)
		await see("play_%d" % many)
		_check_toys(lobby, "play_%d" % many)
	await _party(lobby, 1)

func _gear(lobby: Node) -> void:
	lobby.open_page("gear")
	var gear: LobbyGear = lobby._pages.gear
	await see("gear_worn")
	for slot in ["weapon", "armor", "hat", "charm"]:
		var other: Array = Profile.data.bag.filter(func(i): return LobbyItems.slot_of(i) == slot and i.rarity == 3 and not Profile.is_equipped_anywhere(i.uid))
		if other:
			gear.pick(other[0].uid)
			await see("gear_" + slot)
	gear.pick(Profile.equipped("hat").uid)
	await see("gear_worn_hat")
	gear.show_corner("bench")
	await see("gear_fuse")
	await _party(lobby, 3)
	gear.show_corner("swap")
	await see("gear_swap")
	await _party(lobby, 1)
	gear.show_corner("bag")
	gear.tidy_up()
	await see("gear_tidy")
	lobby._popup.close()

func _build(lobby: Node) -> void:
	lobby.open_page("build")
	for tab in ["perks", "paths", "gadgets", "sum"]:
		lobby._pages.build.show_tab(tab)
		await see("build_" + tab)
	lobby._pages.build.show_tab("perks")

func _look(lobby: Node) -> void:
	lobby.open_page("look")
	var editor: LobbyEditor = lobby._pages.look._editor
	for part in LobbyEditor.PARTS:
		editor.open_part(part[0])
		await see("look_" + part[0])
	editor.open_part("hat")
	editor._take("hat", "mushroom")
	await see("look_trying")
	editor.open_part("body")
	for size in LookBody.PARTS:
		var to := {}
		LookBody.set_step(to, size, 2)
		Profile.set_look(size, to[size])
	await see("look_body_big")
	for size in LookBody.PARTS:
		Profile.set_look(size, "regular")

## Your own toy in its tallest and widest clothes, beside every page that shows it.
func _toy(lobby: Node) -> void:
	var before: Dictionary = Profile.data.look.duplicate(true)
	Profile.data.look.height = "tall"
	for outfit in [["top_hat", "none", "none"], ["chef", "wings", "none"], ["dish", "balloon", "none"], ["mage", "surfboard", "none"], ["crown", "ghost", "party"], ["none", "inkwell", "lamp"]]:
		Profile.data.look.merge({"hat": outfit[0], "back": outfit[1], "horns": outfit[2]}, true)
		Profile.changed.emit()
		for page in ["gear", "build", "look"]:
			lobby.open_page(page)
			await wait(0.1)
			lobby.stage.cam.jump()
			await see("toy_%s_%s" % [page, outfit[0]])
			_check_toys(lobby, "toy_" + page)
	lobby.open_page("look")
	for part in LobbyEditor.PARTS:
		lobby._pages.look._editor.open_part(part[0])
		await wait(0.1)
		lobby.stage.cam.jump()
		_check_toys(lobby, "toy_look_" + part[0])
	Profile.data.look = before
	Profile.changed.emit()

## Head to foot between the beam and the bottom, and not behind the page.
func _check_toys(lobby: Node, what: String) -> void:
	var stage: LobbyStage = lobby.stage
	var room := Rect2(0, LobbyPage.TOP - 6.0, get_viewport().get_visible_rect().size.x - lobby._pages[lobby.page].covers(), 0)
	room.end.y = get_viewport().get_visible_rect().size.y
	stage.cam.jump()
	for slot: int in stage._toys:
		if lobby.page != "play" and slot != stage._me:
			continue
		var toy: CharacterVisual = stage.toy(slot)
		var feet := toy.global_position
		var part: String = lobby._pages.look._part if lobby.page == "look" else ""
		if stage.cam.unproject_position(feet + Vector3.UP * toy.top()).y < room.position.y:
			note("the hat goes behind the beam by %d" % (room.position.y - stage.cam.unproject_position(feet + Vector3.UP * toy.top()).y), "%s %s" % [where, what])
		if stage.cam.unproject_position(feet + Vector3(0, 0, 0.4)).y > room.end.y:
			note("the feet are below the screen", "%s %s" % [where, what])
		for side: float in [-0.8, 0.8]:      # shoulders and brims
			var x := stage.cam.unproject_position(feet + Vector3(side, 1.4, 0)).x
			if x < room.position.x or x > room.end.x:
				note("an arm is off the open part", "%s %s" % [where, what])

func _shop(lobby: Node) -> void:
	lobby.open_page("shop")
	var shop: LobbyShop = lobby._pages.shop
	for key in ["candy", "pocket", "crate", "offer_0", "offer_1", "offer_2"]:
		shop.pick(key)
		await see("shop_" + key)
	for world in shop._mirror._globes:
		shop._tabs.chosen = "mirror"
		shop._show_tab("mirror")
		shop._mirror._show_world(world)
		await see("mirror_" + world)
		var cell: LobbyMirror.LookCell = shop._mirror._cells[-1]
		shop._mirror.pick(cell.look.part, cell.look.choice)
		await see("mirror_%s_picked" % world)
	lobby.open_page("play")

func _signs(lobby: Node) -> void:
	lobby._ask_leave()
	await see("leave")
	lobby._popup.close()
	await wait(0.2)
	Profile.run = {"gold": 41200, "xp": 38000, "items": Profile.data.bag.slice(0, 18), "consumables": {"candy": 2, "oil_can": 1}, "level_before": 11}
	lobby._show_gains()
	await wait(1.0)
	await see("gains")
	lobby._popup.close()
	await wait(0.2)
	lobby.popup(LobbyShop.Reveal.new(Loot.make("ruler_greatsword", 3, 30)))
	await wait(1.0)
	await see("reveal")
	lobby._popup.close()
	await wait(0.2)
	lobby.popup(StoryBook.new(lobby))
	await see("story")
	lobby._popup.close()
	await wait(0.2)
	lobby.popup(LobbyMastery.new())
	await see("mastery")
	lobby._popup.close()
	await wait(0.2)
	lobby.popup(LobbyAlbum.new())
	await see("album")
	lobby._popup.close()
	await wait(0.2)
	for world: String in GameData.WORLDS:      # some of them met, some not
		var kinds := LobbyBook.on_page(world)
		for i in range(0, kinds.size(), 2):
			Profile.account.met[kinds[i]] = 3
	var book := LobbyBook.new()
	lobby.popup(book)
	await see("book")
	for page in ["haunted", "table", "others", "things"]:
		book.show_page(page)
		await see("book_" + page)
	lobby._popup.close()
	await wait(0.2)

func _create() -> void:
	Net.leave()
	await wait(0.4)
	Profile.account.characters[0] = null
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await wait(0.9)
	var create: LobbyCreate = get_tree().current_scene._shelf._create
	for cls in GameData.classes():
		create._classes.pick(cls)
		await see("create_" + cls)
	create._next()
	for part in ["hair", "hat", "legs", "body"]:
		create._editor.open_part(part)
		await see("create_" + part)
	Profile.account.characters[0] = Profile.fresh("maker", "Mabel", Loadout.default_look())
	Profile.data = Profile.account.characters[0]

## Compares the edge of a thumbnail with the empty background.
func _check_photo(part: String, choice: String) -> void:
	var photo: AtlasTexture = LookPhotos.photo(part, choice)
	if photo == null or part in ["eyes", "mood"]:
		return
	if touches(photo.atlas.get_image(), Rect2i(photo.region)):
		note("the picture of %s %s touches its edge" % [part, choice], "thumbnails")

static func touches(image: Image, box: Rect2i) -> bool:
	for i in box.size.x:
		for at in [Vector2i(i, 1), Vector2i(i, box.size.y - 2), Vector2i(1, i), Vector2i(box.size.x - 2, i)]:
			if image.get_pixelv(box.position + at).a > 0.15:
				return true
	return false
