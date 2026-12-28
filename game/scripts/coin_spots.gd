class_name CoinSpots
extends Node3D
## Places that want coins: a chest with a coin slot, a spring that skips an island, and a helper
## waiting to be wound up. The party pays together: whoever stands still in the circle drops coins,
## a few at a time, from their own purse. What is paid stays paid.
## `mission.state.spots`: [{kind, pos, yaw, price, paid, done, island, who}, ...]

const REACH := 1.7
const STILL := 0.7             ## seconds you stand there before the first coin goes
const EVERY := 0.11
const HANDFULS := 26           ## a price takes this many drops
const HELPER_CHANCE := 0.4
const LOCK_CHANCE := 0.5
const PAD_PART := 0.4          ## how many of the locks are springs

var mission: Mission
var world: Node
var _views: Array[CoinSpot] = []
var _still := 0.0
var _next := 0.0
var _on_way := {}              ## index -> coins the host has not confirmed yet

# --- Host: where they are ---

func host_place() -> void:
	var wish: Dictionary = Mission.wanted
	if wish.get("stall", true):
		for island in stalls(mission.plan, int(Net.mission.get("difficulty", 0))):
			_place_stall(island)
	if wish.get("helper", randf() < HELPER_CHANCE):
		var who: String = wish.get("who", GameData.helpers().keys().pick_random())
		_place("helper", randi_range(0, mission.plan.fights - 1) if not wish.has("helper") else 0, 60.0, {"who": who})
	if wish.get("lock", randf() < LOCK_CHANCE):
		if wish.get("lock", "") == "pad" or not wish.has("lock") and randf() < PAD_PART:
			_place("pad", randi_range(1, mission.plan.fights - 2) if not wish.has("lock") else 1, 75.0)
		else:
			_place("chest", (range(1, mission.plan.fights) + [mission.plan.rest]).pick_random() if not wish.has("lock") else 1, 45.0)

func _place(kind: String, island: int, price: float, more := {}) -> void:
	var info: Dictionary = mission.plan.islands[island]
	var yaw := GameCamera.YAW + randf_range(-0.3, 0.3)
	var at := Vector3.INF
	for attempt in 20:
		at = free_spot(info, 1.5 if kind != "pad" else 1.9)
		var front := at + LevelPlan.toward(yaw) * 1.9      # where you stand to pay
		if at == Vector3.INF or kind == "pad" or LevelPlan.depth(info, front) > 1.0 and LevelPlan.is_clear(info, front, 0.6):
			break
	if at == Vector3.INF:
		return
	var party: float = 0.6 + 0.4 * world.party().x
	var spot := {"kind": kind, "pos": info.center + at, "yaw": yaw, "island": island,
		"price": roundi(snappedf(price * party * (1.0 + 0.2 * (world.level - 1)), 5.0)), "paid": 0, "done": false, "who": ""}
	spot.merge(more, true)
	mission.state.spots.append(spot)

# --- Tic's travelling stall: three coins to stand on, no window that opens. The party pays together, and what is
# bought is for everybody. Oil Cans can be bought again and again, each time for more; the rest once. ---

const STALL := ["oil", "help", "luck"]
const STALL_REACH := 1.05
const STALL_WIDE := 2.3          ## from one coin to the next
const STALL_PRICE := {"oil": 30.0, "help": 90.0, "luck": 110.0}      ## for one toy at level 1
const DEARER := 1.6              ## the next Oil Can
const CANS := 3                  ## how often they can be bought at one stall
const HELPS := ["sharp", "thick", "wound"]
const SHARP := 1.12              ## damage for everybody until the mission ends
const THICK := 1.25              ## own shields
const WOUND := 0.5               ## of an ultimate, at once

static func stalls(plan: LevelPlan, difficulty: int) -> Array:
	return ([int(plan.fights) / 2] if difficulty >= 2 else []) + [plan.rest]

