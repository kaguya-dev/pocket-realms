extends "res://dev/trailer_peek.gd"
## Development only: the shots of the 0.5.0 trailer, on the stage of the older one.
##   SCENE=trailer05_peek tools/trailer/film stall forest haunted future frozen desert

const NEW := ["party", "end"]             ## what is still used of the older shots
const WEAR := [{"hat": "mushroom", "neck": "leaves", "back": "snail", "key": "acorn"}, {"hat": "pumpkin", "cape": "bat", "face": "bat_glasses", "back": "ghost"},
	{"hat": "dish", "face": "visor", "neck": "headphones", "back": "jetpack", "key": "bolt"}, {"hat": "igloo", "cape": "frost", "horns": "earmuffs", "back": "music_box", "key": "snowflake"},
	{"hat": "none", "hair": "none", "face": "snorkel", "neck": "float", "back": "spade", "horns": "cactus"}, {"hat": "sandcastle", "neck": "float", "back": "ghost"}, {"horns": "candles", "cape": "bat", "key": "snowflake"},
	{"horns": "sprout", "neck": "headphones", "back": "jetpack"}]

var stall: ShopStall
var _quiet := false

func _process(delta: float) -> void:
	super(delta)
	if _quiet:
		for text in world.find_children("*", "Label3D", true, false):
			if text.text.is_valid_int() or text.text.trim_suffix("!").is_valid_int(): text.visible = false

func wanted(shot: String) -> bool:
	return shot in only if not only.is_empty() else shot in NEW or shot.begins_with("n_")

# --- Tic -----------------------------------------------------------------------------------------------------------------------

func _stall() -> void: pass

func _ready() -> void:
	if "--set=stall" in OS.get_cmdline_user_args():
		_film_stall = true
	await super()

var _film_stall := false

func _enter() -> void:
	if not _film_stall:
		await super()
		return
	Toy.set_world_bend(false)
	RenderingServer.global_shader_parameter_set("hero_pos", Vector3(0, -100, 0))
	stage = LobbyStage.new()           # its air and light are the stall's, too
	add_child(stage)
	stall = ShopStall.new()
	add_child(stall)
	stall.open(true)
	stall.show_crate(true)
	var i := 0
	for id in ["oil_can", "firecracker", "candy", "spare_key"]:
		stall.show_good(id, ShopStall.spot_of("high", i), ShopGoods.make("consumable", id))
		i += 1
	stall.show_good("pocket", ShopStall.spot_of("high", 4), ShopGoods.make("pocket"))
	for j in 3:
		stall.show_good("low%d" % j, ShopStall.spot_of("low", j), ShopGoods.make("item", ["ruler_greatsword", "royal_crown", "patchwork_robe"][j], 3 - j))
	stall.set_process(true)
	add_child(cam)
	cam.cull_mask = 1 | 2
	await wait(1.0)
	await _tic_shots()

func _dim(share: float) -> void:
	_lights(share)
	for light: Light3D in stall.find_children("*", "DirectionalLight3D", true, false):
		if not light.has_meta("full"): light.set_meta("full", light.light_energy)
		light.light_energy = light.get_meta("full") * share

func at(x: float, y: float, z: float) -> Vector3: return ShopStall.HOME + Vector3(x, y, z)

