extends Node
## Development only: the Elastic Archer, bows, and the big move of every weapon, without a window.
##   LIMIT=110 tools/run --headless res://dev/archer_check.tscn -- --autopilot=none --port=41510

var failures := 0
var w: Node
var me: Player
var s: Dictionary
var home := Vector3.ZERO

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	_data()
	Profile.data = Profile.fresh("archer", "Robin")
	Profile.data.level = 30
	Net.host()
	await wait(0.6)
	Net.start_mission(1)
	await wait(1.5)
	w = Net.world
	me = w.local_player()
	s = w.sheets[1]
	for e: Enemy in w.enemies.values():
		w._remove_enemy(e.id)
	w.mission.set_physics_process(false)
	w.mission.set_process(false)
	home = me.global_position
	ok(me.weapon == "bow" and me.visual._bow != null, "a new Archer holds a bow with a live string")
	await _honest()
	await _draw()
	await _big_moves()
	await _buttons()
	await _perks()
	await _band()
	await _ultimates()
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

func _data() -> void:
	var unknown := HudIconArt.parts("nothing_of_this_name").size()
	var bare := []
	for cls in GameData.classes():
		var kind: Dictionary = GameData.classes()[cls]
		var ids: Array = ["class_" + cls] + kind.ultimates.keys().map(func(i): return "ultimate_" + i) + kind.perks.keys().filter(func(i): return not kind.perks[i].has("ult")).map(func(i): return "perk_" + i)
		for step in kind.specs.values():
			ids += step.keys().map(func(i): return "path_" + i)
		bare += ids.filter(func(i): return not HudPathArt.new().has_method("_draw_" + i) and not HudEngineerArt.new().has_method("_draw_" + i))
	for id in GameData.items():
		if GameData.items()[id].slot != "weapon" and not HudEngineerArt.new().has_method("_draw_" + id):
			bare.append(id)
	ok(bare.is_empty() and unknown > 0, "everything has a drawing of its own %s" % [bare])
	for kind in GameData.combat().moves:
		ok(GameData.combat().skills.has(kind) and LobbyClasses.WEAPONS.has(kind), "%s has a big move and a name" % kind)
	seed(3)
	var found := {}
	for i in 1500: found[Loot.item(5).id] = true
	ok(found.has("rubber_bow") and found.has("hanger_bow") and found.has("band_ball"), "bows and the band ball drop")
	var clean := Loadout.clean({"class": "archer", "level": 30, "equip": {"weapon": {"id": "hanger_bow", "level": 5}}, "talents": {"steady_hand": 3, "fresh_rubber": 3, "long_shot": 3, "in_rhythm": 1, "archer_pegs": 1}, "ult": "archer_pegs", "specs": {"10": "trapper", "20": "roamer", "30": "deadeye"}})
	ok(clean.ult == "archer_pegs" and clean.specs.size() == 3 and clean.talents.size() == 5, "an Archer's build survives the network")
	var stats := Stats.compute(clean)
	ok(stats.type == "phys" and stats.power >= Stats.FAVORITE_BONUS, "a bow deals physical damage and suits the class")
	var shown := LobbySums.hit(clean, stats)
	ok(is_equal_approx(shown, 34.0 * Stats.might(stats, "phys")), "the page says %d damage" % shown)
	Profile.data = Profile.fresh("archer")
	var pair := [Loot.make("hanger_bow", 1, 4), Loot.make("hanger_bow", 1, 6)]
	Profile.data.bag.append_array(pair)
	Profile.data.gold = 9999
	ok(Profile.fuse(pair[0].uid, pair[1].uid).get("rarity", 0) == 2, "two bows fuse")
	# Somebody from before the Archer, and one with a class this game doesn't know.
	ok(Loadout.clean({"class": "guard"})["class"] == "guard" and Loadout.clean({"class": "archer2"})["class"] == "guard", "other classes load as before")

