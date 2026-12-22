extends Node
## Development only: checks the host's rules, builds, loot and saving without a window.
##   tools/run --headless res://dev/rules_check.tscn -- --autopilot=none --port=25001

var failures := 0
var w: Node

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null      # so changing scenes keeps this script alive
	_profile_rules()
	Profile.data = Profile._fresh()
	Profile.data.level = 10
	Net.host()
	await wait(0.6)
	Net.start_mission(1)
	await wait(1.5)
	w = Net.world
	for e: Enemy in w.enemies.values():
		w._remove_enemy(e.id)
	w.mission.set_physics_process(false)
	w.mission.set_process(false)
	await _combat()
	await _going_down()
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

func _profile_rules() -> void:
	ok(Profile._path == "", "tests never touch the real save")
	Profile._path = "user://rules_check.json"
	Profile.data = Profile._fresh()
	Profile.begin_run()
	var gold: int = Profile.data.gold
	var item := Loot.make("ruby_gear", 3, 5)
	Profile.collect({"gold": 77, "xp": 130, "items": [item], "consumables": ["candy"]})
	Profile.equip(item.uid)
	Profile._load()
	ok(Profile.data.gold == gold + 77, "gold is saved at once")
	ok(Profile.find(item.uid).affixes.size() == 3 and Profile.equipped("charm").id == "ruby_gear", "items and equipment survive a restart")
	ok(Profile.data.level == 2 and Profile.data.xp == 10 and Profile.count("candy") == 1, "levels and consumables survive a restart")
	ok(not Profile.sell(item.uid), "can't sell equipped items")
	Profile.change_talent("might", 1)
	Profile.change_talent("might", 1)
	ok(Profile.build().talents.might == 1, "talent points are limited by level")
	ok(Profile.data.builds[1].talents.might == 0, "builds are separate")
	Profile.set_ability(0, "bubble")
	ok("bubble" not in Profile.build().abilities, "locked gadgets stay locked")
	Profile.set_ability(0, "leap")
	ok(Profile.build().abilities == ["leap", "whirl"], "choosing the other slot's gadget swaps them")
	for i in 80:
		Profile.collect({"gold": 0, "xp": 0, "items": [Loot.item(3)], "consumables": []})
	ok(Profile.data.bag.size() == Profile.BAG_SIZE, "a full bag turns extras into gold")
	var file := FileAccess.open(Profile._path, FileAccess.WRITE)
	file.store_string("{ broken")
	file.close()
	Profile._load()
	ok(Profile.data.gold == 30 and FileAccess.file_exists(Profile._path + ".broken"), "a damaged save is kept aside")
	DirAccess.remove_absolute(Profile._path)
	DirAccess.remove_absolute(Profile._path + ".broken")
	Profile._path = ""
	var junk := Loadout.clean({"look": {"head": 99, "dye": "x"}, "equip": {"weapon": {"id": "felt_vest"}, "charm": {"id": "ruby_gear", "rarity": 9, "affixes": [{"stat": "power", "value": 1e9}, 4]}}, "abilities": [1, "no"], "talents": 7})
	ok(junk.look.head == 3 and junk.equip.weapon.id == "tin_sword" and junk.equip.charm.affixes[0].value < 1.0, "bad data from the network is cleaned")
	ok(Stats.compute(junk).max_hp == 100.0, "cleaned loadouts still work")

func _dummy(offset: Vector3, hp := 1000.0) -> Enemy:
	var e: Enemy = w.spawn_enemy("minion", w.local_player().global_position + offset)
	e.hp = hp
	e.max_hp = hp
	e.set_physics_process(false)
	return e

func _combat() -> void:
	var me: Player = w.local_player()
	var s: Dictionary = w.sheets[1]
	var here := me.global_position
	for moves in GameData.combat().moves:
		me.moves = GameData.combat().moves[moves]
		var foe := _dummy(Vector3(0, 0, 1.8))
		await wait(0.1)
		s.next_attack = 0.0
		w.host_attack(1, 0, s.pos, 0.0)
		await wait(0.75)
		ok(foe.hp < 1000.0, "%s hits" % moves)
		w._remove_enemy(foe.id)
	for ability in GameData.abilities():
		Net.players[1].loadout.abilities[0] = ability
		s.ready_at[0] = 0.0
		s.hp = 40.0
		me.global_position = here
		await wait(0.1)
		var foe := _dummy(Vector3(0, 0, 2.5))
		w.host_ability(1, 0, s.pos, 0.0, Vector3(0, 0, 2.5))
		await wait(1.1)
		match ability:
			"music_box": ok(s.hp > 40.0, "music box heals")
			"overwind": ok(w._haste(s) > 1.4, "overwind speeds you up")
			"bubble": ok(s.shield > 30.0, "bubble shields")
			_: ok(foe.hp < 1000.0, "%s hits" % ability)
		var left: float = foe.hp
		w.host_ability(1, 0, s.pos, 0.0, Vector3(0, 0, 2.5))
		await wait(0.2)
		ok(ability in ["whirl", "music_box"] or foe.hp == left, "%s has to recharge" % ability)
		w._remove_enemy(foe.id)
	s.shield = 10.0
	s.hp = 50.0
	s.safe_until = 0.0
	s.state = 0
	w.host_hurt_player(1, 30.0)
	ok(s.shield == 0.0 and s.hp > 25.0 and s.hp < 50.0, "shield soaks first")
	s.safe_until = 0.0
	s.state = Player.State.DODGE
	var before: float = s.hp
	w.host_hurt_player(1, 30.0)
	ok(s.hp >= before, "dodging avoids damage")

func _going_down() -> void:
	var s: Dictionary = w.sheets[1]
	var gold: int = Profile.data.gold
	w.host_give_loot(s.pos, func(st): return Loot.from_chest(1, st.gold_find))
	ok(Profile.data.gold > gold, "chest gold arrives")
	s.state = 0
	s.safe_until = 0.0
	w.host_hurt_player(1, 9999.0)
	await wait(0.3)
	ok(w.local_player().is_down(), "you go down at zero health")
	Profile.data.consumables["spare_key"] = 1
	w.local_player()._use_consumable("spare_key")
	await wait(0.3)
	ok(not w.local_player().is_down() and Profile.count("spare_key") == 0, "a spare key winds you back up")
	s.safe_until = 0.0
	s.state = 0
	w.host_hurt_player(1, 9999.0)
	await wait(5.0)
	ok(w.over, "the mission fails when everyone is down")
	Net.return_to_lobby()
	await wait(0.5)
	ok(get_tree().current_scene.name == "Lobby" and Net.active, "back in the lobby, still connected")
