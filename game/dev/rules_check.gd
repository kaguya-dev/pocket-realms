extends Node
## Development only: checks the host's rules, builds, loot and saving without a window.
##   tools/run --headless res://dev/rules_check.tscn -- --autopilot=none --port=25001

var failures := 0
var w: Node

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null      # so changing scenes keeps this script alive
	_enemy_moves()
	_profile_rules()
	Profile.data = Profile.fresh("guard")
	Profile.data.level = 30
	Net.host()
	await wait(0.6)
	Net.start_mission(1)
	Net.mission.level = 30      # about its own level
	await wait(1.5)
	w = Net.world
	for e: Enemy in w.enemies.values():
		w._remove_enemy(e.id)
	w.mission.set_physics_process(false)
	w.mission.set_process(false)
	_messages()
	_road()
	_party_size()
	_mastery()
	_types()
	await _combat()
	await _ultimates()
	await _perks()
	await _going_down()
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

## See strip_moves.gd.
func _enemy_moves() -> void:
	var mentioned: Dictionary = load("res://dev/strip_moves.gd").mentions()
	for file in ["Warrior", "Rogue", "Minion", "Mage"]:
		var model: Node = load("res://assets/enemies/Skeleton_%s.glb" % file).instantiate()
		var missing := Array(model.get_meta("left_out", [])).filter(func(move): return mentioned.has(move))
		ok(missing.is_empty(), "Skeleton_%s has every animation in use (missing: %s)" % [file, missing])
		model.free()

## What an older or newer game needs to understand us, and what a dishonest one may try.
func _messages() -> void:
	var names: Array = Net.get_script().get_rpc_config().keys().map(func(n): return str(n))
	names.sort()
	ok(names.find("_register") == 3 and names.find("_reject") == 4, "other versions can still be told that they are different")
	var s: Dictionary = w.sheets[1]
	w.host_player_state(1, s.pos, 0.0, Player.State.DODGE)
	ok(s.state == Player.State.DODGE, "a dodge counts")
	s.quick_since -= 5.0
	w.host_player_state(1, s.pos, 0.0, Player.State.LEAP)
	ok(s.state == Player.State.RUN, "but not forever")
	w.host_player_state(1, s.pos, 0.0, Player.State.IDLE)
	var plan: Dictionary = Profile.progress.plan_mission(1, "table", "", 3.0)
	ok(Net.clean_mission(plan) == plan and not plan.hardcore and plan.rung == Progress.rung_of("table", plan.boss) and plan.fights == 4 and plan.level == 21 + plan.rung and plan.resume == "", "a mission arrives as it was planned")
	plan = Net.clean_mission({"world": "moon", "level": NAN, "hardcore": 1, "rung": 9, "fights": 99, "resume": 5})
	ok(plan.world == "forest" and plan.level == 1 and not plan.hardcore and plan.rung == 3 and plan.fights == 7 and plan.resume == "", "and nonsense as something harmless")
	ok(not Net._is_spot(Vector3(0, 1e9, 0)) and not Net._is_spot(Vector3(NAN, 0, 0)) and Net._is_spot(s.pos), "made-up places are refused")
	var junk := Loadout.clean({"level": INF, "equip": {"weapon": {"id": "tin_sword", "uid": "u".repeat(9999), "level": NAN, "affixes": [{"stat": "power", "value": NAN}]}}})
	ok(junk.level == 1 and junk.equip.weapon.uid.length() == 40 and junk.equip.weapon.affixes.is_empty(), "numbers that aren't numbers are dropped")

## data/progress.json.
func _road() -> void:
	var order := Progress.order()
	ok(order.size() == GameData.WORLDS.size() and order.all(func(w): return w in GameData.WORLDS) and order[0] == "forest", "the road leads through every world once")
	ok(order.all(func(w): return Progress.rungs(w).size() == 4 and Progress.rungs(w).all(func(b): return b in GameData.bosses(w)) and GameData.bosses(w).all(func(b): return b in Progress.rungs(w))), "with all four bosses of each")
	for i in order.size():
		ok(Progress.band(order[i]) == Vector2i(4 * i + 1, 4 * i + 5) and Progress.rung_level(order[i], 0) == 4 * i + 1 and Progress.rung_level(order[i], 3, true) == 4 * i + 5, "%s: levels %d to %d, %d gears" % [order[i], 4 * i + 1, 4 * i + 5, Progress.gears_needed(order[i])])
	ok(range(1, order.size()).all(func(i): return Progress.gears_needed(order[i]) > Progress.gears_needed(order[i - 1]) and Progress.gears_needed(order[i]) <= 7 * i), "there are enough gears for the next world")
	ok(range(5).map(Progress.fights_for) == [3, 4, 5, 6, 7], "harder missions have more fights")

