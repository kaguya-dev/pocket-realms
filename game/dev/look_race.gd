extends Node
## Development only: the old and the new look in the same mission, on the same spot. Photographs and a fair race.
##   Pictures: LIMIT=120 tools/peek res://dev/look_race.tscn -- --autopilot=none --port=N --dir=/abs --shots=game,near,row [--rendering-method mobile before the --]
##   Race:     SIZE=1920x1080 LIMIT=200 tools/peek res://dev/look_race.tscn -- --autopilot=none --port=N --race=old,new,new,old,old,new
## The race: six toys that run and twenty enemies that fight the air, the same seed, the same camera. Only the toys change clothes in
## between. Scenery is built with the mission, so to compare that, run it twice: --race=old,empty and --race=new,empty, with
## --at=windmill (a landmark) to stand there. `empty` hides toys and enemies. --foes=1 dresses the enemies too. Give it a queue of its own; `--race=old` or `--race=new` alone, in two runs, compares memory and loading.

const SECONDS := 6.0
## A cast that uses much of what there is. The first is the doll itself.
const CAST := [{"look": {"hair": "bob", "hair_color": "auburn", "skin": "peach", "neck": "scarf"}, "weapon": "tin_sword"},
	{"look": {"hair": "short", "hat": "mage", "top": "mage", "legs": "mage", "cape": "mage", "beard": "full", "eyes": "sleepy"}, "weapon": "crayon_staff"},
	{"look": {"hair": "long", "top": "rogue", "legs": "rogue", "hair_color": "blond", "mood": "happy", "back": "quiver", "eyes": "round"}, "weapon": "hanger_bow"},
	{"look": {"hair": "curly", "hat": "barbarian", "top": "barbarian", "legs": "barbarian", "skin": "cocoa", "shape": "chunky", "eyes": "sharp"}, "weapon": "toy_hatchet"},
	{"look": {"hair": "pigtails", "hat": "none", "face": "round_glasses", "eyes": "sparkle", "hair_color": "pink", "top_color": "teal", "horns": "bunny"}, "weapon": "letter_openers", "armor": ["button_mail", 1]},
	{"look": {"hair": "spiky", "hat": "crown", "back": "backpack", "eyes": "button", "mood": "cheeky", "hair_color": "teal", "neck": "bell"}, "weapon": "ruler_greatsword", "armor": ["acorn_plate", 3]}]

## The sizes that are hardest to dress: wide and big-headed, thin and small-headed, with things that lie against each other.
const BODIES := [{"look": {"shape": "chunky", "head_size": "big", "height": "short", "hair": "long", "hat": "straw", "back": "backpack", "neck": "scarf"}, "weapon": "tin_sword", "armor": ["acorn_plate", 3]},
	{"look": {"shape": "chunky", "head_size": "big", "hair": "curly", "back": "backpack", "cape": "knight", "neck": "ruff"}, "weapon": "tin_sword", "armor": ["patchwork_robe", 3]},
	{"look": {"shape": "chunky", "head_size": "big", "hair": "bob", "hat": "knight", "back": "quiver", "neck": "medal"}, "weapon": "tin_sword"},
	{"look": {"shape": "slim", "head_size": "small", "height": "tall", "hair": "ponytail", "hat": "top_hat", "back": "snail", "neck": "cards", "top": "rogue", "legs": "rogue"}, "weapon": "tin_sword", "armor": ["button_mail", 3]},
	{"look": {"shape": "slim", "head_size": "big", "height": "tall", "hair": "pigtails", "back": "wings", "neck": "float", "top": "mage", "legs": "mage"}, "weapon": "tin_sword"},
	{"look": {"shape": "chunky", "head_size": "small", "hair": "spiky", "beard": "long", "back": "jetpack", "top": "barbarian", "legs": "barbarian"}, "weapon": "tin_sword", "armor": ["ribbon_cloak", 3]}]

var _args := {"sides": "old,new", "cast": "all", "things": "", "at": "", "foes": "", "dir": "", "shots": "game,near,row", "race": "", "world": "forest", "yaw": "0"}
var _rows: Array[Dictionary] = []
var _on := false
var _before := 0
var _me: Player

func _ready() -> void:
	process_priority = 1000
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg: _args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	var race: PackedStringArray = str(_args.race).split(",", false)
	var sides := race if race else PackedStringArray(str(_args.sides).split(","))
	if _args.has("whole_shadows"): CraftThings.simple = false          # as they were, to compare
	_wear(sides[0])
	await _start()
	if _args.has("tally"):
		_tally()
	elif race:
		await _race(race)
	else:
		for shot: String in str(_args.shots).split(","):
			if shot == "alvo":
				await _target()
				continue
			for side in sides:
				await _photograph(shot, side)
	get_tree().quit()

