extends Node
## Development only: a middling player plays whole missions alone, much faster than real time, to
## compare how hard the worlds are. It attacks most of the time, sees about three marks in four,
## and leaves them late. A bow is let go near the right moment, not always in it. With --style=hold it
## never lets go of the attack button.
##   timeout 300 tools/run --headless res://dev/balance_check.tscn -- --autopilot= --port=N --world=haunted [--difficulty=0] [--seed=21] [--class=guard] [--style=hold] [--fine]
## Time moves in steps of 0.2 s, too coarse for bows, fast shots and timing: compare those with --fine (0.05 s).
## Prints one line per room: seconds, hits, health lost, times down. Chance matters a lot, so try several seeds.

const SPEED := 12.0
const NOTICES := 0.75        ## share of the marks it reacts to
const LATE := 0.5            ## seconds before the blow when it starts to leave
const ROLLS := 0.4           ## share of the waves, beams and bolts it rolls through

var _me: Player
var _world: Node
var _seen := {}              ## mark -> does it notice this one
var _tap := 0.0
var _hp := 0.0
var _now := {}               ## the room being played
var _rooms := {}             ## "2 fight" -> _now
var _foe: Enemy
var _holds := false          ## --style=hold
var _let_go := -1.0          ## when it means to let go of the string

func _ready() -> void:
	var world := "forest"
	var difficulty := 0
	var number := 21
	var cls := "guard"
	var level := 0
	var rarity := -1
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--world="): world = value
		elif arg.begins_with("--difficulty="): difficulty = int(value)
		elif arg.begins_with("--seed="): number = int(value)
		elif arg.begins_with("--class="): cls = value
		elif arg == "--fine": Engine.physics_ticks_per_second = 240
		elif arg == "--style=hold": _holds = true
		elif arg.begins_with("--level="): level = int(value)       # of the toy
		elif arg.begins_with("--gear="): rarity = int(value)       # 0..3: wears something of this rarity and its own level
	await get_tree().process_frame
	get_tree().current_scene = null
	Engine.max_fps = 0
	Engine.max_physics_steps_per_frame = 60
	Profile.data = Profile.fresh(cls)
	Profile.data.level = level if level > 0 else 1 + difficulty * 4
	if rarity >= 0:
		_dress(cls, Profile.data.level, rarity)
	Net.host()
	await get_tree().create_timer(0.3).timeout
	seed(number)
	Profile.data.consumables = {"oil_can": 3, "firecracker": 2, "candy": 1, "spare_key": 0}
	Net.mission = {"seed": number, "difficulty": difficulty, "world": world, "modifier": "", "run": 1, "boss": GameData.known_boss(world, Autopilot.boss_id) if Autopilot.boss_id != "" else GameData.world(world).boss,
		"level": GameData.enemy_level(world, difficulty, Net.party_level())}
	print("BALANCE toy level %d, enemies level %d, own damage x%.2f, health %d" % [Profile.data.level, Net.mission.level, Stats.might(Stats.compute(Profile.loadout()), Stats.compute(Profile.loadout()).own[0]), Stats.compute(Profile.loadout()).max_hp])
	Net.phase = "mission"
	Net._enter_phase()
	while Net.world == null or Net.world.local_player() == null:
		await get_tree().process_frame
	_world = Net.world
	_me = _world.local_player()
	Engine.time_scale = SPEED
	await _play()
	_report(world, difficulty)
	get_tree().quit()

## Middling things of the toy's own level, and its perk points spent from the top down.
func _dress(cls: String, level: int, rarity: int) -> void:
	seed(5)
	var like: String = GameData.classes()[cls].favorite
	for slot in ["weapon", "armor", "charm", "hat"]:
		for id: String in GameData.items():
			var kind: Dictionary = GameData.items()[id]
			if kind.slot == slot and (slot != "weapon" or kind.moves == like):
				var item := Loot.make(id, rarity, level)
				Profile.data.bag.append(item)
				Profile.build().equip[slot] = item.uid
				break
	for perk in Stats.perks(cls):
		while Profile.talent_points_free() > 0 and Profile.talent(perk) < int(Stats.perks(cls)[perk].max):
			var had := Profile.talent(perk)
			Profile.change_talent(perk, 1)
			if Profile.talent(perk) == had: break

