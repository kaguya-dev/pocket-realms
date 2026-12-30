extends "res://dev/balance_check.gd"
## Development only: players with a character of their own play a whole career alone: missions, finds, shop,
## perks, new worlds. They see with a person's delay, get distracted, and lose for real. What they do goes
## into the same file a playtester's game writes, so both can be compared (tools/telemetry/report.py --players).
##   LIMIT=600 tools/run --headless --fixed-fps 60 res://dev/sim_player_check.tscn -- --autopilot= --port=N --who=average --class=guard --missions=3 --seed=1 --telemetry=/abs/file.prdata
##   [--body=-2,0,1]     height, weight and head, -2 to 2
##   [--level=10 --gear=1 --world=desert --difficulty=1]     one kind of mission, instead of a career
##   [--fit --charm=ruby_gear --cans=9]      sturdy things and perks, as somebody who knows the game wears them; a charm; Oil Cans
##   --fixed-fps 30 with --hz=30: lean runs, a little coarser, for long lists (tools/sim/batch)
##   --boss=b_chef --world=forest --level=15     only that boss's fight, everybody at full health in its room
##   --hard                          Hardcore: one life each
##   --party=3 on one, --join=2 and --join=3 on two others with the same --port: a party, each a program of its own.
##   These need the clock on the wall, so no --fixed-fps; --pace=2 runs everything twice as fast.
## The host prints one HEAL line per mission: where everybody's life came from, what the shields took, how every
## fight room went (see tools/sim/ladder and tools/sim/goals).
## Every number of a person is a guess until real diaries say better: change them in WHO only.

## react: seconds until a warning is understood (middle, spread). sees: share of the warnings noticed at all.
## rolls: share of quick things rolled through. tap: seconds between two blows. gadget: chance a second.
## ult: seconds until a ready ultimate is thought of. heals: part of the health below which an Oil Can is
## opened. keeps: how far a shooter stays away. idle: share of the time spent looking around.
## The own shield: back: chance to step away when it breaks with foes close. space: metres they want between
## them and the foes meanwhile. weave: part of the time spent circling a foe within reach instead of standing. again: part of the shield they wait for before going in again. patience: seconds
## after which they go in again whatever the shield says.
const Brain := preload("res://dev/arena_brain.gd")
const WHO := {
	## Somebody who has played for weeks: the hands of arena_brain.gd, tuned by a search (stratarena). They see what a person
	## sees, a person's delay late, and lose. Between the fights and at the shop they are like the expert.
	"master": {"react": [0.27, 0.04], "sees": 1.0, "rolls": 0.7, "tap": [0.10, 0.20], "gadget": 0.30, "ult": 1.5, "heals": 0.45, "keeps": 7.0, "idle": 0.0, "bold": 1.0, "sorts": 1.0, "back": 0.0, "space": 5.0, "again": 0.6, "patience": 4.0},
	## A good player on an ordinary evening: the same hands, but slower, less exact, and one warning in eight goes unseen.
	"skilled": {"react": [0.38, 0.06], "slip": 0.10, "misses": 0.12, "every": 0.14, "sees": 0.88, "rolls": 0.6, "tap": [0.10, 0.24], "gadget": 0.25, "ult": 3.0, "heals": 0.4, "keeps": 7.0, "idle": 0.02, "bold": 1.0, "sorts": 1.0, "back": 0.0, "space": 5.0, "again": 0.6, "patience": 4.0},
	"newcomer": {"react": [0.75, 0.25], "sees": 0.60, "rolls": 0.15, "tap": [0.22, 0.60], "gadget": 0.05, "ult": 9.0, "heals": 0.25, "keeps": 4.0, "idle": 0.15, "bold": 0.0, "sorts": 0.5, "back": 0.35, "space": 4.0, "again": 0.3, "patience": 6.0},
	"average": {"react": [0.50, 0.15], "sees": 0.80, "rolls": 0.35, "tap": [0.12, 0.28], "gadget": 0.14, "ult": 4.0, "heals": 0.35, "keeps": 6.0, "idle": 0.06, "bold": 0.5, "sorts": 0.9, "back": 0.65, "space": 5.0, "again": 0.5, "patience": 8.0},
	"expert": {"react": [0.33, 0.07], "sees": 0.95, "rolls": 0.70, "tap": [0.10, 0.20], "gadget": 0.30, "ult": 1.5, "heals": 0.45, "keeps": 7.5, "idle": 0.01, "bold": 1.0, "sorts": 1.0, "back": 0.85, "space": 5.5, "again": 0.6, "patience": 8.0},
	## The first real person in a diary (24 December 2026, a Guard, four missions): rolls all the time, danger or
	## not, stays close, and keeps the ultimate for almost a minute.
	"roller": {"react": [0.30, 0.08], "sees": 0.95, "rolls": 0.75, "habit": 0.45, "tap": [0.10, 0.24], "gadget": 0.12, "ult": 50.0, "heals": 0.5, "keeps": 5.0, "idle": 0.02, "bold": 1.0, "sorts": 1.0, "back": 0.5, "space": 4.5, "again": 0.4, "patience": 6.0},
	## The owner of the game, fitted to their play data of 27 December 2026 (0.7.1, Tin Guard alone, nine missions):
	## about 30 rolls and 7 gadgets a minute of fighting, 3.4 presses of attack a second, 1.5 m from the foe, 0.25 s
	## until they move, the ultimate a minute after it is ready, two Oil Cans a mission. The shield numbers are a
	## guess: 0.7.1 had none.
	"owner-like": {"react": [0.14, 0.05], "sees": 0.95, "rolls": 0.48, "habit": 0.06, "weave": 0.85, "tap": [0.10, 0.20], "gadget": 0.21, "ult": 60.0, "heals": 0.4, "keeps": 5.0, "idle": 0.04, "bold": 1.0, "sorts": 1.0, "back": 0.6, "space": 4.5, "again": 0.4, "patience": 7.0},
	"greedy": {"react": [0.50, 0.15], "sees": 0.55, "rolls": 0.30, "tap": [0.10, 0.22], "gadget": 0.25, "ult": 1.0, "heals": 0.12, "keeps": 5.0, "idle": 0.01, "bold": 1.0, "sorts": 0.9, "back": 0.25, "space": 4.0, "again": 0.25, "patience": 5.0}}

