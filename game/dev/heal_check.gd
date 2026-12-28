extends "res://dev/net_check.gd"
## Development only: every source of life against its limit, and the pauses of the belt, on the host and for a
## guest in a real process of its own. Its scene has the same root name as net_check, whose guests it uses.
##   tools/run --headless res://dev/heal_check.tscn -- --autopilot= --port=42400

func _init() -> void: case = "heal"

var w: Node

func mine() -> Dictionary: return w.sheets[1]

func fresh(id := 1) -> Dictionary:
	var s: Dictionary = w.sheets[id]
	s.merge({"hp": 1.0, "down": false, "oil": 0.0, "item_ready": {}, "next_item": 0.0, "shield": 0.0, "perk": {}, "own": 0.0, "own_at": w.now(), "cans": 99}, true)
	w.healing._sips.clear()
	return s

func dummy(at: Vector3, hp: float) -> Enemy:
	var foe: Enemy = w.spawn_enemy("minion", at)
	foe.hp = hp
	foe.max_hp = hp
	foe.set_physics_process(false)
	return foe

func _heal() -> void:
	_texts()
	await _open()
	Net.start_mission(2, "forest")
	await until("a mission", func(): return Net.world != null and Net.world.local_player() != null, 20.0)
	w = Net.world
	await wait(1.0)
	_levels()
	await _hits()
	await _gifts()
	await _sources()
	await _own()
	await _cans()
	await _belt()
	Net.return_to_lobby()
	await until("back in the lobby", func(): return scene() == "Lobby" and Net.world == null)
	await wait(1.0)
	await _guest()

func _texts() -> void:
	print("--- the numbers in the texts")
	ok("%d%%" % roundi(Balance.OIL * 100) in GameData.consumables().oil_can.text and "%d seconds" % roundi(Healing.OIL_STEPS * Healing.OIL_STEP) in GameData.consumables().oil_can.text, "the Oil Can says what it does")
	ok("%.1f%%" % (Stats.SHARED.mending.gives.lifesteal * 100) in Stats.SHARED.mending.text, "Mending, too")
	ok("%d%% shield on hit" % roundi(GameData.classes().brawler.specs["10"].berserker.gives.lifesteal * 100) in GameData.classes().brawler.specs["10"].berserker.text, "and Berserker")
	for id in GameData.BELT:
		ok(GameData.consumables()[id].rest > 0, "%s has a pause" % id)
	ok(Stats.percent("lifesteal", 0.025) == "+2.5%" and Stats.percent("lifesteal", 0.02) == "+2%" and Stats.percent("crit", 0.025) == "+3%", "shield on hit is shown with its half")
	var gear := Loot.make("ruby_gear", 0, 1)
	gear.affixes = [{"stat": "lifesteal", "value": 0.03}]
	ok(is_equal_approx(Stats.of_item(gear).lifesteal, 0.02 + 0.015), "a thing from an old save gives half as well")
	var words := TranslationServer.get_translation_object("pt_BR")
	for text in [GameData.consumables().oil_can.text, Stats.SHARED.mending.text, LatePerks.GIFTS[5].text, "Ready again after %d seconds, sooner on Cosy and Lively."]:
		ok(words and str(words.get_message(text)) != "", "in Portuguese: " + text)

func _levels() -> void:
	print("--- levels")
	var before := []
	for d in 5:
		Net.mission.difficulty = d
		var list := [0, 5, 10, 15, 20].map(func(gap): return Balance.bite(20 + gap, 20))
		ok(list[0] == 1.0 and Balance.bite(10, 20) < 0.7 and list[4] == list[3] and list[1] > 1.0 and (d == 0 or list[1] >= before[1]), "%s: enemies 5, 10, 15 levels above bite harder: %s" % [GameData.DIFFICULTIES[d], list.slice(1, 4)])
		before = list
	ok(Balance.learned(100, 18, 18) == 100 and Balance.learned(100, 19, 18) == roundi(100 * Balance.LEARN[1]) and Balance.learned(100, 21, 18) == roundi(100 * Balance.LEARN[2]) and Balance.learned(100, 5, 1) == 100, "a second and third level in one mission take longer, but not for the very young")
	Net.mission.difficulty = 2