func _tic_shots() -> void:
	var tic := stall.tic
	var face := ShopStall.HOME + ShopStall.TIC + Vector3(0, 1.75, 0)
	var lamp := SpotLight3D.new()
	lamp.light_color = Color("ffcf8f")
	lamp.spot_range = 16.0
	lamp.spot_angle = 24.0
	lamp.light_energy = 5.0
	lamp.shadow_enabled = true
	stall.add_child(lamp)
	lamp.position = ShopStall.TIC + Vector3(2.4, 6.0, 5.0)
	lamp.look_at(face)
	_dim(0.13)
	tic.fall_asleep()
	await wait(4.0)
	if wanted("n_closed"):
		await film("n_closed", 2.8, func(k: float, _t: float):
			return [at(1.2 - k * 1.2, 4.2, 14.0 - k * 1.6), at(-1.0 - k * 0.7, 3.4, 0), 34.0, 0.0, 8.0])
	if wanted("n_bell"):
		# Asleep, the bell, and one jump. Then over the glasses, for a long moment.
		_later(0.95, func(): tic.act("wake"))
		_later(1.0, func(): _dim(0.3))
		_later(2.05, func(): tic.act("poor"))
		await film("n_bell", 4.0, func(k: float, _t: float):
			return [face + Vector3(1.5 - k * 0.6, 0.35, 6.3 - k * 1.3), face + Vector3(0.1, -0.05, 0), 30.0, 0.0, 3.0])
	tic.act("poor")
	await wait(3.0)
	if wanted("n_dark"):
		_dim(0.10)
		lamp.light_energy = 3.2
		tic.fall_asleep()
		await wait(3.8)
		await film("n_dark", 5.2, func(k: float, _t: float):
			return [face + Vector3(1.1 - k * 0.5, 0.2, 5.4 - k * 1.2), face + Vector3(0.1, -0.1, 0), 30.0, 0.0, 3.0])
		tic.act("wake")
	lamp.visible = false
	_dim(1.0)
	stage.visible = false              # as in the game: only the stall's own lamps
	await wait(2.0)
	if wanted("n_stall"):
		_later(0.3, func(): tic.act("look"))
		await film("n_stall", 1.8, func(k: float, _t: float):
			return [at(2.6 - k * 2.2, 4.3, 12.4), at(0.2 - k * 1.0, 3.9, 0), 36.0, 0.02, 9.0])
	if wanted("n_buy"):
		await wait(1.6)
		tic.act("buy")
		await film("n_buy", 1.8, func(k: float, _t: float):
			return [face + Vector3(2.4 - k * 0.6, 0.1, 6.6 - k * 0.5), face + Vector3(0.7, -0.35, 0), 32.0, 0.0, 4.0])
	if wanted("n_crate"):
		await wait(1.5)
		tic.act("hide")
		stall.burst.connect(func(_r): _later(0.2, func(): tic.act("rare")), CONNECT_ONE_SHOT)
		_later(0.9, func(): if tic: tic.act("peek"))
		stall.open_crate(3, false)
		await film("n_crate", 4.2, func(k: float, _t: float):
			return [at(-1.2, 3.5, 11.0 - k * 1.8), at(-1.7 - k * 0.5, 2.9, 0.6), 38.0, 0.0, 9.0])
		stall.put_crate_back()
		await wait(1.0)
	if wanted("n_mirror"):
		stall.go_to_mirror(true)
		var cast := []
		for i in WEAR.size():
			var hero: Dictionary = HEROES[[0, 3, 2, 4, 5, 1, 3, 0][i]].duplicate(true)
			hero.look.merge(WEAR[i], true)
			hero.gear = ["", "", ""]
			cast.append(loadout(hero))
			stall.dress(cast[-1])
			await wait(0.15)
		var change := func():
			for one in cast:
				stall.dress(one)
				await wait(0.3)
		change.call()
		stall.turn(-0.2)
		await film("n_mirror", 2.5, func(k: float, _t: float):
			return [at(16.9 - k * 0.5, 2.1, 7.6 - k * 0.5), at(16.75, 1.75, 0), 34.0, 0.0, 6.0])
		stall.go_to_mirror(false)

# --- Worlds -------------------------------------------------------------------------------------------------------------------

