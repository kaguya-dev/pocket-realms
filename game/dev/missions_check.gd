extends Node
## Development only: house rules, tougher enemies, goals, surprises, helpers, coin spots, awards and
## locked worlds, without a window. Coming back has its own real processes: comeback_check.
##   tools/run --headless res://dev/missions_check.tscn -- --autopilot=none --port=42000

const NO_LUCK := {"gold_find": 0.0, "luck": 0.0, "cls": "guard"}

var failures := 0
var w: Node
var m: Mission

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func until(what: String, test: Callable, limit := 8.0) -> void:
	var start := Time.get_ticks_msec()
	while not test.call() and Time.get_ticks_msec() - start < limit * 1000:
		await get_tree().physics_frame
	ok(test.call(), what)

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("guard")
	Profile.data.level = 10
	Net.host()
	await wait(0.5)
	_locks()
	await _start(0, {"helper": true, "who": "pop", "lock": "chest", "surprise": "piggy", "surprise_at": 1})
	_rules()
	_hardness()
	_awards()
	await _goals()
	await _chest()
	await _helper()
	await _piggy()
	await _stall()
	await _again(3, {"helper": true, "who": "patch", "lock": "pad", "surprise": "rain", "surprise_at": 1}, "turbo")
	ok(is_equal_approx(Engine.time_scale, 1.25), "turbo runs faster")
	await _pad()
	await _healer()
	await _hands()
	await _champions()
	await _ending()
	await _again(0, {}, "no_revive")
	ok(is_equal_approx(Engine.time_scale, 1.0), "and only while it is the rule")
	_keys()
	print("MISSIONS CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _start(hard: int, wish: Dictionary, rule := "") -> void:
	Mission.wanted = wish
	Net.start_mission(hard, "forest", rule)
	await until("a mission starts (%s)" % (rule if rule else "no rule"), func(): return Net.world != null and Net.world.mission._running)
	w = Net.world
	m = w.mission
	await wait(0.3)

func _again(hard: int, wish: Dictionary, rule := "") -> void:
	Net.return_to_lobby()
	await until("back in the lobby", func(): return Net.world == null and Net.phase == "lobby" and get_tree().current_scene != null)
	await wait(0.5)
	await _start(hard, wish, rule)

func me() -> Player: return w.local_player()

func go(pos: Vector3) -> void:
	me().global_position = pos + Vector3.UP * 0.1
	me().velocity = Vector3.ZERO
	w.sheets[1].pos = me().global_position

func clear() -> void:
	for foe: Enemy in w.enemies.values():
		if not foe.is_dead():
			foe._host_die()

func safe() -> void:
	w.sheets[1].safe_until = 1e9

func spot(kind: String) -> int:
	for i in m.state.spots.size():
		if m.state.spots[i].kind == kind:
			return i
	return -1

## Beats the island you stand on by force.
func beat(island: int) -> void:
	safe()
	go(m.plan.islands[island].center)
	await until("a fight begins on island %d" % island, func(): return m.state.fight == island)
	var end := Time.get_ticks_msec() + 30000
	while m.state.fight != -1 and Time.get_ticks_msec() < end:
		clear()
		await wait(0.1)
	ok(m.state.fight == -1 and m.state.next == island + 1, "island %d is beaten" % island)

func _locks() -> void:
	Profile._path = "user://missions_check.json"
	Profile.account.merge({"medals": {}, "beaten": {}, "secrets": [], "crowned": [], "kept_open": []}, true)
	ok(Net.may_enter("forest") and not Net.may_enter("desert") and not Net.may_enter("frozen"), "only the first world is open")
	var lobby := get_tree().current_scene
	lobby.choose_world("frozen")
	ok(lobby.world_id != "frozen", "the lobby refuses a locked one")
	Profile.begin_run()
	Profile.won("forest", 0, "b_drum")
	Profile.found_secret("forest")
	ok(not Net.may_enter("desert") and Profile.run.opened == [], "its first boss and its secret open nothing")
	lobby.choose_boss("b_pirate")
	ok(lobby.boss == "", "nor can the lobby call whoever comes later")
	lobby.choose_boss("b_drum")
	ok(lobby.boss == "b_drum", "but a beaten one again")
	lobby.choose_boss("")
	Profile.won("forest", 0, "b_chef")
	Profile.won("forest", 0)
	ok(Net.may_enter("desert") and not Net.may_enter("frozen") and Profile.run.opened == ["desert"], "its great boss opens the desert with four gears, and the results will say so")
	for id in Progress.order().slice(1):
		for boss in Progress.rungs(id): Profile.won(id, 2, boss)
	ok(Progress.order().all(Net.may_enter) and Profile.run.opened == Progress.order().slice(1), "and so on to the last world")
	Profile._path = ""
	DirAccess.remove_absolute("user://missions_check.json")
	ok(Net._rule("nonsense") == "" and Net._rule(7) == "" and Net._rule("dark") == "dark", "only real house rules count")

func _average(roll: Callable) -> float:
	const MANY := 20000      # items are rare; fewer tries would leave it to chance
	var sum := 0.0
	for i in MANY:
		sum += roll.call()
	return sum / MANY

func _rules() -> void:
	var foe: Dictionary = GameData.enemies().minion
	var gold := func(): return Loot.from_enemy(foe, 5, NO_LUCK).gold
	var xp := func(): return Loot.from_enemy(foe, 5, NO_LUCK).xp
	var items := func(): return Loot.from_enemy(foe, 5, NO_LUCK).items.size()
	var chest := func(): return Loot.from_chest(5, NO_LUCK).items.reduce(func(a, i): return a + 1.0 + i.rarity, 0.0)
	var normal := [_average(gold), _average(xp), _average(items), _average(chest)]
	var plain: Enemy = w.spawn_enemy("minion", Vector3(0, 0, -4))
	for test in [["no_revive", 0, 1.2], ["no_revive", 1, 1.2], ["giant", 2, 2.0], ["turbo", 1, 1.4], ["glass", 0, 1.4], ["dark", 3, 1.6]]:
		Net.mission.modifier = test[0]
		var now := _average([gold, xp, items, chest][test[1]])
		ok(now > normal[test[1]] * test[2], "%s pays more %s: %.2f instead of %.2f" % [test[0], ["coins", "XP", "items", "chests"][test[1]], now, normal[test[1]]])
	Net.mission.modifier = "easy"
	ok(_average(gold) < normal[0] * 0.85 and _average(items) < normal[2] * 0.85, "the easy ride pays less")
	var soft: Enemy = w.spawn_enemy("minion", Vector3(2, 0, -4))
	Net.mission.modifier = "giant"
	var big: Enemy = w.spawn_enemy("minion", Vector3(4, 0, -4))
	ok(soft.max_hp < plain.max_hp and soft.damage < plain.damage, "and has weaker enemies")
	ok(big.max_hp > plain.max_hp * 1.8 and big.visual.scale.x > plain.visual.scale.x * 1.3, "giants are big and tough")
	ok(m.waves.wave_kinds("mmmmrr").size() == 3, "and come in small groups")
	Net.mission.modifier = "glass"
	var s: Dictionary = w.sheets[1]
	var lost := []
	for rule in ["", "glass"]:
		Net.mission.modifier = rule
		s.hp = s.stats.max_hp
		s.safe_until = 0.0
		s.own = 0.0
		w.host_hurt_player(1, 10.0)
		lost.append(s.stats.max_hp - s.hp)
	ok(is_equal_approx(lost[1], lost[0] * 2.0), "glass toys take double damage: %.1f, %.1f" % lost)
	Net.mission.modifier = ""
	s.hp = s.stats.max_hp
	clear()

func _hardness() -> void:
	var seen := []
	for hard in 5:
		Net.mission.difficulty = hard
		var champions := 0
		var tough := 0
		for i in 200:
			for entry in m.waves.wave_kinds("mmmmmm"):
				champions += 1 if entry[1] else 0
				tough += 1 if entry[0] != "minion" else 0
		seen.append([champions, tough])
	Net.mission.difficulty = 0
	ok(seen[0] == [0, 0] and seen[1] == [0, 0], "the first two difficulties stay as they were")
	ok(seen[2][0] > 50 and seen[3][0] > seen[2][0] and seen[4][0] > seen[3][0] and seen[2][1] > 0 and seen[4][1] > seen[2][1], "then champions and mixed groups: %s in 200 waves" % [seen])

func _awards() -> void:
	var tally := Tally.new()
	for id in 6:
		tally.add(id + 1, "damage", 500.0 + id)
	tally.add(3, "cliff", 4)
	tally.add(5, "gold", 900)
	for i in 50:
		var out := Awards.hand_out(tally, [1, 2, 3, 4, 5, 6, 7])
		var titles := out.values()
		if out.size() != 7 or titles.any(func(t): return titles.count(t) > 1) or out[3] != "fall" or out[5] != "goblin":
			ok(false, "awards: %s" % [out])
			return
	ok(true, "seven players get seven different titles, for what they did")
	ok(Awards.ALL.keys().all(func(id): return Awards.title(id).size() >= 2), "every title has its words")

func _goals() -> void:
	ok(m.state.goals.size() == 3 and m.state.goals.map(func(g): return GameData.goals()[g.id].group).count("fight") == 1, "three goals of different kinds: %s" % [m.state.goals.map(func(g): return Goals.words(g))])
	m.state.goals = [["crates", 5, 0], ["burst", 3, 2], ["streak", 3, 0]].map(func(g): return {"id": g[0], "need": g[1], "have": 0, "gold": 40, "xp": 5, "gems": g[2], "done": false, "lost": false})
	var gold: int = Profile.data.gold
	var gems: int = Profile.account.gems
	w.tally.add(1, "kills")
	w.tally.add(1, "hurt", 3)
	ok(m.state.goals[2].have == 0, "getting hurt ends a streak")
	for i in 3:
		w.tally.add(1, "kills")
	ok(m.state.goals[1].done and m.state.goals[2].done and Profile.data.gold == gold + 80 and Profile.account.gems == gems + 2, "goals pay at once, gems too")
	w.tally.add(1, "crates", 9)
	w.tally.add(1, "crates", 9)
	ok(m.state.goals[0].have == 5 and Profile.data.gold == gold + 120, "and only once")
	await wait(0.1)

func _chest() -> void:
	await beat(1)
	var i := spot("chest")
	var chest: Dictionary = m.state.spots[i]
	Profile.data.gold = 7
	go(m.spots.view(i).stand_at())
	await until("a poor player gives what there is", func(): return Profile.data.gold == 0 and int(chest.paid) == 7)
	Profile.data.gold = 5000
	var bag: int = Profile.run.items.size()
	await until("then the rest, coin by coin", func(): return m.state.spots[i].done, 12.0)
	ok(Profile.data.gold == 5000 - (int(chest.price) - 7) and Profile.run.spent == chest.price, "for exactly its price: %d" % chest.price)
	await until("and the chest gives two rolls of loot", func(): return Profile.run.items.size() >= bag + 2, 4.0)
	m.spots.host_paid(1, i, 50)
	ok(Profile.data.gold >= 5000 - int(chest.price) + 57, "coins that come too late come back")

## Tic's stall on the rest island: everybody gets a can, each dearer than the last, and the rest is sold once.
func _stall() -> void:
	safe()
	m.state.fight = -1
	m.state.next = m.plan.arena
	var offers := {}
	for i in m.state.spots.size():
		if m.state.spots[i].kind == "stall" and int(m.state.spots[i].island) == m.plan.rest: offers[m.state.spots[i].what] = i
	ok(offers.size() == 3, "a stall with three offers stands on the rest island")
	if offers.size() < 3: return
	ok(offers.values().all(func(i): return LevelPlan.is_clear(m.plan.islands[m.plan.rest], m.spots.view(i).stand_at() - m.plan.islands[m.plan.rest].center, 0.4)), "and nothing stands on its coins")
	var oil: int = offers.oil
	Profile.data.gold = 100000
	Profile.data.consumables = {}
	var cans: int = w.sheets[1].cans
	var first: int = m.state.spots[oil].price
	go(m.spots.view(oil).stand_at())
	await until("one can is paid", func(): return int(m.state.spots[oil].sold) == 1, 12.0)
	await until("and arrives, with leave to use it", func(): return Profile.count("oil_can") == 1 and int(w.sheets[1].cans) == cans + 1, 3.0)
	ok(int(m.state.spots[oil].price) > first * 1.4 and not m.state.spots[oil].done, "the next one costs more (%d, %d)" % [first, m.state.spots[oil].price])
	await until("three, then none are left", func(): return m.state.spots[oil].done and int(m.state.spots[oil].sold) == 3, 25.0)
	var help: int = offers.help
	m.state.spots[help].who = "thick"
	var own: float = w.sheets[1].own_max
	go(m.spots.view(help).stand_at())
	await until("help is bought", func(): return m.state.spots[help].done, 12.0)
	ok(w.sheets[1].own_max > own * 1.2 and "thick" in m.state.boons and w._new_sheet(me()).own_max > own * 1.2, "a bigger shield, for those who come back, too")
	var gold: int = Profile.data.gold
	await wait(2.0)
	ok(Profile.data.gold == gold and m.spots.here() == -1, "and nothing more is paid there")

func _helper() -> void:
	var i := spot("helper")
	ok(i != -1 and m.helper_target().is_empty(), "a helper waits")
	Profile.data.gold = 5000
	go(m.spots.view(i).stand_at())
	await until("and joins for coins", func(): return is_instance_valid(m.helper), 12.0)
	var bot: HelperBot = m.helper
	ok(m.helper_target().size() == 1 and w.foe_targets().size() == 2, "enemies may go for it")
	go(m.plan.islands[1].center)
	await until("it follows", func(): return bot.global_position.distance_to(me().global_position) < 4.5, 12.0)
	safe()
	var foe: Enemy = w.spawn_enemy("minion", bot.global_position + Vector3(4, 0.1, 0))
	var hp := foe.hp
	await until("and shoots", func(): return not is_instance_valid(foe) or foe.hp < hp, 6.0)
	clear()
	var strong: float = w.sheets[1].stats.power
	ok(bot.damage / HelperBot.EVERY < 22.0 and bot.max_hp < w.sheets[1].stats.max_hp * 1.5, "weaker than a player (%.0f damage, %.0f health; you have %.0f, power %.2f)" % [bot.damage, bot.max_hp, w.sheets[1].stats.max_hp, strong])
	w._host_lose_hp(1, 9999.0)
	ok(w.sheets[1].down, "you fall")
	await until("and it winds you up, even when you are alone", func(): return not w.sheets[1].down and not w.over, 12.0)
	safe()
	bot._safe = 0.0
	w.host_hurt_player(HelperBot.ID, 9999.0, bot.global_position + Vector3.RIGHT)
	await until("it has one life", func(): return not is_instance_valid(m.helper) and m.helper_target().is_empty(), 6.0)
	await wait(0.3)
	ok(m.state.spots[i].done and not is_instance_valid(m.helper), "and is gone for this mission")

func _piggy() -> void:
	await until("a piggy bank ran in after the first fight", func(): return is_instance_valid(m.surprises._piggy) or m.surprises.kind == "", 3.0)
	m._running = true
	var pig: Enemy = m.waves.spawn(["piggy", 0], 1)
	var gold: int = Profile.run.gold
	var at := pig.global_position
	go(at + Vector3(2, 0, 0))
	await wait(1.5)
	ok(pig.global_position.distance_to(at) > 1.5, "it runs away")
	w.host_strike(pig, 5.0, 1, Vector3.ZERO)
	ok(Profile.run.gold > gold, "and loses coins when hit")
	pig._left = 0.0
	await until("then it is gone, and nothing waits for it", func(): return not is_instance_valid(pig) and m.state.fight == -1, 4.0)

func _pad() -> void:
	await beat(1)
	var i := spot("pad")
	ok(i != -1 and m.spots.is_open(m.state.spots[i]), "a spring is for sale after the first fight")
	await until("it rains toys", func(): return not m.surprises._presents.is_empty(), 8.0)
	var one: Array = m.surprises._presents.values()[2]
	var before: int = m.surprises._presents.size()
	var number: int = m.surprises._presents.keys()[2]
	go(one[0])
	await until("standing there catches one", func(): return not m.surprises._presents.has(number), 5.0)
	ok(m.surprises._presents.size() < before, "and only that one is gone")
	Profile.data.gold = 9000
	go(m.spots.view(i).stand_at())
	await until("the spring skips an island", func(): return m.state.next == 3, 14.0)
	await wait(0.3)
	ok(m.plan.inside(2, me().global_position, -1.0) or m.plan.inside(3, me().global_position, -1.0) or m.plan.inside(1, me().global_position, -1.0), "and leaves you on solid ground")
	await beat(3)

func _healer() -> void:
	m._make_helper("patch", me().global_position + Vector3(1, 0.1, 0))
	w.sheets[1].hp = w.sheets[1].stats.max_hp * 0.5
	var hp: float = w.sheets[1].hp
	w.sheets[1].merge({"own": 0.0, "own_at": INF}, true)      # nothing comes back by itself
	await until("the healer gives a shield", func(): return w.sheets[1].own > 0.0, 8.0)
	ok(w.sheets[1].hp == hp, "and no health")
	w.sheets[1].own_at = -99.0

func _hands() -> void:
	var c := Vector3(10, 0, 5)
	var yaws := PackedFloat32Array([0.0, PI / 2])
	ok(BossHands.under(c + LevelPlan.toward(0.0) * 6.0, c, yaws, 12.0) and BossHands.under(c + LevelPlan.toward(PI / 2) * 6.0, c, yaws, 12.0), "standing under a clock hand hurts")
	ok(not BossHands.under(c + LevelPlan.toward(PI / 4) * 6.0, c, yaws, 12.0) and not BossHands.under(c + LevelPlan.toward(0.0) * 14.0, c, yaws, 12.0), "between them, or outside, it doesn't")
	for part in ["_safe"]:
		for kind in GameData.WORLDS:
			var boss: String = GameData.world(kind).boss
			ok(GameData.enemies().has(boss), "%s has a boss the hands can help" % kind)

func _champions() -> void:
	for mark in [Champion.QUICK, Champion.BUBBLE, Champion.POPPER, Champion.MENDER, Champion.GOLDEN]:
		var foe: Enemy = w.spawn_enemy("minion", me().global_position + Vector3(3, 0.1, 0), {"mark": mark})
		var plain: Enemy = w.spawn_enemy("minion", me().global_position + Vector3(4, 0.1, 1))
		safe()
		ok(foe.max_hp > plain.max_hp * 1.4 and foe.visual.scale.x > plain.visual.scale.x and is_instance_valid(foe.champion), "%s is bigger and tougher" % Champion.KINDS[mark].name)
		if mark == Champion.BUBBLE:
			var hp := foe.hp
			w.host_strike(foe, 20.0, 1, Vector3.ZERO)
			ok(hp - foe.hp < 6.0, "a bubble soaks the first hits")
		if mark == Champion.MENDER:
			plain.hp *= 0.4
			var hp := plain.hp
			await until("a mender mends its friends", func(): return is_instance_valid(plain) and plain.hp > hp, 7.0)
		var bag: int = Profile.run.items.size()
		w.host_strike(foe, 99999.0, 1, Vector3.ZERO)
		w.host_strike(foe, 99999.0, 1, Vector3.ZERO)
		for i in 12:
			if is_instance_valid(foe) and not foe.is_dead(): w.host_strike(foe, 99999.0, 1, Vector3.ZERO)
		await wait(0.2)
		ok(Profile.run.items.size() > bag, "and always drops something")
		clear()
	await wait(1.6)

func _ending() -> void:
	safe()
	go(m.plan.islands[m.state.next].center)
	var rest: int = m.plan.rest
	while m.state.next < rest:
		await beat(m.state.next)
	w.sheets[1].hp = 5.0
	go(m.plan.islands[rest].center)
	await until("the checkpoint heals", func(): return m.state.rested and w.sheets[1].hp > 5.0)
	go(m.plan.islands[m.plan.arena].center)
	await until("the boss comes", func(): return m.state.boss != -1, 12.0)
	var boss: Enemy = w.enemies[m.state.boss]
	w.sheets[1].hp = w.sheets[1].stats.max_hp
	m.hands._wait = 0.0
	await until("clock hands fall in the boss fight", func(): return m.hands._told, 12.0)
	ok(m.hands._wait > 10.0, "but not all the time")
	var wins: int = Profile.data.wins
	var feats: Dictionary = Profile.data.feats.duplicate()
	var end := Time.get_ticks_msec() + 40000
	while not w.over and Time.get_ticks_msec() < end:
		safe()
		w.sheets[1].hp = w.sheets[1].stats.max_hp
		if w.enemies.has(m.state.boss) and not boss.is_dead():
			w.host_strike(boss, boss.max_hp * 0.1, 1, Vector3.ZERO)
		await wait(0.2)
	ok(w.over and Profile.data.wins == wins + 1, "the mission is won, once")
	ok(m.state.awards.has(0) and Awards.title(m.state.awards[0]).size() >= 2, "with a title: %s" % [m.state.awards])
	ok(Profile.data.feats != feats and Profile.data.feats.get("giants", -1.0) >= 0.0, "and the feats heard about it: %s" % [Profile.data.feats])
	var once: Dictionary = Profile.data.feats.duplicate()
	Net._mission_over(true, true, {"heavy_kills": 5.0})
	ok(Profile.data.feats == once and Profile.data.wins == wins + 1, "only once")
	await wait(0.5)

func _keys() -> void:
	safe()
	w.sheets[1].safe_until = 0.0
	Profile.data.consumables = {"spare_key": 2}
	w._host_lose_hp(1, 9999.0)
	w.host_consumable(1, "spare_key", me().global_position, Vector3.ZERO)
	ok(w.sheets[1].down and not HudDown.key_works(), "no reviving means no Spare Key either")
	Net.mission.modifier = ""
	ok(HudDown.key_works(), "alone it works")
	Net.players[2] = Net.players[1].duplicate(true)
	ok(not HudDown.key_works(), "but not with friends")
	var dropped := 0
	for i in 3000:
		dropped += 1 if Loot.consumable() == "spare_key" else 0
	ok(dropped == 0, "and none drop")
	Net.players.erase(2)
	ok(range(3000).any(func(_i): return Loot.consumable() == "spare_key"), "alone they do")
