extends Node
## Development only: photographs ultimates, team combos and the Big Wind-Up among a few enemies. One sheet per
## move, with several moments on it.
##   tools/peek res://dev/ult_peek.tscn -- --autopilot=none --port=41000 --dir=/abs/dir
##     --only=guard,engineer_line,fire_whirl   --friend (seen by somebody else)   --alone (no friends: slow motion)
##     --together=guard,puppet,engineer         the shared move of these classes, with its call
##     --atonce=guard,tinker,puppet,engineer    four ultimates in the same second
##     --world=desert                        another ground
## Who is who: id 1 is the player at this PC. With --together those classes come first.
var cast := ["guard", "brawler", "tinker", "puppet", "engineer"]
const LOOKS := {"guard": ["knight", "knight", "short"], "brawler": ["barbarian", "none", "spiky"], "tinker": ["mage", "mage", "bob"], "puppet": ["rogue", "none", "long"], "engineer": ["rogue", "none", "bun"], "archer": ["rogue", "straw", "short"]}
## Game seconds after the start.
const MOMENTS := {"guard": [0.25, 0.7, 3.0, 7.85], "guard_parade": [0.3, 0.9, 1.9, 2.6], "guard_magnet": [0.35, 0.8, 1.0, 1.4], "brawler": [0.2, 0.5, 1.0, 2.6],
	"brawler_top": [0.4, 2.0, 5.7, 6.25], "brawler_punch": [0.4, 0.6, 0.8, 1.15], "tinker": [0.6, 1.4, 2.4, 3.55], "tinker_train": [0.3, 0.9, 1.4, 2.3],
	"tinker_coil": [0.25, 0.95, 5.0, 9.25], "puppet": [0.3, 1.0, 1.6, 8.0], "puppet_curtain": [0.2, 0.7, 1.0, 1.75], "puppet_strings": [0.3, 0.7, 2.5, 4.2],
	"engineer": [0.4, 1.9, 5.0, 8.3], "engineer_line": [0.35, 1.6, 4.0, 8.2], "engineer_crane": [0.45, 1.5, 2.15, 2.8]}
var dir := ""
var w: Node
var home := Vector3.ZERO
var _args := {}

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1) if "=" in arg else "yes"
	dir = _args.get("dir", "")
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data.wins = 3
	if _args.has("together"):
		var asked: Array = Array(_args.together.split(","))
		cast = asked + cast.filter(func(cls): return not cls in asked)
	Net.host()
	Net.players[1].loadout = loadout(cast[0])
	await wait(0.4)
	if not _args.has("alone"):
		for i in 4: _friend(i + 2, cast[i + 1])
	Net.start_mission(0, _args.get("world", "forest"))
	while Net.world == null: await get_tree().process_frame
	w = Net.world
	w.mission._running = false
	await wait(3.0)
	home = w.realm.plan.islands[0].center
	if _args.has("together"): await _together(_args.together.split(","))
	elif _args.has("atonce"): await _at_once(_args.atonce.split(","))
	else: await _one_by_one(_args.get("only", ",".join(MOMENTS.keys() + Combos.recipes().keys())).split(","))
	print("DONE")
	get_tree().quit()

func loadout(cls: String) -> Dictionary:
	var out: Dictionary = Net.players[1].loadout.duplicate(true)
	out["class"] = cls
	out.ult = cls
	var look: Array = LOOKS[cls]
	out.look = Loadout.default_look().merged({"top": look[0], "hat": look[1], "hair": look[2]}, true)
	out.equip.weapon.id = GameData.classes()[cls].weapons[0]
	return Loadout.clean(out)

## Somebody who stands around; nobody is behind this id, so nothing may be sent to it alone.
func _friend(id: int, cls: String) -> void:
	Net.players[id] = {"name": "Friend%d" % id, "slot": id - 1, "ready": true, "loadout": loadout(cls)}

## A player becomes another class.
func _become(id: int, cls: String) -> void:
	w.players[id].free()
	w.players.erase(id)
	w.sheets.erase(id)
	Net.players[id].loadout = loadout(cls)
	w._match_players()
	w.camera._intro = 0.0

func _place(id: int, pos: Vector3, yaw := GameCamera.YAW) -> void:
	w.sheets[id].pos = pos
	w.sheets[id].yaw = yaw
	w.sheets[id].safe_until = INF
	w.players[id].global_position = pos
	w.players[id]._interp = Interp.new()
	for i in 4: w.players[id]._interp.push(pos, yaw)
	w.players[id].visual.rotation.y = yaw

func _foes(many: int, far: float) -> void:
	for i in many:
		w.spawn_enemy(["minion", "rogue", "mage"][i % 3], home + Vector3(far + (i % 2) * 1.2, 0.1, 0).rotated(Vector3.UP, i * TAU / many + 0.3))
	await wait(1.0)
	for foe: Enemy in w.enemies.values():
		foe.max_hp = 9000.0
		foe.hp = 9000.0

func _ready_up(id: int, ult: String) -> void:
	w.sheets[id].ult_id = ult
	w.sheets[id].ult = 1.0
	w.sheets[id].ult_rest = 0.0