func _profile_rules() -> void:
	ok(Profile._path == "", "tests never touch the real save")
	Profile._path = "user://rules_check.json"
	_remove_files()
	Profile._load()
	ok(not Profile.has_character(), "a new player starts without a character")
	ok(Profile.create_character(0, "guard", "Ana", {"hair": "bob", "skin": "mint"}), "a character can be created")
	Profile.begin_run()
	var gold: int = Profile.data.gold
	var item := Loot.make("ruby_gear", 3, 5)
	Profile.collect({"gold": 77, "xp": 130, "items": [item], "consumables": ["candy"]})
	Profile.equip(item.uid)
	Profile.flush()
	Profile._load()
	ok(Profile.data.gold == gold + 77, "gold is saved")
	ok(Profile.find(item.uid).affixes.size() == 3 and Profile.equipped("charm").id == "ruby_gear", "items and equipment survive a restart")
	ok(Profile.data.level == 2 and Profile.data.xp == 10 and Profile.count("candy") == 1, "levels and consumables survive a restart")
	ok(Profile.data.look.hair == "bob" and Profile.data.look.skin == "mint" and Profile.data["class"] == "guard", "class and look survive a restart")
	ok(not Profile.sell(item.uid), "can't sell equipped items")
	Profile.data.branches = ["body"]
	Profile.change_talent("might", 1)
	Profile.change_talent("spiky_shell", 1)
	ok(Profile.talent("might") == 1 and Profile.talent("spiky_shell") == 0, "perk points are limited by level")
	ok(Profile.data.builds[1].talents.is_empty(), "builds are separate")
	Profile.reset_talents()
	Profile.change_talent("piercing", 1)
	ok(Profile.talent("piercing") == 0, "other classes' perks can't be taken")
	Profile.change_talent("spiky_shell", 1)
	ok(Profile.talent("spiky_shell") == 1, "own class perks can, after a free reset")
	Profile.set_ability(0, "bubble")
	ok("bubble" not in Profile.build().abilities, "locked gadgets stay locked")
	Profile.set_ability(0, "leap")
	ok(Profile.build().abilities == ["leap", "whirl"], "choosing the other slot's gadget swaps them")
	ok(Profile.create_character(1, "tinker", "Bia", {}), "a second character can be created")
	ok(Profile.data.gold == 30 and Profile.data.level == 1 and Profile.find(item.uid).is_empty(), "characters share no gold, levels or items")
	ok(not Profile.create_character(1, "guard", "Leo", {}), "a used slot can't be overwritten")
	Profile._load()
	ok(Profile.data.name == "Bia" and Profile.characters()[0].name == "Ana" and Profile.characters()[0].gold == gold + 77, "all characters are saved")
	Profile.use_character(0)
	for i in 80:
		Profile.collect({"gold": 0, "xp": 0, "items": [Loot.item(3)], "consumables": []})
	ok(Profile.data.bag.size() == Profile.BAG_SIZE, "a full bag turns extras into gold")
	_bag_rules()
	_growing()
	Profile.delete_character(0)
	ok(Profile.data.name == "Bia" and Profile.characters()[0] == null, "deleting one leaves the others")
	_old_save()
	Profile._backed_up = -Profile.BACKUP_EVERY
	Profile.flush()
	_write("{ broken")
	Profile._load()
	ok(Profile.data.gold == 635 and _copies("unreadable") == 1, "a damaged save is kept aside, and the backup is used")
	Net.last_message = ""
	_write(JSON.stringify({"v": 99, "characters": [{"name": "Future"}]}))
	Profile._load()
	ok(_copies("unreadable") >= 1, "a save from a newer game is kept aside")
	_remove_files()
	Profile._path = ""
	var junk := Loadout.clean({"class": "wizard", "look": {"hair": 99, "skin": "x", "hide": 3}, "equip": {"weapon": {"id": "felt_vest"}, "charm": {"id": "ruby_gear", "rarity": 9, "affixes": [{"stat": "power", "value": 1e9}, 4]}}, "abilities": [1, "no"], "talents": {"might": 500, "piercing": 1}, "level": 3})
	ok(junk.look == Loadout.default_look() and junk.equip.weapon.id == "tin_sword" and junk.equip.charm.affixes[0].value < 1.0, "bad data from the network is cleaned")
	ok(junk["class"] == "guard" and junk.talents.might == 2 and not junk.talents.has("piercing"), "cheated perks are cut to the level")
	ok(Stats.compute(Loadout.clean({})).max_hp == 125.0, "an empty loadout still works")

