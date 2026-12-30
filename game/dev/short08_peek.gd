extends "res://dev/trailer07_peek.gd"
## Development only: the shots of a trailer that stands upright (9:16), for short videos.
##   SIZE=1080x1920 LIMIT=400 tools/peek --fixed-fps 60 --disable-vsync res://dev/short08_peek.tscn -- --autopilot=none --port=N --world=forest --set=s --film=/abs/dir [--only=a,b]
## Everything is seen from higher up and further off than in the wide ones: upright, only the middle third is left.

const MANY := {
	"forest": ["minion", "minion", "rogue", "minion", "mage", "minion", "warrior"], "haunted": ["h_ghost", "h_ghost", "h_jack", "h_ghost", "h_jack", "h_witch"],
	"future": ["f_bot", "f_bot", "f_scoot", "f_bot", "f_drone", "f_bot"], "frozen": ["i_penguin", "i_dancer", "i_penguin", "i_snowman", "i_cracker"],
	"desert": ["d_crab", "d_crab", "d_snake", "d_crab", "d_cactus"], "table": ["t_pawn", "t_pawn", "t_card", "t_pawn", "t_glass", "t_cup"],
	"library": ["l_worm", "l_worm", "l_plane", "l_worm", "l_ink", "l_ribbon"], "circus": ["c_clown", "c_poodle", "c_clown", "c_mime", "c_popcorn", "c_clown"]}
const ARCHER := {"name": "Leo", "class": "archer", "abilities": ["leap", "whirl"], "gear": ["", "", "spare_spring"],
	"look": {"hair": "short", "hair_color": "blue", "hat": "straw", "top": "rogue", "top_color": "ocean", "legs": "rogue", "cape": "none", "mood": "happy", "eyes": "round"}}
## Which move, whose, in which world, and how long after the call the film starts.
const MOVES := {"forest": [["tinker", 3, 0.3], ["guard_parade", 1, 0.4]], "haunted": [["puppet", 4, 0.3]], "future": [["engineer_crane", 5, 0.5], ["tinker_coil", 3, 0.7]],
	"desert": [["brawler_punch", 2, 0.2]], "circus": [["archer_target", 6, 0.4], ["archer_pegs", 6, 0.3]], "table": [["guard_magnet", 1, 0.2]]}

## What bosses do to people, filmed from the first sign to the blow.
const DEEDS := {"forest": [["boss", "slam"], ["b_pirate", "anchor"], ["b_chef", "pancakes"]], "frozen": [["i_yeti", "thump"], ["i_yeti", "snowball"], ["i_mouse", "squeak"]], "haunted": [["h_count", "bats"], ["h_moth", "lamps"]],
	"future": [["f_boss", "punch"], ["f_claw", "claw"]], "desert": [["d_genie", "twisters"]], "table": [["t_dragon", "breath"], ["t_baron", "roll"]], "library": [["l_foldington", "unfold"]], "circus": [["c_twins", "leap"], ["c_lion", "roar"], ["c_cartola", "hats"]]}

func _boss_does(kind: String, move: String) -> void:
	var shot := "do_%s_%s" % [kind, move]
	if not wanted(shot): return
	clear()
	away()
	world.realm.plan.world.boss = kind
	var c := arena()
	var ahead := LevelPlan.toward(GameCamera.YAW)
	var side := ahead.cross(Vector3.UP)
	focus(c)
	for id in [1, 2, 3]: put(id, c + ahead * [4.6, 4.0, 4.2][id - 1] + side * [0.0, -2.0, 2.0][id - 1], UP)
	var boss: Enemy = world.spawn_enemy(kind, ground(c - ahead))
	boss._bar.layers = 0
	boss.set_physics_process(false)
	await wait(1.0)
	boss.visual.rotation.y = GameCamera.YAW
	boss.rotation.y = 0.0
	boss.set_physics_process(true)
	world.mission.state.boss = boss.id
	await wait(3.0)
	boss.phase = 1
	boss._drop_plan()
	boss._rest = 1e6
	boss.global_position = ground(c - ahead)
	boss._target = {}
	boss._choose_target()
	fight([1, 2, 3])
	await wait(0.2)
	_quiet = true
	boss.call("_do_" + move)
	await film(shot, 3.2, func(k: float, _t: float):
		show_tags(false)
		show_pets(false)
		return [around(c, 0.22 - k * 0.34, 0.24, 14.5 - k * 2.2) + shiver(), c + Vector3.UP * 2.5, 52.0, 0.03, 20.0])
	_quiet = false
	world.mission.state.boss = -1
	clear()
	world.camera.forget_boss()

