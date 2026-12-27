extends "res://dev/trailer05_peek.gd"
## Development only: the shots of the 0.7.0 trailer that are filmed twice, once with 0.6.1 and once with 0.7.0:
## the same toys, places and ways of the camera. It uses only what both versions have.
##   SIZE=2560x1440 tools/far tools/peek --fixed-fps 60 --disable-vsync res://dev/trailer07_peek.tscn -- --autopilot=none --port=N --world=forest --set=w --out=/abs/dir

const CAST := {
	"forest": [["minion", "warrior", "mage"], ["minion", "minion", "rogue", "minion", "mage", "minion", "warrior"]],
	"haunted": [["h_ghost", "h_jack", "h_witch"], ["h_ghost", "h_ghost", "h_jack", "h_ghost", "h_jack", "h_witch"]],
	"future": [["f_drone", "f_bot", "f_scoot"], ["f_bot", "f_bot", "f_scoot", "f_bot", "f_drone", "f_bot"]],
	"frozen": [["i_dancer", "i_penguin", "i_cracker"], ["i_penguin", "i_dancer", "i_penguin", "i_snowman", "i_cracker"]],
	"desert": [["d_crab", "d_cactus", "d_snake"], ["d_crab", "d_crab", "d_snake", "d_crab", "d_cactus"]],
	"table": [["t_pawn", "t_cup", "t_card"], ["t_pawn", "t_pawn", "t_card", "t_pawn", "t_glass", "t_cup"]],
	"library": [["l_worm", "l_tome", "l_ink"], ["l_worm", "l_worm", "l_plane", "l_worm", "l_ink", "l_ribbon"]]}

var where := "forest"

func wanted(shot: String) -> bool: return only.is_empty() or shot in only

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="): where = arg.get_slice("=", 1)
		if arg.begins_with("--film="): out = arg.get_slice("=", 1)      # stays on the PC that films
	await super()

func show_names(_on: bool) -> void: pass

func _enter() -> void:
	Profile.data.wins = 3
	Net.host()
	await wait(0.4)
	for i in 6:
		Net.players[i + 1] = {"name": HEROES[i].name, "slot": i, "ready": true, "loadout": loadout(HEROES[i])}
	Net.start_mission(0)
	Net.mission.seed = {"library": 7, "table": 7}.get(where, 2026)      # the same map in both versions
	while Net.world == null: await get_tree().process_frame
	world = Net.world
	world.mission._running = false
	world.add_child(cam)
	await wait(3.6)
	for id in world.players:
		world.players[id].is_local = false
		puppets[id] = {"do": "stand"}
		world.sheets[id].safe_until = INF
	world.hud.visible = false

func _w() -> void:
	var f := fights()
	await _flight(where + "_fly", f[1], 2.8)
	await _foes(where + "_foes", CAST[where][0])
	for boss in GameData.bosses(where): await _boss_portrait(boss)
	await _brawl(where + "_fight", f[1], [2, 6, 3], CAST[where][1], 2.6)
	if where == "forest":
		if only.is_empty() or "party" in only: await _party_fight()
	if where == "forest" and "run" in only: await _run()

## Three locals in a row, whole, where the boss would wait.
func _foes(shot: String, kinds: Array) -> void:
	if not wanted(shot): return
	clear()
	away()
	var c := arena()
	focus(c)
	for n in 3:
		var foe: Enemy = world.spawn_enemy(kinds[n], ground(c + LevelPlan.toward(GameCamera.YAW + PI / 2) * (n - 1) * 2.3 + LevelPlan.toward(GameCamera.YAW) * absf(n - 1.0) * 0.5))
		foe.visual.rotation.y = GameCamera.YAW
		foe._bar.layers = 0
		foe.set_physics_process(false)
	await wait(1.4)
	await film(shot, 2.0, func(k: float, _t: float):
		return [around(c, -0.3 + k * 0.45, 0.14, (10.2 if where == "frozen" else 8.6) - k * 1.2), c + Vector3.UP * (1.5 if where == "frozen" else 1.2), 40.0, 0.02, 8.0])
	clear()

## A boss that only stands there, from the front and below its chin.
func _boss_portrait(kind: String) -> void:
	var shot := "boss_" + kind
	if not wanted(shot): return
	clear()
	away()
	var c := arena()
	var ahead := LevelPlan.toward(GameCamera.YAW)
	focus(c)
	var boss: Enemy = world.spawn_enemy(kind, ground(c))
	boss._bar.layers = 0
	boss.set_physics_process(false)
	await wait(1.0)
	boss.visual.rotation.y = GameCamera.YAW
	boss.rotation.y = 0.0
	await wait(1.6)
	await film(shot, 1.9, func(k: float, _t: float):
		return [around(c, -0.42 + k * 0.5, 0.2, 17.0 - k * 1.6), c + Vector3.UP * 2.55, 38.0, 0.02, 14.0])
	clear()
	world.camera.forget_boss()

## Six friends run at the camera, low in the picture: the name of the game stands above them.
func _run() -> void:
	var c := arena()
	var ahead := LevelPlan.toward(GameCamera.YAW)
	var side := ahead.cross(Vector3.UP)
	for tag in world.find_children("*", "Label3D", true, false): tag.modulate.a = 0.0
	for id in 6:
		var x: float = [0.0, 1.9, -1.9, 3.7, -3.7, 5.4][id]
		put(id + 1, c - ahead * (8.0 + absf(x) * 0.5) + side * x, GameCamera.YAW)
		run(id + 1, c + ahead * 12.0 + side * x * 1.05, 0.95)
	await wait(0.25)
	focus(c)
	await film("run", 2.4, func(_k: float, t: float):
		for tag in world.find_children("*", "Label3D", true, false): tag.visible = false
		var lead: Vector3 = world.players[1].global_position
		return [lead + ahead * (9.6 - t * 0.5) + side * 1.0 + Vector3.UP * 1.3, lead + Vector3.UP * 3.0 + side * 0.7, 46.0, 0.0, 12.0])

## The classes from a little further away, so that no hat is cut, and one face in full light.
func _classes() -> void:
	stage.set_process(false)
	var moves := ["1H_Melee_Attack_Slice_Diagonal", "2H_Melee_Attack_Chop", "Spellcast_Raise", "Dualwield_Melee_Attack_Slice", "Cheer"]
	for id in 5:
		for other in 6: stage._toys[other].visual.visible = other == id
		var toy: CharacterVisual = stage._toys[id].visual
		var at: Vector3 = toy.global_position
		toy.rotation.y = 0.2
		if id == 0 and wanted("reveal"):
			toy.life.feel("curious", 1.4)
			await wait(0.5)
			_later(0.75, func(): toy.life.feel("joy", 2.5))
			await film("reveal", 2.2, func(k: float, _t: float):
				return [at + Vector3(0.5 - k * 0.3, 1.75, 4.0 - k * 0.7), at + Vector3(0, 1.42, 0), 32.0, 0.0, 2.0])
		if not wanted("class_%d" % id): continue
		await wait(0.5)
		var anim: String = moves[id] if toy.anim.has_animation(moves[id]) else "Cheer"
		toy.once(anim, 0.85)
		toy.squash(-0.8)
		await film("class_%d" % id, 1.1, func(k: float, _t: float):
			return [at + Vector3(1.1 - k * 0.9, 1.3, 6.1 - k * 0.5), at + Vector3(0, 1.42, 0), 34.0, 0.05 - k * 0.05, 2.0])
	for other in 6: stage._toys[other].visual.visible = true
	stage.set_process(true)