func _item(id: String, rarity := 1) -> Dictionary: return {"id": id, "rarity": rarity, "level": 1, "affixes": [], "uid": ""}

func _loadout(i: int) -> Dictionary:
	var who: Dictionary = (BODIES if _args.cast == "bodies" else CAST)[i]
	var raw := {"class": "guard", "look": Loadout.default_look().merged({"pet": "none"}, true).merged(who.look, true), "equip": {"weapon": _item(who.weapon)}}
	if who.has("armor"): raw.equip.armor = _item(who.armor[0], who.armor[1])
	return Loadout.clean(raw)

func _start() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Net.host()
	await _wait(1.5)
	Net.players[1].loadout = _loadout(0)
	for i in range(1, CAST.size()):
		Net.players[9000 + i] = {"name": " ", "slot": i, "ready": true, "loadout": _loadout(i)}
	seed(11)
	var began := Time.get_ticks_msec()
	Net.start_mission(1, _args.world)
	while Net.world == null or Net.world.local_player() == null: await get_tree().process_frame
	print("LOADED in %d ms, start of the program to here %d ms" % [Time.get_ticks_msec() - began, Time.get_ticks_msec()])
	var world := Net.world
	await _wait(4.0)
	if _args.has("live"):
		for sheet: Dictionary in world.sheets.values(): sheet.safe_until = 1e12
	var status := FileAccess.open("/proc/self/status", FileAccess.READ)
	while status and not status.eof_reached():
		var line := status.get_line()
		if line.begins_with("VmRSS") or line.begins_with("VmHWM") or line.begins_with("RssAnon"): print("RSS ", line)
	print("RSS own count %.1f MB, video %.1f" % [OS.get_static_memory_usage() / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	_me = world.local_player()
	if _args.has("live"): return            # --live=1: a real mission, its enemies walk and fight; nobody can be hurt
	world.mission._running = false
	world.mission.set_physics_process(false)
	for foe: Enemy in world.enemies.values(): foe.gone = true
	for sheet: Dictionary in world.sheets.values(): sheet.safe_until = 1e12
	for island: Dictionary in world.realm.islands:
		if _args.at != "" and island.landmark == _args.at:
			_me.global_position = island.center + Vector3(0, 0.1, 0) - (island.mark as Vector3).normalized() * 1.5
			world.camera.snap()
			print("AT %s, island of radius %.0f" % [_args.at, island.radius])
	var ids: Array = world.players.keys()
	if ids.size() != CAST.size():      # numbers that belong to bots would be thrown out, and the race would measure less than it says
		print("RACE INVALID: %d toys instead of %d" % [ids.size(), CAST.size()])
		get_tree().quit(1)
	for i in ids.size():
		var toy: Player = world.players[ids[i]]
		toy.set_physics_process(false)
		if toy != _me:
			toy.global_position = _me.global_position + Vector3(((i + 1) / 2) * 1.6 * (1 if i % 2 else -1), 0, 0.0).rotated(Vector3.UP, GameCamera.YAW)
			world.sheets[ids[i]].pos = toy.global_position

func _enemies(many: int) -> void:
	var world := Net.world
	var kinds: Dictionary = world.realm.plan.world.kinds
	for i in many:
		var foe: Enemy = world.spawn_enemy(kinds.values()[i % kinds.size()], _me.global_position + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / many) * (4.6 + 1.6 * (i % 3)))
		foe.max_hp = 1e7
		foe.hp = 1e7
		foe.set_physics_process(_args.has("live"))
	await _wait(1.5)
	for foe: Enemy in world.enemies.values():
		if foe.max_hp > 1e6: foe.visual.loop("Walking_D_Skeletons" if foe.visual.anim.has_animation("Walking_D_Skeletons") else foe.visual._loop)

func _wear(side: String) -> void:
	LookParts.crafted = side != "old"

## Everybody changes clothes on the spot.
func _dress(side: String) -> void:
	_wear(side)
	for id: int in Net.world.players:
		var toy: Player = Net.world.players[id]
		var fresh := CharacterVisual.new()
		toy.add_child(fresh)
		fresh.setup_hero(Net.players[id].loadout)
		fresh.transform = toy.visual.transform
		toy.visual.free()
		toy.visual = fresh
		fresh.life._base = PackedFloat32Array(LookLife.FACES[Net.players[id].loadout.look.mood])
	if _args.foes:
		for foe: Enemy in Net.world.enemies.values(): _costume(foe)
	await _wait(0.2)

# --- Pictures ------------------------------------------------------------------------------

## What to see: how the toys stand, how high the camera looks and how much of the height it shows, in metres.
const SHOTS := {"game": ["Idle", 0.0, 0.0], "run": ["Running_A", 0.0, 0.0], "near": ["Idle", 1.25, 2.9], "back": ["Idle", 1.25, 2.9], "face": ["Idle", 1.6, 1.3], "chop": ["1H_Melee_Attack_Chop", 1.25, 2.9], "row": ["Idle", 1.35, 5.3], "things": ["Idle", 0.7, 6.4], "row_back": ["Idle", 1.25, 5.0], "fight": ["Running_A", 0.0, 0.0], "foes": ["Idle", 1.0, 11.0], "mill": ["Idle", 2.6, 10.0],
	"small": ["Idle", 1.0, 8.6], "small_back": ["Idle", 1.0, 8.6], "bosses": ["Idle", 2.6, 12.4], "bosses_back": ["Idle", 2.6, 12.4],
	"pirate": ["Idle", 2.8, 12.0], "pirate_back": ["Idle", 2.8, 12.0], "flying": ["Idle", 3.4, 13.0], "sky": ["Idle", -16.0, 60.0], "ink": ["Idle", 0.0, 0.0], "ink_near": ["Idle", 1.0, 5.4], "ink_things": ["Idle", 0.7, 5.4], "lamps_0": ["Idle", 3.4, 21.0], "lamps_1": ["Idle", 3.4, 21.0], "lamps_2": ["Idle", 3.4, 21.0], "lamps_hot": ["Idle", 3.4, 21.0]}
const SMALL := ["piggy", "mimic", "snatchet", "pop", "patch", "minion", "rogue", "mage", "warrior"]
const BOSSES := ["boss", "b_drum", "b_pirate", "b_chef"]
const NEON := ["f_boss", "f_claw", "f_toast", "f_juke"]
## What the pirate does with his anchor, and how far into it, 0..1.
const SWINGS := [["2H_Melee_Idle", 0.3], ["2H_Melee_Attack_Chop", 0.38], ["2H_Melee_Attack_Chop", 0.49], ["2H_Melee_Attack_Spin", 0.3], ["2H_Melee_Attack_Spinning", 0.5]]

## Today's enemies, or handmade ones on the same skeleton, and some scenery, all with the one shared material.
func _things(side: String) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = _me.global_position
	var x := -3.0
	for kind: String in ["minion", "rogue", "mage", "warrior"]:
		var foe := FoeModel.make(kind, root)
		foe.position = Vector3(x, 0, 2.6).rotated(Vector3.UP, GameCamera.YAW)
		foe.rotation.y = GameCamera.YAW + 0.3
		x += 2.0
	# What lies on the ground: chests, crates and everything that drops.
	x = -4.2
	for i in 5:
		var info := {"pos": Vector3(x, 0, 0.4).rotated(Vector3.UP, GameCamera.YAW), "yaw": GameCamera.YAW + 0.3, "grand": i == 1, "look": i - 2}
		root.add_child(LevelChest.new(info, {"plain": "e0813f", "grand": "7a5ad6", "trim": "ffc53d"}) if i < 2 else LevelCrate.new(info))
		x += 1.9
	if "ink" in str(_args.shots):          # one that is big, beside the dolls
		root.position += Vector3(0, 0, 1.6).rotated(Vector3.UP, GameCamera.YAW)
		var big := FoeModel.make("b_pirate", root)
		big.position = Vector3(-5.4, 0, -4.4).rotated(Vector3.UP, GameCamera.YAW)
		big.rotation.y = GameCamera.YAW + 0.4
	x = -3.4
	for drop: Array in [["gold", "", 0], ["gem", "", 0], ["item", "", 0], ["item", "", 1], ["item", "", 2], ["item", "", 3], ["use", "oil_can", 0], ["use", "firecracker", 0], ["use", "candy", 0], ["use", "spare_key", 0]]:
		var lies := Pickup._handmade(drop[0], drop[1], drop[2]) if LookParts.crafted else Pickup._plain(drop[0], drop[1], drop[2])
		lies.position += Vector3(x, 0.4, 4.6).rotated(Vector3.UP, GameCamera.YAW)
		root.add_child(lies)
		x += 0.75
	if LookParts.crafted:
		x = -3.6
		for thing: String in str(_args.things).split(",", false):
			var node := CraftThings.node(thing, 0.0, Color("ff7fa6"))
			node.position = Vector3(x, 0, -2.2).rotated(Vector3.UP, GameCamera.YAW)
			node.rotation.y = GameCamera.YAW
			root.add_child(node)
			x += 1.8
	return root

## Enemies change clothes by being made again, as the game makes them.
func _costume(foe: Enemy) -> void:
	var fresh := CharacterVisual.new()
	foe.add_child(fresh)
	fresh.setup(foe.data.scene, [], Color(foe.look.key))
	fresh.scale = Vector3.ONE * float(foe.look.size)
	FoeLook.dress(fresh, foe.look, foe.kind)
	fresh.rotation = foe.visual.rotation
	fresh.loop("Walking_D_Skeletons" if fresh.anim.has_animation("Walking_D_Skeletons") else "Idle_Combat")
	foe.visual.free()
	foe.visual = fresh

## What flies and falls in Neon Skyworks, stopped in the middle of it.
func _flying() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = _me.global_position
	for i in 6:
		var thing: Node3D = BossClaw.new(200.0) if i == 0 else BossToast.new(0, 1.0, GameCamera.YAW + 0.5) if i == 1 else FutureBlock.new([0, 1, 2, 5][i - 2], 1.0, 0.0, false)
		root.add_child(thing)
		thing.position = Vector3([-7.5, -3.0, 1.0, 6.5, -4.5, 5.0][i], [0.0, 0.0, 0.0, 0.0, 4.6, 5.0][i], [1, 1, 2, 2, -4, -4][i]).rotated(Vector3.UP, GameCamera.YAW)
		if i == 0: continue
		thing.set_process(false)
		thing.set_physics_process(false)
		if i > 1: thing.rotation.y = GameCamera.YAW
		thing._body.visible = true
		thing._body.position.y = 0.0
	return root

## Every sculpted enemy in a row, in the middle of a step or a blow.
func _parade(shot: String) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = _me.global_position
	var pirate := "pirate" in shot
	var big := pirate or "bosses" in shot or "lamps" in shot
	var names: Array = SWINGS.map(func(_s): return "b_pirate") if pirate else NEON if "lamps" in shot else BOSSES if big else SMALL
	for node: Node3D in Net.world.find_children("*", "LevelCrate", true, false): node.visible = false      # they stand in front
	for i in names.size():
		var toy: CharacterVisual
		if names[i] in ["pop", "patch"]:
			toy = CharacterVisual.new()
			root.add_child(toy)
			toy.setup("res://assets/enemies/Skeleton_Minion.glb", [], Color("ffc53d"))
			toy.set_meta("look", HelperLook.new(toy, names[i]))
			if names[i] == "patch": toy.get_meta("look").sleep()
		else:
			toy = FoeModel.make(names[i], root)
		toy.position = Vector3((i - (names.size() - 1) / 2.0) * (8.6 if "lamps" in shot else 4.0 if big else 1.4), 0, 0.9 * (i % 2)).rotated(Vector3.UP, GameCamera.YAW)
		toy.rotation.y = GameCamera.YAW + (PI + 0.4 if "back" in shot else 0.25)
		if not pirate: toy.loop("Running_A" if i % 2 else "1H_Melee_Attack_Chop" if "back" in shot else "Idle_Combat")
		if pirate:
			toy.anim.play(SWINGS[i][0], 0.0, 0.0001)
			toy.anim.seek(toy.anim.get_animation(SWINGS[i][0]).length * SWINGS[i][1], true)
		if "lamps" in shot:
			var look: FutureToy = toy.get_meta("look")
			if shot == "lamps_hot": look.pose("hot", 9.0)
			else: look.set_phase(int(shot.right(1)))
			for k in 40: look.move(0.05, 0.0)
	return root

func _photograph(shot: String, side: String) -> void:
	seed(5)            # with --fixed-fps 60 before the --, two runs give nearly the same picture
	await _dress(side)
	var extra := _things(side) if shot == "things" or "ink" in shot else _flying() if shot == "flying" else _parade(shot) if ["small", "bosses", "pirate", "lamps"].any(func(n): return n in shot) else null
	for toy: Player in Net.world.players.values(): toy.visible = extra == null or "ink" in shot and not "things" in shot
	if shot in ["fight", "foes"] and Net.world.enemies.values().all(func(f): return f.max_hp < 1e6): await _enemies(20)
	if _args.foes: await _dress(side)
	_put_back()
	if _args.has("without"): _take_away(Array(str(_args.without).split("-")))
	Net.world.hud.visible = false
	Pointer.visible = false
	var how: Array = SHOTS[shot]
	for toy: Player in Net.world.players.values():
		toy.visual.rotation.y = 0.0
		toy.rotation.y = GameCamera.YAW + (PI * 0.88 if "back" in shot else 0.3)
		toy.visual.loop(how[0])
		toy.visual.waddle = 0.0
	var own := Camera3D.new()
	if how[2] > 0.0:
		add_child(own)
		own.fov = 18.0
		var middle := _me.global_position + Vector3.UP * float(how[1])
		var pitch := deg_to_rad(-12.0)
		own.basis = Basis.from_euler(Vector3(pitch, GameCamera.YAW, 0))
		if "row" in shot: middle += own.basis.x * 0.8          # there is one more toy on that side
		own.position = middle + own.basis.z * (float(how[2]) / 2.0 / tan(deg_to_rad(9.0)))
		own.make_current()
		RenderingServer.global_shader_parameter_set("bend_center", _me.global_position)
	for toy: Player in Net.world.players.values():
		toy.visual.life.interest = own if how[2] > 0.0 else Net.world.camera
		toy.visual.life.interest_left = 9.0
		toy.visual.life._next_blink = 9.0
		for child in toy.get_children(): if child is NameTag: child.visible = how[2] == 0.0
	await _wait(1.2)
	for toy: Player in Net.world.players.values():
		toy.visual.anim.seek(0.4, true)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_args.dir, shot, side])
	print("PICTURE %s %s" % [shot, side])
	Net.world.camera.make_current()
	own.queue_free()
	if extra: extra.queue_free()