var _p: Dictionary = WHO.average
var _brain: Brain
var _who := "average"
var _missions := 3
var _fixed := []              ## [world, difficulty] instead of a career
var _start := []              ## [level, rarity]
var _ult_at := -1.0
var _idle_until := 0.0
var _stuck := 0.0
var _goal_far := INF
var _shops := not "--no-shop" in OS.get_cmdline_user_args()
var _skipped := []            ## offers that could not be reached
var _at_stall := 0.0
var _hard := 0
var _streak := 0
var _party := 1
var _join := 0
var _lowest := 1.0
var _foes := 0                ## --foes: their level, whatever the world and the difficulty say
var _rule := ""
var _rung := -1             ## --rung: the mission of this boss of the world, 0 to 3
var _boss := ""              ## --boss: straight to this boss
var _seen_hp := {}            ## player id -> {half, up, low}: seconds below half health and seconds standing, in fights
var _hardcore := false
var _pace_asked := 1.0        ## --pace
var _fights := {}             ## island number -> {low, lost, secs}: the lowest health of anybody, health this player lost
var _shield := 0.0            ## own shield a moment ago
var _back_at := INF           ## when stepping back begins, after a moment to notice
var _back_till := -1.0
var _turn := 1.0              ## which way round an edge
var _backs := 0
var _oil_till := 0.0
var _back_secs := 0.0
var _wound_at := {}            ## something an Engineer built -> when it was last wound up

