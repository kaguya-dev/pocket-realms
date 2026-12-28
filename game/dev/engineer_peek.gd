extends Node
## Development only: pictures of what an Engineer builds and holds.
##   LIMIT=150 tools/peek res://dev/engineer_peek.tscn -- --autopilot=none --port=48060 --dir=/abs/dir [--only=turret,wall,post,cork,rarity,icons] [--locale=pt_BR]

var dir := "/tmp"
var only: PackedStringArray
var w: Node
var me: Player
var s: Dictionary
var home := Vector3.ZERO

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): only = arg.get_slice("=", 1).split(",")
		if arg.begins_with("--locale="): TranslationServer.set_locale(arg.get_slice("=", 1))
	await get_tree().process_frame
	get_tree().current_scene = null
	if only.is_empty() or "icons" in only:
		await _icons()
	if only == PackedStringArray(["icons"]):
		get_tree().quit()
		return
	Profile.data = Profile.fresh("engineer", "Rivet", LobbyCreate.STARTS["engineer"])
	Profile.data.level = 30
	Net.host()
	await wait(0.6)
	Net.start_mission(0)
	while Net.world == null or Net.world.local_player() == null:
		await get_tree().process_frame
	await wait(5.0)
	w = Net.world
	me = w.local_player()
	s = w.sheets[1]
	w.mission.set_physics_process(false)
	home = w.realm.plan.islands[0].center + Vector3.UP * 0.1
	InputMode.now = InputMode.Kind.PAD
	Engine.time_scale = 0.5
	for what in ["turret", "wall", "post", "cork", "rarity"]:
		if only.is_empty() or what in only:
			_stage()
			await wait(0.4)
			await call("_" + what)
	get_tree().quit()

func _shot(file: String, near := 0.0, at := Vector3.ZERO) -> void:
	if near > 0.0:
		w.camera.set_process(false)
		w.camera.global_position = me.global_position + at + Vector3.UP * 0.9 + w.camera.global_basis.z * near
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join("eng_" + file + ".png"))
	if near > 0.0: w.camera.set_process(true)

func _stage() -> void:
	for e: Enemy in w.enemies.values(): w._remove_enemy(e.id)
	w.engineer.fold_all()
	s.ready_at = [0.0, 0.0]
	s.safe_until = INF
	me.ability_wait = [0.0, 0.0] as Array[float]
	me.global_position = home
	me.visual.rotation.y = 0.6

func _foe(off: Vector3, kind := "minion") -> Enemy:
	var e: Enemy = w.spawn_enemy(kind, home + off)
	e.hp = 9000.0
	e.max_hp = 9000.0
	e._stun = 60.0
	return e

func _carry(a: String, b := "leap") -> void:
	me.abilities = [a, b]
	Net.players[1].loadout.abilities = [a, b]

func _turret() -> void:
	_carry("turret")
	_foe(Vector3(5.5, 0, 2.5))
	_foe(Vector3(6.5, 0, 1.0), "rogue")
	w.host_ability(1, 0, home, 0.0, Vector3(2.4, 0, 0.8))
	await wait(1.2)
	await _shot("turret")
	await _shot("turret_near", 7.0, Vector3(1.4, 0, 0.5))
	me.global_position = home + Vector3(1.0, 0, 0.2)
	me.visual.rotation.y = 1.2
	await wait(0.3)
	s.next_attack = 0.0
	me.aim_override = Vector3(2, 0, 0.8)
	me._start_attack(0)
	await wait(0.5)
	await _shot("turret_wound")

func _wall() -> void:
	_carry("spring_wall")
	w.host_ability(1, 0, home, 0.0, Vector3(2.2, 0, 2.2))
	await wait(0.6)
	var e := _foe(Vector3(3.3, 0, 3.0))
	e._stun = 0.0
	await wait(0.25)
	await _shot("wall")
	await _shot("wall_near", 9.0, Vector3(1.6, 0, 1.6))

func _post() -> void:
	_carry("oil_post")
	s.own = 4.0
	s.own_at = INF
	w.host_ability(1, 0, home, 0.0, Vector3(1.8, 0, 1.2))
	await wait(1.6)
	await _shot("post")
	await _shot("post_near", 7.0, Vector3(1.2, 0, 0.8))
	s.own_at = 0.0

func _hold(id: String, rarity: int) -> void:
	var item := {"id": id, "rarity": rarity, "level": 30, "affixes": [], "uid": "x"}
	me.weapon = GameData.items()[id].moves
	me.moves = GameData.combat().moves[me.weapon]
	me.visual.hold(item)

func _cork() -> void:
	_foe(Vector3(4.0, 0, 1.0))
	_foe(Vector3(6.0, 0, 2.2), "rogue")
	_hold("cork_popper", 1)
	await wait(0.4)
	await _shot("cork_held", 6.0)
	me.aim_override = Vector3(4, 0, 1.2)
	me._start_attack(0)
	await wait(0.14)
	await _shot("cork_shot")
	await wait(1.0)
	me._start_attack(0)
	await wait(0.1)
	await _shot("cork_shot_near", 8.0, Vector3(1.0, 0, 0.3))
	await wait(0.6)
	s.charge_since = -9.0
	me._start_attack(Charge.SKILL)
	await wait(0.35)
	await _shot("cork_big")
	me.aim_override = Vector3.ZERO

func _rarity() -> void:
	for id in ["tin_wrench", "cork_popper"]:
		for rarity in 4:
			_hold(id, rarity)
			me.visual.rotation.y = 0.9
			await wait(0.3)
			await _shot("%s_%d" % [id, rarity], 5.0)

## Every new drawing on one sheet, large and small.
func _icons() -> void:
	var back := ColorRect.new()
	back.color = Color("f0dcb0")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child(back)
	var kind: Dictionary = GameData.classes().engineer
	var all: Array = [["class", "engineer"]] + kind.ultimates.keys().map(func(id): return ["ultimate", id]) + ["turret", "spring_wall", "oil_post"].map(func(id): return ["ability", id]) \
		+ kind.perks.keys().slice(0, 6).map(func(id): return ["perk", id]) + ["helping_hands", "side_by_side", "spare_sparks", "quick_thread"].map(func(id): return ["perk", id]) + [["stat", "healing"], ["item", "tin_wrench"], ["item", "cork_popper"]]
	for step in kind.specs.values():
		for id in step: all.append(["path", id])
	for i in all.size():
		for size: float in [116.0, 40.0]:
			var icon := IconView.new(all[i][0], all[i][1], size)
			back.add_child(icon)
			icon.position = Vector2(20 + (i % 8) * 157, 14 + (i / 8) * 174) + (Vector2.ZERO if size > 50.0 else Vector2(106, 90))
			icon.size = Vector2.ONE * size
	for i in 3:
		var play := LobbyGadgetShow.new(["turret", "spring_wall", "oil_post"][i])
		play.position = Vector2(860 - i * 0 + i * 140 - 60, 545)
		play.size = Vector2(134, 90)
		back.add_child(play)
	await wait(2.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join("eng_icons.png"))
	back.queue_free()