## The doll in four outfits, from the same places as tools/craft/photo.py takes its photographs, to lay beside them.
const VIEWS := {"front": 0.0, "three": -34.0, "back": 150.0}

func _target() -> void:
	Net.world.hud.visible = false
	Pointer.visible = false
	LookParts.crafted = true
	var own := Camera3D.new()
	add_child(own)
	own.fov = rad_to_deg(2.0 * atan(2.7 / 2.0 / 9.0))
	own.make_current()
	for toy: Player in Net.world.players.values(): toy.visible = toy == _me
	for style: String in ["knight", "barbarian", "mage", "rogue"]:
		await _pose(own, {"hair": "bob", "hair_color": "auburn", "top": style, "legs": style, "cape": style}, style, ["front", "three", "back"], 1.17)
	own.fov = rad_to_deg(2.0 * atan(1.72 / 2.0 / 9.0))
	for eyes: Array in [["button", "curly", "ink", "chestnut", "happy"], ["dots", "bob", "auburn", "porcelain", "calm"], ["round", "long", "blond", "porcelain", "happy"], ["sharp", "spiky", "teal", "peach", "calm"], ["sleepy", "short", "brown", "honey", "calm"], ["sparkle", "ponytail", "pink", "porcelain", "calm"]]:
		await _pose(own, {"eyes": eyes[0], "hair": eyes[1], "hair_color": eyes[2], "skin": eyes[3], "mood": eyes[4], "neck": "scarf"}, "eyes_" + eyes[0], ["front", "three"], 1.56)
	await _pose(own, {"eyes": "button", "hair": "short", "hair_color": "blond", "skin": "cocoa", "mood": "calm"}, "eyes_darkest", ["front", "three"], 1.56)
	own.fov = rad_to_deg(2.0 * atan(2.9 / 2.0 / 9.0))
	for bow: String in ["rubber_bow", "hanger_bow"]:         # carried, running and drawn; a charm on the belt
		for how: String in ["Idle", "Running_A", "2H_Ranged_Aiming"]:
			await _pose(own, {"hair": "short", "top": "rogue", "legs": "rogue"}, "%s_%s" % [bow, how], ["front", "three"], 1.17, {"weapon": _item(bow), "charm": _item("lucky_coin", 2)}, how)
	print("PICTURE alvo")