## A boss at work: one of its own moves, with a few friends around its feet.
func _foe_shot(shot: String, kind: String, move: String, seconds := 1.7, after := 0.5) -> void:
	if not wanted(shot): return
	clear()
	away()
	world.realm.plan.world.boss = kind
	var c := arena()
	focus(c)
	var ahead := LevelPlan.toward(GameCamera.YAW)
	for id in [1, 2, 3]: put(id, c + ahead * [3.4, 4.6, 5.4][id - 1] + ahead.cross(Vector3.UP) * [-5.2, 5.0, -3.4][id - 1], UP)
	var boss: Enemy = world.spawn_enemy(kind, ground(c))
	boss._bar.layers = 0
	boss.set_physics_process(false)
	await wait(1.0)
	boss.visual.rotation.y = GameCamera.YAW
	boss.rotation.y = 0.0
	boss.set_physics_process(true)
	world.mission.state.boss = boss.id
	await wait(2.9)                    # its entrance
	boss.phase = 1
	boss._drop_plan()
	boss._rest = 1e6
	boss.global_position = ground(c)
	boss._target = {}
	boss._choose_target()
	fight([1, 2, 3])
	await wait(0.3)
	boss.call("_do_" + move)
	await wait(after)
	await film(shot, seconds, func(k: float, _t: float):
		return [around(c, 0.3 - k * 0.4, 0.33, 15.5 - k * 1.5) + shiver(), c + Vector3.UP * 2.5, 44.0, 0.03, 14.0])
	world.mission.state.boss = -1
	clear()
	world.camera.forget_boss()

## A move of friends in the middle of many: [seconds, who, which].
func _ult_shot(shot: String, i: int, kinds: Array, ults: Array, seconds: float, far := 15.0, slow := []) -> void:
	if not wanted(shot): return
	clear()
	away()
	var c := arena() if i < 0 else open_spot(i)
	for id in 6: put(id + 1, c + LevelPlan.toward(id * TAU / 6) * 1.9, id * TAU / 6)
	var many := []
	for n in 15: many.append(kinds[n % kinds.size()])
	swarm(many, c, 5.2, 2.5)
	focus(c)
	await wait(1.0)
	_quiet = true                      # the numbers would hide what this is about
	fight([1, 2, 3, 4, 5, 6])
	for one in ults: _later(one[0], func(): special(one[1], one[2]))
	if not slow.is_empty():
		_slow(slow[0], slow[1], slow[2])
		_faces(slow[0], slow[2] - 0.12)
	await film(shot, seconds, func(k: float, _t: float):
		return [around(c, -0.45 + k * 0.8, 0.52, far - k * 1.8) + shiver(), c + Vector3.UP * 1.1, 42.0, 0.03, 10.0])
	Engine.time_scale = 1.0
	_quiet = false
	clear()

func special(id: int, which: String) -> void:
	var s: Dictionary = world.sheets[id]
	if Combos.recipes().has(which):
		var of: Array = Combos.recipes()[which].of
		var other := id % 6 + 1
		world.combos._again.clear()
		world.combos.host_note(id, of[0], s.pos)
		world.combos.host_note(other, of[1], s.pos + Vector3(1, 0, 0))
		return
	s.ult_id = which
	ultimate(id, LevelPlan.toward(UP) * 4.0)

func _forest() -> void:
	await _golden()
	await _foe_shot("n_chef", "b_chef", "pancakes")
	await _foe_shot("n_drum", "b_drum", "drumroll")
	await _ult_shot("n_ult_a", fights()[1], ["minion", "minion", "rogue"], [[0.15, 2, "brawler_top"], [0.8, 3, "tinker_train"]], 2.6)
	await _party_fight()
	if wanted("n_dance"):
		clear()
		var c := open_spot(fights()[1])
		for id in 6: put(id + 1, c + LevelPlan.toward(GameCamera.YAW + PI / 2) * (id - 2.5) * 1.5 - LevelPlan.toward(GameCamera.YAW) * (id % 2) * 0.9, GameCamera.YAW)
		focus(c)
		await wait(1.0)
		for id in 6: world.players[id + 1].visual.show_emote("dance")
		await wait(0.5)
		await film("n_dance", 5.4, func(k: float, _t: float):
			return [around(c, 0.12 - k * 0.4, 0.2, 10.4 - k * 1.0), c + Vector3.UP * 1.45, 42.0, 0.0, 6.0])
	await _charge("n_charge", -1)