func _ready() -> void:
	var cls := "guard"
	var number := 1
	var level := 0
	var rarity := 0
	var world := ""
	var difficulty := 0
	var charm := ""
	var fit := false
	var cans := 3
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
		elif arg.begins_with("--charm="): charm = value
		elif arg == "--fit": fit = true
		elif arg.begins_with("--cans="): cans = int(value)
		elif arg.begins_with("--foes="): _foes = int(value)
		elif arg.begins_with("--rung="): _rung = int(value)
		elif arg.begins_with("--rule="): _rule = value
		elif arg.begins_with("--boss="): _boss = value
		elif arg == "--hard": _hardcore = true
		elif arg.begins_with("--party="): _party = int(value)
		elif arg.begins_with("--join="): _join = int(value)
		elif arg.begins_with("--pace="):
			_pace_asked = float(value)
			Engine.time_scale = _pace_asked
			Engine.physics_ticks_per_second = roundi(60.0 * float(value))
			Engine.max_physics_steps_per_frame = 16
		elif arg.begins_with("--hz="):       # with the same --fixed-fps: lean runs, half the work at 30
			Engine.physics_ticks_per_second = int(value)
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
		Profile.data.consumables = {"oil_can": cans, "firecracker": 2, "candy": 1, "spare_key": 1}
		if charm != "":
			var worn := Loot.make(charm, rarity, level)
			Profile.data.bag.append(worn)
			Profile.build().equip.charm = worn.uid
		if fit:
			_wear_well(rarity)
	if cls == "engineer":      # with two pieces the post is worth a place; before that the wall
		Profile.build().abilities = ["turret", "oil_post" if Profile.data.level >= Engineer.SECOND else "spring_wall"]
	if world != "":
		_fixed = [world, difficulty]
		Profile.account.beaten = {"forest": 1, "haunted": 1, "future": 1, "frozen": 1, "desert": 1, "table": 1, "library": 1}
	Lean.start()
	if _join > 0:
		seed(number * 10 + _join)
		await _be_guest()
		return
	var refused := Net.host()
	if refused != "":      # somebody else's test has the port: say so and go, another one is tried
		print(refused)
		get_tree().quit(1)
		return
	await Autopilot.wait(0.5)
	Diary.write("who", [_who, cls, number])
	Telemetry.mark_test([_who, cls, number])
	seed(number)
	for i in _missions:
		await _one_mission()
	print("SIM %s %s s%d | level %d, %d wins, best %s" % [_who, cls, number, Profile.data.level, Profile.data.wins, JSON.stringify(Profile.account.beaten)])
	get_tree().quit()

