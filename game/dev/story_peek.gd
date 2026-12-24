extends Node3D
## Development only: pictures of the story.
##   tools/peek res://dev/story_peek.tscn -- --autopilot=none --port=43050 --dir=/abs --only=look,opening [--pt] [--short]
## Parts: look props, any page of Story.pages(), lobby (the book), chest bridge taunt, arena (scenes in a
## real mission, --world=haunted), fight (the duel). SIZE=... as always.

var _dir := "/tmp"
var _only: Array = []
var _world := "forest"

func _wants(what: String) -> bool: return what in _only

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func shot(what: String) -> void:
	if DisplayServer.get_name() == "headless":      # only to see that nothing breaks
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, what])

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): _only = Array(arg.get_slice("=", 1).split(","))
		if arg.begins_with("--world="): _world = arg.get_slice("=", 1)
		if arg == "--pt": TranslationServer.set_locale("pt_BR")
	await get_tree().process_frame
	get_tree().current_scene = null
	Story.forced = true
	Profile.data = Profile.fresh("tinker")
	Profile.data.level = 8
	Profile.account.scenes = ["opening", "snatchet"]
	if _wants("look"): await _look()
	if _wants("props"): await _props()
	for page in Story.pages():
		if _wants(page): await _film(page)
	if _wants("lobby"): await _lobby()
	for trick in ["chest", "bridge", "taunt"]:
		if _wants(trick): await _trick(trick)
	if _wants("arena"): await _arena()
	if _wants("fight"): await _fight()
	get_tree().quit()

# --- Things on a table ------------------------------------------------------------------------------------

var _stage: Node3D

func _table() -> Camera3D:
	_stage = Node3D.new()
	add_child(_stage)
	var realm := Realm.new()
	_stage.add_child(realm)
	realm.add_atmosphere(false)
	Toy.set_world_bend(false)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_.mesh = plane
	floor_.material_override = Toy.solid(Color("6fae7f"))
	_stage.add_child(floor_)
	var cam := Camera3D.new()
	_stage.add_child(cam)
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
		_stage.add_child(toy)
		toy.position.x = (i - 2) * 2.1
		toy.rotation.y = [0.0, 0.7, 1.57, 2.6, PI][i]
		toys.append(toy)
	await wait(0.8)
	await shot("look_turn")
	for i in 5:
		toys[i].rotation.y = 0.5
		toys[i].loop(["Running_A", "Walking_D_Skeletons", "Taunt", "Sit_Floor_Idle", "Cheer"][i])
	toys[0].get_meta("look").snip(9)
	await wait(1.2)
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
	_stage.free()

func _props() -> void:
	var cam := _table()
	cam.position = Vector3(0, 5.0, 17.0)
	cam.look_at(Vector3(0, 1.6, 0))
	var key := Node3D.new()
	_stage.add_child(key)
	key.position = Vector3(-7, 0.1, 0)
	StoryProps.whole_key(key)
	var x := -4.6
	for world in GameData.WORLDS + (["table"] if not "table" in GameData.WORLDS else []):
		StoryProps.globe(_stage, world, Vector3(x, 0, -3))
		StoryProps.piece_of(_stage, world, Vector3(x + 0.3, 1.2, 2.5))
		x += 2.2
	StoryProps.cup(_stage, StoryProps.RED).position = Vector3(-3.6, 0, 0.5)
	StoryProps.crank(_stage, Vector3(-1.2, 0, 0.8), 0.5)
	StoryProps.note(_stage, Vector3(1.2, 0, 0.8)).rotation.y = 0.0
	StoryProps.pedestal(_stage, Color("a24fd0")).position = Vector3(3.6, 0, 0.8)
	var phone := StoryProps.phone(_stage)
	phone.position = Vector3(6.2, 2.0, 1)
	phone.rotation.y = 0.4
	await wait(0.6)
	await shot("props")
	_stage.free()

# --- Films ------------------------------------------------------------------------------------------------

## Every shot of a page, once it has begun and once near its end.
func _film(page: String) -> void:
	var stage := Node3D.new()
	add_child(stage)
	var how := "short" if "--short" in OS.get_cmdline_user_args() else "full"
	StoryScenes.show_page(stage, page, [], how)
	await get_tree().process_frame
	await _shoot(page)
	await wait(0.5)
	stage.queue_free()
	await wait(0.2)

func _shoot(what: String) -> void:
	var film: Cinema = Cinema.running
	var shots := film._shots.size()
	var length := 0.0
	for one in film._shots: length += one.time
	print("%s: %d shots, %.1f s" % [what, shots, length])
	for i in shots:
		while is_instance_valid(film) and film._shot == i and film._time < film._shots[i].time * 0.45: await get_tree().process_frame
		await shot("%s_%d_a" % [what, i])
		while is_instance_valid(film) and film._shot == i and film._time < film._shots[i].time * 0.9: await get_tree().process_frame
		await shot("%s_%d_b" % [what, i])
		while is_instance_valid(film) and film._shot == i and not film._ending: await get_tree().process_frame

