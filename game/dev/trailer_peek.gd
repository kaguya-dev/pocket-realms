extends Node
## Development only: stages the shots of the trailer with the real game and films them.
##   tools/trailer/film   records every set (see there)
##   ... res://dev/trailer_peek.tscn -- --autopilot=none --port=N --world=forest --set=forest [--only=a,b]
## Every shot becomes a file, 60 pictures a second however long each one takes to draw.

const UP := GameCamera.YAW + PI           ## the way that is "up the screen" in the game

var world: Node
var cam := Camera3D.new()
var lens := CameraAttributesPractical.new()
var only: Array = []
var out := ""
var puppets := {}                         ## player id -> what it is doing
var _hidden := false
var _slot_time := {}

const HEROES := [
	{"name": "Ana", "class": "guard", "abilities": ["whirl", "leap"], "gear": ["squire_blade", "acorn_plate", "marble_heart"],
		"look": {"hair": "bob", "hair_color": "auburn", "top": "knight", "legs": "knight", "cape": "knight", "cape_color": "red", "mood": "happy", "eyes": "round"}},
	{"name": "Theo", "class": "brawler", "abilities": ["whirl", "leap"], "gear": ["ruler_greatsword", "button_mail", "ruby_gear"],
		"look": {"hair": "short", "hair_color": "ginger", "beard": "full", "hat": "barbarian", "top": "barbarian", "legs": "barbarian", "cape": "barbarian", "mood": "grumpy", "shape": "chunky", "skin": "honey", "eyes": "dots"}},
	{"name": "Bia", "class": "tinker", "abilities": ["bomb", "bubble"], "gear": ["crayon_staff", "patchwork_robe", "tiny_top"],
		"look": {"hair": "long", "hair_color": "violet", "hat": "mage", "top": "mage", "legs": "mage", "cape": "none", "mood": "cheeky", "eyes": "sparkle", "skin": "chestnut"}},
	{"name": "Rui", "class": "puppet", "abilities": ["leap", "whirl"], "gear": ["letter_openers", "", "loaded_die"],
		"look": {"hair": "spiky", "hair_color": "teal", "top": "rogue", "legs": "rogue", "cape": "rogue", "face": "mask", "mood": "cheeky", "eyes": "sharp", "shape": "slim", "key": "star", "key_color": "sky"}},
	{"name": "Mabel", "class": "maker", "abilities": ["music_box", "bubble"], "gear": ["spark_wand", "felt_vest", "lucky_coin"],
		"look": {"hair": "pigtails", "hair_color": "pink", "hat": "top_hat", "neck": "bow_tie", "top": "mage", "top_color": "rose", "legs": "rogue", "mood": "happy", "eyes": "sparkle", "key": "heart", "key_color": "ruby"}},
	{"name": "Leo", "class": "brawler", "abilities": ["leap", "whirl"], "gear": ["crate_cleaver", "button_mail", "spare_spring"],
		"look": {"hair": "mohawk", "hair_color": "blue", "skin": "tin", "back": "wings", "horns": "antenna", "top": "barbarian", "top_color": "ocean", "legs": "knight", "mood": "happy", "eyes": "button", "key": "cog", "key_color": "silver"}},
]

func _ready() -> void:
	var what := "forest"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--set="): what = arg.get_slice("=", 1)
		if arg.begins_with("--out="): out = arg.get_slice("=", 1)
		if arg.begins_with("--only="): only = Array(arg.get_slice("=", 1).split(","))
	seed(7)
	await get_tree().process_frame
	get_tree().current_scene = null
	get_window().content_scale_size = Vector2i(1280, 720)      # filmed larger, laid out as always
	Pointer.visible = false
	cam.attributes = lens
	cam.far = 400.0
	lens.dof_blur_amount = 0.07
	lens.dof_blur_far_transition = 10.0
	lens.dof_blur_near_transition = 3.0
	if what == "shop":
		await _shop()
	else:
		await _enter()
		await call("_" + what)
	await wait(0.2)
	get_tree().quit()

# --- Filming ---------------------------------------------------------------------------

func _process(_delta: float) -> void:
	Engine.max_fps = 0        # an unseen window would otherwise be slowed down

## The world curves away from this spot.
func focus(spot: Vector3) -> void:
	world.camera.target = null
	world.camera._focus = spot
	RenderingServer.global_shader_parameter_set("hero_pos", spot)

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func wanted(shot: String) -> bool: return only.is_empty() or shot in only