func _place_stall(island: int) -> void:
	var info: Dictionary = mission.plan.islands[island]
	var front := LevelPlan.toward(GameCamera.YAW)
	var across := front.cross(Vector3.UP)
	var at := stall_place(mission.plan, island)
	if at == Vector3.INF:
		return
	for side in [-1.4, 0.0, 1.4]:      # the next thing to be placed keeps off it, and off its coins
		info.solids.append(Vector3((at + across * side).x, (at + across * side).z, 1.0))
	info.keep.append(Vector3((at + front * 2.5).x, (at + front * 2.5).z, 3.2))
	var party: float = 0.6 + 0.4 * world.party().x
	for i in STALL.size():
		var what: String = STALL[i]
		mission.state.spots.append({"kind": "stall", "what": what, "pos": info.center + at, "stand": info.center + at + front * 2.5 + across * (i - 1) * STALL_WIDE,
			"yaw": GameCamera.YAW, "island": island, "price": Prices.at(STALL_PRICE[what] * party, world.level), "paid": 0, "done": false, "who": HELPS.pick_random() if what == "help" else "", "sold": 0})

## Room for the counter and the three coins in front of it, or INF.
static func stall_place(plan: LevelPlan, island: int) -> Vector3:
	var info: Dictionary = plan.islands[island]
	var things: Array = (plan.crates + plan.chests).filter(func(c): return c.island == island).map(func(c): return c.pos - info.center)
	var front := LevelPlan.toward(GameCamera.YAW)
	var across := front.cross(Vector3.UP)
	for size: float in [2.3, 1.9, 1.6]:
		for attempt in 60:
			var p := free_spot(info, size)
			if p != Vector3.INF and [-1, 0, 1].all(func(i): return _is_free_floor(info, p + front * 2.5 + across * i * STALL_WIDE) and things.all(func(t): return Vector2(t.x - (p + front * 2.5 + across * i * STALL_WIDE).x, t.z - (p + front * 2.5 + across * i * STALL_WIDE).z).length() > 1.7 and Vector2(t.x - (p + across * i * 1.4).x, t.z - (p + across * i * 1.4).z).length() > 1.9)):
				return p
	return Vector3.INF

static func _is_free_floor(info: Dictionary, p: Vector3) -> bool: return LevelPlan.depth(info, p) > 1.0 and LevelPlan.is_clear(info, p, 0.6, false)

func _host_sell(spot: Dictionary) -> void:
	match spot.what:
		"oil":
			for id in world.people():
				world.healing.host_more_cans(id, 1)
			world.host_give_loot(spot.stand + Vector3.UP * 0.5, func(_stats): return {"gold": 0, "xp": 0, "items": [], "consumables": ["oil_can"]})
		"luck": world.host_give_loot(spot.stand + Vector3.UP * 0.5, func(stats): return Loot.from_chest(world.level, stats, 0.3, true).merged({"gold": 0}, true))
		"help":
			mission.state.boons.append(spot.who)
			for s in world.sheets.values():
				match spot.who:
					"thick":
						s.own_max = roundf(s.own_max * THICK)
						s.own = s.own_max
					"wound": s.ult = minf(s.ult + WOUND, 1.0)

## Open ground beside the paths, clear of everything that stands on this island. INF if there is none.
static func free_spot(island: Dictionary, size: float) -> Vector3:
	for i in 160:
		var p := LevelPlan.rim(island, randf() * TAU, randf_range(0.25, 0.8))
		if LevelPlan.depth(island, p) < size + 0.8 or not LevelPlan.is_clear(island, p, size, i < 90):
			continue
		if (island.bushes.map(func(b): return b.pos) + island.pinwheels).all(func(b): return b.distance_to(p) > size + 0.5):
			return p
	return Vector3.INF

## Can it be paid right now?
func is_open(spot: Dictionary) -> bool:
	if spot.done or mission.state.fight != -1 or world.over:
		return false
	if spot.kind == "pad":      # only from the island just beaten
		return mission.state.next == int(spot.island) + 1
	return spot.island < mission.state.next or spot.island == 0

# --- Everyone ---

