extends Node3D
## Development only: pictures of the story.
##   tools/peek res://dev/story_peek.tscn -- --autopilot=none --port=43050 --dir=/abs --only=look,opening [--pt] [--short]
## Parts: look props book opening cliffhanger lobby <page id of story.gd> tricks duel. SIZE=... as always.

var _dir := "/tmp"
var _only: Array = []

func _wants(what: String) -> bool: return what in _only

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, what])

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): _only = Array(arg.get_slice("=", 1).split(","))
		if arg == "--pt": TranslationServer.set_locale("pt_BR")
	await get_tree().process_frame
	get_tree().current_scene = null
	Story.forced = true
	if _wants("look"): await _look()
	if _wants("props"): await _props()
	for page in Story.pages():
		if _wants(page): await _film(page)
	get_tree().quit()

# --- Things on a table ------------------------------------------------------------------------------------

func _table() -> Camera3D:
	var realm := Realm.new()
	add_child(realm)
	realm.add_atmosphere(false)
	Toy.set_world_bend(false)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_.mesh = plane
	floor_.material_override = Toy.solid(Color("6fae7f"))
	add_child(floor_)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30
	cam.make_current()
	return cam

func _look() -> void:
	var cam := _table()
	cam.position = Vector3(0, 2.4, 11.5)
	cam.look_at(Vector3(0, 1.1, 0))
	var toys := []
	for i in 5:
		var toy := RivalLook.toy()
		add_child(toy)
		toy.position.x = (i - 2) * 2.1
		toy.rotation.y = [0.0, 0.7, 1.57, 2.6, PI][i]
		toys.append(toy)
	await wait(0.8)
	await shot("look_turn")
	for i in 5:
		toys[i].rotation.y = 0.5
		toys[i].loop(["Running_A", "Walking_D_Skeletons", "Taunt", "Sit_Floor_Idle", "Cheer"][i])
	toys[0].get_meta("look").snip(9)
	await wait(0.35)
	await shot("look_moves")
	cam.position = Vector3(0.9, 2.1, 5.0)
	cam.look_at(Vector3(0, 1.3, 0))
	toys[2].rotation.y = 0.15
	toys[2].loop("Idle")
	for i in [1, 3]: toys[i].visible = false
	await wait(0.4)
	await shot("look_face")
	toys[2].rotation.y = PI + 0.3
	await wait(0.4)
	await shot("look_back")
	for toy in toys: toy.queue_free()
	cam.get_parent().get_children().filter(func(n): return n is Realm or n is MeshInstance3D).map(func(n): n.queue_free())

func _props() -> void:
	var cam := _table()
	cam.position = Vector3(0, 5.0, 17.0)
	cam.look_at(Vector3(0, 1.6, 0))
	var key := Node3D.new()
	add_child(key)
	key.position = Vector3(-7, 0.1, 0)
	StoryProps.whole_key(key)
	var x := -4.6
	for world in GameData.WORLDS + (["table"] if not "table" in GameData.WORLDS else []):
		StoryProps.globe(self, world, Vector3(x, 0, -3))
		StoryProps.piece_of(self, world, Vector3(x + 0.3, 1.2, 2.5))
		x += 2.2
	StoryProps.cup(self, StoryProps.RED).position = Vector3(-3.6, 0, 0.5)
	StoryProps.crank(self, Vector3(-1.2, 0, 0.8), 0.5)
	StoryProps.note(self, Vector3(1.2, 0, 0.8)).rotation.y = 0.0
	StoryProps.pedestal(self, Color("a24fd0")).position = Vector3(3.6, 0, 0.8)
	var phone := StoryProps.phone(self)
	phone.position = Vector3(6.2, 2.0, 1)
	phone.rotation.y = 0.4
	await wait(0.6)
	await shot("props")

# --- Films ------------------------------------------------------------------------------------------------

## Every shot of a page, once it has begun and once near its end.
func _film(page: String) -> void:
	var stage := Node3D.new()
	add_child(stage)
	var how := "short" if "--short" in OS.get_cmdline_user_args() else "full"
	StoryScenes.show_page(stage, page, [], how)
	await get_tree().process_frame
	var film: Cinema = Cinema.running
	var shots := film._shots.size()
	var length := 0.0
	for one in film._shots: length += one.time
	print("%s: %d shots, %.1f s" % [page, shots, length])
	for i in shots:
		while is_instance_valid(film) and film._shot == i and film._time < film._shots[i].time * 0.45: await get_tree().process_frame
		await shot("%s_%d_a" % [page, i])
		while is_instance_valid(film) and film._shot == i and film._time < film._shots[i].time * 0.9: await get_tree().process_frame
		await shot("%s_%d_b" % [page, i])
		while is_instance_valid(film) and film._shot == i and not film._ending: await get_tree().process_frame
	await wait(0.5)
	stage.queue_free()
	await wait(0.2)