func _one_mission() -> void:
	_prepare()
	while Net.players.size() < _party:
		await get_tree().process_frame
	await Autopilot.wait(1.0 if _party > 1 else 0.0)
	var where := _choose()
	var loading := Lean.busy()
	if _rung >= 0:      # as if the ones before were beaten
		for i in 4:
			Profile.account.medals[Progress.rungs(where[0])[i]] = int(i < _rung)
	Net.start_mission(where[1], where[0], _rule, _hardcore)
	if _foes > 0:
		Net.mission.level = _foes
	_seen_hp = {}
	_fights = {}
	_backs = 0
	_back_secs = 0.0
	var from_level: int = Profile.data.level
	_skipped = []
	_at_stall = 0.0
	if _shops:      # savings of two missions
		Profile.data.gold = maxi(Profile.data.gold, 2 * Prices.at(Prices.MISSION, Profile.data.level))
	while Net.world == null or Net.world.local_player() == null or Net.world.realm == null:
		await get_tree().process_frame
	_enter()
	if _boss != "":
		await _to_the_boss()
	var ready := Lean.busy()
	var frame := Engine.get_physics_frames()
	var clock := Time.get_ticks_usec()
	var began: float = _world.now()
	var hurt := 0.0
	var fought := 0.0
	_hp = _me.hp
	var won := [false]
	var heard := func(victory: bool): won[0] = victory
	Net.mission_over.connect(heard, CONNECT_ONE_SHOT)
	while is_instance_valid(_world) and not _world.over:
		await get_tree().physics_frame
		if not is_instance_valid(_me) or _world.over:
			break
		var s: Dictionary = _world.sheets[1]
		var lost := maxf(_hp - s.hp, 0.0)
		hurt += lost
		_hp = s.hp
		if not s.down:
			_lowest = minf(_lowest, s.hp / s.stats.max_hp)
		if _world.living_enemies() > 0 and _world.mission.state.get("fight", -1) != -1:
			fought += get_physics_process_delta_time()
			var room: Dictionary = _fights.get_or_add(int(_world.mission.state.at), {"low": 1.0, "lost": 0.0, "secs": 0.0})
			room.secs += get_physics_process_delta_time()
			room.lost += lost / s.stats.max_hp
			for id in _world.sheets:
				room.low = minf(room.low, maxf(_world.sheets[id].hp / _world.sheets[id].stats.max_hp, 0.0))
			for id in _world.sheets:
				var one: Dictionary = _world.sheets[id]
				var seen: Dictionary = _seen_hp.get_or_add(id, {"half": 0.0, "up": 0.0, "low": 1.0})
				if not one.down:
					var part: float = one.hp / one.stats.max_hp
					seen.up += get_physics_process_delta_time()
					seen.half += get_physics_process_delta_time() if part < 0.5 else 0.0
					seen.low = minf(seen.low, part)
		if "--progress" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 6000 == 0:
			var m: Dictionary = _world.mission.state
			print("PROGRESS %d s, room %s, fight %s, %d foes, health %d of %d, down %s, at %s, foe %s, held %s %s" % [_world.now() - began, m.get("at"), m.get("fight"), _world.living_enemies(), s.hp, s.stats.max_hp, s.down, _me.global_position.round(),
				[_foe.kind, _foe.global_position.round(), roundi(_foe.hp)] if is_instance_valid(_foe) else [], _world.mission.films.holding(), _world.mission.scenes.on])
		if _world.now() - began > 2400.0:
			Diary.write("gave_up", [])
			_world.host_finish(false)
			break
		_live(get_physics_process_delta_time())
	_let_go_of_everything()
	var did := func(what: String) -> float: return _world.tally.of(1, what)
	print("ROLLS %.1f a minute, %.2f m/s on the way, %d blows rolled through, %d close calls" % [did.call("rolls") * 60.0 / (_world.now() - began), did.call("walked") / (_world.now() - began), did.call("dodged"), did.call("close_calls")])
	_speed(_world.now() - began, Engine.get_physics_frames() - frame, Lean.busy() - ready, (Time.get_ticks_usec() - clock) / 1000.0, ready - loading)
	print("SIM %s %s | %s %s | %s in %d s, %d health lost of %d, level %d" % [_who, Profile.data["class"], where[0], GameData.DIFFICULTIES[where[1]], "won" if won[0] else "lost", _world.now() - began, hurt, _me.max_hp, Profile.data.level])
	var rooms := []
	for at in _fights:
		rooms.append({"room": at, "kind": _world.realm.plan.islands[at].kind, "low": snappedf(_fights[at].low, 0.01), "lost": snappedf(_fights[at].lost, 0.01), "secs": roundi(_fights[at].secs)})
	var all := []
	for id in _world.sheets:
		var had: Dictionary = {}
		for from in _world.healing.got.get(id, {}):
			had[from] = snappedf(_world.healing.got[id][from], 0.1)
		all.append({"class": _world.sheets[id]["class"], "max": roundi(_world.sheets[id].stats.max_hp), "leech": snappedf(_world.sheets[id].stats.lifesteal, 0.0001), "got": had, "half": snappedf(_seen_hp.get(id, {}).get("half", 0.0) / maxf(_seen_hp.get(id, {}).get("up", 0.0), 1.0), 0.001), "low": snappedf(_seen_hp.get(id, {}).get("low", 1.0), 0.01), "hurt": roundi(_world.tally.of(id, "hurt")), "soaked": roundi(_world.tally.of(id, "soaked")), "cans": Healing.cans() - int(_world.sheets[id].cans), "damage": roundi(_world.tally.of(id, "damage")),
			"armor": snappedf(_world.sheets[id].stats.armor, 0.01), "downs": int(_world.tally.of(id, "downs")), "snacks": int(_world.tally.of(id, "snacks"))})
	print("HEAL ", JSON.stringify({"who": _who, "world": where[0], "difficulty": where[1], "won": won[0], "secs": roundi(_world.now() - began), "fought": roundi(fought), "foes": _world.level, "rule": _rule, "gold": Profile.run.gold, "spent": Profile.run.spent, "boss": Net.mission.boss, "hunts": [_world.hunt.began, _world.hunt.turned] if "hunt" in _world else [], "hard": _hardcore, "backs": _backs, "back_secs": roundi(_back_secs), "rooms": rooms, "from_level": from_level,
		"level": Profile.data.level, "party": _world.sheets.size(), "lowest": snappedf(_lowest, 0.01), "players": all}))
	_streak = maxi(_streak, 0) + 1 if won[0] else mini(_streak, 0) - 1
	await Autopilot.wait(4.0)
	Net.return_to_lobby()
	await Autopilot.wait(1.5)