## Keeping, selling together, and what a full bag gives up.
func _bag_rules() -> void:
	Profile.use_character(0)
	var d: Dictionary = Profile.data
	Profile.begin_run()
	d.bag = d.bag.filter(func(i): return Profile.is_equipped_anywhere(i.uid))
	var worn: Array = d.bag.map(func(i): return i.uid)
	while d.bag.size() < Profile.BAG_SIZE:
		d.bag.append(Loot.make("tiny_top", 1, 2))
	var weakest := Loot.make("tin_sword", 0, 1)
	d.bag[-1] = weakest
	var prize := Loot.make("ruler_greatsword", 3, 9)
	var gold: int = d.gold
	Profile.collect({"gold": 0, "xp": 0, "items": [prize], "consumables": []})
	ok(not Profile.find(prize.uid).is_empty() and Profile.find(weakest.uid).is_empty() and d.bag.size() == Profile.BAG_SIZE, "a full bag keeps a better new item and gives up the weakest")
	ok(d.gold == gold + Stats.sell_value(weakest) and Profile.run.sold.map(func(i): return i.uid) == [weakest.uid], "you get its gold and are told about it")
	ok(not Profile.better(prize) and Profile.later(prize) and Profile.is_new(prize), "the new item is above your level, but worth keeping, and new")
	d.level = 9
	ok(Profile.better(prize) and Profile.stronger().has(prize), "at its level it is stronger")
	d.level = 1
	var cheap := Loot.make("tin_sword", 0, 1)
	d.bag[-2] = cheap
	Profile.set_keep(cheap.uid, true)
	ok(not Profile.sell(cheap.uid), "a kept item can't be sold")
	Profile.collect({"gold": 0, "xp": 0, "items": [Loot.make("tin_sword", 2, 9)], "consumables": []})
	ok(not Profile.find(cheap.uid).is_empty(), "a full bag never gives up a kept item")
	gold = d.gold
	var before: Array = d.bag.duplicate()
	var got := Profile.sell_many(before.map(func(i): return i.uid))
	var gone: Array = before.filter(func(i): return Profile.find(i.uid).is_empty())
	ok(got > 0 and d.gold == gold + got and got == gone.reduce(func(sum, i): return sum + Stats.sell_value(i), 0), "selling together pays what the items are worth")
	ok(not Profile.find(cheap.uid).is_empty() and not Profile.find(prize.uid).is_empty() and worn.all(func(uid): return not Profile.find(uid).is_empty()), "it leaves kept, worn and better items alone")
	ok(Profile.sell_many([cheap.uid, prize.uid, "nonsense"]) == 0, "even when asked for exactly those")
	Profile.flush()
	Profile._load()
	ok(Profile.is_kept(Profile.find(cheap.uid)) and Profile.is_new(Profile.find(prize.uid)), "the marks survive a restart")
	Profile.seen(prize.uid)
	Profile.set_keep(cheap.uid, false)
	ok(not Profile.find(prize.uid).has("new") and not Profile.find(cheap.uid).has("keep") and Profile.sell(cheap.uid), "and can be taken off")
	var sent := Loadout.clean({"equip": {"weapon": prize.merged({"keep": true})}})
	ok(not sent.equip.weapon.has("keep") and not sent.equip.weapon.has("new"), "friends never see the marks")
	d = Profile.data
	d.bag = d.bag.filter(func(i): return Profile.is_equipped_anywhere(i.uid))
	while d.bag.size() < Profile.BAG_SIZE:
		d.bag.append(Loot.make("tin_sword", 0, 1).merged({"keep": true}))
	Profile.collect({"gold": 0, "xp": 0, "items": [Loot.make("tin_sword", 0, 1)], "consumables": []})
	ok(d.bag.size() == Profile.BAG_SIZE and d.bag.all(func(i): return Profile.is_kept(i) or Profile.is_equipped_anywhere(i.uid)), "with everything kept, the new item is sold")

