extends Node
## Development only: photographs of the stall, the gear page and a trade, in every state.
##   tools/peek res://dev/shop_peek.tscn -- --autopilot=none --port=42700 --dir=/abs/dir --only=stall,tic,crate,mirror,gear,fuse,trade
##   --pt for Portuguese, --large and SIZE=... for other screens. Every picture is audited too.

var _dir := "/tmp"
var _only := ""
var lobby: Node

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): _only = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	if "--pt" in OS.get_cmdline_user_args():
		TranslationServer.set_locale("pt_BR")
	if "--looks" in OS.get_cmdline_user_args():
		_some_looks()
	seed(11)
	_fill_bag()
	Net.host()
	await _wait(1.4)
	lobby = get_tree().current_scene
	for what in ["stall", "tic", "crate", "mirror", "gear", "fuse", "trade"]:
		if _only == "" or what in _only.split(","):
			await call("_" + what)
	get_tree().quit()

## Prices for a few looks everybody has, until the real ones are in looks.json.
func _some_looks() -> void:
	var parts: Dictionary = GameData.looks().parts
	for one in [["hat", "crown", "forest", 6], ["cape", "mage", "forest", 8], ["face", "monocle", "forest", 4], ["horns", "antlers", "forest", 10], ["back", "wings", "forest", 9], ["neck", "ruff", "haunted", 5],
			["hat", "top_hat", "haunted", 6], ["back", "balloon", "haunted", 7], ["key", "cog", "future", 5], ["horns", "antenna", "future", 8], ["face", "mask", "future", 6]]:
		for entry in parts[one[0]]:
			if entry[0] == one[1] and entry.size() < 3:
				entry.append({"world": one[2], "gems": one[3]})

func _fill_bag() -> void:
	Net.my_name = "Mabel"
	var d: Dictionary = Profile.data
	d.level = 12
	d.gold = 1240
	Profile.account.gems = 14
	var ids: Array = GameData.items().keys()
	for i in 40:
		d.bag.append(Loot.make(ids[i * 5 % ids.size()], [0, 1, 0, 2, 1, 3][i % 6], 6 + i % 9))
	d.bag.append(Loot.make("ribbon_cloak", 1, 11))
	d.bag.append(Loot.make("ribbon_cloak", 1, 9))
	for entry in [["armor", "button_mail", 2, 11], ["charm", "ruby_gear", 1, 10], ["hat", "tin_helmet", 1, 9]]:
		var item := Loot.make(entry[1], entry[2], entry[3])
		d.bag.append(item)
		Profile.build().equip[entry[0]] = item.uid
	d.consumables = {"oil_can": 4, "firecracker": 9, "candy": 1}
	d.offers = {"wins": d.wins, "deals": [{"kind": "item", "item": Loot.make("ruler_greatsword", 3, 13), "price": 1365, "was": 0, "sold": false},
		{"kind": "item", "item": Loot.make("patchwork_robe", 2, 12), "price": 360, "was": 555, "sold": false},
		{"kind": "bundle", "goods": {"oil_can": 3, "firecracker": 2, "candy": 2}, "price": 90, "was": 135, "sold": false}]}

func _wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _shot(file: String) -> void:
	MenuAudit.report(get_tree().root, file)
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))

func _shop() -> LobbyShop:
	if lobby.page != "shop":
		lobby.open_page("shop")
		await _wait(1.6)
	return lobby._pages.shop

func _stall() -> void:
	var shop := await _shop()
	await _shot("stall")
	for key in ["spare_key", "pocket", "offer_1", "offer_2", "crate"]:
		shop.pick(key)
		await _wait(0.8)
		await _shot("stall_" + key)

func _tic() -> void:
	var shop := await _shop()
	for one in [["buy", 0.5], ["buy", 1.0], ["poor", 0.9], ["rare", 1.1], ["peek", 0.75]]:
		shop._tic(one[0], one[0] if one[0] != "peek" else "")
		await _wait(one[1])
		await _shot("tic_%s_%d" % [one[0], one[1] * 10])
		await _wait(2.6)
	shop._quiet = 100.0
	await _wait(5.5)
	shop._next_mumble = 0.0
	await _wait(1.2)
	await _shot("tic_asleep")

