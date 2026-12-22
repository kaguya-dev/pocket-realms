extends Node
## Development only: fires every ultimate among a few enemies and saves a picture of each. --dir=/abs/dir
func _ready() -> void:
	var dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	await wait(0.6)
	Net.start_mission(0)
	await wait(4.0)
	var w := Net.world
	var s: Dictionary = w.sheets[1]
	var home: Vector3 = w.realm.plan.islands[0].center
	for cls in GameData.classes():
		w.local_player().global_position = home + Vector3.UP * 0.1
		for i in 5:
			w.spawn_enemy(["minion", "rogue", "mage"][i % 3], home + Vector3(3.2, 0.1, 0).rotated(Vector3.UP, i * TAU / 5.0))
		await wait(1.2)
		s["class"] = cls
		s.ult = 1.0
		s.ult_rest = 0.0
		s.safe_until = w.now() + 20.0
		w.ults.host_use(1, s.pos, Vector3(2, 0, 1))
		await wait({"guard": 1.0, "brawler": 0.75, "tinker": 1.5, "puppet": 1.2, "maker": 1.5}[cls])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("ult_%s.png" % cls))
		await wait(2.5)
		for foe in w.enemies.values(): w._remove_enemy(foe.id)
		w.ults._forts.clear()
		await wait(0.3)
	get_tree().quit()

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
