extends Node
## Development only: rolls in a row and close calls (Player._count_roll, CloseCall).
##   tools/run --headless res://dev/roll_check.tscn -- --autopilot=none --port=N

var failures := 0
var w: Node
var me: Player

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("guard")
	Net.host()
	await wait(0.6)
	Net.start_mission(1)
	await wait(1.5)
	w = Net.world
	for e: Enemy in w.enemies.values():
		w._remove_enemy(e.id)
	w.mission.set_physics_process(false)
	w.mission.set_process(false)
	me = w.players[1]
	await _rows()
	me.set_physics_process(false)      # from here on only the host's judgement
	_blows()
	await _marks()
	_guests()
	_bonus()
	print("ROLL CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

## The way one roll takes you, and whether it was refused.
func _roll() -> float:
	var there := me.global_position
	me.dodge_cooldown = 0.0
	Input.action_press("dodge")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("dodge")
	var rolled := me.state == Player.State.DODGE
	while me.state == Player.State.DODGE:
		await get_tree().physics_frame
	return (me.global_position - there).length() if rolled else -1.0

func _rows() -> void:
	var home := me.global_position
	for i in 8:      # the island is a different one every time: find a way without scenery
		me.visual.rotation.y = i * TAU / 8
		if await _roll() > 4.5:
			break
		me.global_position = home
		await wait(0.3)
	var yaw := me.visual.rotation.y
	await wait(1.5)
	me.visual.rotation.y = yaw
	var ways := []
	for i in 6:
		me.global_position = home
		ways.append(await _roll())
		await wait(0.45)
	print("      metres: %s" % [ways.map(func(m): return snappedf(m, 0.1))])
	ok(ways.all(func(m): return m > 0.0), "no roll is refused")
	ok(ways.slice(0, 3).all(func(m): return m > 3.8), "three in a row go far")
	var walk: float = me.top_speed() * (Player.DODGE_TIME + 0.05)
	ok(ways.slice(3).all(func(m): return m < walk and m > walk * 0.6), "later ones no further than walking (%.1f m)" % walk)
	ok(me._dots.visible, "the dots show it")
	await wait(1.4)
	ok(not me._dots.visible, "and go")
	me.global_position = home
	ok(await _roll() > 3.8 and me.roll_row == 1 and not me._dots.visible, "a breather starts a new row, and one roll shows no dots")
	for i in 3:
		me.global_position = home
		await wait(0.4)
		await _roll()
	ok(me.roll_row == 4, "four in a row again")
	me.clear_rolls()
	me.global_position = home
	await wait(0.4)
	ok(await _roll() > 3.8, "a close call makes the next one long")
	me.global_position = home
	# The fastest dodge there can be: a row of rolls still isn't quicker than walking.
	var short := Player.DODGE_COOLDOWN * (1.0 - Stats.CAPS.dodge)
	ok(short >= Player.DODGE_TIME and me._dodge_speed <= Player.DODGE_SPEED, "even the shortest pause (%.2f s) is no shorter than a roll" % short)

func _start(id := 1) -> void:
	w.host_player_state(id, w.sheets[id].pos, 0.0, Player.State.IDLE)
	w.host_player_state(id, w.sheets[id].pos, 0.0, Player.State.DODGE)

func _fresh() -> Dictionary:
	var s: Dictionary = w.sheets[1]
	s.perk.close_call = 0.0
	s.safe_until = 0.0
	s.hit_at = -9.0
	s.hp = s.stats.max_hp
	w.close_calls._touched.clear()
	w.host_player_state(1, s.pos, 0.0, Player.State.IDLE)
	return s

func _earned() -> bool: return w.close_calls.dealt(1) > 0.0

func _blows() -> void:
	var s := _fresh()
	_start()
	ok(not _earned(), "rolling alone is no close call")
	w.host_hurt_player(1, 10.0, s.pos + Vector3(2, 0, 0))
	ok(_earned() and s.hp == s.stats.max_hp, "rolling through a blow is one")
	s.perk.close_call = 0.0
	w.host_hurt_player(1, 10.0, s.pos + Vector3(-2, 0, 0))
	ok(not _earned(), "one roll earns it once")
	_start()
	w.host_hurt_player(1, 10.0, s.pos + Vector3(2, 0, 0))
	ok(not _earned(), "the same danger earns it once")
	s = _fresh()
	_start()
	w.close_calls._rolls[1].at -= 0.27
	w.host_hurt_player(1, 10.0, s.pos + Vector3(2, 0, 0))
	ok(not _earned(), "a roll that began early is only a roll")
	s = _fresh()
	s.safe_until = w.now() + 1.0
	_start()
	w.host_hurt_player(1, 10.0, s.pos + Vector3(2, 0, 0))
	ok(not _earned(), "a blow that couldn't hurt you doesn't count")
	s = _fresh()
	w.host_player_state(1, s.pos, 0.0, Player.State.LEAP)
	w.host_hurt_player(1, 10.0, s.pos + Vector3(2, 0, 0))
	ok(not _earned(), "a leap isn't a roll")

func _mark(at: Vector3, seconds: float) -> FoeMark:
	var mark := FoeMark.new("circle", 2.0, 0.0, seconds)
	FoeFx.add(w, 0, mark, at)
	return mark

func _marks() -> void:
	var s := _fresh()
	_mark(s.pos, 0.2)
	_start()
	ok(not _earned(), "not before the blow lands")
	await wait(0.3)
	ok(_earned(), "rolling off a warning at the last moment is one")
	s = _fresh()
	_mark(s.pos, 0.8)
	_start()
	await wait(1.0)
	ok(not _earned(), "leaving early is not")
	s = _fresh()
	_mark(s.pos + Vector3(4, 0, 0), 0.2)
	_start()
	await wait(0.3)
	ok(not _earned(), "nor a warning you never stood on")
	s = _fresh()
	var off := _mark(s.pos, 0.2)
	_start()
	off.clear()
	await wait(0.3)
	ok(not _earned(), "nor a blow that was called off")
	s = _fresh()
	_mark(s.pos, 0.2)
	_start()
	s.hit_at = w.now() + 0.05
	await wait(0.3)
	ok(not _earned(), "nor being hit after all")

## A guest 150 ms away: what they saw counts, not when the message came.
func _guests() -> void:
	CloseCall.pretend_late = {1: 0.15}
	var s := _fresh()
	_start()      # arrives now, so it began 0.15 s ago by their own clock
	w.close_calls._rolls[1].at -= 0.05
	w.host_hurt_player(1, 10.0, s.pos + Vector3(2, 0, 0))
	ok(_earned(), "a guest far away can have one")
	s = _fresh()
	var mark := _mark(s.pos, 0.2)
	_start()
	ok(w.close_calls._rolls[1].marks.is_empty(), "but with 0.35 s left on their screen it is none")
	mark.clear()
	CloseCall.pretend_late = {1: 3.0}
	ok(w.close_calls.late(1) == CloseCall.LATEST, "nobody gains from a terrible connection")
	CloseCall.pretend_late = {}

func _bonus() -> void:
	var s := _fresh()
	var foe: Enemy = w.spawn_enemy("minion" if GameData.enemies().has("minion") else GameData.enemies().keys()[0], s.pos + Vector3(3, 0, 0))
	var plain: float = w.perks.dealt(1, foe, false, false)
	s.perk.close_call = w.now() + 2.0
	ok(is_equal_approx(w.perks.dealt(1, foe, false, false), plain + CloseCall.BONUS), "you hit 20% harder")
	s.perk.close_call = w.now() - 0.01
	ok(is_equal_approx(w.perks.dealt(1, foe, false, false), plain), "and not for ever")