# --- In the game --------------------------------------------------------------------------------------------

func _lobby() -> void:
	Profile.account.scenes = ["opening", "snatchet", "before_forest", "after_forest", "before_haunted", "after_haunted", "before_frozen"]
	Net.host()
	while not (get_tree().current_scene and get_tree().current_scene.get("stage")): await get_tree().process_frame
	await wait(2.0)
	await shot("lobby")
	var lobby: Node = get_tree().current_scene
	lobby.popup(StoryBook.new(lobby))
	await wait(0.8)
	await shot("lobby_book")
	lobby._popup.close()
	Profile.account.scenes = Story.pages()
	lobby.popup(StoryBook.new(lobby))
	await wait(0.8)
	await shot("lobby_book_full")
	Net.leave()
	await wait(1.0)

func _mission(wish: Dictionary) -> Mission:
	Mission.wanted = wish
	Net.host()
	await wait(0.5)
	Net.start_mission(0, _world, "")
	while not (Net.world and Net.world.mission._running): await get_tree().process_frame
	await wait(2.5)
	Net.world.sheets[1].safe_until = 1e9
	return Net.world.mission

func _go(pos: Vector3) -> void:
	Net.world.local_player().global_position = pos + Vector3.UP * 0.1
	Net.world.camera.snap()

func _clear(m: Mission, until: Callable) -> void:
	while not until.call():
		for foe: Enemy in Net.world.enemies.values():
			if not foe.is_dead(): foe._host_die()
		await wait(0.1)

func _trick(which: String) -> void:
	var m := await _mission({"rival": which, "rival_at": 1, "lock": "chest"})
	_go(m.plan.islands[1].center)
	while m.state.fight != 1: await get_tree().process_frame
	await _clear(m, func(): return m.state.fight == -1)
	if which == "bridge":
		_go(m.plan.gates[m.rival._onward(1)].pos - LevelPlan.toward(m.plan.gates[m.rival._onward(1)].angle) * 4.0)
	await wait(2.5)
	await shot(which + "_1")
	await wait(0.8)
	await shot(which + "_2")
	if which == "chest" and m.rival.foe:
		_go(m.rival.foe.global_position + Vector3(2, 0, 1))
		await shot(which + "_3")
		m.rival.foe._left = 0.0
		await wait(1.5)
		_go(m.plan.chests[m.state.rival.chest].pos + Vector3(1.5, 0, 2.5))
		await wait(0.5)
		await shot(which + "_note")
	if which == "bridge":
		await wait(1.5)
		await shot(which + "_3")
		_go(m.state.rival.crank + Vector3(1.4, 0, 0.6))
		await wait(1.8)
		await shot(which + "_4")
		await wait(3.0)
		await shot(which + "_5")
	Net.leave()
	await wait(1.0)

func _arena() -> void:
	var m := await _mission({"rival": "none"})
	m.state.next = m.plan.arena
	m.state.closed = []
	_go(m._goal(m.plan.arena))
	while not Cinema.is_on(): await get_tree().process_frame
	await _shoot("arena_before_" + _world)
	while m.state.boss == -1: await get_tree().process_frame
	await wait(5.0)
	Net.world.enemies[m.state.boss]._host_die()
	await wait(2.0)
	while not Cinema.is_on() or not m.scenes.on.begins_with("after"): await get_tree().process_frame
	await _shoot("arena_after_" + _world)
	Net.leave()
	await wait(1.0)

func _fight() -> void:
	var m := await _mission({"rival": "duel"})
	m.state.next = LevelPlan.FIGHTS
	m.state.closed = []
	_go(m.plan.islands[LevelPlan.FIGHTS].center)
	while m.state.fight != LevelPlan.FIGHTS: await get_tree().process_frame
	await _clear(m, func(): return Cinema.is_on())
	await _shoot("duel_before")
	while m.state.rival.duel == -1: await get_tree().process_frame
	var foe: Enemy = m.rival.foe
	for i in 8:
		await wait(0.6)
		await shot("fight_%d" % i)
	foe._safe = false
	foe.host_damage(9e9, Vector3.ZERO)
	for i in 6:
		await wait(0.55)
		await shot("cups_%d" % i)
	while not foe._choosing: await get_tree().process_frame
	await shot("cups_choose")
	foe.host_struck(foe._spots[foe._right], 0.5)
	await wait(0.9)
	await shot("cups_found")
	foe.host_damage(9e9, Vector3.ZERO)
	while foe._hidden: await get_tree().process_frame
	foe.host_damage(9e9, Vector3.ZERO)
	await wait(0.5)
	await shot("fight_over")
	while not Cinema.is_on(): await get_tree().process_frame
	await _shoot("duel_end")
	Net.leave()
	await wait(1.0)
