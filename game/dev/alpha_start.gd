extends Node
## Development only: writes a save for a private test version, with one ready-made toy of a low level and four free
## places, everything else untouched. LIMIT=60 tools/run --headless res://dev/alpha_start.tscn -- --autopilot=none --out=/abs/profile.json
const WEARS := [["rubber_bow", 5, 1], ["felt_vest", 5, 0], ["cozy_beanie", 4, 0], ["band_ball", 4, 0]]      ## item, level, rarity
const PERKS := ["steady_hand", "steady_hand", "fresh_rubber", "long_shot"]

func _ready() -> void:
	seed(7)
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.get_slice("=", 1)
	Profile.data = Profile.fresh("archer", "Flecha")
	Profile.account.characters[Profile.account.current] = Profile.data
	Profile.data.look.merge({"hair": "ponytail", "hair_color": "teal", "top": "rogue", "legs": "rogue"}, true)
	Profile.data.level = 5
	Profile.data.gold = 120
	Profile.data.consumables = {"oil_can": 3, "firecracker": 2, "candy": 1}
	for row in WEARS:
		var item: Dictionary = Loot.make(row[0], row[2], row[1])
		if item:
			Profile.data.bag.append(item)
			Profile.equip(item.uid)
	for id in PERKS:
		if Profile.talent_points_free() > 0 and Profile.why_not(id) == "":
			Profile.change_talent(id, 1)
	print("ALPHA level %d, free points %d, wears %s, perks %s" % [Profile.data.level, Profile.talent_points_free(), Profile.SLOTS.map(func(s): return Profile.equipped(s).get("id", "-")), Profile.build().talents])
	Profile.save(true)
	Profile.flush()
	var file := FileAccess.open(out, FileAccess.WRITE)      # test runs keep their hands off the save, so write it ourselves
	file.store_string(JSON.stringify(Profile.account, "\t"))
	file.close()
	get_tree().quit()