## One look from a few sides, saved as alvo_NAME_VIEW.png.
func _pose(own: Camera3D, look: Dictionary, named: String, views: Array, high: float, equip := {}, pose := "Idle") -> void:
	var fresh := CharacterVisual.new()
	_me.add_child(fresh)
	fresh.setup_hero({"look": Loadout.default_look().merged(look, true), "equip": equip, "class": "guard"})
	_me.visual.free()
	_me.visual = fresh
	_me.rotation.y = 0.0
	fresh.rotation.y = 0.0
	RenderingServer.global_shader_parameter_set("bend_center", _me.global_position)
	for view: String in views:
		var yaw := deg_to_rad(VIEWS[view])
		var middle := _me.global_position + Vector3.UP * high
		own.global_position = middle + Vector3(sin(yaw) * cos(deg_to_rad(14)), sin(deg_to_rad(14)), cos(yaw) * cos(deg_to_rad(14))) * 9.0
		own.look_at(middle)
		fresh.life._next_blink = 9.0
		fresh.life._next_glance = 99.0
		fresh.life._glance = Vector2.ZERO
		fresh.life._target = null
		fresh.loop(pose)
		if pose == "2H_Ranged_Aiming": fresh.draw_bow(1.0)
		await _wait(0.5)
		fresh.anim.seek(0.4 if pose == "Idle" else 0.12, true)
		await RenderingServer.frame_post_draw
		var all := get_viewport().get_texture().get_image()
		var side := all.get_height()
		all.get_region(Rect2i((all.get_width() - side) / 2, 0, side, side)).save_png("%s/alvo_%s_%s.png" % [_args.dir, named, view])

