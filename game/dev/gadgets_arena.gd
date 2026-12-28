extends "res://dev/sim_player_check.gd"
## Development only: what each gadget is worth. The same person fights an endless crowd in the first place of a
## world, with one gadget at a time and with none, and every enemy beaten is replaced. Compared are the damage
## dealt and the health lost a minute; nobody dies, so a fight has the same length for all.
##   LIMIT=900 tools/far tools/run --headless --fixed-fps 60 res://dev/gadgets_arena.tscn -- --autopilot= --port=N --class=guard --level=15 --seconds=120 --seed=1 [--only=whirl,leap] [--plain]
## --plain never pops, kicks, leaps again or rolls in the last second. Steps follow the level: 5 one, 15 two, 30 all.

const FOES := ["minion", "minion", "rogue", "minion", "mage", "warrior"]

var _gadget := ""
var _n := {}
var _many := 6
var _twists := true
var _rolled := -9.0
var _next_foe := 0
var _dealt := 0.0
var _lost := 0.0
var _healed := 0.0
var _beaten := 0
var _used := 0
var _twisted := 0
var _hps := {}
var _center := Vector3.ZERO
var _box_at := Vector3.INF
var _box_until := 0.0

func _ready() -> void:
	var cls := "guard"
	var level := 15
	var seconds := 120.0
	var number := 1
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--class="): cls = value
		elif arg.begins_with("--level="): level = int(value)
		elif arg.begins_with("--seconds="): seconds = float(value)
		elif arg.begins_with("--seed="): number = int(value)
		elif arg.begins_with("--only="): only = value.split(",")
		elif arg == "--plain": _twists = false
	Autopilot.world_id = ""
	_p = WHO.average
	await get_tree().process_frame
	get_tree().current_scene = null
	Engine.max_fps = 0
	Profile.data = Profile.fresh(cls)
	Profile.account.characters[Profile.account.current] = Profile.data
	Profile.data.level = level
	_dress(cls, level, 1 if level < 30 else 2)
	Net.host()
	await Autopilot.wait(0.5)
	Net.start_mission(1 if level >= 15 else 0)
	while Net.world == null or Net.world.local_player() == null or Net.world.realm == null:
		await get_tree().process_frame
	await Autopilot.wait(2.0)
	_world = Net.world
	_me = _world.local_player()
	_world.mission.set_physics_process(false)
	_world.mission.set_process(false)
	_center = _world.realm.plan.islands[_world.mission.state.at].center
	_many = 6 if level < 15 else 7 if level < 30 else 8
	var step := 1 if level < 15 else 2 if level < 30 else 3
	var kits := [["none", 0, 0]]
	for id in GameData.abilities():
		if GameData.abilities()[id].level <= level and Engineer.may_carry(cls, id) and (only.is_empty() or id in only):
			for pick in 2 if step == 3 else 1:
				kits.append([id, step, pick])
	for kit in kits:
		seed(number * 1000 + 7)
		await _fight(kit[0], kit[1], kit[2], seconds)
		var part := 60.0 / seconds
		if _world.over or _me.is_down():
			print("ARENA BROKEN over=%s down=%s at %s" % [_world.over, _me.is_down(), _me.global_position])
		print("ARENA %s %d %-9s %s %s | %5.0f dealt %5.0f lost %5.0f healed %5.1f beaten a minute | %d uses, %d twists" % [cls, level, kit[0], ["A", "B"][kit[2]] if step == 3 else "-", "plain" if not _twists else "full", _dealt * part, _lost * part, _healed * part, _beaten * part, _used, _twisted])
	get_tree().quit()

