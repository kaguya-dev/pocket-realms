extends Node
## Development only: emotes stay outside of every body, pets, the trophy shelf and the living lobby.
##   LIMIT=60 tools/run --headless res://dev/toys_check.tscn -- --autopilot=none --port=43510 [--only=emotes] [--looks=40] [--seed=1]

const STEP := 1.0 / 30.0
const CELL := 0.1
const ROUND := [["hand", LookSpace.HAND - 0.01], ["wrist", 0.07]]      ## what is measured, and how thick it is; elbows of wide toys come out of their sleeves
const DEEP := {"hand": 0.065, "wrist": 0.13}      ## more than this can be seen; a wrist may lie half in a wide coat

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
	if _args.only in ["", "pets"]:
		_pet_rules()
		await _pets()
	if _args.only in ["", "lobby"]:
		_day_rules()
		await _lobby()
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
	var out := {"head": {"skin": []}, "chest": {"skin": []}, "spine": {"skin": []}}
	var look: Dictionary = toy._worn.look
	for part: String in toy._worn.parts:
		if part.begins_with("arm_") or part.begins_with("leg_"):
			continue
		var m: Dictionary = LookParts.part(part)
		var placed := {}       # corner -> [bone, place, normal]
		for i: int in m.v.size():
			var best := i * 4
			for k in range(i * 4, i * 4 + 4):
				if m.w[k] > m.w[best]: best = k
			var bone: String = LookParts.rig_bones()[m.b[best]]
			var v: Vector3 = toy._worn.moved[part] * m.v[i] if toy._worn.moved.has(part) else m.v[i]
			var to := ""
			if bone == "head":
				to = "head"
				v = Vector3(0, 1.241425, 0) + (v - Vector3(0, 1.241425, 0)) * LookBody.head_size(look)
			elif bone in ["chest", "spine", "hips"]:
				to = "chest" if bone == "chest" else "spine"
				v *= Vector3(LookBody.wide(look), 1, LookBody.wide(look))
			placed[i] = [to, v, m.n[i]]
			if to != "" and v.z > -0.3:
				var box := Vector3i((v / CELL).floor())
				if not out[to].has(box):
					out[to][box] = []
				out[to][box].append([v, m.n[i]])
		for i in range(0, m.i.size(), 3):
			var a: Array = placed[m.i[i]]
			var b: Array = placed[m.i[i + 1]]
			var c: Array = placed[m.i[i + 2]]
			if a[0] != "":
				var out_is: bool = (b[1] - a[1]).cross(c[1] - a[1]).dot(a[2] + b[2] + c[2]) >= 0.0
				out[a[0]].skin.append([a[1], b[1] if out_is else c[1], c[1] if out_is else b[1]])
	return out

## Whether the surface closes around a point: the share of its view that the outside covers. A single sheet never does.
static func _enclosed(p: Vector3, skin: Array) -> bool:
	var all := 0.0
	for t: Array in skin:
		var a: Vector3 = t[0] - p
		var b: Vector3 = t[1] - p
		var c: Vector3 = t[2] - p
		var la := a.length()
		var lb := b.length()
		var lc := c.length()
		all += 2.0 * atan2(a.dot(b.cross(c)), la * lb * lc + a.dot(b) * lc + b.dot(c) * la + c.dot(a) * lb)
	return absf(all) > TAU          # half of the full 4 pi

## How far a ball reaches through the nearest surface, whichever side it is on.
func _touch(p: Vector3, size: float, points: Dictionary) -> float:
	var near := 0.2
	var box := Vector3i((p / CELL).floor())
	for x in range(-2, 3):
		for y in range(-2, 3):
			for z in range(-2, 3):
				for point: Array in points.get(box + Vector3i(x, y, z), []):
					near = minf(near, p.distance_to(point[0]))
	return size - near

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
						var spot := toy.life.moved(bone).affine_inverse() * p
						var deep := _depth(spot, part[1], solid[bone])
						if deep > DEEP[part[0]] and not _enclosed(spot, solid[bone].skin):
							deep = _touch(spot, part[1], solid[bone])      # only behind a ribbon or under a brim
						var over: float = deep - DEEP[part[0]]
						if over > out.over:
							out.merge({"over": over, "deep": deep, "what": "%s.%s in %s" % [part[0], side, bone], "at": time}, true)
	toy.emote = null
	return out