## The skill tree, class paths, gems, fusing and trading.
func _growing() -> void:
	var d: Dictionary = Profile.data
	var a: Dictionary = Profile.account
	d.level = 30
	d.gold = 0
	d.branches = []
	Profile.reset_talents()
	ok(Profile.why_not("might") == "branch" and not Profile.open_branch("body"), "a branch needs gold")
	d.gold = 1000000
	var branch := Profile.branch_price("body")
	ok(Profile.open_branch("body") and d.gold == 1000000 - branch and not Profile.open_branch("body"), "it is paid for once")
	Profile.change_talent("tempo", 1)
	ok(Profile.talent("tempo") == 0 and Profile.why_not("tempo") == "row", "lower rows wait for points above")
	for i in 2: Profile.change_talent("might", 1)
	Profile.change_talent("tempo", 1)
	Profile.change_talent("might", -1)
	ok(Profile.talent("tempo") == 1 and Profile.talent("might") == 2, "and hold the points they lean on")
	Profile.choose_ult("guard_parade")
	ok(Profile.build().ult == "guard", "an ultimate has to be learned first")
	for perk in ["thick_tin", "spiky_shell", "shield_bash"]:
		for i in 3: Profile.change_talent(perk, 1)
	Profile.change_talent("guard_parade", 1)
	Profile.choose_ult("guard_parade")
	ok(Profile.build().ult == "guard_parade" and Loadout.clean(Profile.loadout()).ult == "guard_parade", "then it can be chosen, and friends hear of it")
	ok(Loadout.clean({"class": "guard", "level": 30, "ult": "guard_parade"}).ult == "guard", "but not made up")
	ok(Profile.choose_path(10, "paladin") and d.gold == 1000000 - branch and Stats.own_types(Profile.loadout()) == ["phys", "magic"], "the first class path is free, and a paladin deals magic too")
	ok(Profile.choose_path(10, "bulwark") and d.gold == 1000000 - branch - Prices.path(10, d.level) and Profile.paths_waiting() == [20, 30].filter(func(at): return d.level >= at), "changing it costs gold")
	ok(Profile.upgrade_gadget("leap") and Profile.loadout().gadgets.leap == 1 and Profile.buy_pocket() and Profile.bag_size() == 70, "gold also buys better gadgets and pockets")
	d.bag = d.bag.filter(func(i): return Profile.is_equipped_anywhere(i.uid))
	var one := Loot.make("tiny_top", 1, 4)
	var two := Loot.make("tiny_top", 1, 7)
	d.bag.append_array([one, two, Loot.make("ruby_gear", 1, 7)])
	ok(Profile.fuse(one.uid, d.bag[-1].uid).is_empty(), "different things don't fuse")
	var made := Profile.fuse(one.uid, two.uid)
	ok(made.rarity == 2 and made.level == 7 and Profile.find(one.uid).is_empty() and Profile.find(two.uid).is_empty(), "two of a kind become a better one")
	ok(not Profile.swap(made.uid, Loot.make("tiny_top", 0, 7)) and not Profile.swap(made.uid, Loot.make("tiny_top", 2, 20)), "a trade can't be a gift")
	var count: int = d.bag.size()
	ok(Profile.swap(made.uid, Loot.make("loaded_die", 2, 8)) and d.bag.size() == count and a.trades == 1, "a fair one works, and uses one up")
	ok(not Profile.can_trade(d.bag[-1]), "a traded thing stays")
	a.trades = 0
	a.gems = 0
	ok(not Profile.swap(d.bag[-2].uid, Loot.make("loaded_die", 1, 7)), "no trades left")
	ok(Progress.order().filter(Profile.is_unlocked) == ["forest"], "all worlds but the first start locked")
	Profile.won("forest", 1)
	ok(a.gems == 7 and a.trades == 2, "a first win pays gems and brings trades back")
	Profile.won("forest", 0)
	ok(a.gems == 7, "the same win pays only once")
	_gears()
	Profile.flush()
	Profile._load()
	ok(Profile.is_unlocked("desert") and Profile.account.gems == a.gems and Profile.build().ult == "guard_parade" and Profile.talent("tempo") == 1 and Profile.data.specs["10"] == "bulwark", "all of it survives a restart")
	Profile.data.level = 2
	Profile.data.builds[Profile.data.build].talents = {}

