class_name ArcherPeek
extends Node
## Development only: pictures of the Archer, the bows and the big moves.
##   LIMIT=90 tools/peek res://dev/archer_peek.tscn -- --autopilot=none --port=41520 --dir=/abs/dir [--only=bow,moves,ults,icons,hands] [--weapon=hanger_bow]

const GEAR := {"sword": ["guard", "tin_sword"], "heavy": ["brawler", "crate_cleaver"], "daggers": ["puppet", "letter_openers"], "wand": ["tinker", "spark_wand"], "bow": ["archer", "rubber_bow"]}
const LATE := {"archer": [0.4, 0.75, 1.6], "archer_target": [0.5, 1.4], "archer_pegs": [0.5, 2.2]}

var dir := "/tmp"
var only: PackedStringArray
var bow := "rubber_bow"
var w: Node
var me: Player
var home := Vector3.ZERO

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): only = arg.get_slice("=", 1).split(",")
		if arg.begins_with("--weapon="): bow = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	if wants("icons"):
		await _icons()
	if wants("hands"):
		await _hands()
	if wants("moves"):
		for kind in GEAR:
			await _mission(GEAR[kind][0], GEAR[kind][1])
			await _move(kind)
	if wants("bow") or wants("ults"):
		await _mission("archer", bow)
		if wants("bow"): await _bow()
		if wants("ults"):
			for id in LATE: await _ult(id)
	get_tree().quit()

func wants(what: String) -> bool: return only.is_empty() or what in only

func wait(seconds: float) -> void: await get_tree().create_timer(seconds, true, false, true).timeout