## The most that comes back in any second, over a few seconds of blows.
func _hits() -> void:
	print("--- shield on hit")
	for d in 5:
		Net.mission.difficulty = d
		var s := fresh()
		s.stats.lifesteal = Stats.CAPS.lifesteal
		s.stats.max_hp = 1000.0
		s.own_max = 1000.0
		var foes := range(8).map(func(i): return dummy(s.pos + Vector3(i - 4, 0, 2), 1e7))
		w.healing.got = {}
		var from: float = w.now()
		var worst := 0.0
		var seen := []
		while w.now() - from < 3.0:
			for foe in foes:
				w.host_strike(foe, 500.0, 1, Vector3.ZERO, false, false, true)
			seen.append([w.now(), w.healing.got.get(1, {}).get("shield: hits", 0.0)])
			for one in seen:
				if seen.back()[0] - one[0] < 0.98:
					worst = maxf(worst, seen.back()[1] - one[1])
			await get_tree().physics_frame
		var most: float = 1000.0 * Balance.SIP[d]
		ok(worst <= most + 0.1 and seen.back()[1] > most * 2.0, "%s: eight enemies at once give at most %.1f%% a second (%.1f%%)" % [GameData.DIFFICULTIES[d], most / 10.0, worst / 10.0])
		ok(s.hp == 1.0 and s.shield == 0.0, "and it is all your own shield")
		for foe in foes:
			w._remove_enemy(foe.id)
	Net.mission.difficulty = 2
	var s := fresh()
	w.healing.got = {}
	w.host_strike(dummy(s.pos + Vector3(0, 0, 2), 50.0), 5000.0, 1, Vector3.ZERO, false, false, true)
	ok(w.healing.got.get(1, {}).get("shield: hits", 0.0) <= 50.0 * s.stats.lifesteal + 0.01, "a blow far too big gives no more than the enemy had (%.1f)" % w.healing.got.get(1, {}).get("shield: hits", 0.0))

func _gifts() -> void:
	print("--- other gifts")
	var max_hp: float = mine().stats.max_hp
	for d in 5:
		Net.mission.difficulty = d
		var s := fresh()
		s.own_max = 60.0
		s.stats.max_hp = 1000.0
		w.host_shield(1, 100.0, false, 0, "pickup")
		ok(s.hp == 1.0 and s.own == 60.0 and is_equal_approx(s.shield, 100.0 * Balance.GIFT[d] - 60.0) or 100.0 * Balance.GIFT[d] <= 60.01 and s.shield < 0.1, "%s: a pickup of 100 gives a shield of %d, first your own, then on top" % [GameData.DIFFICULTIES[d], s.own + s.shield])
		ok(Balance.FRIEND[d] >= Balance.GIFT[d], "friends are worth at least as much")
	Net.mission.difficulty = 4
	var s := fresh()
	s.level = 5
	s.hp = s.stats.max_hp * 0.2
	w.perks.late.hurt(1)
	ok(is_equal_approx(s.own + s.shield, s.stats.max_hp * 0.12) and is_equal_approx(s.hp, s.stats.max_hp * 0.2), "Second Wind gives a shield of 12%% on every difficulty (%.2f)" % ((s.own + s.shield) / s.stats.max_hp))
	w.host_heal(1, 9999.0, false, "checkpoint")
	ok(s.hp == s.stats.max_hp, "the checkpoint still fills you up")
	Net.mission.difficulty = 2
	s.stats.max_hp = max_hp

const UPS := ["life.gd", "comeback.gd", "world.gd", "bot_crew.gd"]      ## may touch a toy's health at all