## Films for some seconds. `path` gets 0..1 and the seconds, and returns [camera position, target, fov, roll, blur beyond].
func film(shot: String, seconds: float, path: Callable) -> void:
	cam.make_current()
	RenderingServer.render_loop_enabled = true
	var size := get_window().size
	var pipe := OS.execute_with_pipe("ffmpeg", ["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % [size.x, size.y], "-r", "60", "-i", "-",
		"-vf", "scale=1920:1080:flags=lanczos", "-c:v", "libx264", "-threads", "3", "-preset", "ultrafast", "-qp", "8", "-g", "1", "-pix_fmt", "yuv444p", out.path_join(shot + ".mkv")])
	var tape: FileAccess = pipe.stdio
	var began := Time.get_ticks_msec()
	var frames := roundi(seconds * 60.0)
	for i in frames:
		_aim(path.call(float(i) / frames, i / 60.0))
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		tape.store_buffer(picture.get_data())
	RenderingServer.render_loop_enabled = false       # nobody needs pictures between the shots
	tape.close()
	while OS.is_process_running(pipe.pid): OS.delay_msec(5)
	print("SHOT %s %d frames, %d ms each" % [shot, frames, (Time.get_ticks_msec() - began) / frames])

func _aim(v: Array) -> void:
	cam.position = v[0]
	cam.look_at(v[1])
	cam.fov = v[2] if v.size() > 2 else 38.0
	if v.size() > 3: cam.rotate_object_local(Vector3.BACK, v[3])
	var far: float = v[0].distance_to(v[1])
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = far + (v[4] if v.size() > 4 else 6.0)
	lens.dof_blur_near_enabled = far > 4.0
	lens.dof_blur_near_distance = maxf(far * 0.45, 0.5)

## A point seen from `yaw` (0 = from the bottom of the game's screen), `pitch` up, `far` away.
func around(center: Vector3, yaw: float, pitch: float, far: float) -> Vector3:
	return center + Vector3(sin(GameCamera.YAW + yaw) * cos(pitch), sin(pitch), cos(GameCamera.YAW + yaw) * cos(pitch)) * far

# --- The cast --------------------------------------------------------------------------

static func loadout(hero: Dictionary, rarity := 3) -> Dictionary:
	var equip := {}
	for i in 3:
		if hero.gear[i] != "":
			equip[["weapon", "armor", "charm"][i]] = {"id": hero.gear[i], "rarity": rarity, "level": 8, "affixes": [], "uid": "x%d" % i}
	return Loadout.clean({"class": hero["class"], "look": hero.look, "level": 12, "abilities": hero.abilities, "equip": equip})

func _enter() -> void:
	Profile.data.wins = 3              # somebody who no longer needs the help cards
	Net.host()
	await wait(0.4)
	for i in 6:
		Net.players[i + 1] = {"name": HEROES[i].name, "slot": i, "ready": true, "loadout": loadout(HEROES[i])}
	Net.start_mission(0)
	while Net.world == null:
		await get_tree().process_frame
	world = Net.world
	world.mission._running = false
	world.add_child(cam)
	await wait(3.6)
	for id in world.players:
		var p: Player = world.players[id]
		p.is_local = false              # everybody is moved by the puppeteer below
		puppets[id] = {"do": "stand"}
		world.sheets[id].safe_until = INF
	show_names(false)
	world.hud.visible = false

func show_names(on: bool) -> void:
	for p: Player in world.players.values():
		p._tag.visible = on

func island(i: int) -> Dictionary: return world.realm.plan.islands[i]

func ground(pos: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(pos.x, 12, pos.z), Vector3(pos.x, -12, pos.z), 1)
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if hit else Vector3(pos.x, 0, pos.z)

## Puts toys somewhere at once, facing a way.
func put(id: int, pos: Vector3, yaw := 0.0) -> void:
	var s: Dictionary = world.sheets[id]
	s.pos = ground(pos)
	s.yaw = yaw
	s.state = Player.State.IDLE
	puppets[id] = {"do": "stand"}
	var p: Player = world.players[id]
	p._interp = Interp.new()
	p.global_position = s.pos
	p.visual.rotation.y = yaw
	for i in 4: p._interp.push(s.pos, yaw)

func away(ids := [1, 2, 3, 4, 5, 6]) -> void:
	for id in ids: put(id, island(0).center + Vector3(id * 1.2 - 4, 0, 0))

func clear() -> void:
	for id in world.sheets: world.sheets[id].shield = 0.0
	for foe in world.enemies.values(): world._remove_enemy(foe.id)
	for shot in world._shots.values(): shot.queue_free()
	world._shots.clear()
	world.ults._forts.clear()

func run(id: int, to: Vector3, speed := 1.0) -> void: puppets[id] = {"do": "run", "to": to, "speed": speed}

func fight(ids: Array) -> void:
	for id in ids: puppets[id] = {"do": "fight", "step": 0, "rest": randf() * 0.3}

func dodge(id: int, dir: Vector3) -> void:
	var then: Dictionary = puppets[id]
	puppets[id] = {"do": "dodge", "dir": dir.normalized(), "left": Player.DODGE_TIME, "then": then}

