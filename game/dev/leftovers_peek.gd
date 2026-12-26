extends Node
## Development only: the small things of 0.7.0 set out on an island in a real mission, in rows: gadgets, ultimates, bosses, coins.
##   LIMIT=120 SIZE=1280x720 tools/far tools/peek res://dev/leftovers_peek.tscn -- --autopilot=none --port=41570 --dir=/abs [--only=gadgets,bosses]
const ROWS := {
	"gadgets": ["gadget_bomb", "gadget_foot", "windup_key:ffc53d", "gadget_coil", "gadget_plate:ff8a5c", "gadget_drop", "gadget_note:7fe0b8", "music_box", "music_lid", "present:46b8f0", "coin_spot_coin", "pad"],
	"ults": ["ult_rocket", "ult_battery", "ult_engine", "ult_wagon:4cc3b5", "ult_soldier", "ult_standard_bearer", "ult_magnet", "ult_glove", "ult_nightcap", "ult_handle", "ult_note_0_0", "ult_note_2_1"],
	"bosses": ["sweet:b98ae0", "d_blossom:ff7eb0", "d_white_flag", "d_spout", "d_lens", "d_surge", "frozen_clock", "frozen_note", "boss_snowball", "frozen_snowball", "boss_flake", "boss_twister", "boss_wall", "boss_trap", "boss_trap_bar"],
	"moon": ["ult_moon", "ult_hung_0", "ult_hung_1"]}

func _ready() -> void:
	var args := {"dir": "/tmp", "only": ",".join(ROWS.keys()), "high": "7.5"}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("guard", "Mabel", LobbyCreate.STARTS["guard"])
	Net.host()
	await get_tree().create_timer(0.6).timeout
	Net.start_mission(0)
	while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout
	var w: Node = Net.world
	w.hud.visible = false
	w.mission.set_physics_process(false)
	var home: Vector3 = w.local_player().global_position
	w.local_player().visual.hide()
	for row: String in args.only.split(","):
		var stage := Node3D.new()
		w.add_child(stage)
		stage.global_position = home + Vector3.UP * 0.05
		var at := Vector2.ZERO
		var line := 0.0
		for one: String in ROWS[row]:
			var mesh := CraftThings.dyed("toy_" + one.get_slice(":", 0), Color(one.get_slice(":", 1)) if ":" in one else Color.WHITE)
			var box := mesh.get_aabb()
			var size := clampf(1.7 / box.get_longest_axis_size(), 0.6, 2.4)      # so small ones can be judged
			var node := LevelKit.place(stage, mesh)
			node.scale = Vector3.ONE * size
			if at.x > 9.0: at = Vector2(0, at.y + 2.7)
			node.position = Vector3(at.x - 4.4, -box.position.y * size, at.y - 2.7).rotated(Vector3.UP, GameCamera.YAW)
			node.rotation.y = GameCamera.YAW + 0.35
			at.x += 2.2
			line = at.y
		var camera := Camera3D.new()
		w.add_child(camera)
		camera.fov = 34.0
		camera.global_position = stage.global_position + Vector3(0, float(args.high), 13.0).rotated(Vector3.UP, GameCamera.YAW)
		camera.look_at(stage.global_position + Vector3.UP * 0.6)
		camera.make_current()
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args.dir.path_join("left_" + row + ".png"))
		stage.free()
		camera.free()
	get_tree().quit()
