extends Node
## Development only: pictures of rolls in a row and of a close call.
##   tools/peek res://dev/roll_peek.tscn -- --autopilot=none --port=N --dir=/abs/dir [--portuguese]

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	var dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
		if arg == "--portuguese": TranslationServer.set_locale("pt_BR")
	var cls := "guard"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--class="): cls = arg.get_slice("=", 1)
	Profile.data = Profile.fresh(cls)
	Settings.set_value("learned", [])
	Net.host()
	await get_tree().create_timer(1.0).timeout
	Net.start_mission(0)
	while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
	await get_tree().create_timer(6.0).timeout
	var me: Player = Net.world.local_player()
	var home := me.global_position
	for i in 5:
		me.global_position = home
		await get_tree().create_timer(0.55).timeout
		me.dodge_cooldown = 0.0
		Input.action_press("dodge")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("dodge")
		await get_tree().create_timer(0.4).timeout
		get_viewport().get_texture().get_image().save_png("%s/row_%d.png" % [dir, i + 1])
	Net.world_event.rpc("close_call", [1])
	await get_tree().create_timer(0.12).timeout
	get_viewport().get_texture().get_image().save_png("%s/close_a.png" % dir)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("%s/close_b.png" % dir)
	await get_tree().create_timer(5.0).timeout
	get_viewport().get_texture().get_image().save_png("%s/rested.png" % dir)
	get_tree().quit()