## What the camera sees, by hand: --tally=1, works --headless. Triangles of the full meshes; shadows count again, once or twice.
func _tally() -> void:
	var sums := {}
	for thing: Node3D in Net.world.players.values() + Net.world.enemies.values(): thing.visible = false
	var planes: Array[Plane] = Net.world.camera.get_frustum()
	for node: GeometryInstance3D in Net.world.find_children("*", "GeometryInstance3D", true, false):
		if not node.is_visible_in_tree(): continue
		var multi: MultiMesh = node.multimesh if node is MultiMeshInstance3D else null
		var mesh: Mesh = multi.mesh if multi else (node.mesh if node is MeshInstance3D else null)
		if mesh == null: continue
		var box := node.global_transform * node.get_aabb()
		if planes.any(func(p: Plane): return p.is_point_over(box.get_support(-p.normal))): continue
		var many := 1 if multi == null else (multi.visible_instance_count if multi.visible_instance_count >= 0 else multi.instance_count)
		var one := 0
		for i in mesh.get_surface_count():
			var list: Array = mesh.surface_get_arrays(i)
			one += (list[Mesh.ARRAY_INDEX].size() if list[Mesh.ARRAY_INDEX] else list[Mesh.ARRAY_VERTEX].size()) / 3
		var paint: Material = node.material_override if node.material_override else (mesh.surface_get_material(0) if mesh.get_surface_count() else null)
		var name: String = "%s%s%s in %s" % [mesh.resource_name if mesh.resource_name else mesh.get_class(), " +ink" if paint and paint.next_pass else "", " no shadow" if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "", node.get_parent().get_script().get_global_name() if node.get_parent().get_script() else node.get_parent().get_class()]
		var row: Array = sums.get_or_add([name, one], [0, 0])
		row[0] += many
		row[1] += many * one * (2 if paint and paint.next_pass else 1)
	var order := sums.keys()
	order.sort_custom(func(a, b): return sums[a][1] > sums[b][1])
	var all := 0
	for key: Array in order: all += sums[key][1]
	for key: Array in order.slice(0, 32): print("TALLY %6d = %4d x %5d  %s" % [sums[key][1], sums[key][0], key[1], key[0]])
	print("TALLY %d in all" % all)
	if LookParts.crafted:
		for piece: String in CraftThings.all().piece_names():
			var m: Dictionary = CraftThings.all().piece(piece)
			if piece.begins_with("scene_") or piece.begins_with("prop_"): print("LIGHTER %s %d %d %d" % [piece, m.i.size() / 3, m.i1.size() / 3, m.i2.size() / 3])

