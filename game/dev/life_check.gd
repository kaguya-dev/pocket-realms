extends Node
## Development only: do heroes look at things and show feelings in a real mission, and what does it
## cost? Needs a window: tools/peek res://dev/life_check.tscn -- --autopilot= --port=25370

var failures := 0

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await wait(1.0)
	for i in 3:      # friends who only stand there
		Net.players[100 + i] = {"name": "Friend", "slot": i + 1, "ready": false, "loadout": Loadout.clean({"class": GameData.classes().keys()[i + 1]})}
	Net.start_mission(0)
	while Net.world == null or not Net.world.local_player():
		await get_tree().process_frame
	await wait(3.0)
	var w := Net.world
	w.mission.set_physics_process(false)
	var me: Player = w.local_player()
	var friend: Player = w.players[100]
	for i in 3:
		w.sheets[100 + i].pos = me.global_position + Vector3(2.0 + i, 0, -1.5 + i)
	await wait(1.0)
	var life := me.visual.life
	ok(life.seen() and friend.visual.life.seen(), "heroes in view are alive")
	me.visual.rotation.y = 0.0
	life._look_around()
	for side: float in [-1.0, 1.0]:
		var foe: Enemy = w.spawn_enemy("minion", me.global_position + Vector3(side * 3.0, 0.1, 2.0))
		foe.set_physics_process(false)
		await wait(1.2)
		ok(life._target == foe.visual and signf(life._head.x) == side and absf(life._head.x) > 0.3, "looks at a foe on the %s (turned %.2f)" % ["left" if side > 0 else "right", life._head.x])
		w._remove_enemy(foe.id)
		await wait(0.6)
	for p: Player in [me, friend]:
		var who := "own hero" if p == me else "friend"
		var s: Dictionary = w.sheets[p.id]
		p.play_attack(0)
		await wait(0.2)
		ok(p.visual.life._goal == LookLife._faces("effort"), "%s: effort" % who)
		await wait(1.0)
		s.safe_until = 0.0
		s.state = 0
		w.host_hurt_player(p.id, s.hp * 0.5)
		await wait(0.12)
		ok(p.visual.life._goal == LookLife._faces("hurt"), "%s: hurt" % who)
		s.hp = s.stats.max_hp * 0.2
		await wait(1.0)
		ok(p.visual.life._goal == LookLife._faces("worried"), "%s: worried when weak" % who)
		s.hp = s.stats.max_hp
		await wait(0.3)
		ok(p.visual.life._goal == p.visual.life._base, "%s: calm again" % who)
		p.visual.once("Cheer", 1.0)
		await wait(0.3)
		ok(p.visual.life._goal == LookLife._faces("joy"), "%s: joy" % who)
		await wait(2.5)
	for i in 18:
		var foe: Enemy = w.spawn_enemy("minion", me.global_position + Vector3.RIGHT.rotated(Vector3.UP, i * 0.35) * 4.0)
		foe.set_physics_process(false)
	await wait(1.0)
	var lives: Array = w.players.values().map(func(p): return p.visual.life)
	var start := Time.get_ticks_usec()
	for i in 200:
		for one: LookLife in lives:
			one.live(0.016)
	var living := (Time.get_ticks_usec() - start) / 200000.0
	start = Time.get_ticks_usec()
	for i in 200:
		for one: LookLife in lives:
			one._look_around()
	var looking := (Time.get_ticks_usec() - start) / 200000.0
	print("four heroes among 18 foes: %.3f ms a frame, and %.3f ms twice a second to look around" % [living, looking])
	ok(living < 0.6 and looking < 0.6, "being alive costs next to nothing")
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)