## How fast it ran, in seconds of the game, never in frames: a game stuck in slow motion computes many frames and gets
## nowhere. Ultimates and films slow it down for a moment; a whole mission that takes far more steps than its seconds need is broken.
func _speed(secs: float, steps: int, busy: float, wall: float, loading: float) -> void:
	var wanted := Engine.physics_ticks_per_second / (_pace_asked * Modifiers.pace())
	var needed := steps / maxf(secs, 0.01)
	print("SPEED loading %d ms, then %.1f game seconds a second of processor time and %.1f a second on the wall; %.1f steps a game second (%.1f are normal), %.2f ms a step, time scale %.2f at the end" % [loading,
		secs * 1000.0 / maxf(busy, 1.0), secs * 1000.0 / maxf(wall, 1.0), needed, wanted, busy / maxi(steps, 1), Engine.time_scale])
	if secs > 20.0 and needed > wanted * 1.5:
		print("FAIL  the game ran in slow motion: %.1f steps a game second instead of %.1f" % [needed, wanted])

## Everybody into the arena, then the mission goes on as if they had walked there.
func _to_the_boss() -> void:
	while _world.mission.state.get("stages", 0) == 0 or not _world.mission._running or _world.players.size() < _party:
		await get_tree().process_frame
	await Autopilot.wait(1.0)
	var mission: Mission = _world.mission
	_world.realm.plan.world.boss = _boss
	Net.mission.boss = _boss
	for id in _world.sheets:
		var pos: Vector3 = _world.realm.plan.boss_spot * Vector3(1, 0, 1) + Vector3(Net.players[id].slot * 1.5 - 1.5, 0.1, 8.0)
		_world.sheets[id].pos = pos
		Net.world_event.rpc("mission_pull", [id, pos])
	mission.state.stage = mission.state.stages - 1
	mission.state.next = _world.realm.plan.arena
	mission._arrive(_world.realm.plan.arena)

func _enter() -> void:
	_world = Net.world
	_me = _world.local_player()
	Lean.world(_world)
	_p = WHO[_who].duplicate(true)
	for what in ["react", "tap"]:      # Turbo runs the game's clock faster, not the player's nerves
		_p[what] = _p[what].map(func(secs): return secs * Modifiers.pace())
	_sense = BotSense.new(_world, _p)
	_brain = Brain.new(Brain.champion()) if _who in ["master", "skilled"] else null
	if _brain:
		_brain.rng.seed = randi()
		_brain.rush = Modifiers.pace()
		_brain.react = WHO[_who].react[0]
		_brain.slip = _p.get("slip", Brain.SLIP)
		_brain.misses = _p.get("misses", 0.0)
		_brain.every = _p.get("every", Brain.EVERY)
		for arg in OS.get_cmdline_user_args():      # --numbers=stand:1.2,roll:0.3 other numbers than the champion's
			if arg.begins_with("--numbers="):
				for one in arg.get_slice("=", 1).split(","): _brain.p[one.get_slice(":", 0)] = float(one.get_slice(":", 1))
		_brain.begin(_world, _me)
	_rooms = {}
	_foe = null
	_ult_at = -1.0
	_stuck = 0.0
	_lowest = 1.0
	_calm()

## Armour, hat and perks as somebody chooses them who has played for a while: sturdy first, some life on hit.
func _wear_well(rarity: int) -> void:
	var level: int = Profile.data.level
	for slot in {"armor": "acorn_plate", "hat": "cozy_beanie"}:
		var item := Loot.make({"armor": "acorn_plate", "hat": "cozy_beanie"}[slot], rarity, level)
		Profile.data.bag.append(item)
		Profile.build().equip[slot] = item.uid
	Profile.data.branches = ["body", "tricks"]
	Profile.build().talents = {}
	var own: Array = GameData.classes()[Profile.data["class"]].perks.keys().filter(func(id): return not GameData.classes()[Profile.data["class"]].perks[id].has("ult"))
	for plan in [[own.slice(0, 4), 9], [["vigor"], 4], [["mending"], 3], [own, 99], [["vigor", "might"], 99], [["mending", "tempo"], 99]]:
		for i in plan[1]:
			for perk in plan[0]:
				if Profile.why_not(perk) == "" and Profile.talent_points_free() > 0:
					Profile.change_talent(perk, 1)
					break