func film(shot: String, seconds: float, path: Callable) -> void:
	cam.make_current()
	RenderingServer.render_loop_enabled = true
	var size := get_window().size
	var pipe := OS.execute_with_pipe("ffmpeg", ["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % [size.x, size.y], "-r", "60", "-i", "-",
		"-vf", "scale=%s:flags=lanczos" % ("1080:1920" if size.y > size.x else "1920:1080"), "-c:v", "libx264", "-threads", "3", "-preset", "ultrafast", "-qp", "12", "-g", "15", "-pix_fmt", "yuv420p", out.path_join(shot + ".mkv")])
	var tape: FileAccess = pipe.stdio
	var frames := roundi(seconds * 60.0)
	for i in frames:
		_aim(path.call(float(i) / frames, i / 60.0))
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		tape.store_buffer(picture.get_data())
	RenderingServer.render_loop_enabled = false
	tape.close()
	while OS.is_process_running(pipe.pid): OS.delay_msec(5)
	print("SHOT %s %d frames" % [shot, frames])

func _enter() -> void:
	await super()
	Net.players[6].name = ARCHER.name
	Net.players[6].loadout = loadout(ARCHER)
	Net.players[6].loadout.equip["weapon"] = {"id": GameData.classes().archer.weapons[0], "rarity": 3, "level": 8, "affixes": [], "uid": "x9"}
	Net.players[6].loadout = Loadout.clean(Net.players[6].loadout)
	world.players[6].free()
	world.players.erase(6)
	world.sheets.erase(6)
	world._match_players()
	await wait(0.5)
	world.players[6].is_local = false
	world.sheets[6].safe_until = INF
	show_tags(false)

func show_tags(on: bool) -> void:
	for tag in world.find_children("*", "Label3D", true, false): tag.visible = on

func show_pets(on: bool) -> void:
	for pet in world.find_children("*", "Pet", true, false): pet.visible = on

func _s() -> void:
	var f := fights()
	if where == "frozen": await _hook()
	await _portrait_of({"table": 1, "desert": 2, "future": 3, "haunted": 4, "circus": 5, "forest": 6}.get(where, 0))
	if where == "forest":
		await _choose_one()
		await _run_up()
		await _together()
		await _dance()
	await _fly(f[1])
	await _scrap(f[1])
	for one: Array in MOVES.get(where, []): await _move_shot(one[0], one[1], one[2])
	for boss in GameData.bosses(where): await _boss_up(boss)
	for one: Array in DEEDS.get(where, []): await _boss_does(one[0], one[1])

## A cheerful toy, close. A shadow falls over it. Then from behind it, low: what throws that shadow.
func _hook() -> void:
	if not (wanted("hook_a") or wanted("hook_b") or wanted("clash")): return
	clear()
	away()
	var c := arena()
	var ahead := LevelPlan.toward(GameCamera.YAW)
	var side := ahead.cross(Vector3.UP)
	focus(c)
	put(1, c + ahead * 4.0, GameCamera.YAW)
	await wait(0.8)
	var toy: CharacterVisual = world.players[1].visual
	var at: Vector3 = world.players[1].global_position
	show_tags(false)
	show_pets(false)
	toy.life.feel("joy", 1.2)
	await film("hook_a", 1.8, func(k: float, _t: float):
		return [at + ahead * (5.3 - k * 0.7) + Vector3.UP * 1.25 + side * (0.5 - k * 0.3), at + Vector3.UP * 1.25, 40.0, 0.0, 6.0])
	var boss: Enemy = world.spawn_enemy("i_yeti", ground(c - ahead * 1.2))
	boss._bar.layers = 0
	boss.set_physics_process(false)
	await wait(2.6)
	boss.visual.rotation.y = GameCamera.YAW
	boss.rotation.y = 0.0
	put(1, c + ahead * 2.9 + side * 0.5, UP)
	await wait(0.4)
	show_tags(false)
	show_pets(false)
	at = world.players[1].global_position
	var head := boss.global_position + Vector3.UP * 3.4
	await film("hook_b", 3.4, func(k: float, _t: float):
		var up := smoothstep(0.0, 0.3, k)
		return [at + ahead * (10.5 - k * 2.0) + Vector3.UP * 0.4, (at + Vector3.UP * 0.9).lerp(head + Vector3.UP * 0.1, up), lerpf(26.0, 42.0, up), lerpf(0.0, -0.04, k), 30.0])
	# The six run at it, past the camera.
	for id in 6:
		var x: float = [0.0, 1.5, -1.5, 2.5, -2.5, 0.4][id]
		put(id + 1, c + ahead * (9.0 + [0.0, 0.8, 0.9, 2.0, 2.1, 2.8][id]) + side * x, UP)
		run(id + 1, c + ahead * 2.6 + side * x * 0.8, 1.0)
	await film("clash", 2.2, func(k: float, _t: float):
		show_tags(false)
		show_pets(false)
		var lead: Vector3 = world.players[1].global_position
		return [lead + ahead * 6.6 + Vector3.UP * (1.7 - k * 0.5), (lead + Vector3.UP * 1.0).lerp(head, 0.55), 56.0, 0.0, 30.0])
	clear()
	world.camera.forget_boss()