func ability(id: int, slot: int, aim: Vector3) -> void:
	var s: Dictionary = world.sheets[id]
	s.ready_at[slot] = 0.0
	s.yaw = atan2(aim.x, aim.z)
	world.host_ability(id, slot, s.pos, s.yaw, aim)
	if world.players[id].abilities[slot] == "leap":
		puppets[id] = {"do": "leap", "by": aim.limit_length(6.0) / Player.LEAP_TIME, "left": Player.LEAP_TIME, "then": puppets[id]}

func ultimate(id: int, aim: Vector3) -> void:
	var s: Dictionary = world.sheets[id]
	s.ult = 1.0
	s.ult_rest = 0.0
	world.ults.host_use(id, s.pos, aim)

func _physics_process(delta: float) -> void:
	if world == null:
		return
	for id in puppets:
		if world.sheets.has(id) and not world.sheets[id].down:
			_move(id, puppets[id], world.sheets[id], delta)

func _move(id: int, m: Dictionary, s: Dictionary, delta: float) -> void:
	match m.do:
		"stand": s.state = Player.State.IDLE
		"run":
			if _step(s, m.to, Player.SPEED * m.speed, delta):
				m["do"] = "stand"
		"dodge", "leap":
			s.state = Player.State.DODGE if m.do == "dodge" else Player.State.LEAP
			var by: Vector3 = m.dir * Player.DODGE_SPEED if m.do == "dodge" else m.by
			m.left -= delta
			s.pos = ground(s.pos + by * delta)
			if m.do == "leap": s.pos.y += maxf(sin(PI * (1.0 - m.left / Player.LEAP_TIME)), 0.0) * 1.9
			else: s.yaw = atan2(by.x, by.z)
			if m.left <= 0.0:
				s.pos = ground(s.pos)
				puppets[id] = m.then
		"fight":
			var foe := _foe_for(id, s.pos)
			m.rest -= delta
			if foe == null:
				s.state = Player.State.IDLE
				return
			var to: Vector3 = (foe.global_position - s.pos) * Vector3(1, 0, 1)
			var move: Dictionary = world.players[id].moves[m.step % world.players[id].moves.size()]
			var reach: float = 7.0 if move.has("bolt") else foe.body_radius + 1.5
			if to.length() > reach and world.now() >= s.next_attack:
				_step(s, foe.global_position, Player.SPEED, delta)
			else:
				s.state = Player.State.IDLE
				s.yaw = lerp_angle(s.yaw, atan2(to.x, to.z), 0.3)
				if world.now() >= s.next_attack and m.rest <= 0.0:
					world.host_attack(id, m.step % world.players[id].moves.size(), s.pos, atan2(to.x, to.z))
					s.next_attack = world.now() + move.time
					m.step += 1

func _step(s: Dictionary, to: Vector3, speed: float, delta: float) -> bool:
	var way: Vector3 = (to - s.pos) * Vector3(1, 0, 1)
	if way.length() < 0.25:
		s.state = Player.State.IDLE
		return true
	s.pos = ground(s.pos + way.normalized() * minf(speed * delta, way.length()))
	s.yaw = lerp_angle(s.yaw, atan2(way.x, way.z), 0.35)
	s.state = Player.State.RUN
	return false

## The nearest enemy, but friends spread out.
func _foe_for(id: int, pos: Vector3) -> Enemy:
	var best: Enemy = null
	var least := INF
	for foe: Enemy in world.enemies.values():
		if foe.is_dead(): continue
		var far := foe.global_position.distance_to(pos) + 1.5 * float((foe.id + id) % 3)
		if far < least:
			least = far
			best = foe
	return best

func swarm(kinds: Array, center: Vector3, ring: float, hp := 0.5, from := 0.0, wide := TAU) -> void:
	for i in kinds.size():
		var at := center + LevelPlan.toward(from + wide * i / kinds.size()) * (ring + randf() * 1.2)
		var foe: Enemy = world.spawn_enemy(kinds[i], ground(at), {"hp": hp})
		if not world.hud.visible: foe._bar.layers = 0

## The most open spot of an island, for a fight with room around it.
func open_spot(i: int) -> Vector3:
	var land := island(i)
	var best: Vector3 = land.center
	var most := -INF
	for a in 16:
		for r: float in [0.0, 0.2, 0.4]:
			var p := LevelPlan.rim(land, a * TAU / 16.0, r)
			var room := LevelPlan.depth(land, p)
			for s: Vector3 in land.solids: room = minf(room, Vector2(p.x - s.x, p.z - s.y).length() - s.z)
			if room > most:
				most = room
				best = land.center + p
	return best

func fights() -> Array: return range(world.realm.plan.islands.size()).filter(func(i): return not island(i).waves.is_empty())

func arena() -> Vector3: return world.realm.plan.boss_spot

## Flies over a world: from far and high, down and past an island.
func _flight(shot: String, i: int, seconds: float) -> void:
	if not wanted(shot): return
	var c: Vector3 = island(i).center
	focus(c)
	await film(shot, seconds, func(k: float, _t: float):
		return [around(c, 1.0 - k * 1.3, lerpf(0.62, 0.36, k), lerpf(46.0, 25.0, ease(k, 0.6))), c + Vector3.UP * 1.5, 40.0, lerpf(0.10, -0.03, k), 20.0])

