extends "res://dev/balance_check.gd"
## Development only: players with a character of their own play a whole career alone: missions, finds, shop,
## perks, new worlds. They see with a person's delay, get distracted, and lose for real. What they do goes
## into a play diary, the same a person's game writes, so both can be compared (tools/sim/report.py).
##   LIMIT=600 tools/run --headless --fixed-fps 60 res://dev/sim_player_check.tscn -- --autopilot= --port=N --who=average --class=guard --missions=3 --seed=1 --diary=/abs/file.jsonl
##   [--body=-2,0,1]     height, weight and head, -2 to 2
##   [--level=10 --gear=1 --world=desert --difficulty=1]     one kind of mission, instead of a career
## Every number of a person is a guess until real diaries say better: change them in WHO only.

## react: seconds until a warning is understood (middle, spread). sees: share of the warnings noticed at all.
## rolls: share of quick things rolled through. tap: seconds between two blows. gadget: chance a second.
## ult: seconds until a ready ultimate is thought of. heals: part of the health below which an Oil Can is
## opened. keeps: how far a shooter stays away. idle: share of the time spent looking around.
const WHO := {
	"newcomer": {"react": [0.75, 0.25], "sees": 0.60, "rolls": 0.15, "tap": [0.22, 0.60], "gadget": 0.05, "ult": 9.0, "heals": 0.25, "keeps": 4.0, "idle": 0.15, "bold": 0.0, "sorts": 0.5},
	"average": {"react": [0.50, 0.15], "sees": 0.80, "rolls": 0.35, "tap": [0.12, 0.28], "gadget": 0.14, "ult": 4.0, "heals": 0.35, "keeps": 6.0, "idle": 0.06, "bold": 0.5, "sorts": 0.9},
	"expert": {"react": [0.33, 0.07], "sees": 0.95, "rolls": 0.70, "tap": [0.10, 0.20], "gadget": 0.30, "ult": 1.5, "heals": 0.45, "keeps": 7.5, "idle": 0.01, "bold": 1.0, "sorts": 1.0},
	## The first real person in a diary (24 December 2026, a Guard, four missions): rolls all the time, danger or
	## not, stays close, and keeps the ultimate for almost a minute.
	"roller": {"react": [0.30, 0.08], "sees": 0.95, "rolls": 0.75, "habit": 0.45, "tap": [0.10, 0.24], "gadget": 0.12, "ult": 50.0, "heals": 0.5, "keeps": 5.0, "idle": 0.02, "bold": 1.0, "sorts": 1.0},
	"greedy": {"react": [0.50, 0.15], "sees": 0.55, "rolls": 0.30, "tap": [0.10, 0.22], "gadget": 0.25, "ult": 1.0, "heals": 0.12, "keeps": 5.0, "idle": 0.01, "bold": 1.0, "sorts": 0.9}}

var _p: Dictionary = WHO.average
var _who := "average"
var _missions := 3
var _fixed := []              ## [world, difficulty] instead of a career
var _start := []              ## [level, rarity]
var _due := {}                ## warning -> when it is understood
var _ult_at := -1.0
var _idle_until := 0.0
var _stuck := 0.0
var _goal_far := INF
var _hard := 0
var _streak := 0

func _ready() -> void:
	var cls := "guard"
	var number := 1
	var level := 0
	var rarity := 0
	var world := ""
	var difficulty := 0
	var body := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--who="): _who = value
		elif arg.begins_with("--class="): cls = value
		elif arg.begins_with("--missions="): _missions = int(value)
		elif arg.begins_with("--seed="): number = int(value)
		elif arg.begins_with("--level="): level = int(value)
		elif arg.begins_with("--gear="): rarity = int(value)
		elif arg.begins_with("--world="): world = value
		elif arg.begins_with("--difficulty="): difficulty = int(value)
		elif arg.begins_with("--body="): body = value.split(",")
	Autopilot.world_id = ""
	_p = WHO[_who]
	await get_tree().process_frame
	get_tree().current_scene = null
	Engine.max_fps = 0
	Profile.data = Profile.fresh(cls)
	Profile.account.characters[Profile.account.current] = Profile.data
	for i in body.size():
		LookBody.set_step(Profile.data.look, LookBody.PARTS[i], int(body[i]))
	if level > 0:
		Profile.data.level = level
		_dress(cls, level, rarity)
		Profile.data.consumables = {"oil_can": 3, "firecracker": 2, "candy": 1, "spare_key": 1}
	if world != "":
		_fixed = [world, difficulty]
		Profile.account.beaten = {"forest": 1, "haunted": 1, "future": 1, "frozen": 1, "desert": 1, "table": 1}
	Lean.start()
	Net.host()
	await Autopilot.wait(0.5)
	Diary.write("who", [_who, cls, number])
	seed(number)
	for i in _missions:
		await _one_mission()
	print("SIM %s %s s%d | level %d, %d wins, best %s" % [_who, cls, number, Profile.data.level, Profile.data.wins, JSON.stringify(Profile.account.beaten)])
	get_tree().quit()