## One of the others in a party. Joins, plays every mission the host starts, and goes when the host goes.
func _be_guest() -> void:
	await Autopilot.wait(1.5 + _join)
	Net.join("127.0.0.1")
	var waited := 0.0
	while true:
		await get_tree().physics_frame
		if Net.world and is_instance_valid(Net.world) and Net.world.local_player() and Net.world.realm and Net.world != _world:
			_enter()
		waited = 0.0 if Net.active else waited + get_physics_process_delta_time()
		if waited > 20.0:
			get_tree().quit()
			return
		if is_instance_valid(_world) and is_instance_valid(_me) and not _world.over and _world.mission.state.has("fight"):
			_hp = _me.hp
			_live(get_physics_process_delta_time())
		elif Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down") or Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right"):
			_let_go_of_everything()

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
	for item in ["oil_can", "oil_can", "oil_can", "firecracker", "candy", "spare_key"]:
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
	var goal := Profile.progress.next_goal()
	if goal:      # like the arrow on the map says
		return [goal.world, maxi(_hard, Progress.WINS.get(goal.gear, 1) - 1)]
	var open := GameData.WORLDS.filter(func(w): return Profile.is_unlocked(w))
	var road := _road_order()
	if road:
		open.sort_custom(func(a, b): return road.find(a) < road.find(b))
	var fresh := open.filter(func(w): return int(Profile.account.beaten.get(w, 0)) <= _hard)
	return [fresh[0] if fresh else open.pick_random(), _hard]

## The order the worlds are travelled in, from data/progress.json where the game has one.
static func _road_order() -> Array:
	var road: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/progress.json")) if FileAccess.file_exists("res://data/progress.json") else null
	return road.worlds.map(func(w): return w.id) if road is Dictionary and road.has("worlds") else []

# --- In a mission ----------------------------------------------------------------------------

func _live(delta: float) -> void:
	if _me.is_down():
		_steer(Vector3.ZERO)
		_calm()
		if Net.players.size() == 1 and not Hardcore.on() and Profile.count("spare_key") > 0 and randf() < delta * 1.5:
			_press("belt_4")
		return
	var state: Dictionary = _world.mission.state
	if state.is_empty() or _world.mission.films.holding() or _world.mission.scenes.on != "":
		_steer(Vector3.ZERO)
		return
	if _help_up():
		return
	if state.fight == -1 or _world.living_enemies() == 0:
		_calm()
		if not _shop(delta):
			_walk_on(delta)
		return
	_stuck = 0.0
	_think(delta)

## Goes to a fallen friend, unless the floor there is about to hurt.
func _help_up() -> bool:
	if _world.players.size() < 2 or Hardcore.no_help():
		return false
	for friend: Player in _world.players.values():
		if friend == _me or not friend.is_down():
			continue
		var to := (friend.global_position - _me.global_position) * Vector3(1, 0, 1)
		if to.length() > 14.0 or _escape(_me.global_position) != Vector3.ZERO:
			continue
		_steer(to.normalized() if to.length() > 1.4 else Vector3.ZERO)
		return true
	return false

## An Engineer builds what the moment asks for, as soon as somebody would think of it: the turret early in a fight, the
## wall against what comes close, the post when a shield near by is low. Nothing that still stands is given up for it.
func _build(to: Vector3) -> void:
	if _mine().size() >= Engineer.most(_me.stats.level):
		return
	var low: bool = _world.players.values().any(func(one): return not one.is_down() and one.own < one.own_max * 0.5 and one.global_position.distance_to(_me.global_position) < 5.0)
	for one in [["oil_post", low], ["spring_wall", to.length() < 4.5], ["turret", to.length() < 11.0]]:
		var slot: int = _me.abilities.find(one[0])
		if one[1] and slot != -1 and _me.ability_wait[slot] <= 0.0:
			_press("ability_%d" % (slot + 1))
			return