## Six friends run towards the camera, which backs off.
func _charge(shot: String, i: int, seconds := 2.4) -> void:
	if not wanted(shot): return
	var land := island(i)
	var c: Vector3 = arena() if i < 0 else land.center
	var ahead := LevelPlan.toward(GameCamera.YAW)
	var side := ahead.cross(Vector3.UP)
	for id in 6:
		var row: float = [0.0, 1.2, 1.0, 2.4, 2.2, 3.4][id]
		var x: float = [0.0, 1.9, -1.9, 3.6, -3.7, 0.3][id]
		put(id + 1, c - ahead * (8.0 + row) + side * x, GameCamera.YAW)
		run(id + 1, c + ahead * 12.0 + side * x * 1.1, 0.95)
	await wait(0.25)
	focus(c)
	await film(shot, seconds, func(_k: float, t: float):
		var lead: Vector3 = world.players[1].global_position
		return [lead + ahead * (6.0 - t * 0.5) + side * 1.2 + Vector3.UP * 1.0, lead + Vector3.UP * 1.35 - ahead * 0.5, 46.0, 0.05, 9.0])

## A few friends in the middle of a swarm; the camera circles low.
func _brawl(shot: String, i: int, ids: Array, kinds: Array, seconds: float, far := 12.5, yaw := 0.5) -> void:
	if not wanted(shot): return
	clear()
	away()
	var c := open_spot(i)
	for n in ids.size(): put(ids[n], c + LevelPlan.toward(UP + n * TAU / ids.size()) * 1.6, UP + n * TAU / ids.size())
	swarm(kinds, c, 4.4, 0.9)
	focus(c)
	await wait(1.1)
	fight(ids)
	await wait(0.35)
	await film(shot, seconds, func(k: float, _t: float):
		return [around(c, yaw + k * 0.7, 0.44, far - k * 1.2) + shiver(), c + Vector3.UP * 1.0, 42.0, 0.04, 7.0])
	clear()

func shiver() -> Vector3:
	var s: float = world.camera._shake
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * s * 0.6

## Faces of the locals.
func _portrait(shot: String, i: int, kinds: Array, seconds: float) -> void:
	if not wanted(shot): return
	clear()
	away()
	var c := open_spot(i)
	for n in kinds.size():
		var foe: Enemy = world.spawn_enemy(kinds[n], ground(c + LevelPlan.toward(GameCamera.YAW + PI / 2) * (n - (kinds.size() - 1) / 2.0) * 1.9 - LevelPlan.toward(GameCamera.YAW) * absf(n - 1.0) * 0.8))
		foe.visual.rotation.y = GameCamera.YAW
		foe._bar.layers = 0
		foe.set_physics_process(false)
	put(1, c + LevelPlan.toward(GameCamera.YAW) * 8.0, UP)
	focus(c)
	await wait(1.2)
	await film(shot, seconds, func(k: float, _t: float):
		return [around(c, -0.35 + k * 0.5, 0.12, 6.4 - k * 1.4), c + Vector3.UP * 1.15, 40.0, 0.03, 4.0])
	clear()

# --- Worlds ---------------------------------------------------------------------------

func _forest() -> void:
	var f := fights()
	if wanted("dive"):
		var c: Vector3 = island(0).center
		for id in 6: put(id + 1, c + LevelPlan.toward(id * TAU / 6) * 1.8, id * TAU / 6)
		focus(c)
		await film("dive", 4.2, func(k: float, _t: float):
			var e := 1.0 - pow(1.0 - k, 3.0)
			return [around(c, 2.2 - e * 2.2, lerpf(1.1, 0.42, e), lerpf(120.0, 22.0, e)), c + Vector3.UP * lerpf(0.0, 3.0, e), 44.0, 0.0, 30.0])
	await _flight("forest_fly", f[1], 3.0)
	await _brawl("forest_fight", f[1], [2, 6], ["minion", "minion", "rogue", "minion", "minion", "rogue", "minion"], 3.0)
	await _portrait("forest_foes", f[1], ["minion", "warrior", "mage"], 2.0)
	await _charge("forest_charge", -1)
	await _loot()
	await _party_fight()
	await _finish()

func _haunted() -> void:
	var f := fights()
	await _flight("haunted_fly", f[1], 3.0)
	await _portrait("haunted_foes", f[1], ["h_ghost", "h_jack", "h_witch"], 2.4)
	await _brawl("haunted_fight", f[1], [4, 3], ["h_ghost", "h_ghost", "h_jack", "h_ghost", "h_jack", "h_ghost"], 3.0, 12.5, -0.6)
	await _revive()
	await _charge("haunted_charge", -1)
	await _tease("haunted_tease", "h_count", 4.6)