func _one_mission() -> void:
	_prepare()
	var where := _choose()
	var loading := Lean.busy()
	Net.start_mission(where[1], where[0])
	while Net.world == null or Net.world.local_player() == null or Net.world.realm == null:
		await get_tree().process_frame
	_world = Net.world
	_me = _world.local_player()
	Lean.world(_world)
	var ready := Lean.busy()
	var frame := Engine.get_physics_frames()
	_seen = {}
	_due = {}
	_rooms = {}
	_foe = null
	_ult_at = -1.0
	_stuck = 0.0
	var began: float = _world.now()
	var hurt := 0.0
	_hp = _me.hp
	var won := [false]
	var heard := func(victory: bool): won[0] = victory
	Net.mission_over.connect(heard, CONNECT_ONE_SHOT)
	while is_instance_valid(_world) and not _world.over:
		await get_tree().physics_frame
		if not is_instance_valid(_me) or _world.over:
			break
		var s: Dictionary = _world.sheets[1]
		hurt += maxf(_hp - s.hp, 0.0)
		_hp = s.hp
		if _world.now() - began > 1500.0:
			Diary.write("gave_up", [])
			_world.host_finish(false)
			break
		_live(get_physics_process_delta_time())
	_let_go_of_everything()
	var did := func(what: String) -> float: return _world.tally.of(1, what)
	print("ROLLS %.1f a minute, %.2f m/s on the way, %d blows rolled through, %d close calls" % [did.call("rolls") * 60.0 / (_world.now() - began), did.call("walked") / (_world.now() - began), did.call("dodged"), did.call("close_calls")])
	print("SPEED loading %d ms, then %.2f ms a frame, %.1f times real time" % [ready - loading, (Lean.busy() - ready) / maxi(Engine.get_physics_frames() - frame, 1), (Engine.get_physics_frames() - frame) * 1000.0 / 60.0 / maxf(Lean.busy() - ready, 1.0)])
	print("SIM %s %s | %s %s | %s in %d s, %d health lost of %d, level %d" % [_who, Profile.data["class"], where[0], GameData.DIFFICULTIES[where[1]], "won" if won[0] else "lost", _world.now() - began, hurt, _me.max_hp, Profile.data.level])
	_streak = maxi(_streak, 0) + 1 if won[0] else mini(_streak, 0) - 1
	await Autopilot.wait(4.0)
	Net.return_to_lobby()
	await Autopilot.wait(1.5)

# --- Between missions ------------------------------------------------------------------------

## Wears what is better, spends points, chooses paths, sells and buys: as much as this person cares.
func _prepare() -> void:
	for again in 4:
		var good := Profile.stronger()
		good.sort_custom(func(a, b): return Profile.gain(a) > Profile.gain(b))
		if good and randf() < _p.sorts:
			Profile.equip(good[0].uid)
	var perks: Array = Stats.perks(Profile.data["class"]).keys()
	for again in 60:
		if Profile.talent_points_free() <= 0 or randf() > _p.sorts:
			break
		var open := perks.filter(func(id): return Profile.why_not(id) == "")
		if open.is_empty():
			break
		Profile.change_talent(open.pick_random(), 1)
	for at in Profile.paths_waiting():
		Profile.choose_path(at, GameData.classes()[Profile.data["class"]].specs[str(at)].keys().pick_random())
	Profile.sell_many(Profile.sellable(1).map(func(item): return item.uid))
	for item in ["oil_can", "oil_can", "firecracker", "candy", "spare_key"]:
		if randf() < _p.sorts:
			Profile.buy_consumable(item)
	while Profile.data.gold > Profile.mystery_price() * (1.0 if _who == "greedy" else 2.5) and Profile.data.bag.size() < Profile.bag_size():
		Profile.buy_mystery_item()

## The next world not yet beaten; harder after a few easy wins, gentler after two losses.
func _choose() -> Array:
	if _fixed:
		return _fixed
	if _streak >= 2 and randf() < _p.bold:
		_hard = mini(_hard + 1, GameData.DIFFICULTIES.size() - 1)
		_streak = 0
	elif _streak <= -2:
		_hard = maxi(_hard - 1, 0)
		_streak = 0
	var open := GameData.WORLDS.filter(func(w): return Profile.is_unlocked(w))
	var fresh := open.filter(func(w): return int(Profile.account.beaten.get(w, 0)) <= _hard)
	return [fresh[0] if fresh else open.pick_random(), _hard]

# --- In a mission ----------------------------------------------------------------------------

func _live(delta: float) -> void:
	if _me.is_down():
		_steer(Vector3.ZERO)
		if Profile.count("spare_key") > 0 and randf() < delta * 1.5:
			_press("belt_4")
		return
	var state: Dictionary = _world.mission.state
	if state.is_empty() or _world.mission.films.holding() or _world.mission.scenes.on != "":
		_steer(Vector3.ZERO)
		return
	if state.fight == -1 or _world.living_enemies() == 0:
		_walk_on(delta)
		return
	_stuck = 0.0
	_think(delta)