## Stands on the coins of Tic's stall as long as something there is worth it: cans first, when they are needed.
func _shop(delta: float) -> bool:
	if not _shops:
		return false
	var spots: CoinSpots = _world.mission.spots
	var best := -1
	for i in _world.mission.state.spots.size():
		var spot: Dictionary = _world.mission.state.spots[i]
		if spot.kind != "stall" or not spots.is_open(spot) or int(spot.price) - int(spot.paid) > Profile.data.gold or spots.view(i).stand_at().distance_to(_me.global_position) > 30.0:
			continue
		if spot.what == "luck" or spot.what == "oil" and int(_world.sheets[_me.id].cans) >= 3 or i in _skipped:
			continue
		best = i if best == -1 or spot.what == "help" else best
	if best == -1:
		return false
	_at_stall += delta
	if _at_stall > 25.0:
		_skipped.append(best)
		_at_stall = 0.0
	var to: Vector3 = (spots.view(best).stand_at() - _me.global_position) * Vector3(1, 0, 1)
	_steer(to.normalized() if to.length() > 0.5 else Vector3.ZERO)
	return true

func _mine() -> Array: return _world.engineer.pieces.values().filter(func(p): return p.owner_id == _me.id)

## Where something of theirs could be wound up with the wrench right now, or INF. Judged by looking at it, as a person does.
func _to_wind(at: Vector3) -> Vector3:
	if _me.weapon != "wrench":
		return Vector3.INF
	for p: EngineerPiece in _mine():
		if _world.now() > _wound_at.get(p.get_instance_id(), -9.0) + Engineer.WOUND + Engineer.AGAIN + 0.3 and p.position.distance_to(at) < 4.5 and _closest(at) > 1.0:
			return p.position
	return Vector3.INF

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
		Telemetry.count("helped")
		Autopilot.follow_goal()
		_stuck = 0.0
		_goal_far = INF

func _think(delta: float) -> void:
	var now: float = _world.now()
	var at := _me.global_position
	if _brain:
		_think_well(delta, now, at)
		return
	var backing := _stepping_back(now, at, delta)
	if _sense.has_method("holds_still") and _sense.holds_still():      # Dona Cartola's second act
		_let_go_of_everything()
		return
	var way := _escape(at)
	if way != Vector3.ZERO:
		_drop_string()
		_steer(way)
		if randf() < delta * 3.0 * _p.rolls:
			_press("dodge")
		return
	if _sudden(at) and randf() < _p.rolls:
		_press("dodge")
	if now < _idle_until and not backing:
		_steer(Vector3.ZERO)
		return
	if randf() < delta * _p.idle:
		_idle_until = now + randf_range(0.4, 1.5)
	if not backing and randf() < delta * _p.get("habit", 0.0):      # just because it feels faster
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
	if backing:
		var away := _away(at)
		_steer(away)
		if away != Vector3.ZERO and _closest(at) < 2.5 and randf() < delta * 2.0 * _p.rolls:
			_press("dodge")
		if shoots:
			reach = _p.keeps + 2.0
	elif shoots:
		reach = _p.keeps + 2.0
		var side := to.cross(Vector3.UP).normalized() * (1.0 if int(now / 3.0) % 2 == 0 else -1.0)
		var back := _p.keeps as float
		_steer(to.normalized() if to.length() > reach else _inward(at, side - to.normalized()) if to.length() < back else side * 0.7)
	elif to.length() > reach:
		_steer(to.normalized())
	else:
		var circling := fmod(now, 2.0) < 2.0 * float(_p.get("weave", 0.0))
		_steer(_inward(at, to.cross(Vector3.UP) * (1.0 if int(now / 3.0) % 2 == 0 else -1.0)) if circling else Vector3.ZERO)
	var piece := _to_wind(at) if not backing else Vector3.INF
	if piece.is_finite():
		var there := (piece - at) * Vector3(1, 0, 1)
		_steer(there.normalized())
		if there.length() < 2.2:
			_me.aim_override = there
			_press("attack")
			_tap = _p.tap[1]
			for p: EngineerPiece in _mine():
				if p.position == piece: _wound_at[p.get_instance_id()] = _world.now()
			return
	var near := to.length() < reach + (0.0 if backing and not shoots else 1.2)      # backing away, only what is right there is hit
	if Charge.is_bow(_me.weapon):
		_draw(near)
	_tap -= delta
	if _tap <= 0.0:
		_tap = randf_range(_p.tap[0], _p.tap[1])
		if near and not Charge.is_bow(_me.weapon):
			_press("attack")
	if _me.cls == "engineer":
		if randf() < delta * _p.gadget * 7.0:
			_build(to)
	elif near and randf() < delta * _p.gadget:
		_press(["ability_1", "ability_2"].pick_random())
	if _hp < _me.max_hp * _p.heals and _me.cans_left > 0 and now >= _oil_till and randf() < delta * 2.0:
		_oil_till = now + Healing.OIL_STEPS * Healing.OIL_STEP      # one at a time: the last one is still working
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

