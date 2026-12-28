extends Node
## Runs INSIDE an old version of the game (v0.5.0 to v0.7.1), see tools/old_saves/make: writes made-up saves with that
## version's own code to user://made/<name>.json. Nobody's real save is ever touched.

const WHERE := "user://made/"
const FIRST := ["forest", "haunted", "future"]

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(WHERE)
	seed(7)
	_begin("fresh", 1)
	_end()
	_begin("forest", 1)
	Profile.won("forest", 1)
	_end()
	_begin("three_worlds", 2)
	for id in FIRST: Profile.won(id, 2 if id == "haunted" else 0)
	Profile.won("forest", 3, "b_pirate")
	_end()
	_begin("desert_open", 1)
	Profile.won("forest", 0)
	for id in FIRST: Profile.found_secret(id)
	_end()
	_begin("desert_won", 1)
	for id in FIRST:
		Profile.won(id, 1)
		Profile.found_secret(id)
	Profile.won("frozen", 0)
	Profile.won("desert", 1)
	_end()
	_begin("all_won", 5)
	_all_won()
	_end()
	_begin("guest_far", 1)      # helped a friend far ahead
	Profile.won("forest", 0, "b_chef")
	Profile.won(GameData.WORLDS[-1], 1)
	_end()
	_begin("maker_30", 1, "maker", 30)
	_maker()
	_end()
	_begin("top", 5, "", 50)
	_all_won()
	_end()
	_begin("promised", 1)
	Profile.won("forest", 1)
	var mine: Dictionary = Loot.make("ruby_gear", 1, 5)
	Profile.data.bag.append(mine)
	print("promised: ", Profile.promise_trade("ticket", mine.uid, Loot.make("tiny_top", 1, 5), "x".repeat(32)))
	_end()
	_begin("unknown", 2)
	Profile.won("haunted", 0)
	Profile.data.bag.append({"id": "moon_hammer", "rarity": 2, "level": 9, "uid": "moon", "affixes": []})
	Profile.data["pet_name"] = "Bolt"
	Profile.account["season"] = {"pass": 3}
	_end()
	print("MADE ", DirAccess.get_files_at(WHERE).size())
	get_tree().quit()

func _begin(called: String, toys: int, cls := "", level := 0) -> void:
	Profile._path = WHERE + called + ".json"
	Profile._load()
	var kinds: Array = GameData.classes().keys()
	for i in toys:
		Profile.create_character(i, cls if cls else kinds[i % kinds.size()], "Toy %d" % i, {"hair": "bob", "hat": "beanie"})
		Profile.begin_run()
		Profile.data.level = level if level else 4 + 5 * i
		Profile.data.gold = 1000 + i
		for n in 8 + 3 * i:
			Profile.data.bag.append(Loot.make(GameData.items().keys()[(n * 5 + i) % GameData.items().size()], n % 4, maxi(int(Profile.data.level) - n % 3, 1)))
		Profile.equip(Profile.data.bag[-1].uid)
		_learn(i % 3)
	Profile.add_gems(40)
	print(called, " looks: ", [Profile.buy_cosmetic("horns", "sprout"), Profile.buy_cosmetic("face", "carrot")])
	Profile.set_look("horns", "sprout")

func _learn(which: int) -> void:
	Profile.use_build(which)
	for branch in ["body", "tricks"]: Profile.open_branch(branch)
	Profile.data.gold += 600
	for round in 3:
		for perk in Stats.perks(Profile.data["class"]):
			Profile.change_talent(perk, 1)

func _maker() -> void:
	var ults: Array = GameData.classes().maker.ultimates.keys()
	for i in 3:
		_learn(i)
		Profile.choose_ult(ults[i])
	for at in [10, 20, 30]:
		Profile.choose_path(at, GameData.classes().maker.specs[str(at)].keys()[0])

func _all_won() -> void:
	for id in GameData.WORLDS:
		for boss in GameData.bosses(id):
			Profile.won(id, 4, boss)
		Profile.found_secret(id)

func _end() -> void:
	Profile.flush()
	Profile._path = ""
