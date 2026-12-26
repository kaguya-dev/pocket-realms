extends "res://dev/look_peek.gd"
## Development only: the pairs of worn things that are most likely to run into each other, in the game's own pieces and places.
##   tools/peek res://dev/wardrobe_peek.tscn -- --autopilot=none --port=N --dir=/abs/dir --sheet=wardrobe --view=close|game [--pick=text] [--yaws=160,25]

func _rows(sheet: String) -> Array:
	if sheet == "arms":          # long hair against everything a hand can hold, in the moves that raise it
		var held := []
		for id: String in GameData.items():
			if GameData.items()[id].slot == "weapon" and (_args.pick == "" or Array(String(_args.pick).split(",")).has(id)):
				for pose: String in String(_args.get("poses", "idle,run,chop,cheer")).split(","):
					held.append(["%s %s" % [id, pose], toy({"hair": "long", "hair_color": "ginger"}, {"weapon": item(id, 2)}), pose, float(String(_args.get("yaws", "25")).split(",")[0])])
		return held
	var cases := [
		["long bat", {"hair": "long", "cape": "bat"}], ["long pages", {"hair": "long", "cape": "pages"}], ["long rogue", {"hair": "long", "cape": "rogue"}],
		["bob bat", {"hair": "bob", "cape": "bat"}], ["pages key", {"cape": "pages"}], ["mail sit", {}, "button_mail", "sit"],
		["robe", {}, "patchwork_robe"], ["mail", {}, "button_mail"], ["long moon", {"hair": "long", "key": "moon"}],
		["backpack", {"back": "backpack"}], ["snail", {"back": "snail"}], ["acorn", {}, "acorn_plate"]]
	var out := []
	for c: Array in cases:
		var equip := {"armor": item(c[2], 2)} if c.size() > 2 else {}
		for turn: String in String(_args.get("yaws", "160,25")).split(","):
			var look: Dictionary = {"hair": "short", "hair_color": "ginger"}.merged(c[1], true)
			out.append([c[0], toy(look, equip), _args.pose if _args.has("pose") else c[3] if c.size() > 3 else "idle", float(turn)])
	return out.filter(func(row): return _args.pick == "" or Array(String(_args.pick).split(",")).any(func(p): return p in row[0]))