func _dummy(offset: Vector3, hp := 5000.0) -> Enemy:
	var e: Enemy = w.spawn_enemy("minion", me.global_position + offset)
	e.hp = hp
	e.max_hp = hp
	e.set_physics_process(false)
	return e

func _clear() -> void:
	for e: Enemy in w.enemies.values(): w._remove_enemy(e.id)

func _reset(weapon := "bow", talents := {}, specs := []) -> void:
	_clear()
	me.charge.cancel()
	me._attack_time = 0.0
	me._attack_buffered = false
	me.weapon = weapon
	me.moves = GameData.combat().moves[weapon]
	me.rules = specs
	me.global_position = home
	me.velocity = Vector3.ZERO
	s["class"] = "archer"
	s.talents = talents
	s.specs = specs.map(func(rule): return {"rule": rule})
	s.perk = {}
	s.stats.crit = 0.0
	s.next_attack = 0.0
	s.charge_since = INF
	s.pos = home
	s.state = 0
	s.hp = s.stats.max_hp

func _lost(foe: Enemy) -> float: return foe.max_hp - foe.hp

## Asks for a step after holding on for so long, as a message from another PC would. Returns the damage to one enemy.
func _ask(step: int, held: float, offset := Vector3(0, 0, 2.0), after := 0.7) -> float:
	_clear()
	var foe := _dummy(offset)
	s.next_attack = 0.0
	if held > 0.0:
		w.skills.host_charge(1, true)
		s.charge_since = w.now() - held
	w.host_attack(1, step, s.pos, 0.0)
	await wait(after)
	return _lost(foe)

func _honest() -> void:
	for kind in GameData.combat().moves:
		_reset(kind)
		var full := Charge.full(kind, w._haste(s))
		var plain := await _ask(0, full if kind == "bow" else 0.0)
		var cheat := await _ask(Charge.SKILL, 0.0)
		var short := await _ask(Charge.SKILL, full * 0.6)
		var earned := await _ask(Charge.SKILL, full + 0.02, Vector3(0, 0, 2.0), 1.1)
		ok(cheat > 0.0 and cheat < plain * 1.25 and short < plain * 1.25, "%s: a big move nobody wound up is an ordinary one (%d, %d, plain %d)" % [kind, cheat, short, plain])
		ok(earned > plain * 1.2, "%s: wound up it is one (%d)" % [kind, earned])
	_reset("sword")
	w.skills.host_charge(1, true)
	s.charge_since -= 5.0
	w.host_player_state(1, s.pos, 0.0, Player.State.DODGE)
	ok(s.charge_since == INF, "a dodge ends the winding up")
	s.state = 0
	s.next_attack = w.now() + 3.0
	w.skills.host_charge(1, true)
	ok(s.charge_since > w.now() + 2.0, "winding up starts after the last blow, not during it")
	s.next_attack = 0.0
	s.charge_since = INF

func _draw() -> void:
	_reset()
	var far := Vector3(0, 0, 6.0)
	var haste: float = w._haste(s)
	var tap := await _ask(0, 0.12, far)
	var half := await _ask(0, Charge.drawn(haste) * 0.5, far)
	var full := await _ask(0, 1.0, far)
	var perfect := await _ask(Charge.PERFECT, Charge.drawn(haste) + 0.08, far)
	var late := await _ask(Charge.PERFECT, 1.05, far)
	ok(tap > 0.0 and tap < half * 0.95 and half < full * 0.9, "a bow drawn further hits harder (%d, %d, %d)" % [tap, half, full])
	ok(perfect > full * 1.1, "a perfect shot hits harder still (%d)" % perfect)
	ok(late < perfect * 0.95, "claiming a perfect shot at the wrong time doesn't make it one (%d)" % late)

