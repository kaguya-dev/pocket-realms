extends Node
## Development only: hosts alone, starts a mission, optionally runs a few seconds. Checks for errors.
func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null      # so changing scenes keeps this script alive
	print("host: ", Net.host())
	await get_tree().create_timer(0.8).timeout
	print("scene ", get_tree().current_scene.name)
	Net.start_mission(1)
	await get_tree().create_timer(2.0).timeout
	print("world ", Net.world != null, " enemies ", Net.world.enemies.size(), " hp ", Net.world.local_player().hp)
	Net.world.local_player().global_position = Net.world.mission.state.goal + Vector3.UP * 0.3
	await get_tree().create_timer(4.5).timeout
	for a in ["attack", "ability_1", "ability_2", "belt_1", "belt_2"]:
		await Autopilot.tap(a)
		await get_tree().create_timer(0.8).timeout
	var foe: Enemy = Net.world.enemies.values()[0]
	Net.world.host_strike(foe, 9999, 1, Vector3.RIGHT)
	await get_tree().create_timer(2.5).timeout
	print("gold ", Profile.data.gold, " alive ", Net.world.living_enemies())
	Net.finish_mission(true)
	await get_tree().create_timer(0.5).timeout
	Net.return_to_lobby()
	await get_tree().create_timer(0.5).timeout
	print("back in ", get_tree().current_scene.name)
	get_tree().quit()