## Seven gears in every world, counted and never saved. The next world asks for the great boss and for enough of them.
func _gears() -> void:
	var a: Dictionary = Profile.account
	var road: Progress = Profile.progress
	ok(road.gears() == 1 and road.has_gear("forest", "boss") and not Profile.is_unlocked("desert"), "a great boss alone opens nothing")
	ok(road.next_goal() == {"world": "forest", "gear": "b_drum"}, "the arrow shows where the next gear is")
	Profile.won("forest", 0, "b_drum")
	Profile.won("forest", 0, "b_chef")
	Profile.begin_run()
	Profile.found_secret("forest")
	ok(road.gears() == 4 and Profile.is_unlocked("desert") and not Profile.is_unlocked("frozen") and Profile.run.opened == ["desert"], "the fourth gear opens the next world, and a secret is one")
	ok(road.next_goal() == {"world": "desert", "gear": "d_digger"}, "and the arrow goes on")
	Profile.won("forest", 3, "b_drum")
	ok(road.gears() == 6 and road.has_gear("forest", "tricky") and road.has_gear("forest", "fierce"), "a win on Fierce is one on Tricky, too")
	for boss in Progress.rungs("desert").slice(0, 3): Profile.won("desert", 0, boss)
	ok(road.gears() == 9 and not Profile.is_unlocked("frozen"), "enough gears are not enough without the great boss")
	Profile.won("desert", 0, "d_pharaoh")
	ok(Profile.is_unlocked("frozen") and not Profile.is_unlocked("haunted"), "and so on along the road")
	ok(not a.keys().any(func(k): return "gear" in k), "gears are not in the save")
	ok(Profile.look_waits("hat", "penguin") == "" and Profile.look_waits("hat", "pumpkin") == "haunted" and Profile.new_looks() == ["desert", "frozen"], "looks come with their world, and say that they are new")
	var gems: int = a.gems
	a.gems = 99
	ok(not Profile.buy_cosmetic("hat", "pumpkin") and a.gems == 99 and Profile.buy_cosmetic("hat", "penguin"), "those of a closed world can't be bought")
	a.cosmetics.append("cape:bat")
	ok(Profile.owns("cape", "bat") and Profile.look_waits("cape", "bat") == "", "but what was bought is worn")
	Profile.saw_looks("desert")
	ok(Profile.new_looks() == ["frozen"], "nothing is new for long")
	ok(Profile.is_pioneer() and Profile.owns("hat", "pioneer") and Profile.owns("cape", "pioneer") and Profile.owns("key_color", "pioneer") and not Profile.owns("hat", "pumpkin"), "whoever plays before 1.0 has the Pioneer set")
	var mark: Dictionary = a.pioneer
	a.pioneer = {}
	ok(not Profile.owns("hat", "pioneer") and not Profile.buy_cosmetic("hat", "pioneer") and not Profile.owns("key_color", "pioneer"), "and nobody else, not for gems either")
	a.pioneer = mark
	a.gems = gems
	ok(Array(GameData.WORLDS) == Progress.order(), "everything that lists the worlds has the order of the road")

## Two types of damage, and enemies that keep up.
## Golden Toys and team combos.
func _mastery() -> void:
	var hero: Dictionary = Profile.fresh("engineer")
	ok(not Mastery.is_golden(hero), "a new toy is not golden")
	ok(Mastery.note(hero, {"built": 300.0, "wound": 200.0, "built_kills": 12.0}, false, "forest", 0).size() == 2, "feats finish when their count is reached")
	Mastery.note(hero, {"built_kills": 400.0}, false, "forest", 0)
	hero.level = 20
	for id in GameData.WORLDS:
		Mastery.note(hero, {"downs": 1.0}, true, id, GameData.DIFFICULTIES.size() - 1)
	ok(not Mastery.is_golden(hero), "falling spoils the spotless feat")
	ok(Mastery.note(hero, {}, true, "forest", GameData.DIFFICULTIES.size() - 1).size() == 1 and Mastery.is_golden(hero), "the last feat turns the toy gold")
	for cls in GameData.classes():
		ok(Mastery.list(cls).size() == 6, "%s has six feats" % cls)
	ok(Mastery.clean({"worlds": ["mars", "forest"], "wall": NAN, "saver": "x", "ghost": 3}) == {"worlds": ["forest"], "ghost": 3.0}, "broken feats are cleaned")
	ok(Combos._find("bomb", "whirl") == "fire_whirl" and Combos._find("phys", "phys") == "", "combo recipes work both ways round")
	for id in Combos.recipes():
		for part in Combos.recipes()[id].of:
			ok(part in ["guard", "phys", "magic"] or GameData.abilities().has(part), "%s is made of things that exist" % id)