func _future() -> void:
	var f := fights()
	await _flight("future_fly", f[1], 3.0)
	await _portrait("future_foes", f[1], ["f_bot", "f_scoot", "f_bot"], 2.0)
	await _brawl("future_fight", f[1], [1, 5], ["f_bot", "f_bot", "f_scoot", "f_bot", "f_drone", "f_bot"], 3.0)
	await _dodges()
	await _charge("future_charge", -1)
	await _tease("future_tease", "f_boss", 4.6)

# --- Together ---------------------------------------------------------------------------

func _party_fight() -> void:
	if wanted("party") or wanted("ults"):
		clear()
		var c := arena()
		for id in 6: put(id + 1, c + LevelPlan.toward(id * TAU / 6) * 2.4, id * TAU / 6)
		world.hud.visible = true
		focus(c)
		show_names(true)
		world.mission.state.merge({"text": "Beat the toys! Wave 2 of 2", "stage": 3}, true)
		swarm(["minion", "minion", "rogue", "minion", "minion", "mage", "minion", "rogue", "minion", "minion", "rogue", "minion", "warrior", "minion"], c, 6.5, 0.8)
		await wait(1.2)
		fight([1, 2, 3, 4, 5, 6])
		await wait(0.6)
		_later(0.7, func(): ability(2, 0, Vector3(1, 0, 0)))
		_later(1.2, func(): ability(3, 0, LevelPlan.toward(UP) * 5.0))
		_later(1.7, func(): ability(4, 1, Vector3(1, 0, 0)))
		if wanted("party"):
			await film("party", 3.4, func(k: float, _t: float):
				return [around(c, 0.12 - k * 0.3, 0.70, 19.0 - k * 2.0) + shiver(), c + Vector3.UP * 0.6, 38.0, 0.0, 9.0])
		world.hud.visible = false
		show_names(false)
	if wanted("ults"):
		clear()
		var c := arena()
		for id in 6: put(id + 1, c + LevelPlan.toward(id * TAU / 6) * 1.6, id * TAU / 6)
		swarm(["minion", "minion", "rogue", "minion", "minion", "minion", "minion", "rogue", "minion", "minion", "rogue", "minion"], c, 6.0, 1.0)
		await wait(1.0)
		_later(0.25, func(): ultimate(1, Vector3(1, 0, 0)))
		_later(0.9, func(): ultimate(3, LevelPlan.toward(UP) * 5.5))
		_later(2.0, func(): ultimate(2, Vector3(1, 0, 0)))
		await film("ults", 4.0, func(k: float, _t: float):
			return [around(c, -0.5 + k * 0.9, 0.66, 17.0 - k * 2.0) + shiver(), c + Vector3.UP * 1.2, 42.0, 0.03, 10.0])
	clear()

func _later(seconds: float, what: Callable) -> void:
	await wait(seconds)
	what.call()

## Red circles on the floor, and everybody leaves them in time.
func _dodges() -> void:
	if not wanted("dodge"): return
	clear()
	away()
	var c := arena()
	for id in [1, 4, 6]: put(id, c + LevelPlan.toward(id * TAU / 3) * 1.1, UP)
	focus(c)
	_mark_floor(c, 3.4, 0.95)
	_later(0.62, func(): for id in [1, 4, 6]: dodge(id, LevelPlan.toward([0.0, GameCamera.YAW - 1.2, 0.0, 0.0, GameCamera.YAW + 0.2, 0.0, GameCamera.YAW + 1.5][id])))
	_later(0.95, func():
		world.on_event("boom", [c, 3.6, "land"])
		Fx.puff(world, c, Color("ffd9a0"), 2.4))
	await film("dodge", 2.0, func(k: float, _t: float):
		return [around(c, 0.3 - k * 0.3, 0.5, 11.0) + shiver(), c + Vector3.UP * 0.6, 42.0, 0.0, 8.0])

func _mark_floor(at: Vector3, radius: float, seconds: float) -> void:
	var foe: Enemy = world.spawn_enemy("minion", at + Vector3(0, -30, 0))
	foe.set_physics_process(false)
	foe._mark("circle", at, 0.0, radius, 0.0, seconds)

func _revive() -> void:
	if not wanted("revive"): return
	clear()
	away()
	var c := open_spot(fights()[1])
	var side := LevelPlan.toward(GameCamera.YAW + PI / 2)
	put(4, c, GameCamera.YAW + 0.4)
	world.sheets[4].down = true
	world.sheets[4].hp = 0.0
	put(1, c - side * 5.0, GameCamera.YAW + PI / 2)
	focus(c)
	await wait(1.0)
	run(1, c - side * 1.25)
	_later(0.95, func(): world.players[1].visual.once("Use_Item", 0.9))
	_later(1.75, func():
		world._host_revive(4, 1.0)
		world.sheets[4].safe_until = INF
		world.players[4].visual.once("Cheer", 1.2)
		world.players[1].visual.once("Cheer", 1.3))
	await film("revive", 3.0, func(k: float, _t: float):
		return [around(c, 0.35 - k * 0.4, 0.2, 7.0 - k * 1.6), c - side * 0.7 + Vector3.UP * 0.95, 40.0, 0.0, 5.0])