func _one_by_one(ids: Array) -> void:
	for id: String in ids:
		var combo := Combos.recipes().has(id)
		var cls := "guard" if combo else GameData.ult_class(id)
		var by := 2 if _args.has("friend") else 1
		_become(by, cls)
		for one in w.sheets: _place(one, home + Vector3.UP * 0.1 if one == by else home + LevelPlan.toward(one * TAU / 5) * 3.2)
		if _args.has("friend"): w.camera.target = w.players[by]
		await _foes(6, 4.4)
		var watch := _watch(id, MOMENTS.get(id, [0.1, 0.4, 0.8, 1.4]))
		if combo:
			var of: Array = Combos.recipes()[id].of
			w.combos._again.clear()
			w.combos.host_note(1, of[0], w.sheets[1].pos)
			w.combos.host_note(2, of[1], w.sheets[1].pos + Vector3(1, 0, 0))
		else:
			_ready_up(by, id)
			w.ults.host_use(by, w.sheets[by].pos, Vector3(5, 0, 1) if id in ["tinker", "tinker_coil"] else Vector3(5, 0, -3))
			if id == "brawler_top": _wander(by)
		await watch
		await wait(0.6)
		var lost := 0.0
		var held := 0
		for foe: Enemy in w.enemies.values():
			lost += 9000.0 - foe.hp
			held += int(foe.tied_until > 0.0 or foe.asleep_until > 0.0)
		print("%s lost=%d held=%d shield=%d march=%s" % [id, lost, held, w.sheets[by].shield, w.sheets[by].perk.has("march")])
		_clean()
		await wait(0.3)

## Nobody may fall off the island: whoever dies drops loot, and there is no one behind a friend's id to take it.
func _physics_process(_delta: float) -> void:
	if w:
		for foe: Enemy in w.enemies.values():
			if foe.global_position.y < -0.6:
				foe.global_position = home + (foe.global_position - home).limit_length(5.0) * Vector3(1, 0, 1) + Vector3.UP * 0.2

func _wander(id: int) -> void:
	for i in 60:
		if is_instance_valid(w.players[id]): _place(id, home + LevelPlan.toward(i * 0.12) * 2.0)
		await wait(0.1)

func _clean() -> void:
	for foe in w.enemies.values(): w._remove_enemy(foe.id)
	w.ults._forts.clear()
	w.combos._moves.clear()
	for id in w.sheets:
		w.sheets[id].shield = 0.0
		w.sheets[id].perk = {}

func _at_once(ids: Array) -> void:
	for id in w.sheets: _place(id, home + LevelPlan.toward(id * TAU / 5) * 2.6)
	await _foes(10, 5.5)
	var watch := _watch("atonce", [0.35, 0.8, 1.2, 1.8, 2.4, 3.0])
	for i in ids.size():
		var by: int = cast.find(GameData.ult_class(ids[i])) + 1
		_ready_up(by, ids[i])
		w.ults.host_use(by, w.sheets[by].pos, LevelPlan.toward(by * TAU / 5) * 5.0)
		await wait(0.12)
	await watch

func _together(classes: Array) -> void:
	for id in w.sheets: _place(id, home + LevelPlan.toward(id * TAU / 5 + 0.4) * 2.0)
	await _foes(10, 5.5)
	for cls: String in classes: _ready_up(cast.find(cls) + 1, cls)
	if classes.size() == 2: _ready_up(5, cast[4])      # one who doesn't join
	await wait(0.6)
	await _snap("together_offer")
	w.finisher.host_press(classes.size())
	await wait(0.5)
	await _snap("together_call")
	for cls: String in classes: w.finisher.host_press(cast.find(cls) + 1)
	while not w.finisher.call_now.is_empty(): await get_tree().process_frame
	var slam := FinisherFx.slam_time(classes.size())
	await _watch("together_" + "_".join(classes), [0.5, FinisherFx.RISE + 0.25, slam - 1.0, slam - 0.25, slam + 0.08, slam + 1.05])

# --- Pictures ----------------------------------------------------------------------------------

func _watch(name_: String, moments: Array) -> Signal:
	var done := Node.new()
	add_child(done)
	_film(name_, moments, done)
	return done.tree_exited

func _film(name_: String, moments: Array, done: Node) -> void:
	var at := 0.0
	var sheet: Image = null
	for i in moments.size():
		await wait(moments[i] - at)
		at = moments[i]
		if dir != "" and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var one := get_viewport().get_texture().get_image()
			one.convert(Image.FORMAT_RGB8)
			one.resize(one.get_width() * 3 / 4, one.get_height() * 3 / 4, Image.INTERPOLATE_LANCZOS)
			if sheet == null:
				sheet = Image.create(one.get_width() * 2, one.get_height() * ceili(moments.size() / 2.0), false, Image.FORMAT_RGB8)
			sheet.blit_rect(one, Rect2i(Vector2i.ZERO, one.get_size()), Vector2i(i % 2 * one.get_width(), i / 2 * one.get_height()))
	if sheet:
		sheet.save_png(dir.path_join("ult_%s%s.png" % [name_, "_friend" if _args.has("friend") else ""]))
	done.queue_free()

func _snap(name_: String) -> void:
	if dir != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("ult_%s.png" % name_))

## In the game's own time, so slow motion doesn't shift the moments.
func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