# --- The race --------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if not _on: return
	Engine.max_fps = 0
	var now := Time.get_ticks_usec()
	var view := get_viewport().get_viewport_rid()
	var seen := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	var dark := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
	var draws := RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
	var shapes := RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	if _before:
		_rows.append({"frame": (now - _before) / 1000.0, "gpu": RenderingServer.viewport_get_measured_render_time_gpu(view),
			"cpu": RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(),
			"tris": RenderingServer.viewport_get_render_info(view, seen, shapes), "tris_shadow": RenderingServer.viewport_get_render_info(view, dark, shapes),
			"draws": RenderingServer.viewport_get_render_info(view, seen, draws), "draws_shadow": RenderingServer.viewport_get_render_info(view, dark, draws)})
	_before = now

func _race(laps: PackedStringArray) -> void:
	await _enemies(20)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if _args.has("preset"): Settings.set_value("preset", _args.preset)
	print("RACE on %s, %s, %s, %d toys, %d enemies" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method(), get_viewport().get_visible_rect().size, Net.world.players.size(), Net.world.living_enemies()])
	if _args.has("census"): _census()
	var total := {}
	for lap in laps:
		_put_back()
		var parts := lap.split("-")
		if lap != "empty": await _dress(parts[0])
		if parts.size() > 1: _take_away(parts.slice(1))
		for thing: Node3D in Net.world.players.values() + Net.world.enemies.values(): thing.visible = lap != "empty"
		for toy: Player in Net.world.players.values():
			toy.visual.loop("Running_A")
			toy.visual.waddle = 1.0
		await _wait(1.5)            # shaders, lighter meshes and memory settle
		_rows.clear()
		_before = 0
		_on = true
		await _wait(float(_args.get("seconds", SECONDS)))
		_on = false
		print("LAP %s  %s" % [lap, _told(_rows)])
		if not total.has(lap): total[lap] = []
		total[lap].append_array(_rows)
	for side: String in total:
		print("ALL %s  %s" % [side, _told(total[side])])
	if _args.dir:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/race.png" % _args.dir)

