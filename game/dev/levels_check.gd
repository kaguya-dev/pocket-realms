extends Node
## Development only: gear above your level, the road to level 50, late class paths and opening many crates.
##   tools/run --headless res://dev/levels_check.tscn -- --autopilot=none --port=40700

var failures := 0
var _done := false

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Settings.set_value("crate_sell", "off")
	BuildPeek.dress("guard", 5)
	var d: Dictionary = Profile.data
	var add := func(level):
		var one := Loot.make("tin_sword", 2, level)
		d.bag.append(one)
		return one
	var fits: Dictionary = add.call(5)
	var near: Dictionary = add.call(8)
	var far: Dictionary = add.call(9)
	Profile.equip(near.uid)
	ok(Profile.equipped("weapon") == near, "three levels above can be worn")
	Profile.equip(far.uid)
	ok(Profile.equipped("weapon") == near and not Profile.better(far), "four can't, and nobody recommends it")
	var hit := func(item, level): return LobbySums.hit({"class": "guard", "equip": {"weapon": item}, "talents": {}, "level": level}, Stats.compute({"class": "guard", "equip": {"weapon": item}, "talents": {}, "level": level}))
	ok(hit.call(near, 5) < hit.call(fits, 5) and hit.call(near, 8) > hit.call(fits, 8), "too strong a sword hits softer (%.1f, yours %.1f) until you grow into it (%.1f)" % [hit.call(near, 5), hit.call(fits, 5), hit.call(near, 8)])
	var top := 0
	for i in 3000:
		top = maxi(top, Loot.item(40, "foe", {"level": 5}).level)
	ok(top <= 10, "finds stay within five levels of you (%d)" % top)
	var brute: Dictionary = GameData.enemies()["warrior"]
	var taught := func(own: int) -> int: return Loot.from_enemy(brute, 40, {"level": own, "gold_find": 0.0}).xp
	ok(taught.call(3) == Loot.from_enemy(brute, 8, {"level": 8, "gold_find": 0.0}).xp and taught.call(40) > taught.call(20), "foes far above you teach no more than five levels up")
	d.level = 30
	d.gold = 100000
	var old_one := Loot.make("squire_blade", 2, 20)
	d.bag.append(old_one)
	var affix: float = old_one.affixes[0].value
	var cell := LobbyItems.Cell.new(Profile.find(old_one.uid), 70.0)
	var stood: String = cell._level.text
	var asked: int = Profile.raise_price(old_one)
	ok(asked > 0 and Profile.raise(old_one.uid) and old_one.level == 30 and d.gold == 100000 - asked and old_one.affixes[0].value >= affix, "gold winds old gear up to your level (%d)" % asked)
	cell.mark(false, false)
	ok(stood != "30" and cell._level.text == "30", "and the bag shows it at once (%s, then %s)" % [stood, cell._level.text])
	cell.free()
	ok(Profile.raise_price(old_one) == 0 and not Profile.raise(old_one.uid), "but no further")
	d.level = 49
	d.xp = Profile.xp_needed() - 1
	Profile.begin_run()
	Profile.collect({"gold": 0, "xp": 99999, "items": [], "consumables": []})
	ok(d.level == 50 and Profile.talent_points_free() + _used() == 49, "level 50 is the top")
	ok(Profile.paths_waiting().has(50), "with a class path waiting")
	for cls in GameData.classes():
		var kind: Dictionary = GameData.classes()[cls]
		for at in ["40", "50"]:
			for id in kind.specs.get(at, {}):
				ok((HudPathArt.new().has_method("_draw_path_" + id) or HudArcherArt.new().has_method("_draw_path_" + id)) and TranslationServer.get_translation_object("pt_BR").get_message(kind.specs[at][id].text) != "", "%s has a drawing and Portuguese" % id)
	d.level = 10
	d.gold = 100000
	d.bag = d.bag.slice(0, 6)
	var had: int = d.bag.size()
	var one: Dictionary = Profile.buy_crates(10)
	ok(one.items.size() == 10 and d.bag.size() == had + 10 and d.gold == 100000 - 9 * Profile.mystery_price(), "ten crates cost as much as nine")
	var sold := Profile.buy_crates(10, 1)
	ok(sold.items.size() + sold.sold == 10 and sold.items.all(func(i): return i.rarity > 1 or Profile.better(i) or Profile.later(i)), "plain and polished finds are sold right away (%d)" % sold.sold)
	while d.bag.size() < Profile.bag_size() - 4:
		d.bag.append(Loot.item(5))
	var gold: int = d.gold
	ok(Profile.buy_crates(5).is_empty() and d.gold == gold, "no room, nothing paid")
	d.gold = 10
	ok(Profile.buy_crates(1).is_empty() and d.gold == 10, "no gold, nothing opened")
	await _fight()
	ok(_done, "the fight part ran to its end")
	print("LEVELS CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _used() -> int: return Profile.build().talents.values().reduce(func(a, b): return a + int(b), 0)

func _fight() -> void:
	BuildPeek.dress("tinker", 50)
	Net.host()
	await wait(0.4)
	Net.start_mission(0)
	while Net.world == null or not Net.world.mission._running or not Net.world.local_player():
		await get_tree().process_frame
	await wait(1.0)
	var w: Node = Net.world
	var s: Dictionary = w.sheets[1]
	var late: LatePerks = w.perks.late
	var foe: Enemy = w.spawn_enemy("minion", s.pos + Vector3(2, 0, 0))
	var rule := func(id): s.specs = [{"rule": id}]
	ok(is_equal_approx(s.ult, 0.5), "the ultimate starts half charged")
	s.hp = s.stats.max_hp
	s.specs = []
	ok(is_equal_approx(late.dealt(1, foe, false, false), 0.12), "full health hits harder")
	s.hp = s.stats.max_hp * 0.25
	s.own = 0.0
	s.shield = 0.0
	late.hurt(1)
	var after: float = s.own + s.shield
	late.hurt(1)
	ok(is_equal_approx(after, s.stats.max_hp * 0.12) and s.own + s.shield == after and s.hp == s.stats.max_hp * 0.25, "second wind once, and it is a shield (%.2f)" % (after / s.stats.max_hp))
	late.used_ult(1)
	ok(is_equal_approx(late.taken(1), 0.8) and is_equal_approx(late.dealt(1, foe, false, false), 0.25), "afterglow")
	s.perk.glow = 0.0
	s.ready_at = [w.now() + 9.0, w.now() + 9.0]
	for i in 2:
		w.local_player().ability_wait[i] = 9.0
	for i in 12:
		late.beat(1, foe, false, false)
	ok(s.ready_at.max() <= w.now() and w.local_player().ability_wait.max() == 0.0, "twelve beaten, gadgets ready")
	rule.call("twin_tools")
	s.ready_at = [0.0, w.now() + 9.0]
	late.used_gadget(1, 0)
	ok(absf(s.ready_at[1] - w.now() - 6.0) < 0.05, "twin tools")
	rule.call("overload")
	var sparks := range(16).map(func(_i): return late.dealt(1, foe, false, true) > 2.0)
	ok(sparks.count(true) == 2, "every eighth spark")
	rule.call("sentinel")
	s.hp = s.stats.max_hp * 0.9
	for i in 5:
		late.hurt(1)
	ok(is_equal_approx(late.dealt(1, foe, true, false), 0.6), "sentinel stores up to 60%")
	await wait(0.3)
	late.dealt(1, foe, true, false)
	ok(late.dealt(1, foe, true, false) == 0.0, "and lets go once")
	rule.call("knockout")
	foe.hp = foe.max_hp * 0.1
	ok(late.dealt(1, foe, true, false) > 20.0 and late.dealt(1, foe, false, false) == 0.0, "knockout")
	rule.call("ambush")
	foe.hp = foe.max_hp
	ok(is_equal_approx(late.dealt(1, foe, false, false), 0.6), "ambush")
	rule.call("ensemble")
	ok(is_equal_approx(late.dealt(1, foe, false, false), 0.2), "ensemble alone")
	rule.call("last_act")
	late.beat(1, foe, false, false)
	ok(late.sure_crit(1) and not late.sure_crit(1), "last act")
	rule.call("big_band")
	ok(is_equal_approx(late.charging(1), 1.35), "big band")
	rule.call("warden")
	s.shield = 0.0
	late.used_gadget(1, 0)
	ok(s.shield == 40.0, "warden")
	for all in ["earthshaker", "chain_reaction", "crescendo", "one_two", "grand_finale", "big_appetite", "perpetual", "harmony", "perfect_exit", "living_fortress", "last_banner"]:
		rule.call(all)
		var target: Enemy = w.spawn_enemy("minion", s.pos + Vector3(2, 0, 0))
		var before: float = target.hp
		for i in 10:
			late.landed(1, foe, true)
			late.dodged(1)
			late.dealt(1, foe, true, true)
			late.beat(1, foe, true, false)
			late.shielded(1, 1, 5.0)
		if all in ["earthshaker", "chain_reaction", "crescendo"]:
			ok(target.is_dead() or target.hp < before, all + " hurts those around")
	await wait(0.5)
	_done = true