## Only a shape: everything of it is painted black.
func _tease(shot: String, kind: String, seconds: float) -> void:
	if not wanted(shot): return
	clear()
	away()
	var c := arena()
	var toward_cam := LevelPlan.toward(GameCamera.YAW)
	var side := toward_cam.cross(Vector3.UP)
	for id in 3: put(id + 1, c + toward_cam * 5.0 + side * [-5.0, -3.5, 5.2][id], UP)
	focus(c)
	var boss: Enemy = world.spawn_enemy(kind, ground(c))
	for frame in 3: await get_tree().process_frame
	_blacken(boss)
	await film(shot, seconds, func(k: float, _t: float):
		return [c + toward_cam * (13.5 - k * 2.0) + side * 0.6 + Vector3.UP * 0.7, c + Vector3.UP * 3.3, 46.0, 0.0, 380.0])
	clear()
	world.camera.forget_boss()

func _blacken(node: Node) -> void:
	for mesh: GeometryInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = Toy.shared_flat(Color("0d0716"))

## A chest, and everything that jumps out of it.
func _loot() -> void:
	if not wanted("loot"): return
	clear()
	away()
	var c := open_spot(fights()[1])
	var side := LevelPlan.toward(GameCamera.YAW + PI / 2)
	var chest := LevelChest.new({"pos": ground(c), "yaw": GameCamera.YAW, "grand": true}, world.realm.plan.world.chest)
	chest._wait = 99.0
	world.add_child(chest)
	for n in 3: put([1, 3, 6][n], c + side * [-2.1, 2.2, 3.7][n] - LevelPlan.toward(GameCamera.YAW) * [0.3, 0.2, 1.0][n], GameCamera.YAW + [0.7, -0.7, -0.6][n])
	focus(c)
	await wait(0.8)
	_later(0.1, func():
		chest.open()
		for n in 16: Pickup.launch(world, ground(c) + Vector3.UP * 0.5, "gold", "", 0, n * 0.02)
		for n in 6: Pickup.launch(world, ground(c) + Vector3.UP * 0.5, "item", ["squire_blade", "crayon_staff", "ruby_gear", "acorn_plate", "lucky_coin", "tiny_top"][n], [3, 2, 3, 3, 1, 2][n], n * 0.05)
		for id in [1, 3, 6]: world.players[id].visual.once("Cheer", 1.1))
	await film("loot", 1.6, func(k: float, _t: float):
		return [around(c, 0.12 - k * 0.2, 0.22, 7.4 - k), c + Vector3.UP * 1.15, 42.0, 0.0, 5.0])
	chest.queue_free()

## One last blow: a leap in slow motion.
func _finish() -> void:
	if not wanted("finish"): return
	clear()
	away()
	var c := open_spot(fights()[1])
	var ahead := LevelPlan.toward(UP)
	var side := ahead.cross(Vector3.UP)
	put(1, c - ahead * 5.0, UP)
	for id in [2, 3, 4, 5, 6]: put(id, c - ahead * (6.2 + (id % 2) * 1.2) - side * (id - 1) * 1.25, UP)
	swarm(["warrior", "minion", "minion", "minion", "minion"], c + ahead * 0.6, 0.8, 0.05)
	for foe in world.enemies.values(): foe.set_physics_process(false)
	focus(c)
	await wait(1.0)
	for id in [2, 3, 4, 5, 6]: run(id, world.sheets[id].pos + ahead * 6.0, 0.8)
	ability(1, 1, ahead * 5.0)
	_slow(0.27, 0.42, 0.42)
	await film("finish", 1.4, func(k: float, _t: float):
		return [c + side * (6.5 - k) - ahead * (3.0 - k * 3.0) + Vector3.UP * (0.9 + k * 0.6), c - ahead * (2.4 * (1.0 - k)) + Vector3.UP * 1.8, 46.0, 0.06, 10.0])
	Engine.time_scale = 1.0

func _slow(after: float, speed: float, lasts: float) -> void:
	await _pictures(after)
	Engine.time_scale = speed
	await _pictures(lasts)
	Engine.time_scale = 1.0

## Waits for a part of the film, whatever the speed of the world.
func _pictures(seconds: float) -> void:
	for i in roundi(seconds * 60.0): await get_tree().process_frame

# --- The toy shop ---------------------------------------------------------------------------

var stage: LobbyStage

func _dress_party(count: int, change := {}) -> void:
	var cast := {}
	for i in count:
		var hero: Dictionary = HEROES[i].duplicate(true)
		if i == 0: hero.merge(change, true)
		cast[i + 2] = {"slot": i, "loadout": loadout(hero)}
	stage.show_party(cast, 99)