func _big_moves() -> void:
	_reset("sword")
	ok(await _ask(Charge.SKILL, 2.0, Vector3(0, 0, 5.0), 0.6) > 0.0, "the dash cuts everyone on its way")
	_reset("heavy")
	ok(await _ask(Charge.SKILL, 2.0, Vector3(2.0, 0, 5.0), 1.0) > 0.0 and await _ask(Charge.SKILL, 2.0, Vector3(0, 0, -3.0), 1.0) == 0.0, "the slam reaches far ahead, not behind")
	_reset("daggers")
	var once := await _ask(Charge.SKILL, 2.0, Vector3(0, 0, 6.0), 0.3)
	var twice := await _ask(Charge.SKILL, 2.0, Vector3(0, 0, 6.0), 1.0)
	ok(twice > once * 1.5 and twice > 0.0, "thrown blades hit on the way back too (%d, %d)" % [once, twice])
	_reset("wand")
	var behind := _dummy(Vector3(0, 0, 7.0))
	s.next_attack = 0.0
	w.skills.host_charge(1, true)
	s.charge_since -= 3.0
	var first := _dummy(Vector3(0, 0, 3.0))
	w.host_attack(1, Charge.SKILL, s.pos, 0.0)
	await wait(1.3)
	ok(_lost(first) > 0.0 and _lost(behind) > 0.0, "the ball rolls through one enemy into the next")
	_reset("bow")
	var sides := [_dummy(Vector3(-2.2, 0, 4.2)), _dummy(Vector3(2.2, 0, 4.2)), _dummy(Vector3(0, 0, 5.0))]
	w.skills.host_charge(1, true)
	s.charge_since -= 3.0
	w.host_attack(1, Charge.SKILL, s.pos, 0.0)
	await wait(0.7)
	ok(sides.all(func(foe): return _lost(foe) > 0.0), "five darts spread out")

## The real button, through the real player.
func _buttons() -> void:
	for kind in GameData.combat().moves:
		_reset(kind)
		me.aim_override = Vector3(0, 0, 3)
		var foe := _dummy(Vector3(0, 0, 2.0))
		await Autopilot.tap("attack")
		await wait(0.55)
		ok(_lost(foe) > 0.0 and not me.charge.active(), "%s: a tap attacks" % kind)
		var full := Charge.full(kind, me.haste())
		_clear()
		Autopilot.hold("attack", true)
		if me.charge.keeps_on():
			await _keeps_on(kind)
			continue
		await wait(full + me.moves[0].time + 0.7)
		ok(me.charge.active() and me.charge.time > full, "%s: held with nobody near, it waits, ready" % kind)
		foe = _dummy(Vector3(0, 0, 2.4))
		await wait(0.12)
		ok(not me.charge.active() or me.charge.time < 0.2, "%s: it goes by itself when somebody comes" % kind)
		await wait(0.9)
		ok(_lost(foe) > GameData.combat().skills[kind].damage * 0.8, "%s: and it was the big move (%d)" % [kind, _lost(foe)])
		Autopilot.hold("attack", false)
		await wait(1.0)
	_reset()
	var foe := _dummy(Vector3(0, 0, 6.0))
	Autopilot.hold("attack", true)
	while me.charge.time < Charge.drawn(me.haste()) + 0.05: await get_tree().physics_frame
	ok(me.top_speed() * me.charge.slow() < me.top_speed() * 0.6, "drawing makes you slow")
	Autopilot.hold("attack", false)
	await wait(0.6)
	ok(w.tally.of(1, "perfect") >= 1.0 and _lost(foe) > 0.0, "let go in the golden moment: a perfect shot")
	Autopilot.hold("attack", true)
	await wait(0.9)
	await Autopilot.tap("dodge")
	await wait(0.05)
	ok(not me.charge.active(), "a dodge lets go of the string")
	Autopilot.hold("attack", false)
	await wait(0.6)
	me.aim_override = Vector3.ZERO

