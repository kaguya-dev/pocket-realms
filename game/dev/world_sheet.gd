extends Node
## Development only: whole figures of one world, with room around them, without HUD and pointer. For the sheets in build/look07.
##   SIZE=1200x900 tools/far tools/peek res://dev/world_sheet.tscn -- --autopilot=none --port=N --world=haunted --dir=/abs/dir --what=foes,bosses,fight,marks,game [--only=h_bear,clock] [--side=old]
## foes, bosses: from near. fight: a boss as the game's camera sees it, in front of a player. marks: landmarks. game: everybody small at once.

var _args := {"world": "forest", "dir": "", "what": "foes,bosses,fight,marks,game", "only": "", "turn": "0.35", "side": "new", "at": "", "pose": "Idle_Combat"}
var world: Node
var home := Vector3.ZERO
var me: Player
var cam := Camera3D.new()

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg: _args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	LookParts.crafted = _args.side != "old"
	Net.host()
	await wait(1.0)
	Net.players[1].loadout = Loadout.clean({"class": "guard", "look": Loadout.default_look().merged({"pet": "none"}, true).merged({"hair": "bob", "hair_color": "auburn", "top": "knight", "legs": "knight"}, true), "equip": {"weapon": {"id": "tin_sword", "rarity": 1, "level": 1, "affixes": [], "uid": ""}}})
	seed(11)
	Net.start_mission(1, _args.world)
	while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
	world = Net.world
	await wait(4.0)
	world.mission._running = false
	world.mission.set_physics_process(false)
	for foe: Enemy in world.enemies.values(): foe.gone = true
	for sheet: Dictionary in world.sheets.values(): sheet.safe_until = 1e12
	world.hud.visible = false
	me = world.local_player()
	me.set_physics_process(false)
	me.rotation.y = GameCamera.YAW + PI
	add_child(cam)
	cam.fov = 18.0
	var plan: Dictionary = world.realm.plan.world
	var bosses: Array = [plan.boss] + GameData.enemies().keys().filter(func(k): return GameData.enemies()[k].get("of", "") == plan.boss)
	for what: String in str(_args.what).split(","):
		home = world.realm.plan.islands[1].center if what in ["marks"] else world.realm.plan.boss_spot
		if what == "foes": await _near(plan.kinds.values().filter(func(k): return k != "") if plan.kinds is Dictionary else plan.kinds)
		elif what == "bosses": await _near(bosses)
		elif what == "fight": await _fight(bosses)
		elif what == "marks": await _marks()
		elif what == "game": await _game(plan.kinds.values() if plan.kinds is Dictionary else plan.kinds)
	print("PICTURES done")
	get_tree().quit()

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func wants(name: String) -> bool: return _args.only == "" or name in str(_args.only).split(",")

func shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_args.dir, _args.world, file], 0.93)
	print("PICTURE ", file)

func _go(at: Vector3) -> void:
	me.global_position = at
	world.camera.snap()

## Every corner of what is seen of a toy. The box around a body with bones is that of its rest pose, so there the bones count.
static func corners(toy: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mesh: GeometryInstance3D in toy.find_children("*", "GeometryInstance3D", true, false):
		if not mesh.is_visible_in_tree(): continue
		var bones := mesh.get_node_or_null((mesh as MeshInstance3D).skeleton) as Skeleton3D if mesh is MeshInstance3D and (mesh as MeshInstance3D).skin else null
		if bones:
			var pad := 0.2 * bones.global_basis.get_scale().x
			for i in bones.get_bone_count():
				if "handslot" in bones.get_bone_name(i) or "ik" in bones.get_bone_name(i).to_lower() or "control" in bones.get_bone_name(i): continue
				var at := bones.global_transform * bones.get_bone_global_pose(i).origin
				for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.FORWARD, Vector3.BACK]: out.append(at + way * pad)
			var tall := (mesh as MeshInstance3D).get_aabb()          # big heads and hats reach far past their bones
			for x: float in [0.32, 0.68]: out.append_array([mesh.global_transform * (tall.position + tall.size * Vector3(x, 1.0, 0.5)), mesh.global_transform * (tall.position + tall.size * Vector3(x, 0.0, 0.5))])
		else:
			var box := mesh.get_aabb()
			if box.size.length() > 30.0: continue
			for i in 8: out.append(mesh.global_transform * box.get_endpoint(i))
	return out

