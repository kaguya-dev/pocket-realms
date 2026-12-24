extends Node
## Development only: fires ultimates and team combos among a few enemies. Prints what they did, and with
## a screen saves two pictures of each. --dir=/abs/dir --only=guard,maker_march,fire_whirl
const LATE := {"guard": 0.7, "guard_parade": 0.8, "guard_magnet": 0.5, "brawler": 0.75, "brawler_top": 1.2, "brawler_punch": 0.68, "tinker": 1.5,
	"tinker_train": 1.0, "tinker_coil": 1.6, "puppet": 1.2, "puppet_curtain": 0.8, "puppet_strings": 1.0, "maker": 1.5, "maker_march": 1.5, "maker_lullaby": 1.3}
var dir := ""
var w: Node

func _ready() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): only = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await wait(0.6)
	Net.start_mission(0)
	await wait(3.5)
	w = Net.world
	var home: Vector3 = w.realm.plan.islands[0].center
	for id: String in LATE.keys() + Combos.recipes().keys():
		if only != "" and not id in only.split(","):
			continue
		var s: Dictionary = w.sheets[1]
		w.local_player().global_position = home + Vector3.UP * 0.1
		for i in 5:
			w.spawn_enemy(["minion", "rogue", "mage"][i % 3], home + Vector3(3.4, 0.1, 0).rotated(Vector3.UP, i * TAU / 5.0))
		await wait(1.0)
		for foe: Enemy in w.enemies.values():
			foe.hp = 4000.0
		s.safe_until = w.now() + 20.0
		if LATE.has(id):
			s.ult_id = id
			s.ult = 1.0
			s.ult_rest = 0.0
			w.ults.host_use(1, s.pos, Vector3(2, 0, 1))
			await shoot(id + "_1", 0.3)
			await shoot(id + "_2", LATE[id] + 0.3)
		else:
			var of: Array = Combos.recipes()[id].of
			w.sheets[7] = s.duplicate(true)      # a friend who stands beside you
			w.combos._again.clear()
			w.combos.host_note(1, of[0], s.pos)
			w.combos.host_note(7, of[1], s.pos + Vector3(1, 0, 0))
			await shoot(id, 0.35)
		await wait(2.4)
		var lost := 0.0
		var held := 0
		for foe: Enemy in w.enemies.values():
			lost += 4000.0 - foe.hp
			held += int(foe.tied_until > 0.0 or foe.asleep_until > 0.0)
		print("%s lost=%d held=%d shield=%d march=%s" % [id, lost, held, s.shield, s.perk.has("march")])
		for foe in w.enemies.values(): w._remove_enemy(foe.id)
		w.ults._forts.clear()
		w.sheets.erase(7)
		s.shield = 0.0
		s.perk.erase("march")
		await wait(0.2)
	print("DONE")
	get_tree().quit()

func shoot(name_: String, after: float) -> void:
	await wait(after)
	if dir != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("ult_%s.png" % name_))

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