func show_state(instant: bool) -> void:
	for i in range(_views.size(), mission.state.spots.size()):
		var view := CoinSpot.new(mission.state.spots[i], mission)
		_views.append(view)
		add_child(view)
	for i in _views.size():
		_views[i].refresh(mission.state.spots[i], is_open(mission.state.spots[i]), instant)

func view(index: int) -> CoinSpot: return _views[index]

## The open one the local player stands at: its number, or -1.
func here(reach := REACH) -> int:
	var me: Player = world.local_player()
	if me == null or me.is_down():
		return -1
	var best := -1
	for i in _views.size():
		var spot: Dictionary = mission.state.spots[i]
		var far: float = ((me.global_position - _views[i].stand_at()) * Vector3(1, 0, 1)).length()
		if is_open(spot) and far < (minf(reach, STALL_REACH + 0.6 if reach > REACH else STALL_REACH) if spot.kind == "stall" else reach):
			best = i
			reach = far
	return best

func missing(index: int) -> int:
	var spot: Dictionary = mission.state.spots[index]
	return maxi(int(spot.price) - int(spot.paid) - _on_way.get(index, 0), 0)

func _physics_process(delta: float) -> void:
	var at := here()
	var me: Player = world.local_player()
	if at == -1 or me.state != Player.State.IDLE or not me.controls_enabled or me._attack_time > 0.0 or Profile.data.gold <= 0 or missing(at) == 0:
		_still = 0.0
		_next = STILL
		return
	_still += delta
	if _still < _next:
		return
	_next += EVERY
	_pay(at)

func _pay(index: int) -> void:
	var spot: Dictionary = mission.state.spots[index]
	var coins: int = mini(ceili(spot.price / float(HANDFULS)), mini(missing(index), Profile.data.gold))
	Profile.spend(coins)
	_on_way[index] = _on_way.get(index, 0) + coins
	Net.submit_coins.rpc_id(1, index, coins)

## Somebody's coins landed. Every PC shows them.
func on_paid(index: int, paid: int, who: int, coins: int, change: int) -> void:
	if index >= _views.size():
		return
	mission.state.spots[index].paid = paid
	if who == Net.my_id():
		_on_way[index] = maxi(_on_way.get(index, 0) - coins, 0)
		Profile.spend(-change)
	if world.players.has(who) and coins > change:
		_views[index].take_coin(world.players[who].global_position)
	_views[index].refresh(mission.state.spots[index], is_open(mission.state.spots[index]), false)

# --- Host: being paid ---

func host_paid(id: int, index: int, coins: int) -> void:
	if index < 0 or index >= mission.state.spots.size() or coins <= 0 or not world.sheets.has(id):
		return
	var spot: Dictionary = mission.state.spots[index]
	var takes := 0
	if is_open(spot) and ((world.sheets[id].pos - spot.get("stand", spot.pos)) * Vector3(1, 0, 1)).length() < REACH + 2.5:
		takes = mini(coins, int(spot.price) - int(spot.paid))
	spot.paid += takes
	world.tally.add(id, "paid", takes)
	Net.world_event.rpc("mission_paid", [index, spot.paid, id, coins, coins - takes])
	if takes > 0 and spot.paid >= spot.price:
		if spot.kind == "stall":
			spot.sold += 1
		spot.done = spot.kind != "stall" or spot.what != "oil" or spot.sold >= CANS
		if not spot.done:
			spot.paid = 0
			spot.price = roundi(spot.price * DEARER / 5.0) * 5
		mission._send()
		Net.world_event.rpc("mission_bought", [index])
		_host_open(index, spot)

func _host_open(index: int, spot: Dictionary) -> void:
	match spot.kind:
		"chest":
			world.tally.add(1, "chests")
			for n in 2:
				mission._in(0.5 + n * 0.5, func(): world.host_give_loot(spot.pos + Vector3.UP * 0.5, func(stats): return Loot.from_chest(world.level, stats, 0.45, true)))
		"stall": _host_sell(spot)
		"pad": mission._in(0.9, mission.host_skip_room)
		"helper": mission._in(0.8, func(): mission.host_wake_helper(index))