## Puts the camera where all of it fits with a margin.
func frame(points: PackedVector3Array, pitch: float, room := 1.1) -> void:
	cam.basis = Basis.from_euler(Vector3(deg_to_rad(pitch), GameCamera.YAW, 0))
	var inv := cam.basis.inverse()
	var box := AABB(inv * points[0], Vector3.ZERO)
	for p in points: box = box.expand(inv * p)
	var view := get_viewport().get_visible_rect().size
	var half := maxf(box.size.y, box.size.x * view.y / view.x) / 2.0 * room
	cam.position = cam.basis * (box.get_center() + Vector3.BACK * (half / tan(deg_to_rad(9.0)) + box.size.z / 2.0))
	cam.make_current()
	RenderingServer.global_shader_parameter_set("bend_center", home)

## A marionette's cross and strings hang on the boss itself, which is not as big as its toy. So here they get a holder.
var _holder: Node3D
func make(kind: String) -> CharacterVisual:
	var toy := FoeModel.make(kind, self)
	var look: Object = toy.get_meta("look") if toy.has_meta("look") else null
	if look is HauntedCountLook:
		_holder = Node3D.new()
		toy.top_level = false
		add_child(_holder)
		look.bar.reparent(_holder, false)
		for s in look._strings: s[0].reparent(_holder, false)
	if look is DesertSnakeLook: look.move(1.4, 0.0, 0.016, false)      # its beads lie in a heap until it moves
	return toy

func string_up(toy: CharacterVisual) -> void:
	if _holder:
		_holder.global_position = toy.global_position
		toy.get_meta("look").pull(Vector3.ZERO, 0.05, 0.0)

func drop(toy: Node) -> void:
	toy.queue_free()
	if _holder: _holder.queue_free()
	_holder = null

func _near(kinds: Array) -> void:
	_go(home + Vector3(0, 0.1, 0))
	me.visible = false
	for kind: String in kinds:
		if not wants(kind): continue
		var toy := make(kind)
		toy.global_position = home + Vector3(0, 0.02, 0)
		toy.rotation.y = GameCamera.YAW + float(_args.turn)
		if toy.anim and toy.anim.has_animation(_args.pose): toy.loop(_args.pose)
		await wait(1.1)
		string_up(toy)
		var seen := corners(toy)
		if _holder: seen.append_array(corners(_holder))
		frame(seen, -14.0)
		await wait(0.25)
		await shot(kind)
		drop(toy)
	me.visible = true
	world.camera.make_current()

## As in a fight: the real enemy with its own script, at arm's length up the screen, looking at you.
func _fight(kinds: Array) -> void:
	for kind: String in kinds:
		if not wants(kind): continue
		var toy := make(kind)
		var up := Vector3(0, 0, -1).rotated(Vector3.UP, GameCamera.YAW)
		toy.global_position = home
		toy.rotation.y = GameCamera.YAW + 0.12
		_go(home - up * 4.2 + Vector3(0.0, 0.05, 0))
		world.camera.watch_boss(toy, 5.6, 6.0)
		world.camera.make_current()
		await wait(3.0)
		string_up(toy)
		await shot("fight_" + kind)
		world.camera.forget_boss()
		drop(toy)

func _game(kinds: Array) -> void:
	_go(home + Vector3(0, 0.05, 0))
	var made := []
	for i in kinds.size():
		var toy := FoeModel.make(kinds[i % kinds.size()], self)
		toy.global_position = home + Vector3(((i % kinds.size()) - (kinds.size() - 1) / 2.0) * 2.7, 0, -3.4 if i < kinds.size() else 3.0).rotated(Vector3.UP, GameCamera.YAW)
		toy.rotation.y = GameCamera.YAW + 0.3 * (1 if i % 2 else -1)
		made.append(toy)
	world.camera.make_current()
	await wait(1.2)
	await shot("game")
	for toy: Node in made: toy.queue_free()

## Each landmark on the same spot through the game's camera, the player beside it, so that tall ones stay whole.
func _marks() -> void:
	var realm: Realm = world.realm
	var dresser = LevelDressing.of(realm.plan.world).new(realm, 1)
	world.camera.make_current()
	world.camera.pull_back = 5.0      # tall ones whole
	for mark: String in realm.plan.world.landmarks:
		if not wants(mark): continue
		var before := realm.get_child_count()
		dresser.call("_mark_" + mark, home)
		_go(home + Vector3(3.4, 0.1, 2.0).rotated(Vector3.UP, GameCamera.YAW))
		await wait(0.8)
		await shot("mark_" + mark)
		for i in range(before, realm.get_child_count()):
			if realm.get_child(i) is Node3D: realm.get_child(i).hide()
	world.camera.pull_back = 0.0
