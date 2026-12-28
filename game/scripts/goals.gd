class_name Goals
extends Node
## Three extra goals per mission, shared by the party. What they are is in data/goals.json. The host
## picks and counts them; `mission.state.goals` tells everyone, and everybody gets the prize at once:
## [{id, need, have, gold, xp, gems, done, lost}, ...]

const SEND_EVERY := 0.4
const BURST := 5.0             ## seconds
const GEM_CHANCE := 0.3        ## that one of the three pays Ultra Gems, too

var mission: Mission
var world: Node
var list: Array:
	get: return mission.state.goals
var _dirty := false
var _wait := 0.0
var _beaten_at: Array = []     ## when the last toys were beaten
var _streak := 0
var _fell := false             ## somebody went down on this island
var _began := 0.0

static func words(goal: Dictionary) -> String:
	var format := TranslationServer.translate(GameData.goals()[goal.id].text) as String
	return format % int(goal.need) if "%d" in format else format

## Counting makes sense on the list for these; the others are simply done or not.
static func counts(goal: Dictionary) -> bool: return int(goal.need) > 1 and goal.id != "quick"

# --- Host ---

func host_pick() -> void:
	var party: int = maxi(world.party().x, 1)
	var groups := {}
	for id in GameData.goals():
		if _possible(id):
			groups.get_or_add(GameData.goals()[id].group, []).append(id)
	for group in groups:
		var id: String = groups[group].pick_random()
		var kind: Dictionary = GameData.goals()[id]
		var worth: float = kind.get("worth", 1.0)
		list.append({"id": id, "need": _need(id, party), "have": 0, "done": false, "lost": false, "gems": 0,
			"gold": roundi(26.0 * worth * (1.0 + 0.2 * (world.level - 1)) * Modifiers.value("gold")),
			"xp": roundi(24.0 * worth * (1.0 + 0.15 * (world.level - 1)) * Modifiers.value("xp"))})
	if list and randf() < GEM_CHANCE:
		list.pick_random().gems = 2 if int(Net.mission.difficulty) >= 3 else 1
	world.tally.counted.connect(_counted)

func _possible(id: String) -> bool:
	match id:
		"secret": return mission.plan.side != -1
		"chests": return _plain_chests() >= _need(id, 1)
	return true

func _plain_chests() -> int: return mission.plan.chests.filter(func(c): return not c.grand).size()

func _need(id: String, party: int) -> int:
	var kind: Dictionary = GameData.goals()[id]
	var need := roundi(kind.need + kind.each * (party - 1))
	var long := mission.plan.fights / 4.0
	match id:
		"chests", "stand": return roundi(need * long)
		"crates": return mini(need, roundi(mission.plan.crates.size() * 0.6))
		"coins": return roundi(snappedf(need * long * (1.0 + 0.2 * (world.level - 1)) * Modifiers.value("gold"), 10.0))
		"heavy", "burst": return maxi(roundi(need * Modifiers.value("crowd")), 3)      # giants come in small groups
	return need

func _counted(id: int, what: String, by: float) -> void:
	if Bots.is_id(id):
		return
	for goal in list:
		if GameData.goals()[goal.id].get("counts", "") == what:
			_move(goal, goal.have + by)
	match what:
		"kills":
			_streak += 1
			_set_best("streak", _streak)
			_beaten_at.append(world.now())
			_beaten_at = _beaten_at.filter(func(t): return world.now() - t <= BURST)
			_set_best("burst", _beaten_at.size())
		"hurt":
			_streak = 0
			for goal in list:
				if goal.id == "streak":
					_move(goal, 0)
		"downs": _fell = true
		"cliff":
			for goal in list:
				if goal.id == "edge" and not goal.done and not goal.lost:
					goal.lost = true
					_dirty = true

func _set_best(id: String, value: float) -> void:
	for goal in list:
		if goal.id == id:
			_move(goal, maxf(goal.have, value) if id == "burst" else value)

func _move(goal: Dictionary, have: float) -> void:
	if goal.done or goal.lost or have == goal.have:
		return
	goal.have = minf(have, goal.need)
	_dirty = true
	if goal.have >= goal.need:
		_finish(goal)

func _finish(goal: Dictionary) -> void:
	goal.done = true
	goal.have = goal.need
	_dirty = false
	mission._send()       # first, so everyone knows which goal the prize is for
	Net.world_event.rpc("mission_goal", [list.find(goal)])

func _find(id: String) -> Dictionary:
	for goal in list:
		if goal.id == id and not goal.done and not goal.lost:
			return goal
	return {}

func host_fight_began() -> void:
	_fell = false
	_began = world.now()

func host_island_cleared() -> void:
	var stand := _find("stand")
	if stand and not _fell:
		_move(stand, stand.have + 1)
	var quick := _find("quick")
	if quick and world.now() - _began <= quick.need:
		_finish(quick)

func host_boss_began() -> void:
	var edge := _find("edge")
	if edge:
		_finish(edge)

func host_grand_opened() -> void:
	world.tally.add(1, "grand")

func _physics_process(delta: float) -> void:
	_wait -= delta
	if _dirty and _wait <= 0.0 and Net.is_host() and not world.over:
		_dirty = false
		_wait = SEND_EVERY
		mission._send()

# --- Everyone ---

func pay_out(index: int) -> void:
	if index < 0 or index >= list.size():
		return
	var goal: Dictionary = list[index]
	world.hud.goal_done(words(goal))
	Sound.play("item")
	var me: Player = world.local_player()
	if me:
		var mine: Dictionary = me.stats      # knows whether this toy was lifted
		world._show_loot(me.global_position, {"gold": roundi(goal.gold * Loot.worth(world.level, mine) / Loot.worth(world.level, {})), "xp": roundi(goal.xp * Loot.growth(world.level, mine) / Loot.growth(world.level, {})), "items": [], "consumables": []})
	if int(goal.gems) > 0:
		world.show_gems(int(goal.gems))