func _fight(gadget: String, step: int, pick: int, seconds: float) -> void:
	_let_go_of_everything()
	for e: Enemy in _world.enemies.values():
		_world._remove_enemy(e.id)
	await Autopilot.wait(2.0)
	var s: Dictionary = _world.sheets[1]
	_gadget = gadget
	if gadget != "none":
		for loadout: Dictionary in [Net.players[1].loadout]:
			loadout.abilities = [gadget, "whirl" if gadget != "whirl" else "leap"]
			loadout.gadgets[gadget] = step
			loadout.picks[gadget] = pick
		_me.abilities = Net.players[1].loadout.abilities.duplicate()
		_n = Gadgets.of_player(1, gadget)
	_me.ability_wait[0] = 0.0
	_me.global_position = _center + Vector3.UP * 0.3
	s.ready_at = [0.0, 0.0]
	s.overwind_until = 0.0
	s.shield = 0.0
	s.ult = 0.0
	s.down = false
	s.hp = s.stats.max_hp * 0.7
	for v in [_seen, _hps, _sense.seen, _sense._due]: v.clear()
	_foe = null
	_idle_until = 0.0
	_dealt = 0.0
	_lost = 0.0
	_healed = 0.0
	_beaten = 0
	_used = 0
	_twisted = 0
	_next_foe = 0
	_box_until = 0.0
	_hp = s.hp
	var end: float = _world.now() + seconds
	while _world.now() < end:
		await get_tree().physics_frame
		_refill()
		_measure(s)
		var delta := get_physics_process_delta_time()
		if gadget != "none":
			_play_gadget(delta)
		if _box_until > _world.now() and Gadgets._flat(_me.global_position - _box_at).length() > _n.radius - 0.8 and _escape(_me.global_position) == Vector3.ZERO:
			_drop_string()
			_steer(Gadgets._flat(_box_at - _me.global_position).normalized())
		else:
			_think(delta)
	_let_go_of_everything()

func _refill() -> void:
	Profile.data.xp = 0      # nobody grows up in here
	while _world.living_enemies() < _many:
		var at := _center + LevelPlan.toward(randf() * TAU) * randf_range(5.0, 8.0)
		var e: Enemy = _world.spawn_enemy(FOES[_next_foe % FOES.size()], at)
		_next_foe += 1
		_hps[e.id] = e.hp

func _measure(s: Dictionary) -> void:
	for id in _hps.keys():
		var hp: float = maxf(_world.enemies[id].hp, 0.0) if _world.enemies.has(id) else 0.0
		_dealt += maxf(_hps[id] - hp, 0.0)
		_hps[id] = hp
		if hp <= 0.0:
			_beaten += 1
			_hps.erase(id)
	_lost += maxf(_hp - s.hp, 0.0)
	_healed += maxf(s.hp - _hp, 0.0)
	# Nobody falls, so nobody has to be picked up, and there is always room to heal.
	if s.hp < s.stats.max_hp * 0.5 or s.hp > s.stats.max_hp * 0.9:
		s.hp = s.stats.max_hp * 0.7
	_hp = s.hp
	s.ult = 0.0

func _close(at: Vector3, r: float) -> int: return _world.gadgets._near(at, r).size()

## A person who knows the gadget: it is used at a sensible moment, seen a little late, sometimes missed.
func _play_gadget(delta: float) -> void:
	var at := _me.global_position
	if _me.is_down() or randf() > delta * 4.0:
		return
	var foe: Enemy = Autopilot.nearest_foe()
	if foe == null:
		return
	var knows: bool = _twists and randf() < _p.sees
	var again: float = _me.again[0]
	if again > 0.0:
		if knows and (_gadget == "leap" and _close(at, 7.0) > 1 or _gadget == "bubble" and (_close(at, _n.radius) >= 3 and _me.shield < _n.shield * 0.75 or again < 1.2)):
			_use(foe)
			_twisted += 1
		return
	if _gadget == "bomb" and knows:
		for bomb: GadgetBomb in _world.gadgets.bombs.values():
			if bomb.is_lying() and bomb._kicks == 0 and Gadgets._flat(bomb.global_position - at).length() < 4.0:
				_me.aim_override = Gadgets._flat(bomb.global_position - at)
				_press("dodge")      # rolling into it is the quickest way
				_twisted += 1
				return
	if _gadget == "overwind" and knows and _me.buffs & Player.OVERWIND and _world.sheets[1].overwind_until - _world.now() < _n.last and _world.now() > _rolled + 3.0:
		_rolled = _world.now()
		_press("dodge")
		_twisted += 1
		return
	if _me.ability_wait[0] > 0.0:
		return
	var many := _close(at, 5.0)
	match _gadget:
		"whirl": if _close(at, _n.gathers) >= 3: _use(foe)
		"leap": if many >= 2: _use(foe)
		"bomb": if foe.global_position.distance_to(at) < 8.5: _use(foe)
		"music_box":
			if many >= 3:
				_use(foe)
				_box_at = at
				_box_until = _world.now() + _n.beats * _n.every
		"overwind", "bubble": if many >= 2: _use(foe)

func _use(foe: Enemy) -> void:
	_me.aim_override = Gadgets._flat(foe.global_position - _me.global_position)
	_me._use_ability(0)
	_used += 1