## Nothing but Oil Can, rest stop and being helped up may raise health: read from the scripts, and tried out.
func _sources() -> void:
	print("--- what gives health")
	var bad := []
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("res://scripts/" + file)
		if "world.host_heal(" in text and file not in ["healing.gd", "mission.gd"]:
			bad.append(file)
		if file not in UPS and RegEx.create_from_string("(sheets\\[\\w+\\]|\\bs)\\.hp \\+?= ").search(text):
			bad.append(file + " hp")
	ok(bad == [] and Healing.MENDS == ["oil_can", "checkpoint"], "only the belt and the rest stop call host_heal: %s" % [bad])
	var me: Player = w.local_player()
	var foe := dummy(mine().pos + Vector3(0, 0, 2), 1e7)
	var tries := {
		"High Note": func(s): s.talents = {"high_note": 3}; w.perks.landed(1, foe, 10.0, false, false, true),
		"Encore": func(s): s.talents = {"encore": 1}; w.perks.used_gadget(1),
		"Soft Landing": func(s): s.talents = {"soft_landing": 1}; w.host_shield(1, 500.0, false, 1, "perk"),
		"Big Appetite": func(s): s.specs = [{"rule": "big_appetite"}]; w.perks.late.beat(1, foe, false, false),
		"Last Act": func(s): s.specs = [{"rule": "last_act"}]; w.perks.late.beat(1, foe, false, false),
		"Crescendo": func(s): s.specs = [{"rule": "crescendo"}]; s.perk.beats = 7; w.perks.late.landed(1, foe, false),
		"Harmony": func(s): s.specs = [{"rule": "harmony"}]; w.host_shield(1, 10.0, false, 1, "perk"),
		"Lullaby": func(s): w.ults._lullaby(1, s.pos),
		"Concert": func(_s): w.ults._concert(1),
		"Encore finisher": func(s): w.finisher._host_part("maker", 1, s.pos, 1.0),
		"a Bubble": func(_s): Net.submit_ability(0, me.global_position, 0.0, Vector3.FORWARD) if me.abilities[0] == "bubble" else w.gadgets._blow(1, 0, Gadgets.of_player(1, "bubble"), 1.0),
		"a Music Box": func(s): w.gadgets._play(1, Gadgets.of_player(1, "music_box"), 1.0, s.pos)}
	for one in tries:
		var s := fresh()
		s.talents = {}
		s.specs = []
		s.level = 1
		s.safe_until = INF
		tries[one].call(s)
		await wait(1.2)
		ok(s.hp == 1.0 and s.own + s.shield > 0.5, "%s: no health, a shield of %.1f" % [one, s.own + s.shield])
	w._remove_enemy(foe.id)
	await wait(9.0)      # the last tunes end

## Hurt until the shield is gone, left alone, whole again: the wait, then the filling.
func _whole_again(id: int, seen: Callable) -> void:
	var rules := OwnShield.rules()
	var s: Dictionary = w.sheets[id]
	s.merge({"hp": s.stats.max_hp, "own": s.own_max, "shield": 0.0, "safe_until": 0.0, "down": false}, true)
	s.perk.wind_again = INF
	var bite: float = Balance.bite(w.level, s.level) * (1.0 - s.stats.armor)
	w.host_hurt_player(id, s.own_max * 0.5 / bite)
	ok(s.hp == s.stats.max_hp and absf(s.own / s.own_max - 0.5) < 0.05, "the shield takes the blow, health stays")
	s.safe_until = 0.0
	w.host_hurt_player(id, s.own_max / bite)
	ok(s.own == 0.0 and s.hp < s.stats.max_hp, "what is too much goes to health")
	var hp: float = s.hp
	s.safe_until = INF
	await wait(float(rules.wait) - 0.4)
	ok(s.own == 0.0 and seen.call()[0] == 0.0, "nothing for almost %d seconds" % rules.wait)
	await wait(1.4)
	ok(s.own > s.own_max * 0.15 and s.own < s.own_max * 0.6 and seen.call()[2], "then it grows, and one can see that")
	await wait(float(rules.fill) - 0.5)
	ok(s.own == s.own_max and absf(seen.call()[0] - s.own_max) < 0.6 and absf(seen.call()[1] - s.own_max) < 0.1 and not seen.call()[2], "whole %.1f seconds after the blow: %s" % [float(rules.wait) + float(rules.fill) + 0.5, seen.call()])
	ok(s.hp == hp, "health stayed where it was")

func _own() -> void:
	print("--- the own shield")
	var me: Player = w.local_player()
	var s := mine()
	s.merge(OwnShield.fresh(s.stats.max_hp), true)
	ok(is_equal_approx(s.own_max, roundf(s.stats.max_hp * float(OwnShield.rules().part))), "%d of %d health" % [s.own_max, s.stats.max_hp])
	await _whole_again(1, func(): return [me.own, me.own_max, me.buffs & Player.COMING != 0])
	s.merge({"shield": 20.0, "own": 10.0, "safe_until": 0.0}, true)
	ok(w.guard.soak(1, 25.0) == 0.0 and s.shield == 0.0 and s.own == 5.0, "tricks lie on top and go first")
	s.own = 0.0
	Net.submit_levelled()
	ok(s.own == s.own_max, "a new level fills it")
	s.own = 0.0
	Net.submit_levelled()
	ok(s.own == 0.0, "but not again and again")
	w._host_lose_hp(1, 99999.0)
	ok(s.down and s.own == 0.0, "who falls has none")
	w._host_revive(1, 0.25)
	ok(s.own == 0.0 and is_equal_approx(s.hp, s.stats.max_hp * 0.25), "who is helped up has to wait for it")

