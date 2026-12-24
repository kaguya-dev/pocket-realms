class_name StoryScenes
extends Node
## Shows the story. In a mission it is a part of Mission: the host decides that a scene plays, everybody
## films it on their own PC, and the host's end or skip ends it for all. Nobody can be hurt meanwhile.
##   mission.scenes.before(then)    the first time this world's main boss waits, else `then` comes at once
##   mission.scenes.after(then)     the same once it is beaten; then the results
## Outside of missions the static functions show one film on this PC alone: the opening, the cliffhanger,
## and any page of the story book.

const HOLD := 0.5              ## seconds a press must last: people still hammer the attack button
const SLOW := 30.0             ## nothing may wait longer than this for a film

var mission: Mission
var world: Node
var on := ""                   ## the page that is playing, for everybody

var _then := Callable()        ## host: what comes after the film
var _left := 0.0               ## host: patience
var _film: Cinema
var _others := {}              ## host: peer id -> pages that player has seen
var _told := false

func _ready() -> void: Net.mission_over.connect(_note_won)

# --- Host ------------------------------------------------------------------------------------------------

func before(then: Callable) -> void: host_play("before_" + Net.mission.world, then)

func after(then: Callable) -> void: host_play("after_" + Net.mission.world, then)

## Only in front of the boss the story knows, and only if somebody here hasn't seen it.
func _wanted(page: String) -> bool:
	if not Story.is_told() or Story.page(page).is_empty():
		return false
	if not page.begins_with("duel") and Net.mission.get("boss", "") != GameData.world(Net.mission.world).boss:
		return false
	return not Story.seen(page) or world.sheets.keys().any(func(id): return _others.has(id) and not page in _others[id])

func host_play(page: String, then: Callable) -> void:
	if not _wanted(page) or on != "":
		then.call()
		return
	if Story.mode() == "off":      # the book keeps it for later
		Net.world_event.rpc("mission_scene", ["skip", page])
		then.call()
		return
	_then = then
	_left = SLOW
	for id in world.sheets:      # nobody stands in the picture, or where somebody is about to land
		mission._pull_in(id)
	Net.world_event.rpc("mission_scene", ["play", page])

func _process(delta: float) -> void:
	if on != "" and Net.is_host():
		_left -= delta / Engine.time_scale
		if _left <= 0.0:
			_host_end()

func _host_end() -> void:
	if on == "" or not Net.is_host():
		return
	Net.world_event.rpc("mission_scene", ["end", on])
	var then := _then
	_then = Callable()
	if then.is_valid():
		then.call()

## What a guest has seen, told by the guest.
func host_heard(id: int, pages: Array) -> void:
	_others[id] = pages.filter(func(p): return p is String and p in Story.pages())

# --- Everyone ----------------------------------------------------------------------------------------------

## A guest's world is ready, and so is the host's.
func greet() -> void:
	if not _told and not Net.is_host():
		_told = true
		if Story.is_told():
			Net.story_seen.rpc_id(1, Story.pages().filter(Story.seen))

func on_event(d: Array) -> void:
	match d[0]:
		"play": _show(d[1])
		"skip": Profile.saw_scene(d[1])
		"end": _finish()

func _show(page: String) -> void:
	on = page
	Profile.saw_scene(page)
	if page.begins_with("after_"):      # what is left of him has had its film
		for foe: Enemy in world.enemies.values():
			foe.visible = false
	var me: Player = world.local_player()
	if Story.mode() == "off" or me == null:
		world.hud.toast(tr("The others are watching a scene. The boss waits."))
		return
	var spot: Vector3 = mission.plan.boss_spot if not page.begins_with("duel") else stage_of(mission.plan.islands[maxi(mission.state.fight, 0)])
	me.controls_enabled = false
	_turn_toy(me, spot)
	var film := StoryFilm.new(page, Net.mission.world, spot, _audience(), Story.pieces())
	world.add_child(film)
	_film = film.play(world, Story.mode())
	_film.hold = HOLD
	if Net.is_host():
		_film.skip_asked = _host_end
		_film.hint = "Hold to skip"
		_film.done.connect(func(cut):      # cut: the world is going away, or another film pushed in
			if not cut:
				_host_end())
	else:      # whose film is over first waits for the others
		_film.skip_asked = func(): pass
		_film.hint = "The host can skip this"

func _audience() -> Array: return world.players.values() + ([mission.helper] if is_instance_valid(mission.helper) else [])