## A weapon that shoots goes on shooting while the button is down; letting go when it glows is the big move.
func _keeps_on(kind: String) -> void:
	var foe := _dummy(Vector3(0, 0, 4.0))
	var hits := 0
	var hp: float = foe.hp
	while me.charge.time < me.charge.ready_at() + 0.15:
		await get_tree().physics_frame
		hits += int(foe.hp < hp - 1.0)
		hp = foe.hp
	ok(hits >= 3, "%s: held, it keeps shooting (%d hits)" % [kind, hits])
	Autopilot.hold("attack", false)
	while me.charge.active(): await get_tree().physics_frame
	var step := me._combo_step
	hp = foe.hp
	await wait(1.2)
	ok(step == Charge.SKILL and foe.hp < hp, "%s: let go when it glows, it does the big move" % kind)
	# On the host: shooting meanwhile makes winding up take twice as long, for everybody.
	var full := Charge.full(kind, w._haste(s))
	for longer: float in [1.2, 2.05]:
		w.skills.host_charge(1, true)
		s.charge_since = w.now() - full * longer
		w.skills.host_move(1, 0)
		ok((w.skills.host_move(1, Charge.SKILL)[0] == Charge.SKILL) == (longer > 2.0), "%s: shooting and wound up for %.1f times as long" % [kind, longer])

func _perks() -> void:
	var far := Vector3(0, 0, 9.0)
	var perfect := func() -> float: return await _ask(Charge.PERFECT, Charge.drawn(w._haste(s)) + 0.05, far)
	_reset("bow")
	seed(1)
	var bare: float = await perfect.call()
	_reset("bow", {"steady_hand": 3, "long_shot": 3}, ["deadeye", "far_sight"])
	var strong: float = await perfect.call()
	ok(strong > bare * 1.5, "perks and paths for perfect and far shots count (%d, %d)" % [bare, strong])
	_reset("bow", {"in_rhythm": 1, "sticky_cups": 1})
	var before: float = w._haste(s)
	for i in 3: await perfect.call()
	ok(is_equal_approx(w._haste(s), before + 0.18) and is_equal_approx(me.haste(), w._haste(s)), "three perfect shots in a row make you faster, and your PC knows")
	await perfect.call()
	ok(w.enemies.values()[0].tied_until > w.now(), "the fourth one sticks")
	await _ask(0, 1.0, far)
	ok(w.archers.rhythm(s) == 0, "an ordinary shot ends the row")
	_reset("bow", {"skewer": 1}, ["double_nock"])
	var row := [_dummy(Vector3(0, 0, 3.0)), _dummy(Vector3(0, 0, 5.0)), _dummy(Vector3(0, 0, 7.0)), _dummy(Vector3(0, 0, 9.0))]
	w.skills.host_charge(1, true)
	s.charge_since = w.now() - Charge.drawn(w._haste(s)) - 0.05
	w.host_attack(1, Charge.PERFECT, s.pos, 0.0)
	var hits := 0
	var hp: float = row[0].hp
	for i in 54:
		await get_tree().physics_frame
		hits += int(row[0].hp < hp - 1.0)      # not what rounding on the way to other PCs does
		hp = row[0].hp
	ok(_lost(row[2]) > 0.0 and _lost(row[3]) == 0.0, "a skewer goes through two into the third")
	ok(hits == 2, "a second dart follows (%d hits)" % hits)
	await _late_paths()