func _run_up() -> void:
	if not wanted("run_up"): return
	clear()
	var c := arena()
	var ahead := LevelPlan.toward(GameCamera.YAW)
	var side := ahead.cross(Vector3.UP)
	for id in 6:
		var x: float = [0.0, 1.35, -1.35, 0.75, -0.75, 0.0][id]
		var row: float = [0.0, 1.0, 1.1, 2.5, 2.6, 4.0][id]
		put(id + 1, c - ahead * (8.0 + row) + side * x, GameCamera.YAW)
		run(id + 1, c + ahead * 14.0 + side * x * 1.05, 0.95)
	await wait(0.25)
	focus(c)
	await film("run_up", 3.3, func(_k: float, t: float):
		show_tags(false)
		var lead: Vector3 = world.players[1].global_position
		return [lead + ahead * (6.6 - t * 0.3) + Vector3.UP * 1.9, lead + Vector3.UP * 2.0 - ahead, 52.0, 0.0, 12.0])

func _together() -> void:
	for n in 2:
		var shot: String = ["six", "three"][n]
		if not wanted(shot): continue
		clear()
		away()
		var ids: Array = [[1, 2, 3, 4, 5, 6], [2, 3, 6]][n]
		var c := open_spot(fights()[1 + n])
		for i in ids.size(): put(ids[i], c + LevelPlan.toward(UP + i * TAU / ids.size()) * 1.7, UP + i * TAU / ids.size())
		swarm(MANY.forest + MANY.forest, c, 4.6, 0.9)
		focus(c)
		await wait(1.1)
		fight(ids)
		await wait(0.35)
		await film(shot, 3.4, func(k: float, _t: float):
			show_tags(false)
			return [around(c, 0.3 - n * 0.9 + k * 0.6, 0.72, 15.5 - k * 1.6) + shiver(), c + Vector3.UP * 0.6, 56.0, 0.0, 14.0])
	clear()

## One of the six alone: looks up, and shows what it has in its hands.
func _portrait_of(id: int) -> void:
	var shot := "who_%d" % id
	if id == 0 or not wanted(shot): return
	clear()
	away()
	var c := arena()
	focus(c)
	put(id, c, GameCamera.YAW)
	await wait(1.0)
	var toy: CharacterVisual = world.players[id].visual
	toy.life.feel("joy", 1.6)
	_later(0.35, func(): toy.once("Cheer", 1.0))
	await film(shot, 2.4, func(k: float, _t: float):
		show_tags(false)
		show_pets(false)
		return [around(c, 0.55 - k * 0.6, 0.10, 6.6 - k * 0.9), c + Vector3.UP * 1.45, 42.0, 0.0, 8.0])

## All six at once, seen from above, three before three.
func _choose_one() -> void:
	if not wanted("choose"): return
	clear()
	var c := arena()
	var side := LevelPlan.toward(GameCamera.YAW + PI / 2)
	var ahead := LevelPlan.toward(GameCamera.YAW)
	for id in 6: put(id + 1, c + side * (id % 3 - 1) * 1.6 - ahead * (id / 3) * 3.6, GameCamera.YAW)
	focus(c)
	await wait(1.0)
	for id in 6: _later(0.2 + id * 0.12, func(): world.players[id + 1].visual.once("Cheer", 1.1))
	await film("choose", 5.0, func(k: float, _t: float):
		show_tags(false)
		show_pets(false)
		return [around(c - ahead * 1.2, 0.0, 0.58, 17.0 - k * 1.2), c - ahead * 1.2 + Vector3.UP * 1.0, 40.0, 0.0, 14.0])

func _dance() -> void:
	if not wanted("dance"): return
	clear()
	var c := open_spot(fights()[1])
	var side := LevelPlan.toward(GameCamera.YAW + PI / 2)
	var ahead := LevelPlan.toward(GameCamera.YAW)
	for id in 6: put(id + 1, c + side * [-1.3, 0.0, 1.3, -1.3, 0.0, 1.3][id] - ahead * [0.0, -0.3, 0.0, 1.8, 1.6, 1.8][id], GameCamera.YAW)
	focus(c)
	await wait(1.0)
	for id in 6: world.players[id + 1].visual.show_emote("dance")
	await wait(0.5)
	await film("dance", 6.0, func(k: float, _t: float):
		show_tags(false)
		return [around(c, 0.15 - k * 0.3, 0.34, 9.6 - k * 0.8), c + Vector3.UP * 1.2, 52.0, 0.0, 8.0])