## An open place on an island, as near its middle as trees and rocks allow.
static func stage_of(info: Dictionary) -> Vector3:
	for i in 60:
		var p := Vector3(0, 0, sqrt(i) * 0.62).rotated(Vector3.UP, i * 2.4)
		if LevelPlan.depth(info, p) > 4.5 and LevelPlan.is_clear(info, p, 1.6):
			return info.center + p
	return info.center

## Everybody looks at what is going on.
func _turn_toy(me: Player, spot: Vector3) -> void:
	me.velocity = Vector3.ZERO
	var to := spot - me.global_position
	me.visual.rotation.y = atan2(to.x, to.z)

func _finish() -> void:
	on = ""
	if is_instance_valid(_film) and not _film._ending:
		_film.finish(false)
	_give_back()

func _give_back() -> void:
	var me: Player = world.local_player()
	if me and not world.over and not world.hud.pause_menu.visible:
		me.controls_enabled = true

## Somebody who was away for the scene still owns the piece, and finds the scene in the book.
func _note_won(victory: bool) -> void:
	if victory and Story.is_told() and not Story.of(Net.mission.world).is_empty() and Net.mission.get("boss", "") == GameData.world(Net.mission.world).boss:
		Profile.saw_scene("before_" + Net.mission.world)
		Profile.saw_scene("after_" + Net.mission.world)

# --- On this PC alone ------------------------------------------------------------------------------------------

## A film over a menu or the lobby. `hide` vanishes meanwhile and comes back. `make` gets an empty place for
## its things, starts the film and returns it. False if the screen went away in the middle of it.
static func alone(on_what: Node, hide: Array, make: Callable) -> bool:
	var was := hide.map(func(node): return [node, node.visible, node.process_mode])
	for node in hide:
		node.visible = false
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var set_ := Node3D.new()
	on_what.add_child(set_)
	var film: Cinema = make.call(set_)
	film.waits = true
	await film.done
	if is_instance_valid(set_):
		set_.queue_free()
	for one in was:
		if is_instance_valid(one[0]):
			one[0].visible = one[1]
			one[0].process_mode = one[2]
	await Engine.get_main_loop().process_frame
	return is_instance_valid(on_what) and on_what.is_inside_tree()

## A page of the book.
static func show_page(on_what: Node, page: String, hide: Array, how := "full") -> void:
	var there := await alone(on_what, hide, func(set_: Node3D) -> Cinema:
		var film: Cinema
		if page in ["opening", "cliffhanger"]:
			var shop := StoryShop.new(page)
			set_.add_child(shop)
			film = shop.play(on_what, how)
		else:
			film = _on_island(on_what, set_, page, how)
		film.hold = HOLD      # also in the opening: a stray click would lose it for good
		return film)
	if there:
		Profile.saw_scene(page)

## The opening or the cliffhanger when its time has come. With scenes off it only goes into the book.
static func tell(on_what: Node, page: String, hide: Array) -> void:
	if Story.mode() == "off":
		Profile.saw_scene(page)
	else:
		await show_page(on_what, page, hide, Story.mode())

## Without an arena, on a round stage in front of the world of the snow globe, with your own toy watching.
static func _on_island(on_what: Node, set_: Node3D, page: String, how: String) -> Cinema:
	var world_id := page.get_slice("_", 1) if not page.begins_with("duel") else "forest"
	var sky := Realm.new()
	sky.world_id = world_id
	set_.add_child(sky)
	sky.add_atmosphere(false)
	var globe := WorldGlobe.new(1.0)      # behind the stage: some have a house in the middle
	set_.add_child(globe)
	globe.position = LevelPlan.toward(GameCamera.YAW) * -27.0 + Vector3.DOWN * 1.5
	StoryProps.stage(set_, world_id)
	globe.show_now(world_id)
	var toy := CharacterVisual.new()
	set_.add_child(toy)
	toy.setup_hero(Loadout.clean(Profile.loadout()))
	toy.loop("Idle")
	toy.position = Vector3(0.8, 0, 6.5).rotated(Vector3.UP, GameCamera.YAW)
	toy.rotation.y = GameCamera.YAW + PI
	var count: int = Story.key_worlds().find(world_id) + 1
	var film := StoryFilm.new(page, world_id, Vector3.ZERO, [toy], count)
	set_.add_child(film)
	var shown := film.play(on_what, how)
	for air: WorldEnvironment in sky.find_children("*", "WorldEnvironment", true, false):
		shown._camera.environment = air.environment      # the menu has one of its own
		air.queue_free()
	return shown
