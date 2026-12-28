extends Node
## Development only: how often things drop, what luck does for you and your friends, and where leaps go.
##   tools/run --headless res://dev/luck_check.tscn -- --autopilot=none --port=40600

const MANY := 20000
var failures := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	var plain := {"gold_find": 0.0, "luck": 0.0, "cls": "puppet"}
	var lucky := {"gold_find": 0.0, "luck": 0.3, "cls": "puppet"}
	var kind := {"gold": [1, 2], "xp": 1, "item_chance": 0.2}
	var a := _count(func(): return Loot.from_enemy(kind, 5, plain).items.size())
	var b := _count(func(): return Loot.from_enemy(kind, 5, lucky).items.size())
	ok(absf(a - 0.1) < 0.01 and absf(b - 0.13) < 0.012, "enemies drop half as often (%.3f), luck helps a little (%.3f)" % [a, b])
	var c := _count(func(): return Loot.from_chest(5, plain).items.size())
	ok(absf(c - 0.55) < 0.02 and Loot.from_chest(5, plain, 0.0, true).items.size() == 1, "a chest holds an item %.0f times in 100, a big one always" % (c * 100))
	var suits := func(stats): return _count(func(): return int(Stats.suits("puppet", Loot.item(5, "foe", stats).id)))
	var s1: float = suits.call(plain)
	var s2: float = suits.call(lucky)
	ok(s2 > s1 + 0.2, "with luck, more of it suits your class (%.2f -> %.2f)" % [s1, s2])
	var best := func(stats): return _count(func(): return int(Loot.item(5, "foe", stats).rarity >= 2))
	ok(best.call(lucky) > best.call(plain) * 1.15, "and it is better (%.2f -> %.2f)" % [best.call(plain), best.call(lucky)])
	var gear := Loadout.clean({"class": "puppet", "level": 12, "branches": ["tricks"], "talents": {"quick_roll": 5, "lucky_star": 5}})
	ok(is_equal_approx(Stats.compute(gear).luck, 0.3), "five points give 30%% luck (%.2f, %s)" % [Stats.compute(gear).luck, gear.talents])
	var charm := Loadout.clean({"class": "puppet", "level": 12, "equip": {"charm": {"id": "loaded_die", "rarity": 1, "level": 5, "uid": "x", "affixes": [{"stat": "luck", "value": 0.06}]}}})
	ok(is_equal_approx(Stats.compute(charm).luck, 0.06), "luck can be on an item")
	Net.host()
	await wait(0.5)
	Net.start_mission(0)
	while Net.world == null or not Net.world.mission._running or not Net.world.local_player():
		await get_tree().process_frame
	await wait(1.5)
	var w: Node = Net.world
	w.sheets[1].stats.luck = 0.1
	ok(is_equal_approx(w._shared_luck(1), 0.1), "alone you have your own luck")
	w.sheets[7] = w.sheets[1].duplicate(true)
	w.sheets[7].stats.luck = 0.3
	ok(is_equal_approx(w._shared_luck(1), 0.25) and is_equal_approx(w._shared_luck(7), 0.35), "friends get half of the luckiest one's")
	w.sheets.erase(7)
	var me: Player = w.local_player()
	InputMode.now = InputMode.Kind.MOUSE
	Settings.put("moves_by", "keys") if Settings.has_method("put") else Settings._data.merge({"moves_by": "keys"}, true)
	Input.action_press("move_right")
	await wait(0.2)
	var keys: Vector3 = me._move_offset("ability_1").normalized()
	ok(keys.distance_to(Vector3.RIGHT.rotated(Vector3.UP, GameCamera.YAW)) < 0.05, "leaps can follow the keys")
	Input.action_release("move_right")
	await wait(0.2)
	ok(me._move_offset("ability_1").normalized().distance_to(me.visual.basis.z.normalized()) < 0.05, "standing still, the way you look")
	Settings._data.moves_by = "mouse"
	ok(me._move_offset("ability_1").is_equal_approx(me._aim_offset("ability_1")), "or the mouse, as before")
	print("LUCK CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func _count(what: Callable) -> float:
	var sum := 0.0
	for i in MANY:
		sum += what.call()
	return sum / MANY