func _cans() -> void:
	print("--- three cans")
	var me: Player = w.local_player()
	Profile.data.consumables = {"oil_can": 9}
	var s := fresh()
	s.cans = Healing.cans()
	s.safe_until = INF
	for i in 5:
		s.item_ready = {}
		me.belt_wait.clear()
		s.next_item = 0.0
		await wait(0.1)
		me._use_consumable("oil_can", "belt_1")
		await wait(0.2)
	ok(Healing.cans() == 3 and s.cans == 0 and Profile.count("oil_can") == 6 and me.cans_left == 0, "three work, no more are used up (%d left at home)" % Profile.count("oil_can"))
	var slot: HudBeltSlot = w.hud.belt[0]
	ok(slot._spent, "and the slot says so")
	s.item_ready = {}
	Net.submit_consumable("oil_can", me.global_position, Vector3.ZERO)
	ok(Profile.count("oil_can") == 6, "asking the host does not help")
	w.healing.host_more_cans(1, 1)
	await wait(0.1)
	me.belt_wait.clear()
	ok(me.cans_left == 1 and not slot._spent, "whoever may sell more can raise it")
	me._use_consumable("oil_can", "belt_1")
	await wait(0.2)
	ok(Profile.count("oil_can") == 5, "and that one works")
	await wait(3.2)

func _belt() -> void:
	print("--- the belt, on the host")
	var me: Player = w.local_player()
	Profile.data.consumables = {"oil_can": 9, "firecracker": 9, "candy": 9, "spare_key": 3}
	var s := fresh()
	s.perk.wind_again = INF      # no Second Wind in between
	me.belt_wait.clear()
	await wait(0.1)
	me._use_consumable("oil_can", "belt_1")
	ok(s.hp < s.stats.max_hp * 0.1, "an Oil Can doesn't fill you up at once")
	await wait(1.5)
	s.safe_until = 0.0
	w._host_lose_hp(1, 5.0)
	await wait(2.2)
	ok(absf(s.hp - (1.0 - 5.0 + s.stats.max_hp * Balance.OIL)) < 0.5, "but gives %d%% in the end, blow or not (%.0f of %.0f)" % [roundi(Balance.OIL * 100), s.hp, s.stats.max_hp])
	ok(Profile.count("oil_can") == 8 and absf(me.belt_left("oil_can") - 21.3) < 1.0, "and its slot counts down (%.1f)" % me.belt_left("oil_can"))
	me._use_consumable("oil_can", "belt_1")
	Net.submit_consumable.rpc_id(1, "oil_can", me.global_position, Vector3.ZERO)
	await wait(0.2)
	ok(Profile.count("oil_can") == 8 and s.oil == 0.0, "nothing happens and nothing is used up before")
	ok(me.belt_left("candy") == 0.0, "the others are ready")
	me._use_consumable("candy", "belt_3")
	await wait(0.6)
	me._use_consumable("firecracker", "belt_2")
	await wait(0.2)
	ok(me.belt_left("candy") > 28.0 and absf(me.belt_left("firecracker") - Healing.rest("firecracker") + 0.2) < 0.4, "each has a pause of its own")
	await until("a Firecracker is ready after %d seconds" % roundi(Healing.rest("firecracker")), func(): return me.belt_left("firecracker") == 0.0, Healing.rest("firecracker") + 1.0)
	me._use_consumable("firecracker", "belt_2")
	await wait(0.2)
	ok(Profile.count("firecracker") == 7, "and works at the first press")
	s.next_item = 0.0
	s.perk.stand_again = INF
	w._host_lose_hp(1, 99999.0)
	await wait(0.3)
	me._use_consumable("spare_key", "belt_4")
	await wait(0.3)
	ok(not s.down and is_equal_approx(s.hp, s.stats.max_hp * 0.6), "a Spare Key gets you up with 60%")
	s.next_item = 0.0
	w._host_lose_hp(1, 99999.0)
	await wait(0.3)
	me._use_consumable("spare_key", "belt_4")
	await wait(0.3)
	ok(s.down and Profile.count("spare_key") == 2, "but not twice in 90 seconds")
	w._host_revive(1, 1.0)
	for d in 5:
		Net.mission.difficulty = d
		print("PAUSES %s %s" % [GameData.DIFFICULTIES[d], GameData.BELT.map(func(id): return Healing.rest(id))])