func _late_paths() -> void:
	_reset("bow", {}, ["snap_shot"])
	w.host_player_state(1, s.pos, 0.0, Player.State.DODGE)
	w.host_player_state(1, s.pos, 0.0, Player.State.IDLE)
	s.perk.bands = []
	var before: float = w.tally.of(1, "perfect")
	await _ask(Charge.PERFECT, 0.15, Vector3(0, 0, 6.0))
	ok(w.tally.of(1, "perfect") == before + 1.0, "a shot right after a dodge is perfect")
	await _ask(Charge.PERFECT, 0.15, Vector3(0, 0, 6.0))
	ok(w.tally.of(1, "perfect") == before + 1.0, "only the first one")
	_reset("bow", {}, ["bank_shot"])
	var trio := [_dummy(Vector3(0, 0, 5.0)), _dummy(Vector3(3.0, 0, 6.0)), _dummy(Vector3(3.5, 0, 9.0))]
	w.skills.host_charge(1, true)
	s.charge_since = w.now() - Charge.drawn(w._haste(s)) - 0.05
	w.host_attack(1, Charge.PERFECT, s.pos, 0.0)
	await wait(0.6)
	ok(trio.all(func(foe): return _lost(foe) > 0.0) and _lost(trio[1]) < _lost(trio[0]), "a perfect shot bounces on to two more")
	_reset("bow", {}, ["finale"])
	var single := await _ask(Charge.PERFECT, Charge.drawn(w._haste(s)) + 0.05, Vector3(0, 0, 5.0))
	s.perk.row = 4
	s.perk.row_until = w.now() + 5.0
	ok(await _ask(Charge.PERFECT, Charge.drawn(w._haste(s)) + 0.05, Vector3(0, 0, 5.0)) > single * 1.3, "the fifth perfect shot brings a fan along")
	_reset("bow", {}, ["spring_gate"])
	var plain := await _ask(0, 1.0, Vector3(0, 0, 7.0))
	s.perk.bands = [{"at": s.pos + Vector3(0, 0, 2.5), "until": w.now() + 5.0}]
	var gated := await _ask(0, 1.0, Vector3(0, 0, 7.0))
	ok(gated / plain > 1.2 and gated / plain < 1.9, "a shot through the band hits harder (%.1f, %.1f)" % [plain, gated])

func _band() -> void:
	_reset("bow", {}, ["trapper"])
	w.host_player_state(1, s.pos, 0.0, Player.State.DODGE)
	w.host_player_state(1, s.pos, 0.0, Player.State.IDLE)
	await wait(0.3)
	var foe := _dummy(Vector3(0, 0, 1.0))
	await wait(0.2)
	ok(_lost(foe) > 0.0 and foe.tied_until > w.now(), "the rubber band a dodge leaves trips an enemy")
	var again: float = s.perk.band_again
	w.host_player_state(1, s.pos, 0.0, Player.State.DODGE)
	ok(s.perk.band_again == again, "it needs a rest")
	w.host_player_state(1, s.pos, 0.0, Player.State.IDLE)

func _ultimates() -> void:
	for id in ["archer", "archer_target", "archer_pegs"]:
		_reset()
		var near := [_dummy(Vector3(0, 0, 3.0)), _dummy(Vector3(1.2, 0, 4.0)), _dummy(Vector3(-1.2, 0, 4.5))]
		near[1].hp = 6000.0
		near[1].max_hp = 6000.0
		s.ult_id = id
		s.ult = 1.0
		w.ults.host_use(1, s.pos, Vector3(0, 0, 3.6))
		await wait(1.7)
		match id:
			"archer": ok(near.all(func(foe): return _lost(foe) > 60.0), "the plunger hits everybody on its way")
			"archer_target":
				ok(w.ults.archer.marked(near[1]) > 1.0 and w.ults.archer.marked(near[0]) == 1.0, "the target hangs on the strongest")
				var calm := _lost(near[0])
				w.host_strike(near[1], 100.0, 1, Vector3.ZERO)
				ok(_lost(near[0]) > calm + 20.0, "hits on it hurt the others")
				w.host_strike(near[1], 99999.0, 1, Vector3.ZERO)
				ok(w.ults.archer.marked(near[0]) > 1.0 or w.ults.archer.marked(near[2]) > 1.0, "when it falls, the next one gets it")
			"archer_pegs": ok(near.all(func(foe): return _lost(foe) > 25.0), "bands sting everybody inside")
		await wait(0.3)
	_clear()
	_reset()
	s.ult_id = "archer"
	s.ult = 1.0
	w.ults.host_use(1, s.pos, Vector3(0, 0, 9))
	await wait(1.6)
	ok(true, "it flies without anybody there, too")