## The same for the master: the hands decide where to stand, when to roll and when to strike.
func _think_well(delta: float, now: float, at: Vector3) -> void:
	if _sense.has_method("holds_still") and _sense.holds_still():
		_brain.stop()
		_let_go_of_everything()
		return
	_brain.nerve = 1.5 if _me.own <= _me.own_max * 0.05 else 1.0      # without the shield every blow counts
	_brain.tick(delta)
	if _me.cls != "engineer" or _brain._foe == null or not is_instance_valid(_brain._foe):
		return
	var to: Vector3 = (_brain._foe.global_position - at) * Vector3(1, 0, 1)
	if randf() < delta * 5.0:
		_build(to)
	var piece := _to_wind(at)
	if piece.is_finite() and piece.distance_to(at) < 2.2 and _me._attack_time <= 0.0:
		_me.aim_override = (piece - at) * Vector3(1, 0, 1)
		_press("attack")
		for p: EngineerPiece in _mine():
			if p.position == piece: _wound_at[p.get_instance_id()] = now

## The own shield broke with foes close: most step away after a moment, until enough of it is back or they
## lose patience. True while they do.
func _stepping_back(now: float, at: Vector3, delta: float) -> bool:
	var gone: float = _me.own_max * 0.05
	if _me.own <= gone and _shield > gone and _closest(at) < _p.space and randf() < _p.back:
		_back_at = now + maxf(randfn(_p.react[0], _p.react[1]), 0.18)
	_shield = _me.own
	if now >= _back_at:
		_back_at = INF
		_back_till = now + _p.patience * randf_range(0.8, 1.2)
		_turn = 1.0 if randf() < 0.5 else -1.0
		_backs += 1
	if now >= _back_till:
		return false
	if _me.own >= _me.own_max * _p.again:
		_back_till = -1.0
		return false
	_back_secs += delta
	return true

func _calm() -> void:
	if _brain: _brain.stop()
	_shield = 0.0
	_back_at = INF
	_back_till = -1.0
	_oil_till = 0.0

func _closest(at: Vector3) -> float:
	var best := INF
	for foe: Enemy in _world.enemies.values():
		if not foe.is_dead():
			best = minf(best, ((foe.global_position - at) * Vector3(1, 0, 1)).length() - foe.body_radius)
	return best

## Away from the foes that are close, along the rim where the island ends. Nothing once there is room enough.
func _away(at: Vector3) -> Vector3:
	var from := Vector3.ZERO
	var close := false
	for foe: Enemy in _world.enemies.values():
		var off: Vector3 = (at - foe.global_position) * Vector3(1, 0, 1)
		var far := maxf(off.length() - foe.body_radius, 0.3)
		if foe.is_dead() or far > _p.space + 2.0:
			continue
		close = close or far < _p.space
		from += off.normalized() / (far * far)
	if not close or from == Vector3.ZERO:
		return Vector3.ZERO
	var way := from.normalized()
	var plan: LevelPlan = _world.realm.plan
	var room: int = _world.mission.state.at
	for turn: float in [0.0, 0.8, 1.6, 2.2]:
		for side: float in [_turn, -_turn]:
			var there := way.rotated(Vector3.UP, turn * side)
			if plan.inside(room, at + there * 2.0, 0.8):
				if turn > 0.0:
					_turn = side
				return there
	return _inward(at, way)

func _drop_string() -> void:
	if Input.is_action_pressed("attack"):
		Autopilot.hold("attack", false)

func _let_go_of_everything() -> void:
	_steer(Vector3.ZERO)
	_drop_string()

func _escape(at: Vector3) -> Vector3: return _sense.way_out(at)