func _golden() -> void:
	if not wanted("n_rain"): return
	clear()
	away()
	var c := open_spot(fights()[1])
	for id in 6: put(id + 1, c + LevelPlan.toward(id * TAU / 6) * 2.6, id * TAU / 6 + 1.0)
	focus(c)
	await wait(0.8)
	var spots := []
	for n in 14: spots.append(ground(c + LevelPlan.toward(n * 2.4) * (1.2 + n * 0.32)))
	for n in 14: world.mission.surprises._drop(n, spots[n], n * 0.07)
	for n in 26: _later(n * 0.05, func(): Pickup.launch(world, ground(c + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))) + Vector3.UP * 5.0, "gold", "", 0, 0.0))
	for id in 6: _later(0.2 + id * 0.1, func(): world.players[id + 1].visual.once("Cheer", 1.1))
	await wait(0.85)
	await film("n_rain", 1.8, func(k: float, _t: float):
		return [around(c, 0.2 - k * 0.3, 0.3, 11.0 - k), c + Vector3.UP * 1.3, 42.0, 0.0, 6.0])

func _haunted() -> void:
	await _foe_shot("n_moth", "h_moth", "lamps")
	await _foe_shot("n_straw", "h_straw", "bales")
	await _ult_shot("n_ult_b", fights()[1], ["h_ghost", "h_ghost", "h_jack"], [[0.15, 4, "puppet_strings"], [0.9, 1, "guard_magnet"]], 2.6)

func _future() -> void:
	await _foe_shot("n_claw", "f_claw", "sweep")
	await _foe_shot("n_juke", "f_juke", "bass")
	await _ult_shot("n_ult_c", -1, ["f_bot", "f_bot", "f_scoot"], [[0.15, 3, "tinker_coil"], [0.9, 1, "live_fortress"], [1.6, 5, "show_time"]], 2.8)

func _frozen() -> void:
	var f := fights()
	await _flight("n_frozen_fly", f[1], 2.6)
	await _portrait("n_frozen_foes", f[1], ["i_dancer", "i_penguin", "i_cracker"], 2.0)
	await _foe_shot("n_yeti", "i_yeti", "snowball")
	# The big moment: everything at once, and then hardly anything moves.
	await _ult_shot("n_hold", -1, ["i_penguin", "i_dancer", "i_penguin", "i_snowman"], [[0.1, 1, "guard"], [0.55, 3, "tinker_coil"], [0.8, 5, "engineer_line"]], 5.4, 14.0, [1.0, 0.06, 3.7])

func _desert() -> void:
	var f := fights()
	await _flight("n_desert_fly", f[1], 2.6)
	await _portrait("n_desert_foes", f[1], ["d_crab", "d_cactus", "d_snake"], 2.0)
	await _brawl("n_desert_fight", f[1], [2, 6], ["d_crab", "d_crab", "d_snake", "d_crab", "d_cactus", "d_crab"], 2.6)
	await _foe_shot("n_genie", "d_genie", "twisters")

## Three faces fly in, one after the other, a bar of the music apart, and leave together.
func _faces(after: float, lasts: float) -> void:
	var sheet := CanvasLayer.new()
	sheet.layer = 90
	world.add_child(sheet)
	await _pictures(after)
	for i in 3:
		var hero: int = [1, 3, 5][i]
		var which: String = ["guard", "tinker_coil", "engineer_line"][i]
		var frame := Control.new()
		sheet.add_child(frame)
		frame.size = Vector2(1280, 520)
		frame.position = Vector2(0, [-84, 142, 368][i])
		var cut := UltCut.new()
		cut._who = [UltCut._faces.get(hash(Net.players[hero].loadout))]
		cut._color = Color(GameData.classes()[HEROES[hero - 1]["class"]].color)
		cut._words = tr(GameData.ultimate(which).name).to_upper() + "!"
		frame.add_child(cut)
		cut._begin()
		cut._long = lasts - i * 1.2
		await _pictures(1.2)
	await _pictures(maxf(lasts - 3.6, 0.0) + 0.3)
	sheet.queue_free()