## What costs: --race=new,new-ink,new-weave-mirror,... A lap without some of it. #file hides everything painted with that shader,
## @Class everything below a node of that class; the words below cut a piece out of the handmade shaders.
const CUTS := {"weave": ["feel_stuff(c, n, VERTEX);", ""], "picture": ["show_picture(c);", ""], "mirror": ["if (finish.x > 0.5) c = mirror", "if (false) c = mirror"],
	"face": ["if (face == 1 &&", "if (false &&"], "one": ["for (int k = 0; k < 2; k++) {", "for (int k = 0; k < 1; k++) {"], "white": ["void fragment() {", "void fragment() { if (true) { ALBEDO = COLOR.rgb; return; }"],
	"same": ["void fragment", "void  fragment"], "backs": ["cull_disabled", "cull_back"]}
var _undo: Array[Callable] = []
var _cut_shaders := {}

func _put_back() -> void:
	_undo.reverse()
	for step in _undo: step.call()
	_undo.clear()

func _change(what: Object, key: String, to: Variant) -> void:
	var was: Variant = what.get(key)
	what.set(key, to)
	_undo.append(func(): if is_instance_valid(what): what.set(key, was))

func _paints(node: GeometryInstance3D) -> Array:
	if node.material_override: return [node.material_override]
	var mesh: Mesh = node.multimesh.mesh if node is MultiMeshInstance3D and node.multimesh else node.mesh if node is MeshInstance3D or node is CPUParticles3D else null
	if mesh == null: return []
	return range(mesh.get_surface_count()).map(func(i): return node.get_active_material(i) if node is MeshInstance3D else mesh.surface_get_material(i)).filter(func(m): return m != null)

func _whole(code: String) -> String:
	for part in RegEx.create_from_string("#include \"([^\"]+)\"").search_all(code):
		var path := part.get_string(1)
		code = code.replace(part.get_string(), _whole((load(path if path.begins_with("res:") else "res://shaders/" + path) as ShaderInclude).code))
	return code