func shot(file: String, zoom := false) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if zoom:
		var at := get_viewport().get_camera_3d().unproject_position(me.global_position + Vector3.UP)
		var box := Rect2i(Vector2i(at) - Vector2i(220, 200), Vector2i(440, 360)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
		image = image.get_region(box)
		image.resize(box.size.x * 2, box.size.y * 2, Image.INTERPOLATE_LANCZOS)
	image.save_png(dir.path_join("archer_%s.png" % file))

func _mission(cls: String, weapon: String) -> void:
	Net.leave()
	await wait(0.4)
	Profile.data = Profile.fresh(cls, "Robin", LobbyCreate.STARTS[cls])
	var item := Loot.make(weapon, 0, 1)
	Profile.data.bag.append(item)
	Profile.build().equip.weapon = item.uid
	Net.host()
	await wait(0.6)
	Net.start_mission(0)
	while Net.world == null or Net.world.local_player() == null:
		await get_tree().process_frame
	await wait(4.0)
	w = Net.world
	me = w.local_player()
	w.mission.set_physics_process(false)
	home = w.realm.plan.islands[0].center + Vector3.UP * 0.1
	me.global_position = home
	me.aim_override = Vector3(3.5, 0, 1.5)
	await wait(0.8)

func _foes(spots: Array) -> void:
	for e: Enemy in w.enemies.values(): w._remove_enemy(e.id)
	for i in spots.size():
		var foe: Enemy = w.spawn_enemy(["minion", "rogue", "mage"][i % 3], me.global_position + spots[i])
		foe.hp = 4000.0
		foe.max_hp = 4000.0
		foe.set_physics_process(false)
		foe.visual.rotation.y = atan2(-spots[i].x, -spots[i].z)
	w.sheets[1].safe_until = w.now() + 60.0

func _until_charge(seconds: float) -> void:
	while me.charge.time < seconds: await get_tree().physics_frame

func _move(kind: String) -> void:
	me.visual.rotation.y = atan2(3.5, 1.5)
	_foes([Vector3(3.2, 0, 1.0), Vector3(4.4, 0, 2.6), Vector3(5.6, 0, 1.6)])
	await wait(0.6)
	for e: Enemy in w.enemies.values(): e.global_position += Vector3(30, 0, 0)
	Autopilot.hold("attack", true)
	await _until_charge(Charge.full(kind, me.haste()) * 0.55)
	await shot(kind + "_1_winding", true)
	await _until_charge(Charge.full(kind, me.haste()) + 0.1)
	for e: Enemy in w.enemies.values(): e.global_position -= Vector3(30, 0, 0)
	await shot(kind + "_2_ready", true)
	Autopilot.hold("attack", false)
	await wait({"heavy": 0.5, "daggers": 0.36, "wand": 0.5}.get(kind, 0.2))
	await shot(kind + "_3_go")
	await wait(0.18)
	await shot(kind + "_4_after")
	await wait(0.8)

func _bow() -> void:
	_foes([Vector3(6.0, 0, 2.6)])
	await wait(0.6)
	await shot("bow_idle", true)
	Autopilot.hold("attack", true)
	await _until_charge(0.3)
	await shot("bow_half", true)
	await _until_charge(Charge.drawn(me.haste()) + 0.06)
	await shot("bow_golden", true)
	Autopilot.hold("attack", false)
	await wait(0.09)
	await shot("bow_shot")
	await wait(0.16)
	await shot("bow_stuck")
	Autopilot.hold("move_right", true)
	await wait(0.25)
	await Autopilot.tap("dodge")
	await wait(0.5)
	Autopilot.hold("move_right", false)
	await wait(0.2)
	await shot("bow_band")
	me.global_position = home
	await wait(0.5)

func _ult(id: String) -> void:
	me.global_position = home
	_foes([Vector3(3.2, 0, 1.0), Vector3(4.4, 0, 2.6), Vector3(5.6, 0, 1.6), Vector3(2.0, 0, 3.4)])
	for e: Enemy in w.enemies.values(): e.set_physics_process(true)
	await wait(0.5)
	var s: Dictionary = w.sheets[1]
	s.ult_id = id
	s.ult = 1.0
	s.ult_rest = 0.0
	w.ults.host_use(1, s.pos, Vector3(4.0, 0, 1.7))
	var gone := 0.0
	for at: float in LATE[id]:
		await get_tree().create_timer(at - gone).timeout
		gone = at
		if id == "archer_target" and at > 1.0:
			w.host_strike(w.enemies.values()[0], 40.0, 1, Vector3.ZERO)
			w.host_strike(w.enemies.values()[1], 40.0, 1, Vector3.ZERO)
			w.host_strike(w.enemies.values()[2], 40.0, 1, Vector3.ZERO)
			await wait(0.05)
		await shot("%s_%d" % [id, LATE[id].find(at)])
	await wait(5.0 if id == "archer_pegs" else 2.0)

## Everything drawn for the class, big and as small as it gets.
func _icons() -> void:
	HudIconStudio.prepare()
	await wait(3.0)
	var page := ColorRect.new()
	page.color = Color("3f6f9e")
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	var kind: Dictionary = GameData.classes().archer
	var all: Array = [["class", "archer"]] + kind.ultimates.keys().map(func(i): return ["ultimate", i]) + kind.perks.keys().slice(0, 6).map(func(i): return ["perk", i])
	for step in kind.specs.values(): all += step.keys().map(func(i): return ["path", i])
	all += [["item", "band_ball"], ["item", "rubber_bow"], ["item", "hanger_bow"], ["item", "crayon_staff"], ["item", "crate_cleaver"]]
	for i in all.size():
		var big := IconView.new(all[i][0], all[i][1], 128, i % 4)
		big.size = Vector2.ONE * 128
		big.position = Vector2(20 + (i % 8) * 156, 14 + i / 8 * 190)
		page.add_child(big)
		var small := IconView.new(all[i][0], all[i][1], 40)
		small.size = Vector2.ONE * 40
		small.position = big.position + Vector2(100, 128)
		page.add_child(small)
	var glyph := LobbyGlyph.new("bow", 64, Color.WHITE)
	glyph.position = Vector2(1180, 600)
	page.add_child(glyph)
	await wait(1.5)
	await shot("icons")
	page.queue_free()

## Close-ups of both bows in every rarity: idle, drawn, from the side and from behind.
func _hands() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(420, 420)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var light := Realm.new()
	view.add_child(light)
	light.add_atmosphere(false)
	var cam := Camera3D.new()
	cam.fov = 18
	view.add_child(cam)
	cam.make_current()
	var cells := []
	for id in ["rubber_bow", "hanger_bow"]:
		for look in [[0, "Idle", 35.0], [1, "Running_A", -40.0], [2, "", 35.0], [3, "", -70.0]]:
			var visual := CharacterVisual.new()
			view.add_child(visual)
			visual.setup_hero({"look": Loadout.look(LobbyCreate.STARTS.archer), "equip": {"weapon": {"id": id, "rarity": look[0], "level": 1, "affixes": [], "uid": ""}}, "class": "archer"}, 0.0)
			visual.rotation_degrees.y = look[2]
			if look[1] != "":
				visual.loop(look[1])
			else:
				visual.pose("2H_Ranged_Aiming", 0.5)
				visual.draw_bow(1.0)
			cam.position = Vector3(0, 4.6, 8.4)
			cam.look_at(Vector3(0, 1.1, 0))
			await wait(0.7)
			await RenderingServer.frame_post_draw
			cells.append(view.get_texture().get_image())
			visual.queue_free()
			await get_tree().process_frame
	var sheet := Image.create(1680, 840, false, cells[0].get_format())
	for i in 8:
		sheet.blit_rect(cells[i], Rect2i(0, 0, 420, 420), Vector2i(i % 4 * 420, i / 4 * 420))
	sheet.save_png(dir.path_join("archer_hands.png"))
	view.queue_free()