func _fly(i: int) -> void:
	if not wanted(where + "_up"): return
	var c: Vector3 = island(i).center
	focus(c)
	await film(where + "_up", 1.6, func(k: float, _t: float):
		return [around(c, 0.7 - k * 0.6, lerpf(0.72, 0.5, k), lerpf(46.0, 25.0, ease(k, 0.5))), c + Vector3.UP * 1.5, 52.0, lerpf(0.06, -0.02, k), 40.0])

func _scrap(i: int) -> void:
	if not wanted(where + "_scrap"): return
	clear()
	away()
	var ids := [2, 6, 3]
	var c := open_spot(i)
	for n in 3: put(ids[n], c + LevelPlan.toward(UP + n * TAU / 3) * 1.4, UP + n * TAU / 3)
	swarm(MANY[where], c, 3.6, 0.9)
	focus(c)
	await wait(1.1)
	fight(ids)
	await wait(0.35)
	await film(where + "_scrap", 2.0, func(k: float, _t: float):
		return [around(c, 0.4 + k * 0.5, 0.6, 11.5 - k) + shiver(), c + Vector3.UP * 0.8, 54.0, 0.03, 12.0])
	clear()

## An ultimate among many, called by one toy.
func _move_shot(which: String, id: int, after: float) -> void:
	if not wanted("u_" + which): return
	clear()
	away()
	var c := arena()
	put(id, c, GameCamera.YAW)
	var many := []
	for n in (7 if which in ["engineer_crane", "puppet"] else 11): many.append(MANY[where][n % MANY[where].size()])
	if which == "puppet":      # from behind, so that nobody stands before it
		swarm(["h_ghost", "h_jack", "h_ghost", "h_ghost", "h_jack"], c, 4.4, 9.0, UP - 1.3, 3.2)
	elif which == "archer_target":      # it goes to the strongest: one that is seen to be it
		swarm(["c_strong", "c_clown", "c_poodle", "c_clown"], c, 4.2, 9.0, UP + 0.15)
	else:
		swarm(many, c, 3.6, 4.0)
	focus(c)
	await wait(1.0)
	_quiet = true
	if which != "puppet": fight([id])      # its shadows do that
	var aim := LevelPlan.toward(GameCamera.YAW + {"brawler_punch": 2.75, "tinker_train": 2.5, "engineer_crane": 2.95}.get(which, 0.35)) * 4.0      # those two reach far: into the picture
	world.sheets[id].ult_id = which
	world.sheets[id].yaw = atan2(aim.x, aim.z)
	ultimate(id, aim)
	await wait(after)
	await film("u_" + which, 3.0 if which == "engineer_crane" else 2.6, func(k: float, _t: float):
		show_tags(false)
		if which == "puppet":
			return [around(c, 0.25 - k * 0.4, 0.40, 11.5 - k * 1.0) + shiver(), c + Vector3.UP * 1.3, 50.0, 0.0, 16.0]
		if which == "archer_target":
			return [around(c, 0.1 - k * 0.2, 0.5, 12.5 - k * 1.0) + shiver(), c - LevelPlan.toward(GameCamera.YAW) * 1.6 + Vector3.UP * 1.7, 50.0, 0.0, 16.0]
		if which == "engineer_crane":      # it is tall, and stands behind whoever called it
			return [around(c, 0.15 - k * 0.25, 0.42, 18.5 - k * 1.2) + shiver(), c + Vector3.UP * 2.6, 52.0, 0.0, 20.0]
		return [around(c, -0.25 + k * 0.45, 0.6, 14.0 - k * 1.4) + shiver(), c + Vector3.UP * 1.3, 54.0, 0.0, 16.0])
	_quiet = false
	Engine.time_scale = 1.0
	clear()
	await wait(0.4)

func _boss_up(kind: String) -> void:
	var shot := "up_" + kind
	if not wanted(shot): return
	clear()
	away()
	var c := arena()
	focus(c)
	var boss: Enemy = world.spawn_enemy(kind, ground(c))
	boss._bar.layers = 0
	boss.set_physics_process(false)
	await wait(1.0)
	boss.visual.rotation.y = GameCamera.YAW
	boss.rotation.y = 0.0
	await wait(1.6)
	await film(shot, 1.2, func(k: float, _t: float):
		return [around(c, -0.35 + k * 0.5, 0.13, 14.5 - k * 1.8), c + Vector3.UP * 2.7, 50.0, 0.0, 20.0])
	clear()
	world.camera.forget_boss()