func _types() -> void:
	var plain := func(cls: String, weapon: String, more := {}): return Stats.compute(Loadout.clean({"class": cls, "level": 30, "equip": {"weapon": {"id": weapon, "level": 1}}}.merged(more)))
	ok(Stats.might(plain.call("guard", "tin_sword"), "phys") > Stats.might(plain.call("guard", "spark_wand"), "magic"), "a class is better with its own type")
	ok(Stats.might(plain.call("guard", "spark_wand", {"specs": {"10": "paladin"}}), "magic") > 1.0, "a class path can add the other")
	var foe := _dummy(Vector3(3, 0, 0))
	foe.data = foe.data.duplicate()
	foe.data.resist = "phys"
	foe.data.weak = "magic"
	w.sheets[1].stats.crit = 0.0
	w.host_strike(foe, 100.0, 1, Vector3.ZERO, false, false, false, "phys")
	var first := 1000.0 - foe.hp
	w.host_strike(foe, 100.0, 1, Vector3.ZERO, false, false, false, "magic")
	ok(first > 55.0 and first < 90.0 and 1000.0 - first - foe.hp > 105.0, "resisting and being weak show")
	w._remove_enemy(foe.id)

## A save exactly as version 0.2.0 wrote it.
func _old_save() -> void:
	var sword := Loot.make("squire_blade", 2, 6)
	_write(JSON.stringify({"v": 1, "name": "Ana", "gold": 635, "xp": 390, "level": 4, "wins": 1, "best": 1,
		"look": {"head": 1, "body": 2, "legs": 3, "hat": 3, "cape": -1, "dye": 3, "key": 2}, "bag": [sword],
		"builds": [{"name": "Mine", "equip": {"weapon": sword.uid, "armor": "", "charm": ""}, "abilities": ["bomb", "leap"], "talents": {"might": 2, "vigor": 1, "tempo": 0}}],
		"build": 0, "consumables": {"oil_can": 4}, "last_host": {"ip": "192.168.1.9", "name": "Leo"}, "volume": {"music": 0.0, "sfx": 0.0}}))
	Profile._load()
	var d: Dictionary = Profile.data
	ok(d.name == "Ana" and d.gold == 635 and d.level == 4 and d.xp == 390 and d.wins == 1, "an old save keeps gold, level and wins")
	ok(d.bag.size() == 1 and Profile.equipped("weapon").id == "squire_blade" and Profile.build().name == "Mine" and Profile.talent("might") == 2, "an old save keeps items and builds")
	ok(d.look.top == "mage" and d.look.legs == "rogue" and d.look.top_color == "ocean" and d.look.key_color == "mint", "an old look becomes the closest new one")
	ok(Profile.account.volume.sfx == 0.0 and Profile.account.last_host.name == "Leo", "an old save keeps its settings")
	ok(Profile.needs_class() and _copies("before-v5") == 1 and Profile.data.branches == ["body"], "it is backed up, and asks for a class once")
	Profile.choose_class("puppet")
	Profile._load()
	ok(Profile.data["class"] == "puppet" and not Profile.needs_class() and Profile.data.gold == 635, "the converted save loads again")
	Profile.choose_class("guard")
	ok(Profile.data["class"] == "puppet", "a class is permanent")
	# A save as 0.3.0 wrote it, from before items could be kept: loading and saving changes nothing.
	Profile.flush()
	var file_before: Variant = JSON.parse_string(FileAccess.get_file_as_string(Profile._path))
	Profile._load()
	Profile.save(true)
	ok(JSON.parse_string(FileAccess.get_file_as_string(Profile._path)) == file_before and not "keep" in FileAccess.get_file_as_string(Profile._path), "a 0.3.0 save loads and saves unchanged")