func _play() -> void:
	var before := ""
	var last := _world.now() as float
	var step := 0.0
	while not _world.over and _world.now() < 1500.0:
		await get_tree().physics_frame
		if not is_instance_valid(_me) or _world.over:
			break
		var state: Dictionary = _world.mission.state
		var fighting: bool = state.fight != -1
		var kind := "%d %s" % [state.at, _world.realm.plan.islands[state.at].kind]
		if fighting and kind != before:
			before = kind
			_now = {"time": 0.0, "hits": 0, "lost": 0.0, "down": 0}
			_rooms[kind] = _now
		var delta: float = _world.now() - last
		last = _world.now()
		if not fighting:
			_steer(Vector3.ZERO)
			_hp = _world.sheets[1].hp
			# Rooms are linked by safe paths; walking them says nothing about the fights.
			step -= delta
			if step <= 0.0:
				step = 0.35
				Autopilot.follow_goal()
			continue
		_now.time += delta
		_count()
		if _world.living_enemies() > 0:
			_think(delta)
	_steer(Vector3.ZERO)

func _count() -> void:
	var s: Dictionary = _world.sheets[1]
	if s.hp < _hp - 0.4:
		_now.hits += 1
		_now.lost += _hp - s.hp
	_hp = s.hp
	if s.down:
		_now.down += 1
		_world._host_revive(1, 1.0)
		_hp = s.stats.max_hp

func _think(delta: float) -> void:
	_tap -= delta
	var at := _me.global_position
	var way := _escape(at)
	if way != Vector3.ZERO:
		_steer(way)
		if randf() < delta * 2.0:
			_press("dodge")
		return
	if _sudden(at) and randf() < ROLLS:
		_press("dodge")
	if _foe == null or not is_instance_valid(_foe) or _foe.is_dead() or randf() < delta * 0.3:
		_foe = Autopilot.nearest_foe()
	if _foe == null:
		_steer(Vector3.ZERO)
		return
	var to := (_foe.global_position - at) * Vector3(1, 0, 1)
	_me.aim_override = to
	var reach := 7.0 if _me.moves[0].has("bolt") else 1.4 + _foe.body_radius
	_steer(to.normalized() if to.length() > reach else Vector3.ZERO)
	var near := to.length() < reach + 1.2
	if _holds or Charge.is_bow(_me.weapon):
		_draw(near)
	if _tap <= 0.0:
		_tap = randf_range(0.15, 0.5)
		if near and not _holds and not Charge.is_bow(_me.weapon):
			_press("attack")
		if randf() < 0.05:
			_press(["ability_1", "ability_2"].pick_random())
		if _hp < 40.0 and randf() < 0.5:
			_press("belt_1")
		if _me.ult >= 1.0 and randf() < 0.3:
			_press("ultimate")

## Holds the button, and lets go of a string about when it should.
func _draw(near: bool) -> void:
	var held := Input.is_action_pressed("attack")
	if near and not held:
		_let_go = Charge.drawn(_me.haste()) + randfn(0.1, 0.12)
		Autopilot.hold("attack", true)
	elif held and (not near or not _holds and _me.charge.time >= _let_go):
		Autopilot.hold("attack", false)
	Input.flush_buffered_events()      # many steps go by between two frames here

