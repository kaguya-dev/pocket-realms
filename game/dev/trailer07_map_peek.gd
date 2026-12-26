extends "res://dev/map_peek.gd"
## Development only: the map on the workbench, for the trailer: --film=/abs/dir --only=whole|ride|rides
var _tape := preload("res://dev/trailer07_tape.gd").new()

var _bare := false             ## only the bench, no signs

func _process(delta: float) -> void:
	super(delta)
	for sign in get_tree().root.find_children("*", "Control", true, false):
		if sign is StickerNote or _bare and not sign.get_parent() is Control: sign.visible = false

func _ready() -> void:
	var what := "whole"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--film="): _tape.folder = arg.get_slice("=", 1)
		if arg.begins_with("--only="): what = arg.get_slice("=", 1)
	add_child(_tape)
	await get_tree().process_frame
	get_tree().current_scene = null
	get_window().content_scale_size = Vector2i(1280, 720)
	Pointer.visible = false
	Net.my_name = "Ana"
	Net.host()
	await wait(3.0)
	Profile.account.beaten = {"forest": 5, "haunted": 3, "future": 1}
	for id in GameData.WORLDS: Profile.saw_scene("map_" + id)
	var stage: GDScript = load("res://dev/trailer_peek.gd")
	for i in 6:
		var info: Dictionary = Net.players[1].duplicate(true)
		info.name = stage.HEROES[i].name
		info.slot = i
		info.loadout = stage.loadout(stage.HEROES[i])
		info.loadout.rides = [["wagon"], ["starship", "beetle"], ["batcoach"], ["paperdragon", "sandship"], ["wolfsled"], ["warhorse"]][i]
		Net.players[i + 1] = info
	Net.players_changed.emit()
	while get_tree().current_scene == null or not "map" in get_tree().current_scene: await wait(0.5)
	await wait(4.0)
	var lobby := get_tree().current_scene
	lobby.open_map()
	while not lobby.map.is_open: await wait(0.1)
	var map: WorldMap = lobby.map
	await wait(1.6)
	lobby._pages.play.fold(true)
	if what == "whole":
		map.eye.wide = 1.0
		await wait(2.0)
		_tape.roll("map_whole", 4.0)
		await wait(0.8)
		create_tween().tween_property(map.eye, "wide", 0.3, 2.6).set_trans(Tween.TRANS_SINE)
	elif what == "ride":
		map.eye.wide = 0.3
		await wait(2.0)
		_tape.roll("map_ride", 5.0)
		await wait(0.3)
		map.step(Vector2.RIGHT)
	else:
		map.eye.wide = 0.08
		await wait(1.6)
		_bare = true
		var cam := Camera3D.new()
		map.add_child(cam)
		var spot: Vector3 = map.party.ride.global_position
		cam.fov = 34.0
		cam.global_position = spot + Vector3(2.6, 3.0, 8.6)
		cam.look_at(spot + Vector3(0, 1.0, 0))
		cam.make_current()
		create_tween().tween_property(cam, "global_position", spot + Vector3(-1.6, 2.6, 7.6), 14.0)
		for id in MapRide.PLAIN:           # built once before
			map.party.ride.show_ride(id)
			await wait(0.4)
		_tape.roll("map_rides", 4.6)
		for id in MapRide.PLAIN:
			map.party.ride.show_ride(id)
			print("RIDE ", id)
			await wait(0.5)
	while _tape.busy: await wait(0.1)
	get_tree().quit()