func _write(text: String) -> void:
	var file := FileAccess.open(Profile._path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _copies(why: String) -> int:
	return Array(DirAccess.get_files_at("user://")).filter(func(f): return f.begins_with("rules_check." + why)).size()

func _remove_files() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("rules_check"):
			DirAccess.remove_absolute("user://" + file)

func _dummy(offset: Vector3, hp := 1000.0) -> Enemy:
	var e: Enemy = w.spawn_enemy("minion", w.local_player().global_position + offset)
	e.hp = hp
	e.max_hp = hp
	e.set_physics_process(false)
	return e

func _combat() -> void:
	var me: Player = w.local_player()
	var s: Dictionary = w.sheets[1]
	var here := me.global_position
	for moves in GameData.combat().moves:
		me.moves = GameData.combat().moves[moves]
		me.weapon = moves
		var foe := _dummy(Vector3(0, 0, 1.8))
		await wait(0.1)
		s.next_attack = 0.0
		w.host_attack(1, 0, s.pos, 0.0)
		await wait(0.75)
		ok(foe.hp < 1000.0, "%s hits" % moves)
		w._remove_enemy(foe.id)
	for ability in GameData.abilities().keys().filter(func(id): return not Engineer.is_piece(id)):      # for those see engineer_check
		Net.players[1].loadout.abilities[0] = ability
		s.ready_at[0] = 0.0
		s.hp = 40.0
		me.global_position = here
		await wait(0.1)
		var foe := _dummy(Vector3(0, 0, 2.5))
		w.host_ability(1, 0, s.pos, 0.0, Vector3(0, 0, 2.5))
		await wait(1.1)
		match ability:
			"music_box": ok(s.hp <= 40.0 and s.own + s.shield > 0.0, "music box shields, and mends nothing")
			"overwind": ok(w._haste(s) > 1.4, "overwind speeds you up")
			"bubble": ok(s.shield > 30.0, "bubble shields")
			_: ok(foe.hp < 1000.0, "%s hits" % ability)
		var left: float = foe.hp
		w.host_ability(1, 0, s.pos, 0.0, Vector3(0, 0, 2.5))
		await wait(0.2)
		ok(ability in ["whirl", "music_box", "bubble"] or foe.hp == left, "%s has to recharge" % ability)      # a second press pops the bubble, see gadgets_check
		w._remove_enemy(foe.id)
	s.shield = 10.0
	s.own = 0.0
	s.hp = 90.0
	s.safe_until = 0.0
	s.state = 0
	w.host_hurt_player(1, 30.0)
	ok(s.shield == 0.0 and s.hp > 65.0 and s.hp < 90.0, "shield soaks first")
	s.safe_until = 0.0
	s.state = Player.State.DODGE
	var before: float = s.hp
	w.host_hurt_player(1, 30.0)
	ok(s.hp >= before, "dodging avoids damage")

## A mission grows and shrinks with the party, also in the middle of a fight.
func _party_size() -> void:
	for what: String in GameData.PARTY:
		var row: Array = GameData.PARTY[what]
		ok(row.size() == Net.MAX_PLAYERS and row[0] == 1.0, "%s is set for every party size" % what)
		ok(range(1, row.size()).all(func(i): return row[i] > row[i - 1]), "%s grows with every friend" % what)
	var each := range(1, 7).map(func(n): return GameData.for_party("health", n) * GameData.for_party("crowd", n) / n)
	ok(each.max() < 1.1 and each.min() > 0.9, "about the same work for everyone in any party: %s" % str(each))
	ok(GameData.SLOT_COLORS.size() == Net.MAX_PLAYERS, "a colour for everyone")
	var foe := _dummy(Vector3(3, 0, 0))
	var full := foe.max_hp
	foe.hp = foe.max_hp * 0.5
	var harm := foe.damage
	w._fit_enemies(Vector2i(1, 0), Vector2i(6, 0))
	ok(is_equal_approx(foe.max_hp, full * 2.8) and is_equal_approx(foe.hp, foe.max_hp * 0.5) and foe.damage > harm, "five friends join: tougher, and as hurt as before")
	w._fit_enemies(Vector2i(6, 0), Vector2i(1, 0))
	ok(is_equal_approx(foe.max_hp, full) and is_equal_approx(foe.damage, harm), "they leave: back to normal")
	foe.queue_free()
	w.enemies.erase(foe.id)

func _as(cls: String, talents := {}) -> Dictionary:
	var s: Dictionary = w.sheets[1]
	s["class"] = cls
	s.ult_id = cls
	s.talents = talents
	s.perk = {}
	s.ult = 1.0
	s.ult_rest = 0.0
	s.hp = s.stats.max_hp
	s.safe_until = 0.0
	s.shield = 0.0
	s.state = 0
	return s

func _ultimates() -> void:
	var me: Player = w.local_player()
	var here := me.global_position
	for cls in GameData.classes():
		me.global_position = here
		await wait(0.15)
		var s := _as(cls)
		var foe := _dummy(Vector3(0, 0, 2.5), 5000.0)
		w.ults.host_use(1, s.pos, Vector3(0, 0, 2.5))
		ok(s.ult == 0.0, "%s ultimate is spent" % cls)
		if cls == "puppet":
			w.host_strike(foe, 100.0, 1, Vector3.ZERO)
		await wait(1.6)
		match cls:
			"guard":
				var before: float = s.hp
				s.shield = 0.0
				s.own = 0.0
				s.safe_until = 0.0
				w.host_hurt_player(1, 40.0)
				ok(before - s.hp < 12.0, "a fortress stops most damage")
			"puppet": ok(foe.hp < 5000.0 - 150.0, "shadows repeat hits")
			_: ok(foe.hp < 4900.0, "%s ultimate hurts enemies" % cls)
		if cls == "brawler": await wait(1.2)
		if cls == "engineer": await wait(7.5)      # until they have climbed down
		w._remove_enemy(foe.id)
	w.ults._forts.clear()
	me.global_position = here
	await wait(0.2)
	var s := _as("guard")
	s.ult = 0.0
	var foe := _dummy(Vector3(0, 0, 2), 5000.0)
	w.host_strike(foe, 900.0, 1, Vector3.ZERO)
	ok(s.ult > 0.1 and s.ult < 1.0, "fighting charges the ultimate")
	w._remove_enemy(foe.id)

func _perks() -> void:
	var foe := _dummy(Vector3(0, 0, 2), 100000.0)
	var s := _as("guard", {"last_stand": 1})
	w.host_hurt_player(1, 9999.0)
	ok(not s.down and s.hp >= 1.0, "last stand saves you once")
	s = _as("brawler", {"heavy_hands": 3, "momentum": 3, "bounce_back": 1})
	ok(is_equal_approx(w.perks.dealt(1, foe, true, false), 1.3), "heavy hands counts for heavy hits")
	s.hp = 10.0
	w.perks.beat(1, foe, false, false)
	ok(w.perks.dealt(1, foe, false, false) > 1.3, "momentum and bounce back add up")
	s = _as("puppet", {"smoke_step": 1, "finisher": 1})
	w.perks.dodged(1)
	ok(w.perks.sure_crit(1) and not w.perks.sure_crit(1), "smoke step works once per dodge")
	foe.hp = 10000.0
	ok(w.perks.dealt(1, foe, false, false) > 1.35, "finisher hurts weak enemies more")
	s = _as("tinker", {"overclock": 1, "big_sparks": 3})
	w.perks.used_gadget(1)
	ok(w._haste(s) > 1.2 and w.perks.dealt(1, foe, false, true) > 1.2, "overclock and big sparks work")
	s = _as("tinker", {"spare_sparks": 1})
	s.own = 0.0
	w.perks.used_gadget(1)
	ok(s.own > 1.0, "spare sparks shield")
	s = _as("puppet", {"quick_thread": 3})
	s.own = 0.0
	s.own_at = w.now()
	w.perks.landed(1, foe, 10.0, false, false, true)
	ok(is_equal_approx(w.now() - s.own_at, 0.9), "a critical hit brings the own shield back sooner")
	s = _as("brawler", {"side_by_side": 3})
	ok(is_equal_approx(w.perks.dealt(1, foe, false, false), 1.12), "side by side")
	w._remove_enemy(foe.id)
	_as("guard")
	var me: Player = w.local_player()
	me.aim_override = Vector3.ZERO
	Input.action_press("move_right")
	ok(me._swing_direction().distance_to(Vector3(1, 0, 0).rotated(Vector3.UP, GameCamera.YAW)) < 0.01, "swings follow your movement")
	Input.action_release("move_right")
	ok(me._swing_direction() == me.visual.basis.z, "standing still, swings go where you face")

func _going_down() -> void:
	var s: Dictionary = w.sheets[1]
	var gold: int = Profile.data.gold
	w.host_give_loot(s.pos, func(st): return Loot.from_chest(1, st, 0.0, true))
	ok(Profile.data.gold > gold, "chest gold arrives")
	s.state = 0
	s.safe_until = 0.0
	w.host_hurt_player(1, 9999.0)
	await wait(0.3)
	ok(w.local_player().is_down(), "you go down at zero health")
	Profile.data.consumables["spare_key"] = 1
	w.local_player()._use_consumable("spare_key", "belt_4")
	await wait(0.3)
	ok(not w.local_player().is_down() and Profile.count("spare_key") == 0, "a spare key winds you back up")
	s.safe_until = 0.0
	s.state = 0
	w.host_hurt_player(1, 9999.0)
	await wait(5.0)
	ok(w.over, "the mission fails when everyone is down")
	Net.return_to_lobby()
	await wait(0.5)
	ok(get_tree().current_scene.name == "Lobby" and Net.active, "back in the lobby, still connected")