## Which way out of the mark it stands on, if it has noticed it and there is little time left.
func _escape(at: Vector3) -> Vector3:
	for node in get_tree().get_nodes_in_group("foe_things"):
		var mark := node as FoeMark
		if node is FoeMarble:
			mark = node._mark if is_instance_valid(node._mark) else null
		if node is FutureBlock:
			if not _seen.has(node.get_instance_id()):
				_seen[node.get_instance_id()] = randf() < NOTICES
			if _seen[node.get_instance_id()] and not node._landed and node._wait - node._age < LATE and node.covers(at):
				return _inward(at, at - node.global_position)
			continue
		if node is DesertGlare and node.is_hot() and ((at - node.global_position) * Vector3(1, 0, 1)).length() < DesertGlare.RADIUS + 1.0:
			return _inward(at, at - node.global_position)
		if mark == null or mark._done:
			continue
		var id := mark.get_instance_id()
		if not _seen.has(id):
			_seen[id] = randf() < NOTICES
		if not _seen[id] or mark._time - mark._age > LATE:
			continue
		var p := mark.to_local(at) * Vector3(1, 0, 1)
		match mark._shape:
			"circle":
				if p.length() < mark._a + 0.5:
					return _inward(at, at - mark.global_position)
			"fan":
				if p.length() < mark._a + 0.5 and absf(rad_to_deg(atan2(p.x, p.z))) < mark._b / 2.0 + 8.0:
					return _inward(at, at - mark.global_position if mark._b < 200.0 else mark.global_position - at)
			"lane":
				if p.z > -0.5 and p.z < mark._a + 0.5 and absf(p.x) < mark._b / 2.0 + 0.5:
					return _inward(at, mark.global_basis.x * (1.0 if p.x >= 0.0 else -1.0))
	return Vector3.ZERO

## Never over the edge.
func _inward(at: Vector3, way: Vector3) -> Vector3:
	way = (way * Vector3(1, 0, 1)).normalized()
	if way == Vector3.ZERO:
		way = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var plan: LevelPlan = _world.realm.plan
	var room: int = _world.mission.state.at
	if not plan.inside(room, at + way * 2.0, 0.6):
		way = (way + (plan.islands[room].center - at).normalized() * 1.5).normalized()
	return way

## Something without a mark is about to touch it. True once for each thing.
func _sudden(at: Vector3) -> bool:
	for node in get_tree().get_nodes_in_group("foe_things"):
		var id := node.get_instance_id()
		if _seen.has(id):
			continue
		var from: Vector3 = (at - node.global_position) * Vector3(1, 0, 1) if node is Node3D else Vector3.INF
		var near := false
		if node is FoeWave:
			near = from.length() - node._radius < 1.3 and from.length() > node._radius
		elif node is FoeVolley:
			near = range(node._angles.size()).any(func(i): return not node._gone.has(i) and (from - node._offset(i)).length() < 1.5)
		elif node is FutureSweep and node._age > node._warn:
			for beam: Node3D in node._beams:
				var p := from.rotated(Vector3.UP, -beam.get_parent().global_rotation.y)
				near = near or p.z > 0.0 and absf(p.x) < 1.4
			if near:
				_seen[id] = true
				get_tree().create_timer(1.2).timeout.connect(func(): _seen.erase(id))      # it comes round again
				return true
		if near:
			_seen[id] = true
			return true
	for shot: Shot in _world._shots.values():
		if shot.is_foes() and not _seen.has(shot.get_instance_id()) and shot.global_position.distance_to(at + Vector3.UP) < 1.8:
			_seen[shot.get_instance_id()] = true
			return true
	return false

func _steer(way: Vector3) -> void:
	var local := way.rotated(Vector3.UP, -GameCamera.YAW)
	Autopilot._steer(local.x, local.z)

func _press(action: String) -> void:
	Autopilot.tap(action)

func _report(world: String, difficulty: int) -> void:
	_rooms.sort()
	var total := {"time": 0.0, "hits": 0, "lost": 0.0, "down": 0}
	for room: String in _rooms:
		for key: String in total:
			total[key] += _rooms[room][key]
	_rooms["MISSION" if _world.over else "UNFINISHED"] = total
	for room: String in _rooms:
		var r: Dictionary = _rooms[room]
		print("BALANCE %-8s %-7s %-9s %4d s  %3d hits  %5.0f health  %2d down" % [world, GameData.DIFFICULTIES[difficulty], room, r.time, r.hits, r.lost, r.down])