func _lights(share: float) -> void:
	for light: Light3D in stage.find_children("*", "Light3D", true, false):
		if not light.has_meta("full"): light.set_meta("full", light.light_energy)
		light.light_energy = light.get_meta("full") * share
	for place: WorldEnvironment in stage.find_children("*", "WorldEnvironment", true, false):
		var env := place.environment
		if not env.has_meta("full"):
			env.set_meta("full", env.ambient_light_energy)
			env.set_meta("sky", env.background_energy_multiplier)
		env.ambient_light_energy = env.get_meta("full") * share
		env.background_energy_multiplier = env.get_meta("sky") * share

func _shop() -> void:
	Toy.set_world_bend(false)
	RenderingServer.global_shader_parameter_set("hero_pos", Vector3(0, -100, 0))
	stage = LobbyStage.new()
	add_child(stage)
	stage.show_world("forest", false)
	stage.add_child(cam)
	_dress_party(6)
	await wait(2.0)
	for toy in stage._toys.values(): toy.visual.life.watch_pointer = false
	var hero: CharacterVisual = stage._toys[0].visual
	var spot: Vector3 = hero.global_position
	var lamp := SpotLight3D.new()
	lamp.light_color = Color("ffcf8f")
	lamp.light_energy = 5.0
	lamp.spot_range = 14.0
	lamp.spot_angle = 26.0
	lamp.shadow_enabled = true
	stage.add_child(lamp)
	lamp.position = spot + Vector3(-2.2, 5.5, 3.5)
	lamp.look_at(spot + Vector3.UP)
	lamp.set_meta("full", 0.0)
	for id in range(1, 6): stage._toys[id].visual.visible = false
	if wanted("key") or wanted("wake"):
		_lights(0.10)
		lamp.light_energy = 3.2
		hero.life.feel("asleep", 60.0)
		stage.set_process(false)
	if wanted("key"):
		hero.rotation.y = PI + 0.5
		hero.key_speed = 0.0
		_later(0.7, func(): hero.create_tween().tween_property(hero, "key_speed", 7.0, 0.9))
		await wait(0.4)
		await film("key", 2.6, func(k: float, _t: float):
			return [spot + Vector3(0.9 - k * 0.5, 1.7, 2.9 - k * 0.7), spot + Vector3(0.05, 1.15, 0), 34.0, 0.0, 1.5])
	if wanted("wake"):
		hero.rotation.y = 0.15
		hero.key_speed = 1.0
		await wait(0.6)
		_later(1.0, func(): hero.life.feel("curious", 1.1))
		_later(1.55, func(): _lights(0.35))
		_later(2.0, func(): hero.life.feel("joy", 2.0))
		await film("wake", 3.0, func(k: float, _t: float):
			return [spot + Vector3(0.35 - k * 0.25, 1.75, 3.0 - k * 0.7), spot + Vector3(0, 1.62, 0), 32.0, 0.0, 1.5])
	_lights(0.5)
	lamp.visible = false
	if wanted("globe"):
		_lights(0.55)
		var globe: Vector3 = stage._globe.global_position
		await film("globe", 2.0, func(k: float, _t: float):
			var e := k * k * k
			return [(globe + Vector3(1.6, 1.4, 9.0)).lerp(globe + Vector3(0, 0.25, 1.1), e), globe + Vector3(0, 0.05, 0), lerpf(38.0, 60.0, e), 0.12 * (1.0 - k), 6.0])
	_lights(1.0)
	stage.set_process(true)
	hero.life.feel("happy", 0.1)
	for id in range(1, 6): stage._toys[id].visual.visible = true
	await _classes()
	await _wardrobe()
	if wanted("end"):
		_dress_party(6)
		await wait(1.2)
		_later(0.5, func(): for id in 6: _later(id * 0.09, func(): stage.hop(id, true)))
		_later(2.6, func(): for id in 6: _later(id * 0.12, func(): stage.hop(id, id % 2 == 0)))
		await film("end", 5.0, func(k: float, _t: float):
			return [Vector3(lerpf(-0.8, 0.8, k), 5.0, 16.0 - k * 0.6), Vector3(0, 4.95, 0), 36.0, 0.0, 3.0])

## The five classes, each with a move of its own.
func _classes() -> void:
	if not wanted("classes"): return
	stage.set_process(false)
	var moves := ["1H_Melee_Attack_Slice_Diagonal", "2H_Melee_Attack_Chop", "Spellcast_Raise", "Dualwield_Melee_Attack_Slice", "Cheer"]
	for id in 5:
		for other in 6: stage._toys[other].visual.visible = other == id
		var toy: CharacterVisual = stage._toys[id].visual
		var at: Vector3 = toy.global_position
		toy.rotation.y = 0.2
		await wait(0.5)
		var anim: String = moves[id] if toy.anim.has_animation(moves[id]) else "Cheer"
		toy.once(anim, 0.85)
		toy.squash(-0.8)
		await film("class_%d" % id, 1.1, func(k: float, _t: float):
			return [at + Vector3(1.1 - k * 0.9, 1.15, 5.0 - k * 0.5), at + Vector3(0, 1.25, 0), 34.0, 0.05 - k * 0.05, 2.0])
	for other in 6: stage._toys[other].visual.visible = true
	stage.set_process(true)