func _take_away(what: Array) -> void:
	var root := get_tree().root
	var cuts := what.filter(func(w): return CUTS.has(w))
	for word: String in what:
		match word:
			"shadows":
				for sun: DirectionalLight3D in root.find_children("*", "DirectionalLight3D", true, false): _change(sun, "shadow_enabled", false)
			"msaa": _change(root, "msaa_3d", Viewport.MSAA_DISABLED)
			"fxaa": _change(root, "screen_space_aa", Viewport.SCREEN_SPACE_AA_DISABLED)
			"hud":
				_change(Net.world.hud, "visible", false)
			"post":
				for env: WorldEnvironment in root.find_children("*", "WorldEnvironment", true, false):
					for key in ["glow_enabled", "fog_enabled", "adjustment_enabled"]: _change(env.environment, key, false)
	var done := {}
	for node: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		for word: String in what:
			if word.begins_with("@"):
				var up: Node = node
				while up and not (up.get_script() and up.get_script().get_global_name() == word.substr(1)): up = up.get_parent()
				if up: _change(node, "visible", false)
			elif word.begins_with("#") and _paints(node).any(func(m): return m is ShaderMaterial and m.shader.resource_path.get_file().get_basename() == word.substr(1)): _change(node, "visible", false)
		for m: Material in _paints(node):
			if done.has(m): continue
			done[m] = true
			if "prio" in what:      # nearest first: toys, enemies, props, scenery, ground
				var up: Node = node
				while up and not (up.get_script() and up.get_script().get_global_name() in ["CharacterVisual", "LevelGround"]): up = up.get_parent()
				var rank := -40 if m is ShaderMaterial and m.shader == Toy.CRAFT_TOY else 0 if up and up is not CharacterVisual else -30 if up else -20 if m.next_pass else -10
				_change(m, "render_priority", rank)
				if m.next_pass: _change(m.next_pass, "render_priority", rank + 1)
			if "inkshade" in what and m.next_pass and m.next_pass.shader == Toy.CRAFT_INK:      # the line throws no shadow
				if not _cut_shaders.has("inkshade"):
					var fresh := Shader.new()
					fresh.code = _whole(Toy.CRAFT_INK.code).replace("if (CUSTOM1.w < 0.0)", "if (CUSTOM1.w < 0.0 || IN_SHADOW_PASS)")
					_cut_shaders["inkshade"] = fresh
				_change(m.next_pass, "shader", _cut_shaders["inkshade"])
			if "ink" in what and m.next_pass: _change(m, "next_pass", null)
			if cuts and m is ShaderMaterial and m.shader.resource_path.get_file() in ["craft.gdshader", "craft_toy.gdshader"]:
				var id := str(m.shader.resource_path, cuts)
				if not _cut_shaders.has(id):
					var fresh := Shader.new()
					var code := _whole(m.shader.code)
					for word: String in cuts: code = code.replace(CUTS[word][0], CUTS[word][1])
					fresh.code = code
					_cut_shaders[id] = fresh
				_change(m, "shader", _cut_shaders[id])

## Who draws what: shader and class, how many, how many triangles; for choosing what to take away.
func _census() -> void:
	var sums := {}
	for node: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not node.is_visible_in_tree(): continue
		var up: Node = node
		while up and not (up.get_script() and up.get_script().get_global_name()): up = up.get_parent()
		var mesh: Mesh = node.multimesh.mesh if node is MultiMeshInstance3D and node.multimesh else node.mesh if node is MeshInstance3D else null
		var tris := 0
		if mesh is ArrayMesh:
			for i in mesh.get_surface_count(): tris += (mesh.surface_get_array_index_len(i) if mesh.surface_get_array_index_len(i) else mesh.surface_get_array_len(i)) / 3
		var many: int = node.multimesh.instance_count if node is MultiMeshInstance3D and node.multimesh else 1
		var paint: Array = _paints(node)
		var row: Array = sums.get_or_add("%s @%s" % [paint[0].shader.resource_path.get_file() if paint and paint[0] is ShaderMaterial else "plain", up.get_script().get_global_name() if up else "?"], [0, 0, 0])
		row[0] += 1
		row[1] += many
		row[2] += many * tris
	var keys := sums.keys()
	keys.sort_custom(func(a, b): return sums[a][2] > sums[b][2])
	for key: String in keys: print("CENSUS %-50s nodes %d copies %d tris %d" % [key, sums[key][0], sums[key][1], sums[key][2]])

func _told(rows: Array) -> String:
	var list := func(key: String) -> Array:
		var out := rows.map(func(r): return r[key])
		out.sort()
		return out
	var frame: Array = list.call("frame")
	var gpu: Array = list.call("gpu")
	var cpu: Array = list.call("cpu")
	var mean := func(a: Array) -> float: return a.reduce(func(x, y): return x + y, 0.0) / a.size()
	return "%d frames  avg %.2f  p95 %.2f  worst %.2f ms | gpu avg %.2f p95 %.2f | drawing cpu %.2f | ktris %.1f +shadow %.1f | draws %d +shadow %d | video memory %.1f MB, textures %.1f, buffers %.1f" % [frame.size(), mean.call(frame),
		frame[int(frame.size() * 0.95)], frame[-1], mean.call(gpu), gpu[int(gpu.size() * 0.95)], mean.call(cpu), list.call("tris")[rows.size() / 2] / 1000.0, list.call("tris_shadow")[rows.size() / 2] / 1000.0,
		list.call("draws")[rows.size() / 2], list.call("draws_shadow")[rows.size() / 2], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0]

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