## To the goal on foot, straight ahead. Whoever gets nowhere for a while is set there, and it is noted.
func _walk_on(delta: float) -> void:
	var goal: Variant = _world.mission.state.get("goal")
	if not goal is Vector3:
		_steer(Vector3.ZERO)
		return
	var to: Vector3 = (goal - _me.global_position) * Vector3(1, 0, 1)
	if _world.now() < _idle_until:
		_steer(Vector3.ZERO)
		return
	if randf() < delta * _p.idle:
		_idle_until = _world.now() + randf_range(1.0, 4.0)
	_steer(to.normalized() if to.length() > 0.7 else Vector3.ZERO)
	_stuck = _stuck + delta if to.length() > _goal_far - 0.2 else 0.0
	_goal_far = minf(_goal_far, to.length()) if _stuck > 0.0 else to.length()
	if _stuck > 3.0:
		Diary.write("helped_on", [snappedf(to.length(), 0.1)])
		Autopilot.follow_goal()
		_stuck = 0.0
		_goal_far = INF

func _think(delta: float) -> void:
	var now: float = _world.now()
	var at := _me.global_position
	var way := _escape(at)
	if way != Vector3.ZERO:
		_drop_string()
		_steer(way)
		if randf() < delta * 3.0 * _p.rolls:
			_press("dodge")
		return
	if _sudden(at) and randf() < _p.rolls:
		_press("dodge")
	if now < _idle_until:
		_steer(Vector3.ZERO)
		return
	if randf() < delta * _p.idle:
		_idle_until = now + randf_range(0.4, 1.5)
	if randf() < delta * _p.get("habit", 0.0):      # just because it feels faster
		_press("dodge")
	if _foe == null or not is_instance_valid(_foe) or _foe.is_dead() or randf() < delta * 0.3:
		_foe = Autopilot.nearest_foe()
	if _foe == null:
		_steer(Vector3.ZERO)
		return
	var to := (_foe.global_position - at) * Vector3(1, 0, 1)
	_me.aim_override = to.rotated(Vector3.UP, randfn(0.0, 0.05 / maxf(_p.sees, 0.2)))
	var shoots: bool = _me.moves[0].has("bolt")
	var reach := 1.4 + _foe.body_radius
	if shoots:
		reach = _p.keeps + 2.0
		var side := to.cross(Vector3.UP).normalized() * (1.0 if int(now / 3.0) % 2 == 0 else -1.0)
		var back := _p.keeps as float
		_steer(to.normalized() if to.length() > reach else _inward(at, side - to.normalized()) if to.length() < back else side * 0.7)
	else:
		_steer(to.normalized() if to.length() > reach else Vector3.ZERO)
	var near := to.length() < reach + 1.2
	if Charge.is_bow(_me.weapon):
		_draw(near)
	_tap -= delta
	if _tap <= 0.0:
		_tap = randf_range(_p.tap[0], _p.tap[1])
		if near and not Charge.is_bow(_me.weapon):
			_press("attack")
	if near and randf() < delta * _p.gadget:
		_press(["ability_1", "ability_2"].pick_random())
	if _hp < _me.max_hp * _p.heals and randf() < delta * 2.0:
		_press("belt_1")
	if near and randf() < delta * 0.03:
		_press("belt_2")
	if _me.ult < 1.0:
		_ult_at = -1.0
	elif _ult_at < 0.0:
		_ult_at = now + randfn(_p.ult, _p.ult * 0.3)
	elif near and now > _ult_at:
		_ult_at = now + 1.0
		_press("ultimate")

func _drop_string() -> void:
	if Input.is_action_pressed("attack"):
		Autopilot.hold("attack", false)

func _let_go_of_everything() -> void:
	_steer(Vector3.ZERO)
	_drop_string()

## Like a person: a warning is noticed or not, understood a moment after it appears or after stepping on
## it, and then left at once. The balance player waits until the last half second instead.
func _escape(at: Vector3) -> Vector3:
	var now: float = _world.now()
	for node in get_tree().get_nodes_in_group("foe_things"):
		var mark := node as FoeMark
		if node is FoeMarble:
			mark = node._mark if is_instance_valid(node._mark) else null
		if mark == null:
			if node is FutureBlock and not node._landed and node.covers(at) and _knows(node, now):
				return _inward(at, at - node.global_position)
			if node is DesertGlare and node.is_hot() and ((at - node.global_position) * Vector3(1, 0, 1)).length() < DesertGlare.RADIUS + 1.0 and _knows(node, now):
				return _inward(at, at - node.global_position)
			continue
		if mark._done or not Diary.covers(mark, at) or not _knows(mark, now):
			continue
		var p := mark.to_local(at) * Vector3(1, 0, 1)
		match mark._shape:
			"circle": return _inward(at, at - mark.global_position)
			"fan": return _inward(at, at - mark.global_position if mark._b < 200.0 else mark.global_position - at)
			"lane": return _inward(at, mark.global_basis.x * (1.0 if p.x >= 0.0 else -1.0))
	return Vector3.ZERO

func _knows(node: Node, now: float) -> bool:
	var id := node.get_instance_id()
	if not _due.has(id):
		_due[id] = now + maxf(randfn(_p.react[0], _p.react[1]), 0.18) if randf() < _p.sees else INF
	return now >= _due[id]