## One toy, many outfits: a new one every quarter of a second.
func _wardrobe() -> void:
	if not wanted("wardrobe"): return
	const TRY := [
		{},
		{"look": {"hair": "mohawk", "hair_color": "pink", "top": "rogue", "legs": "rogue", "mood": "cheeky", "eyes": "sharp"}, "gear": ["letter_openers", "", ""]},
		{"look": {"hair": "curly", "hair_color": "blond", "hat": "crown", "top": "knight", "top_color": "grape", "legs": "knight", "cape": "knight", "cape_color": "grape", "mood": "happy", "skin": "cocoa"}, "gear": ["squire_blade", "", "ruby_gear"]},
		{"look": {"hair": "bun", "hair_color": "ink", "face": "round_glasses", "top": "mage", "legs": "mage", "back": "backpack", "mood": "calm", "skin": "honey"}, "gear": ["crayon_staff", "patchwork_robe", "tiny_top"]},
		{"look": {"hair": "none", "beard": "long", "hair_color": "white", "hat": "straw", "top": "barbarian", "top_color": "moss", "legs": "barbarian", "mood": "happy"}, "gear": ["toy_hatchet", "felt_vest", ""]},
		{"look": {"skin": "tin", "hair": "none", "horns": "antenna", "eyes": "button", "back": "wings", "top": "knight", "top_color": "ocean", "legs": "knight", "mood": "surprised", "key": "cog"}, "gear": ["ruler_greatsword", "button_mail", ""]},
		{"look": {"hair": "ponytail", "hair_color": "teal", "horns": "bunny", "neck": "bell", "top": "rogue", "top_color": "rose", "legs": "mage", "mood": "cheeky", "eyes": "sparkle"}, "gear": ["spark_wand", "ribbon_cloak", ""]},
		{"look": {"hair": "short", "beard": "moustache", "hat": "chef", "neck": "scarf", "top": "mage", "top_color": "cream", "legs": "knight", "mood": "happy", "shape": "chunky"}, "gear": ["crate_cleaver", "felt_vest", ""]},
		{"look": {"skin": "lilac", "hair": "long", "hair_color": "violet", "horns": "ram", "face": "eye_patch", "top": "barbarian", "legs": "barbarian", "cape": "barbarian", "mood": "grumpy"}, "gear": ["ruler_greatsword", "acorn_plate", "ruby_gear"]},
		{"look": {"hair": "bob", "hair_color": "blue", "hat": "beanie", "back": "balloon", "top": "rogue", "top_color": "honey", "legs": "rogue", "mood": "happy", "eyes": "round"}, "gear": ["tin_sword", "", "lucky_coin"]},
		{"look": {"hair": "swept", "hair_color": "silver", "face": "monocle", "hat": "top_hat", "neck": "bow_tie", "top": "mage", "top_color": "charcoal", "legs": "mage", "mood": "cheeky"}, "gear": ["squire_blade", "ribbon_cloak", ""]},
		{"look": {"skin": "mint", "hair": "pigtails", "hair_color": "ginger", "horns": "antlers", "neck": "ruff", "top": "knight", "legs": "knight", "cape": "mage", "mood": "happy", "eyes": "sparkle"}, "gear": ["crayon_staff", "acorn_plate", "marble_heart"]},
		{"look": {"hair": "none", "hat": "knight", "top": "knight", "legs": "knight", "cape": "knight", "cape_color": "teal", "mood": "grumpy", "eyes": "sharp", "shape": "chunky"}, "gear": ["squire_blade", "button_mail", ""]},
		{},
	]
	for id in range(1, 6): stage._toys[id].visual.visible = false
	stage.set_process(false)
	var at: Vector3 = stage._toys[0].visual.global_position
	for i in TRY.size():                       # once before, so nothing has to be built while filming
		_dress_party(6, TRY[i])
		await wait(0.1)
	var swap := func():
		for i in TRY.size():
			_dress_party(6, TRY[i])
			for id in range(1, 6): stage._toys[id].visual.visible = false
			var toy: CharacterVisual = stage._toys[0].visual
			toy.rotation.y = -0.35 + i * 0.07
			toy._end_one_shot()              # a small bounce instead of the usual hop
			toy._squash_speed = 5.0
			await wait(0.25)
	swap.call()
	await film("wardrobe", 3.6, func(k: float, _t: float):
		return [at + Vector3(0.5 - k * 0.9, 1.4, 5.3 - k * 0.7), at + Vector3(0, 1.32, 0), 34.0, 0.0, 2.0])
	for id in range(1, 6): stage._toys[id].visual.visible = true
	stage.set_process(true)
