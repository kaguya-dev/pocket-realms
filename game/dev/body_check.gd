extends Node
## Development only: rides, and the five steps of height, weight and head: what they are, what they change, and that every
## toy they make stands, holds and wears things as it should.
##   LIMIT=90 tools/run --headless res://dev/body_check.tscn -- --autopilot=none --port=N

const Looks := preload("res://dev/looks_check.gd")
## What a save of 0.6.1 or older may say, and the sizes it had.
const OLD := {"height": {"short": 0.87, "regular": 1.0, "tall": 1.12}, "shape": {"slim": [0.86, 0.88, 0.90], "regular": [1.0, 1.0, 1.0], "chunky": [1.20, 1.14, 1.12]},
	"head_size": {"small": 0.89, "regular": 1.0, "big": 1.13}}

var failures := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func _ready() -> void:
	_steps()
	_words()
	_trades()
	_sums()
	_strangers()
	_rides()
	await _toys()
	print("BODY CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _look(height: int, shape: int, head: int) -> Dictionary:
	var look := Loadout.default_look()
	for i in 3:
		LookBody.set_step(look, LookBody.PARTS[i], [height, shape, head][i])
	return look

func _every() -> Array:
	var out := []
	for i in 125:
		out.append(_look(i % 5 - 2, i / 5 % 5 - 2, i / 25 - 2))
	return out

func _steps() -> void:
	for part in LookBody.PARTS:
		var info: Dictionary = GameData.body()[part]
		ok(info.steps.size() == 5 and info.steps[2].stats.is_empty() and info.steps[2].id == "regular", "%s has five steps, the middle one is neutral" % part)
		var look := Loadout.default_look()
		var back := range(-2, 3).map(func(s):
			LookBody.set_step(look, part, s)
			return LookBody.step(look, part))
		ok(back == [-2, -1, 0, 1, 2], "%s: every step can be set and read" % part)
		LookBody.set_step(look, part, 9)
		ok(LookBody.step(look, part) == 2, "%s stops at the last step" % part)
		var sizes: Array = info.steps.map(func(s): return s.size if s.size is Array else [s.size])
		for i in sizes[0].size():
			var even := range(1, 5).all(func(s): return sizes[s][i] > sizes[s - 1][i])
			for end in [0, 4]:
				even = even and absf((sizes[2][i] + sizes[end][i]) / 2.0 - sizes[1 if end == 0 else 3][i]) < 0.006
			ok(even, "%s %d: the sizes grow evenly" % [part, i])

func _words() -> void:
	for part in OLD:
		for word: String in OLD[part]:
			var look := Loadout.look({part: word})
			ok(look[part] == word and LookBody._step_of(look, part).size == OLD[part][word], "%s %s from an old save stays as it was" % [part, word])
			ok(LookBody.step(look, part) == {"regular": 0}.get(word, -2 if word in ["short", "slim", "small"] else 2), "and is the right step")
	for look: Dictionary in _every():
		if Loadout.look(JSON.parse_string(JSON.stringify(look))) != look:
			ok(false, "a body survives saving")
			return
	ok(true, "every body survives saving and the network")

## Every step gives and takes, and a middle step half as much as the last.
func _trades() -> void:
	for part in LookBody.PARTS:
		var steps: Array = GameData.body()[part].steps
		for i in [0, 1, 3, 4]:
			var gives: Dictionary = steps[i].stats
			ok(gives.values().any(func(v): return v > 0.0) and gives.values().any(func(v): return v < 0.0) and gives.keys().all(func(s): return s in Stats.NAMES), "%s %s is a trade" % [part, steps[i].id])
		for ends in [[0, 1], [4, 3]]:
			var all: Dictionary = steps[ends[0]].stats
			var half: Dictionary = steps[ends[1]].stats
			ok(all.size() == half.size() and all.keys().all(func(s): return is_equal_approx(half.get(s, 0.0), all[s] / 2.0)), "%s %s is half of %s" % [part, steps[ends[1]].id, steps[ends[0]].id])
	ok(LookBody.stats(Loadout.default_look()).is_empty() and LookBody.stat_lines(Loadout.default_look()).is_empty() and LookBody.stats({}).is_empty(), "the regular body changes nothing")
	for language in ["en", "pt_BR"]:
		var before := TranslationServer.get_locale()
		TranslationServer.set_locale(language)
		print("      ", LookBody.stat_lines(_look(2, 2, -2)).map(func(l): return ("(good) " if l.good else "(bad) ") + l.text), " ", LookBody.stat_lines(_look(-1, -1, 1)).map(func(l): return l.text))
		TranslationServer.set_locale(before)

## Once in the sum, for every class, poor and rich.
func _sums() -> void:
	for cls: String in GameData.classes():
		var wrong := []
		for level in [1, 14, 50]:
			var loadout := {"class": cls, "equip": {}, "talents": {}, "level": level, "specs": {}, "look": Loadout.default_look()}
			for slot in Profile.SLOTS:
				for id: String in GameData.items():
					if GameData.items()[id].slot == slot and level > 1:
						loadout.equip[slot] = {"id": id, "rarity": 1, "level": level, "affixes": [], "uid": ""}
			var bare := Stats.compute(loadout)
			for look: Dictionary in _every():
				loadout.look = look
				var now := Stats.compute(loadout)
				var gives := LookBody.stats(look)
				for stat in Stats.NAMES:
					var want: float = roundf(bare.max_hp * gives.get("max_hp", 0.0)) if stat == "max_hp" else gives.get(stat, 0.0)
					if absf(now[stat] - bare[stat] - want) > 0.0001 and not is_equal_approx(now[stat], Stats.CAPS.get(stat, INF)) and bare[stat] < Stats.CAPS.get(stat, INF):
						wrong.append([level, stat, bare[stat], now[stat], want])
				if now != Stats.compute(Loadout.clean(JSON.parse_string(JSON.stringify(loadout))).merged({"level": level}, true)) and level > 1:
					wrong.append([level, "cleaned", look])
		ok(wrong.is_empty(), "%s: the body counts exactly once %s" % [cls, wrong.slice(0, 3)])

## Nobody gets a body, or a number, that doesn't exist.
func _strangers() -> void:
	for bad in [{"height": 2}, {"height": "giant"}, {"shape": {"stats": {"power": 9}}}, {"head_size": null}, {"height": ["tall"]}]:
		ok(Loadout.look(bad) == Loadout.default_look() and LookBody.stats(bad).is_empty(), "%s is a regular body" % bad)

## Rides are won from main bosses, whenever that was, and only what is yours can be chosen.
func _rides() -> void:
	var ids: Array = GameData.looks().parts.ride.map(func(r): return r[0])
	ok(ids.size() == GameData.WORLDS.size() + 1 and ids[0] == "wagon" and GameData.looks().ride_worlds.keys() == ids.slice(1) and GameData.WORLDS.all(func(w): return w in GameData.looks().ride_worlds.values()), "a wagon, and a ride from every world")
	ok(ids.all(func(id): return Loadout.look({"ride": id}).ride == id) and [{}, {"ride": "rocket"}, {"ride": 3}].all(func(l): return Loadout.look(l).ride == "wagon"), "rides travel with the look, old saves and unknown ones get the wagon")
	var kept := [Profile.account, Profile.data]
	Profile.account = Profile._blank()
	Profile.data = Profile.fresh("guard")
	Profile.account.gems = 99
	ok(ids.filter(func(id): return Profile.owns("ride", id)) == ["wagon"], "a new player has the wagon")
	ok(Profile.ride("beetle") == {"owned": false, "world": "forest", "boss": "boss"} and Profile.ride("rocket") == {"owned": false, "world": "", "boss": ""}, "and is told which boss gives the beetle")
	Profile.set_look("ride", "beetle")
	ok(Profile.data.look.ride == "wagon" and not Profile.buy_cosmetic("ride", "beetle") and Profile.account.gems == 99, "a ride that isn't yours can't be chosen or bought")
	Profile.won("forest", 0, "b_pirate")
	ok(not Profile.owns("ride", "beetle"), "another boss of the world doesn't give it")
	Profile.won("forest", 0, "boss")
	Profile.set_look("ride", "beetle")
	ok(Profile.data.look.ride == "beetle" and not Profile.owns("ride", "batcoach"), "the main boss does")
	Profile.account = Profile._blank()
	Profile.account = OldSaves.to_road(Profile.account.merged({"beaten": {"haunted": 1}, "medals": {}}, true))      # from before trophies were kept
	ok(Profile.owns("ride", "batcoach") and not Profile.owns("ride", "starship"), "a boss beaten in an old save counts")
	Profile.account.medals.boss = 1
	ok(Profile.rides() == ["beetle", "batcoach"] and Profile.loadout().rides == Profile.rides(), "the party is told which rides are owned")
	var liar := Loadout.clean(Profile.loadout().merged({"rides": ["rocket", 4, "beetle", "beetle", {}], "look": {"ride": "starship"}}, true))
	ok(liar.rides == ["beetle"] and liar.look.ride == "wagon" and Loadout.clean({"rides": "beetle"}).rides == [], "the host keeps only known rides, and only a favourite that is owned")
	_party_ride()
	Profile.account = kept[0]
	Profile.data = kept[1]

## What a party of three may choose from, without a network. net_check --case=body does it with one.
func _party_ride() -> void:
	var one := func(rides: Array, favourite: String): return {"name": "x", "slot": 0, "ready": false, "loadout": Loadout.clean({"rides": rides, "look": {"ride": favourite}})}
	var before: Dictionary = Net.players
	Net.players = {1: one.call(["beetle"], "beetle"), 7: one.call(["starship"], "starship"), 9: one.call(["starship", "beetle"], "wagon")}
	ok(Net.party_rides() == [{"id": "wagon", "owners": [1, 7, 9]}, {"id": "beetle", "owners": [1, 9]}, {"id": "starship", "owners": [7, 9]}], "the party's rides and whose they are")
	ok(Net.party_ride() == "beetle", "without a choice it is the host's favourite")
	Net.players[1].ride = "starship"
	Net.players.erase(7)
	Net._check_ride()
	ok(Net.party_ride() == "starship", "a ride stays while anybody owns it")
	Net.players.erase(9)
	Net._check_ride()
	ok(Net.party_ride() == "beetle", "and goes with its last owner")
	Net.players = before

func _toys() -> void:
	var plain := {}
	var wrong := []
	var tops := {}
	for look: Dictionary in _every():
		look.hat = "mage"
		var visual := CharacterVisual.new()
		add_child(visual)
		visual.setup_hero({"look": look, "class": "guard", "equip": {"weapon": {"id": "tin_sword", "rarity": 0, "level": 1, "affixes": [], "uid": ""}}})
		visual.anim.play("Idle")
		visual.anim.seek(0.4, true)
		visual.anim.speed_scale = 0.0
		for frame in 2: await get_tree().process_frame      # what the hand holds follows a frame later
		var skeleton := visual._skeleton
		var tall := LookBody.tall(look)
		var skin := LookBody.skin(look, skeleton)
		var at := func(part: String) -> PackedVector3Array: return skeleton.global_transform * (Looks.posed(part, skin, skeleton).v as PackedVector3Array)
		var feet := INF
		for leg in ["leg_left_knight", "leg_right_knight"]:
			for v: Vector3 in at.call(leg): feet = minf(feet, v.y)
		var grip: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("handslot.r"))).origin
		var held: Vector3 = visual._held[0].get_child(0).global_position
		# How the hat sits on the head, measured in heads.
		var neck: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head"))).origin
		var brim := INF
		for v: Vector3 in at.call("hat_mage"): brim = minf(brim, v.distance_to(neck))
		var crown := 0.0
		for v: Vector3 in at.call("head"): crown = maxf(crown, v.distance_to(neck))
		var now := {"feet": feet / tall, "hat": brim / crown, "blade": visual._held[0].get_child(0).global_basis.get_scale().y}
		if plain.is_empty():
			plain = now
		if now.keys().any(func(k): return absf(now[k] - plain[k]) > 0.003) or absf(feet) > 0.05 or held.distance_to(grip) > 0.002:
			wrong.append([look.height, look.shape, look.head_size, now, held.distance_to(grip)])
		tops[LookBody.step(look, "height")] = visual.top()
		visual.free()
	ok(wrong.is_empty(), "all 125 bodies stand on the ground, hold the sword in the hand and wear the hat alike %s" % [wrong.slice(0, 3)])
	print("      ", plain, " tops with a big head and a hat: ", tops)