func _guest() -> void:
	print("--- the belt, for a guest")
	await invite("lobby")
	get_tree().current_scene.difficulty = 2
	get_tree().current_scene.start()
	await until("both are on a mission", func(): return view.get("scene") == "World" and view.has("belt") and Net.world != null, 30.0)
	w = Net.world
	await wait(1.0)
	w.sheets[1].safe_until = INF
	await _whole_again(other(), func(): return view.shield)
	var s := fresh(other())
	s.cans = 3
	s.safe_until = INF
	tell("stock")
	tell("use", ["oil_can"])
	await until("a guest's Oil Can works", func(): return s.oil > 0.0 and view.belt.has("oil_can") and view.cans == 8, 3.0)
	await wait(3.2)
	ok(absf(s.hp - 1.0 - s.stats.max_hp * Balance.OIL) < 0.5, "and gives as much as the host's (%.0f)" % s.hp)
	for i in 5:
		tell("cheat", ["oil_can"])
		await wait(0.2)
	ok(s.oil == 0.0 and view.cans == 8, "a guest who cheats gets nothing")
	ok(absf(view.belt.oil_can[0] - (s.item_ready.oil_can - w.now())) < 0.4, "both know the same pause (%.1f, %.1f)" % [view.belt.oil_can[0], s.item_ready.oil_can - w.now()])
	ok(s.cans == 2 and view.cans_left == 2, "two more on this mission, and the guest knows")
	var ready: float = s.item_ready.oil_can
	crash(_pids[-1])
	await until("the guest is gone", func(): return w.sheets.size() == 1, 45.0)
	w.sheets[1].safe_until = INF
	ready = w.now() + 22.0      # noticing and loading take as long as they take
	Net.comeback._away.values()[0].item_ready.oil_can = ready
	view = {}
	await invite("mission")
	await until("and back", func(): return view.has("belt") and w.sheets.has(other()), 20.0)
	await wait(0.5)
	s = w.sheets[other()]
	s.safe_until = INF
	ok(is_equal_approx(s.item_ready.oil_can, ready), "coming back makes nothing ready")
	ok(s.cans == 2, "nor does it bring new cans")
	ok(view.belt.has("oil_can") and absf(view.belt.oil_can[0] - (ready - w.now())) < 1.0, "and the slot shows it (%s, %.1f)" % [view.belt, ready - w.now()])
	tell("stock")
	await until("the pause is over", func(): return view.belt.oil_can[0] == 0.0, 26.0)
	tell("use", ["oil_can"])
	await until("and then the first press works", func(): return s.item_ready.oil_can > w.now() + 20.0, 2.0)
	print("there: ", view.belt, view.cans, " down ", view.down, " | here: ", s.item_ready, " now ", w.now(), " down ", s.down, " ", w.sheets.has(other()), " over ", w.over)
	await _hunt()

## One goes for the player who has it easiest, tells everybody first, and turns to whoever hits it.
func _hunt() -> void:
	print("--- past the one in front")
	var h: Hunt = w.hunt
	var s: Dictionary = w.sheets[other()]
	w.mission.set_physics_process(false)
	for foe: Enemy in w.enemies.values():
		w._remove_enemy(foe.id)
	Net.mission.difficulty = 1
	var mine_at: Vector3 = w.local_player().global_position
	w.sheets[1].hit_at = w.now()
	tell("go", [mine_at + Vector3(5, 0.2, 0)])
	await wait(0.5)
	var foes := range(3).map(func(i): return w.spawn_enemy("rogue", mine_at + Vector3(-1.5, 0.1, i - 1)))
	h._next = 0.0
	await wait(1.5)
	ok(h.began == 0, "never on the two gentle difficulties")
	Net.mission.difficulty = 4
	var end: float = w.now() + 12.0
	var worst := 0
	var told := 0.0
	while w.now() < end and h.began == 0:
		w.sheets[1].hit_at = w.now()
		h._next = 0.0
		await get_tree().physics_frame
	ok(h.began == 1 and h._foes.values()[0].prey == other(), "it picks the one with nobody near")
	var hunter: Enemy = w.enemies[h._foes.keys()[0]]
	told = w.now()
	while h.waits(hunter):
		ok(hunter._attacking == 0, "no blow while it shouts") if w.now() == told else null
		await get_tree().physics_frame
	ok(w.now() - told > 1.0 and hunter._target.id == other(), "after a second's warning")
	for i in 60:
		h._next = 0.0
		var prey := h._hunting().map(func(one): return one.prey)
		worst = maxi(worst, prey.count(other()))
		await get_tree().physics_frame
	ok(worst <= 1, "never two at the same player")
	if h._foes.has(hunter.id):
		me_go(hunter.global_position + Vector3(1.5, 0.2, 0))
		await wait(0.1)
		w.host_strike(hunter, 1.0, 1, Vector3.ZERO)
		ok(h.turned == 1 and h.prey_of(hunter) == 1, "a friend's blow turns it")
	else:
		ok(false, "it gave up too early")