func _crate() -> void:
	var shop := await _shop()
	var item := Loot.make("tin_helmet", 3, 12)
	Profile.data.bag.append(item)
	shop._open_crate(item, false)
	await _wait(1.5)
	await _shot("crate_shakes")
	await _wait(0.75)
	await _shot("crate_bursts")
	await _wait(2.2)
	await _shot("crate_shown")
	lobby._popup.close()
	await _wait(0.5)

func _mirror() -> void:
	var shop := await _shop()
	shop._tabs.chosen = "mirror"
	shop._show_tab("mirror")
	await _wait(2.6)
	await _shot("mirror")
	var cells: Array = shop._mirror._cells
	for i in mini(cells.size(), 5):
		shop._mirror.pick(cells[i].look.part, cells[i].look.choice)
		await _wait(1.0)
		if i in [1, 4]:
			await _shot("mirror_%d" % i)

func _bag_page() -> LobbyGear:
	if lobby.page != "gear":
		lobby.open_page("gear")
		await _wait(1.6)
	return lobby._pages.gear

func _item(id: String) -> Dictionary: return Profile.data.bag.filter(func(i): return i.id == id and not Profile.is_equipped_anywhere(i.uid))[0]

func _gear() -> void:
	var gear := await _bag_page()
	gear._scroll.scroll_vertical = 0
	await _shot("gear")
	for id in ["acorn_plate", "spark_wand", "star_hat"]:
		gear.pick(_item(id).uid)
		await _wait(0.9)
		await _shot("gear_" + id)
	gear.pick(Profile.equipped("weapon").uid)
	await _wait(0.5)
	await _shot("gear_worn")

func _fuse() -> void:
	var gear := await _bag_page()
	gear.show_corner("bench")
	await _wait(0.5)
	await _shot("fuse")
	gear.bench.pick("ribbon_cloak:1")
	await _wait(0.4)
	await _shot("fuse_pair")
	gear.bench._fuse()
	await _wait(0.72)
	await _shot("fuse_knock")
	await _wait(1.8)
	await _shot("fuse_done")

func _trade() -> void:
	for i in 2:
		Net.players[i + 2] = {"name": ["Maximilianoooo", "Bia"][i], "slot": i + 1, "ready": false, "loadout": Loadout.clean({"class": ["brawler", "tinker"][i], "level": 11 + i})}
	Net.players_changed.emit()
	var gear := await _bag_page()
	gear.show_corner("swap")
	await _wait(0.6)
	await _shot("trade_friends")
	var view := {"with": 3, "name": "Bia", "asked": true, "open": false, "mine": {}, "theirs": {}, "yes": false, "they_yes": false, "closing": false}
	Trade.show_deal(view)
	await _wait(0.6)
	await _shot("trade_asked")
	view.asked = false
	view.open = true
	Trade.show_deal(view)
	await _wait(0.6)
	await _shot("trade_table")
	view.theirs = Loot.make("star_hat", 2, 12)
	Trade.show_deal(view)
	var fair: Array = Profile.data.bag.filter(func(i): return Profile.can_trade(i) and Profile.fair_trade(i, view.theirs))
	var other: Array = Profile.data.bag.filter(func(i): return Profile.can_trade(i) and i.rarity == 1)
	lobby._popup._press(Profile.equipped("armor").uid)
	await _wait(0.4)
	await _shot("trade_why")
	view.mine = Trade._clean(other[0])
	Trade.show_deal(view)
	lobby._popup._said = ""
	lobby._popup.refresh()
	await _wait(0.4)
	await _shot("trade_unfair")
	view.mine = Trade._clean(fair[0])
	view.they_yes = true
	Trade.show_deal(view)
	await _wait(0.7)
	await _shot("trade_agree")
	var got: Dictionary = view.theirs.duplicate()
	got["traded"] = true
	Profile.data.bag.append(got)
	Trade.ended("done", "Bia")
	await _wait(0.9)
	await _shot("trade_done")
