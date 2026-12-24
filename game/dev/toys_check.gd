extends Node
## Development only: emotes stay outside of every body, pets, the trophy shelf and the living lobby.
##   LIMIT=60 tools/run --headless res://dev/toys_check.tscn -- --autopilot=none --port=43510 [--only=emotes] [--looks=40] [--seed=1]

const STEP := 1.0 / 30.0
const CELL := 0.1
const ROUND := [["hand", LookSpace.HAND - 0.01], ["wrist", 0.07]]      ## what is measured, and how thick it is; elbows of wide toys come out of their sleeves
const DEEP := {"hand": 0.06, "wrist": 0.12}      ## more than this can be seen; a wrist may lie half in a wide coat

var failures := 0
var _args := {"only": "", "looks": "24", "seed": "1", "loud": ""}

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	await get_tree().process_frame
	if _args.only in ["", "emotes"]:
		_emotes()
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

# --- Emotes --------------------------------------------------------------------------------

func _emotes() -> void:
	seed(int(_args.seed))
	var worst := {}
	var bad := {}
	var moves := {}
	var began := Time.get_ticks_msec()
	for i in int(_args.looks):
		var toy := _dressed(_random() if i > 3 else [{"height": "short", "shape": "chunky", "head_size": "big", "neck": "bell"}, {"height": "tall", "shape": "slim", "head_size": "small"}, {"hat": "mage", "hair": "long"}, {"hair": "pigtails", "neck": "float", "head_size": "big"}][i])
		var solid := _solid(toy)
		for id: String in ["idle"] + Emotes.ids():
			var found := _play(toy, id, solid)
			if found.over > worst.get(id, [-9.0])[0]:
				worst[id] = [found.over, found.deep, found.what, found.at, i]
			if found.over > 0.0 and id != "idle":
				bad[id] = bad.get(id, 0) + 1
				if _args.loud:
					print("  look %d %s %.3f %s at %.2f s  %s" % [i, id, found.deep, found.what, found.at, toy.get_meta("look")])
			moves[id] = maxf(moves.get(id, 0.0), found.fast)
		toy.free()
	print("standing still for comparison: %.1f cm (%s, look %d)" % [worst.idle[1] * 100.0, worst.idle[2], worst.idle[4]])
	for id: String in Emotes.ids():
		ok(not bad.has(id), "%s: at most %.1f cm inside (%s, %.1f s, look %d), %d of %s looks too deep" % [id, worst[id][1] * 100.0, worst[id][2], worst[id][3], worst[id][4], bad.get(id, 0), _args.looks])
		ok(moves[id] < 0.42, "%s: no jumps, at most %.0f cm in a thirtieth of a second" % [id, moves[id] * 100.0])
	print("%d looks took %d ms" % [int(_args.looks), Time.get_ticks_msec() - began])

func _random() -> Dictionary:
	var look := {}
	for part: String in GameData.looks().parts:
		look[part] = GameData.looks().parts[part].pick_random()[0]
	return look

func _dressed(look: Dictionary) -> CharacterVisual:
	var equip := {}
	if randf() < 0.5:
		var armors := GameData.items().keys().filter(func(id): return GameData.items()[id].slot == "armor")
		equip.armor = {"id": armors.pick_random(), "rarity": randi() % 4, "level": 1, "affixes": [], "uid": ""}
	var toy := CharacterVisual.new()
	add_child(toy)
	toy.setup_hero({"look": Loadout.default_look().merged(look, true), "equip": equip, "class": "guard"})
	toy.set_process(false)
	toy.set_meta("look", str(look, equip.get("armor", {}).get("id", "")))
	toy.space(true)
	return toy

## Every point of the sculpted parts with its normal, sorted into boxes; apart from how LookSpace does it, so it can judge it.
func _solid(toy: CharacterVisual) -> Dictionary:
	var out := {"head": {}, "chest": {}, "spine": {}}
	var look: Dictionary = toy._worn.look
	for part: String in toy._worn.parts:
		if part.begins_with("arm_") or part.begins_with("leg_"):
			continue
		var m: Dictionary = LookParts.all().models[part]
		for i: int in m.v.size():
			var best := i * 4
			for k in range(i * 4, i * 4 + 4):
				if m.w[k] > m.w[best]: best = k
			var bone: String = LookParts.all().bones[m.b[best]]
			var v: Vector3 = toy._worn.moved[part] * m.v[i] if toy._worn.moved.has(part) else m.v[i]
			var to := ""
			if bone == "head":
				to = "head"
				v = Vector3(0, 1.241425, 0) + (v - Vector3(0, 1.241425, 0)) * LookBody.head_size(look)
			elif bone in ["chest", "spine", "hips"]:
				to = "chest" if bone == "chest" else "spine"
				v *= Vector3(LookBody.wide(look), 1, LookBody.wide(look))
			if to != "" and v.z > -0.3:
				var box := Vector3i((v / CELL).floor())
				if not out[to].has(box):
					out[to][box] = []
				out[to][box].append([v, m.n[i]])
	return out

## The deepest a ball of this size at this place goes in.
func _depth(p: Vector3, size: float, points: Dictionary) -> float:
	var box := Vector3i((p / CELL).floor())
	var over := 0.2
	var under := 0.2
	for x in range(-2, 3):
		for y in range(-2, 3):
			for z in range(-2, 3):
				for point: Array in points.get(box + Vector3i(x, y, z), []):
					var far: float = p.distance_to(point[0])
					if (p - point[0]).dot(point[1]) >= 0.0:
						over = minf(over, far)
					else:
						under = minf(under, far)
	# Cloth has two sides a finger apart; then only the distance counts.
	return size + under if under < over - 0.015 else size - over

func _play(toy: CharacterVisual, id: String, solid: Dictionary) -> Dictionary:
	var skeleton := toy._skeleton
	var out := {"over": -9.0, "deep": -1.0, "what": "", "at": 0.0, "fast": 0.0}
	if id != "idle":
		toy.show_emote(id)
	var animation: String = "Idle" if id == "idle" else Emotes.KINDS[id][5]
	var before := {}
	var time := 0.0
	var turn := 0
	while time < 1.0 if id == "idle" else toy.emote.step(toy, STEP):
		time += STEP
		skeleton.reset_bone_poses()
		toy.anim.play(animation)
		toy.anim.seek(fmod(time, toy.anim.get_animation(animation).length), true)
		if toy.emote:
			toy.emote.pose(toy.life)
		turn += 1
		for side: String in ["l", "r"]:
			var hand := toy.life.palm(side)
			var elbow := toy.life.joint("lowerarm." + side)
			if before.has(side):
				out.fast = maxf(out.fast, before[side].distance_to(hand))
			before[side] = hand
			if turn % 2 and time > 0.2 and not (toy.emote and toy.emote.ending()):
				for part: Array in ROUND:
					var p := hand if part[0] == "hand" else elbow.lerp(hand, 0.70)
					for bone: String in solid:
						var deep := _depth(toy.life.moved(bone).affine_inverse() * p, part[1], solid[bone])
						if deep - DEEP[part[0]] > out.over:
							out.merge({"over": deep - DEEP[part[0]], "deep": deep, "what": "%s.%s in %s" % [part[0], side, bone], "at": time}, true)
	toy.emote = null
	return out
