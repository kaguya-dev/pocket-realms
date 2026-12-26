class_name BuildPeek
extends Node
## Development only: photographs every tab of the Build page, the Look page and the class choice.
##   LIMIT=60 tools/peek res://dev/build_peek.tscn -- --autopilot=none --port=43020 --dir=/abs/dir
## Options: --only=perks,paths,gadgets,sum,look,classes,more,parts  --class=guard,maker  --level=1,12,30  --locale=pt_BR  --large

const HATS := {"guard": "tin_helmet", "brawler": "bear_hood", "tinker": "star_hat", "puppet": "sun_hat", "maker": "chef_hat", "archer": "propeller_cap"}

var _dir := "/tmp"
var _only: PackedStringArray
var _classes: Array = GameData.classes().keys()
var _levels := [12]
var _name := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--dir="): _dir = value
		if arg.begins_with("--only="): _only = value.split(",")
		if arg.begins_with("--class="): _classes = Array(value.split(","))
		if arg.begins_with("--level="): _levels = Array(value.split(",")).map(func(l): return int(l))
		if arg.begins_with("--locale="): _name = value
		if arg == "--large": Settings.set_value("ui_size", "large")
	await get_tree().process_frame
	get_tree().current_scene = null
	if _name != "":
		TranslationServer.set_locale(_name)
	if _wants("parts"):      # as if these had to be bought
		for entry in GameData.looks().parts.hat.slice(7):
			entry.append({"world": "haunted", "gems": 12})
	dress(_classes[0], _levels[0])
	Net.host()
	await _wait(1.8)
	while get_tree().current_scene == null:      # a busy computer takes longer
		await _wait(0.1)
	var lobby: Node = get_tree().current_scene
	for cls in _classes:
		for level in _levels:
			dress(cls, level)
			await _wait(0.4)
			for tab in ["perks", "paths", "gadgets", "sum"]:
				if not _wants(tab):
					continue
				lobby.open_page("build")
				lobby._pages.build.show_tab(tab)
				await _wait(1.0)
				await _shot("%s_%s_%d" % [tab, cls, level])
				if _wants("more"):
					await _more(lobby, tab, "%s_%d" % [cls, level])
			if _wants("look"):
				lobby.open_page("look")
				for group in ["face", "clothes", "extras", "body"]:
					lobby._pages.look._editor.open_group(group)
					await _wait(1.6)
					await _shot("look_%s_%s" % [group, cls])
					if _wants("parts") and group != "body":
						for part in LobbyEditor.PARTS[group].slice(1):
							lobby._pages.look._editor.open_part(part[0])
							await _wait(1.2)
							await _shot("look_%s_%s_%s" % [group, part[0], cls])
				if _wants("parts"):
					lobby._pages.look._editor.open_group("clothes")
					lobby._pages.look._editor.open_part("hat")
					lobby._pages.look._editor._take("hat", "chef")
					await _wait(1.2)
					await _shot("look_trying_" + cls)
	if _wants("classes"):
		await _class_choice()
	get_tree().quit()

## What opens on top: the popups, a note, a chosen ultimate.
func _more(lobby: Node, tab: String, name: String) -> void:
	var page: LobbyBuild = lobby._pages.build
	match tab:
		"perks":
			page.tree.explain(Stats.rows(Profile.data["class"], "class")[-1][0])
			await _wait(0.3)
			await _shot("perks_ult_" + name)
			page.tree.explain("mending")
			await _wait(0.3)
			await _shot("perks_shut_" + name)
			page.tree.ask_open("tricks")
		"paths":
			var waits := Profile.paths_waiting()
			if waits.is_empty():
				return
			page.paths.press(waits[0], GameData.classes()[Profile.data["class"]].specs[str(waits[0])].keys()[0])
		"gadgets":
			for id in GameData.abilities():
				if GameData.abilities()[id].level > Profile.data.level:
					continue
				lobby.popup(LobbyGadgetSteps.new(page.gadgets, id))
				await _wait(0.7)
				await _shot("steps_%s_%s" % [id, name])
			page.pick_ultimate()
		"sum":
			page.totals._tell("hit")
			await _wait(0.8)
			await _shot("sum_note_" + name)
			Profile.data.feats = {"wall": 2300.0, "worlds": ["forest"], "saver": 4.0}
			lobby.popup(LobbyMastery.new())
	await _wait(0.8)
	await _shot("%s_popup_%s" % [tab, name])
	if lobby._popup:
		lobby._popup.close()
		await _wait(0.3)

func _class_choice() -> void:
	Net.leave()
	await _wait(1.6)
	Profile.account.characters[0] = null
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await _wait(1.8)
	var create: Node = get_tree().current_scene._shelf._create
	for cls in _classes:
		create._classes.pick(cls)
		await _wait(0.7)
		await _shot("class_" + cls)
	create._next()
	for group in ["face", "clothes", "extras", "body"]:
		create._editor.open_group(group)
		await _wait(1.6)
		await _shot("create_" + group)

## A toy of this class and level with a believable amount of everything.
static func dress(cls: String, level: int) -> void:
	seed(level)
	var hero: Dictionary = Profile.fresh(cls, "Mabel", LobbyCreate.STARTS[cls])
	Profile.account.characters[Profile.account.current] = hero
	Profile.data = hero
	hero.level = level
	hero.gold = level * level * 12
	if level > 1:
		var weapon: String = GameData.classes()[cls].weapons[0]
		var worn := [Loot.make(weapon, 2, level), Loot.make(HATS[cls], 2, level), Loot.make("ribbon_cloak" if level < 20 else "acorn_plate", 2, level), Loot.make("tiny_top" if level < 20 else "marble_heart", 1, level)]
		hero.bag.append_array(worn)
		for i in 4:
			hero.builds[0].equip[Profile.SLOTS[i]] = worn[i].uid
		hero.builds[1].equip.charm = worn[3].uid
		hero.builds[2].equip.armor = worn[2].uid
		hero.builds[2].name = "Wobbly Thumper"
		hero.branches = ["body"] if level < 20 else ["body", "tricks"]
		hero.gadgets = {"whirl": 3, "leap": 1} if level < 20 else {"whirl": 3, "bomb": 3, "bubble": 2}
		var own: Array = GameData.classes()[cls].perks.keys()
		var wanted := {own[0]: 3, own[1]: 2, own[2]: 2, "might": 2} if level < 20 else {own[0]: 3, own[1]: 3, own[2]: 3, own[3]: 1, own[6]: 1, "might": 4, "vigor": 3, "tempo": 2, "quick_roll": 2, "handy": 2, "warm_up": 2}
		hero.builds[0].talents = Stats.legal_talents(cls, wanted, level - 1, hero.branches)
		if level >= 20:
			hero.builds[0].ult = own[6]
			hero.builds[0].abilities = ["whirl", "bomb"]
			for at in ["10", "20", "30"].slice(0, 3 if level >= 40 else 2):
				hero.specs[at] = GameData.classes()[cls].specs[at].keys()[0]
	Profile.changed.emit()

func _wants(what: String) -> bool: return (_only.is_empty() and not what in ["more", "parts"]) or what in _only

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _shot(file: String) -> void:
	MenuAudit.report(get_tree().root, file)
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))