# --- Pets ------------------------------------------------------------------------------------

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _pet_rules() -> void:
	var kinds: Array = GameData.looks().parts.pet.map(func(e): return e[0]).filter(func(k): return k != "none")
	ok(kinds.all(func(k): return PetLook.KINDS.has(k)) and kinds.size() == PetLook.KINDS.size(), "every pet has a shape: %s" % [kinds])
	ok(Loadout.default_look().pet == "beetle" and Profile.owns("pet", "beetle"), "everybody starts with the button beetle")
	ok(Loadout.look({"pet": "dragon"}).pet == "beetle" and Loadout.look({"pet": 7}).pet == "beetle" and Loadout.look({"pet": "seal"}).pet == "seal", "made-up pets are refused")
	ok(not Profile.owns("pet", "seal") and not Profile.buy_cosmetic("pet", "seal"), "no gems, no seal")
	Profile.account.gems = 20
	ok(Profile.buy_cosmetic("pet", "seal") and Profile.owns("pet", "seal") and Profile.account.pets == ["seal"] and Profile.account.gems == 0, "bought with Ultra Gems and kept in account.pets")
	seed(3)
	for i in 120:
		Profile.won("forest", 2, "b_drum")
	ok("pincushion" in Profile.account.pets and Profile.account.pets.count("pincushion") == 1 and not "teapot" in Profile.account.pets, "the pet of a world follows you home, once: %s" % [Profile.account.pets])
	Profile.won("haunted", 4, "h_count")
	Profile.won("haunted", 1, "h_count")
	ok(Profile.account.medals == {"b_drum": 3, "h_count": 5}, "a win hangs up a medal, the best one stays: %s" % Profile.account.medals)
	for kind: String in PetLook.KINDS:
		var look := PetLook.new(kind)
		add_child(look)
		var meshes := look.find_children("*", "MeshInstance3D", true, false)
		look.pace = 5.0
		for i in 20:
			look.animate(0.05)
		ok(meshes.size() <= 7 and look.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s: %d meshes, nothing to bump into" % [kind, meshes.size()])
		look.free()

func _pets() -> void:
	get_tree().current_scene = null
	Profile.data.look.pet = "seal"
	Net.host()
	await wait(0.8)
	var stage: LobbyStage = get_tree().current_scene.stage
	ok(stage.pet(0) != null and stage.pet(0).look.kind == "seal", "it sits beside its toy in the lobby")
	Net.start_mission(0)
	while Net.world == null or not Net.world.local_player():
		await get_tree().process_frame
	await wait(2.0)
	var w := Net.world
	w.mission.set_physics_process(false)
	var me: Player = w.local_player()
	var pet := Pet.mine
	ok(pet != null and pet.global_position.distance_to(me.global_position) < 2.6, "it comes along on the mission")
	if pet == null:
		return
	for i in 5:         # a whole party, each with another one
		Net.players[100 + i] = {"name": "Friend", "slot": i + 1, "ready": false, "loadout": Loadout.clean({"look": {"pet": PetLook.KINDS.keys()[i]}})}
	Net.players_changed.emit()
	await wait(0.5)
	var all := get_tree().root.find_children("*", "Node3D", true, false).filter(func(n): return n is Pet and n._player)
	ok(all.size() == 6 and Pet.mine == pet, "friends bring theirs: %d" % all.size())
	var spot := me.global_position
	Input.action_press("move_up")
	await wait(0.7)
	Input.action_release("move_up")
	await wait(1.0)
	ok(me.global_position.distance_to(spot) > 2.0 and pet.global_position.distance_to(me.global_position) < 2.3, "it runs after you")
	me.global_position = w.realm.plan.boss_spot + Vector3.UP * 0.2
	await wait(0.6)
	ok(pet.global_position.distance_to(me.global_position) < 3.0, "and never gets lost")
	await wait(0.4)
	var gold: int = Profile.data.gold
	w._show_loot(me.global_position + Vector3(3, 0, 1), {"gold": 40, "xp": 0, "items": [], "consumables": []})
	ok(Profile.data.gold == gold + 40, "coins are yours at once, pet or not")
	var claimed := pet._coins.size()
	await wait(3.2)
	var left := w.get_children().filter(func(n): return n is Pickup).size()
	ok(claimed == Pet.COINS and left == 0 and pet._coins.filter(func(c): return is_instance_valid(c)).is_empty(), "it fetched %d coins and nothing is left lying around" % claimed)
	var foe: Enemy = w.spawn_enemy("minion", me.global_position + Vector3(3, 0.1, 0))
	foe.set_physics_process(false)
	await wait(1.4)
	var to_foe := (foe.global_position - me.global_position).normalized()
	ok(to_foe.dot(pet.global_position - me.global_position) < -0.6, "in a fight it hides behind its toy")
	w._remove_enemy(foe.id)
	await wait(0.4)
	for id: String in Emotes.ids():
		me.visual.show_emote(id)
		await wait(0.35)
		ok(pet._mood == id, "it notices: %s" % id)
	me.visual.stop_emote()
	w.sheets[1].down = true
	w.sheets[1].bleed = 99.0
	me._set_state(Player.State.DOWN)
	await wait(0.15)
	ok(pet._mood == "down" or not me.is_down(), "it worries when its toy lies down")
	w.sheets[1].down = false
	for i in 5:
		w.sheets[100 + i].pos = me.global_position + Vector3(i - 2.0, 0, 2)
	await wait(1.2)
	ok(all.all(func(one): return one.global_position.distance_to(me.global_position) < 6.0), "all six are here")
	var began := Time.get_ticks_usec()
	for i in 200:
		for one: Pet in all:
			one._process(0.016)
	print("six pets take %.3f ms a frame" % ((Time.get_ticks_usec() - began) / 200000.0))

# --- Trophies and the living lobby -------------------------------------------------------------

func _day_rules() -> void:
	ok(LobbyDay.is_night(23.0) and LobbyDay.is_night(3.0) and not LobbyDay.is_night(12.0), "night is at night")
	var jump := 0.0
	for i in 1440:
		var a := LobbyDay.mix(i / 60.0)
		var b := LobbyDay.mix(fmod((i + 1) / 60.0, 24.0))
		jump = maxf(jump, maxf(absf(a[4] - b[4]), absf(a[7] - b[7])))
		if a[7] < 0.6 or a[7] > 0.9:
			ok(false, "toys stay readable at %.1f h" % (i / 60.0))
	ok(jump < 0.02, "the light never jumps, midnight included: %.3f" % jump)

func _click_at(at: Vector2, off := Vector2.ZERO) -> void:
	for down in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.position = at if down else at + off
		press.pressed = down
		get_tree().current_scene._unhandled_input(press)

func _lobby() -> void:
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	Net.leave()
	await wait(1.2)
	Profile.account.medals = {}
	Profile.account.bosses = ["b_drum"]
	Profile.account.beaten = {"forest": 4, "frozen": 3}
	Profile.account = OldSaves.to_road(Profile.account)
	ok(TrophyShelf.medal("b_drum") == 1 and TrophyShelf.medal(GameData.world("forest").boss) == 0 and TrophyShelf.medal(GameData.world("frozen").boss) == 3, "wins from an older version count as far as they are certain")
	Profile.account.merge({"bosses": [], "beaten": {}, "medals": {}, "crowned": [], "kept_open": [], "pioneer": {"told": true}}, true)
	get_window().size = Vector2i(1280, 720)
	Net.host()
	await wait(1.5)
	var lobby: Node = get_tree().current_scene
	var stage: LobbyStage = lobby.stage
	var shelf := stage.trophies
	var bosses := 0
	for world in GameData.WORLDS:
		bosses += GameData.bosses(world).size()
	ok(shelf.places.size() == bosses and shelf.beaten() == 0 and shelf.places.all(func(p): return p.node == null), "%d places, all empty at first" % bosses)
	Profile.won("forest", 0, "")
	Profile.won("haunted", GameData.DIFFICULTIES.size() - 1, "h_moth")
	Profile.changed.emit()
	await wait(1.0)
	ok(shelf.beaten() == 2 and shelf.places.filter(func(p): return p.node != null).size() == 2, "two wins, two figures")
	ok(TrophyShelf.is_gold("h_moth") and not TrophyShelf.is_gold(GameData.world("forest").boss) and TrophyFigure.is_made("h_moth", true), "gold only for the highest difficulty")
	for place in shelf.places:
		if place.node:
			var box: AABB = place.node.mesh.get_aabb()
			ok(box.size.y <= TrophyFigure.TALL + 0.01 and box.size.x <= TrophyFigure.WIDE + 0.01 and absf(box.position.y) < 0.01, "%s fits its place: %.2v" % [place.boss, box.size])
	ok(lobby._trophies.visible and lobby._trophies.size.y >= 48.0, "the cabinet can be pressed: %s" % lobby._trophies.get_rect())
	while lobby._popup:      # a sign that came by itself, for instance about the story
		print("closes ", lobby._popup.get_script().get_global_name())
		lobby._popup.close()
		await wait(0.3)
	lobby._trophies.pressed.emit()
	await wait(1.6)
	var view: TrophyView = lobby._view
	ok(view != null and not lobby._main.visible and view._buttons.size() == bosses, "it opens close up")
	var small := view._buttons.filter(func(b): return b.size.x < 48.0 or b.size.y < 48.0 or not view.get_rect().encloses(b.get_rect()) or b.get_rect().intersects(view._plate.get_rect()))
	ok(small.is_empty(), "every place is big enough for a finger, on the screen and free of the plate (first: %s, plate %s)" % [view._buttons[0].get_rect(), view._plate.get_rect()])
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1024, 768), Vector2i(960, 540)]:
		get_window().size = size
		await wait(1.3)
		var on := view.get_viewport_rect().size
		var bad := view._buttons.filter(func(b): return b.size.x < 48.0 or b.size.y < 48.0 or not view.get_rect().encloses(b.get_rect()) or b.get_rect().intersects(view._plate.get_rect()))
		ok(bad.is_empty(), "%s (%s): places %s, plate from %d" % [size, on, view._buttons[0].size, view._plate.position.y])
	get_window().size = Vector2i(1280, 720)
	await wait(0.5)
	view._buttons[0].grab_focus()
	await wait(0.2)
	ok(shelf.chosen == 0, "the focus picks a figure")
	stage.view(false, 0.6)
	ok(stage._gazing, "a friend who joins doesn't pull the camera away")
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	Input.parse_input_event(back)
	await wait(0.3)
	ok(lobby._view == null and lobby._main.visible and not stage._gazing, "Back closes it")
	await wait(1.4)
	# The rest of the bench.
	for i in 2:
		Net.players[200 + i] = {"name": "Friend", "slot": i + 1, "ready": false, "loadout": Loadout.clean({"look": {"pet": "radio"}})}
	Net.players_changed.emit()
	await wait(1.2)
	var plates: Array = lobby._plates.filter(func(p): return p.plate.visible)
	ok(plates.size() == 4, "three toys and one sign how to join: %d plates" % plates.size())
	ok(lobby._plates[3].plate.visible and not lobby._plates[4].plate.visible, "the sign stands at the first empty place")
	Net.players.erase(201)
	Net.players_changed.emit()
	await wait(0.4)
	ok(lobby._plates.filter(func(p): return p.plate.visible).size() == 3, "a second empty place keeps quiet")
	stage.life._on_emoted(200, Emotes.ids().find("cheer"))
	ok(stage.toy(0).life.interest == stage.toy(1) and stage.toy(0).life.interest_left > 2.0, "toys look at a friend who cheers")
	var hit := 0
	for thing in stage.life._things:
		var node: Node3D = thing.node
		var on := stage.cam.unproject_position(node.global_position + Vector3.UP * thing.high)
		if get_viewport().get_visible_rect().has_point(on) and stage.life.at(on).get("node") == node:
			hit += 1
	ok(hit >= 5, "%d things on the bench react" % hit)
	for size: Vector2i in [Vector2i(1024, 768), Vector2i(960, 540), Vector2i(1280, 720)]:
		get_window().size = size
		await wait(1.2)
		print("%s: cabinet %s %s, page from %d" % [size, lobby._trophies.visible, lobby._trophies.get_rect(), lobby._root_width() - lobby._pages.play.covers()])
	var pet := stage.pet(0)
	await wait(0.6)
	_click_at(stage.cam.unproject_position(pet.global_position + Vector3.UP * 0.35))
	ok(pet._jump > 0.0, "a pet can be tickled")
	var spool: Node3D = stage.life._things.filter(func(t): return t.act == stage.life.spin)[0].node
	for i in 6:
		stage.life.spin(spool)
	await wait(1.6)
	ok(absf(spool.rotation.y - TAU) < 0.01, "pressing often doesn't break it")
	pet._jump = 0.0
	_click_at(stage.cam.unproject_position(pet.global_position + Vector3.UP * 0.35), Vector2(60, 0))
	ok(pet._jump <= 0.0, "a drag is not a press")
	var began := Time.get_ticks_usec()
	for i in 200:
		stage.life.at(Vector2(400, 400))
	print("looking for a thing takes %.3f ms" % ((Time.get_ticks_usec() - began) / 200000.0))
