extends "res://dev/sim_player_check.gd"
## Development only: the test player of sim_player_check with bots beside it. One line per mission says who did
## how much. --who=average (or any of WHO) plays; --idle walks from room to room and never lifts a finger.
##   LIMIT=600 tools/run --headless --fixed-fps 60 res://dev/bot_sim_check.tscn -- --autopilot= --port=N --who=average --class=guard --level=10 --gear=1 --world=haunted --difficulty=2 --missions=1 --seed=1 --bots=2 --bot-level=1 [--idle] [--picks=maker,guard]
## --equals: the bots play for people of the same kind, without anything that keeps a helper small, so a big party fits into one program.

const ORDER := ["maker", "guard", "tinker", "brawler", "archer"]

var _bots := 0
var _wise := 1
var _idle := false
var _picks := []
var _downs := 0
var _was_down := false
var _asked := 0.0
var _late := 0.0

func _choose() -> Array:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--bots="): _bots = int(value)
		elif arg.begins_with("--bot-level="): _wise = int(value)
		elif arg == "--idle": _idle = true
		elif arg.begins_with("--picks="): _picks = Array(value.split(","))
	if "--equals" in OS.get_cmdline_user_args() and not Bots.equals:
		Bots.equals = true
		var data := Bots.data()
		data.limits.merge({"one": 99.0, "all": 99.0, "boss_tail": 0.0, "ult": 1.0, "weak": 1.0}, true)
		data.snack.merge({"heal": 0.0, "own": Balance.OIL}, true)      # an Oil Can of their own
		data.deserted.after = 1e9
		data.rescue_wait = -1.0
		for one in ["react", "sees", "rolls", "tap", "gadget", "ult", "keeps", "idle"]:
			data.levels[_wise][one] = _p[one]
	var order: Array = _picks if _picks else ORDER.filter(func(c): return c != Profile.data["class"]) + [Profile.data["class"]]
	while Bots.ids().size() < _bots:
		if Bots.add({"class": order[Bots.ids().size() % order.size()], "level": _wise}) == 0:
			break
	if Bots.equals:      # dressed like the player beside them
		var mine: Dictionary = Profile.loadout().equip
		for id in Bots.ids():
			var worn: Dictionary = Net.players[id].loadout.duplicate(true)
			for slot in ["armor", "hat", "charm"]:
				if mine.get(slot, {}):
					worn.equip[slot] = mine[slot].duplicate(true)
			worn.equip.weapon.rarity = mine.weapon.rarity
			Net.players[id].loadout = Loadout.clean(worn)
	_downs = 0
	return super()

func _live(delta: float) -> void:
	# People vote to fetch who is late; here nobody has to ask.
	var m: Mission = _world.mission
	_late = _late + delta if Bots.equals and m.state.waiting != null and not m.state.fallen else 0.0
	if _late > 6.0:
		m.host_fetch()
		for id in Bots.ids():
			if _world.sheets.has(id) and not _world.sheets[id].down:
				_world.players[id].global_position = _world.sheets[id].pos
		_late = 0.0
	if _me.is_down() and not _was_down:
		_downs += 1
	_was_down = _me.is_down()
	if _idle and not (_world.mission.state.get("fight", -1) == -1 or _world.living_enemies() == 0):
		_steer(Vector3.ZERO)
		return
	super(delta)

func _let_go_of_everything() -> void:
	super()
	if not is_instance_valid(_world):
		return
	var all := 0.0
	var by := {}
	for id in _world.sheets:
		by[id] = _world.tally.of(id, "damage")
		all += by[id]
	var parts := []
	var bots := 0.0
	for id in by:
		if Bots.is_id(id):
			bots += by[id]
			parts.append("%s %d%% (%d downs, %d falls, %d helped, %d healed, %d pulls)" % [Bots.name_of(id), roundi(100.0 * by[id] / maxf(all, 1.0)), _world.tally.of(id, "downs"), _world.tally.of(id, "cliff"),
				_world.tally.of(id, "helped"), _world.tally.of(id, "healed"), _world.crew.brains[id].hops if _world.crew.brains.has(id) else 0])
	print("BOTS n=%d level=%d idle=%s | %s d%d %s | time %d | you down %d | bots together %d%% | %s | room %d" % [_bots, _wise, _idle, Net.mission.world, Net.mission.difficulty, Profile.data["class"], _world.now(), _downs, roundi(100.0 * bots / maxf(all, 1.0)), ", ".join(parts), _world.mission.state.at])
