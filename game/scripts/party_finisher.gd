class_name PartyFinisher
extends Node
## The Big Wind-Up: with two or more ultimates ready close together, anybody can call the others. They get
## three seconds to press, then everybody who did spends their ultimate on one huge shared move. What it
## does and looks like depends on the classes that take part (see FinisherFx).
## The host decides everything. Nobody loses their charge before it really starts, so leaving, falling or
## using your own ultimate meanwhile only takes you out of the call. Alone, none of this ever shows.

const NAME := "The Big Wind-Up"
const NEAR := 9.0            ## how close to the one who calls
const CALL := 3.0            ## seconds to press
const AGAIN := 3.0           ## seconds after a call that came to nothing
const REACH := 12.0          ## how far the move goes
const PART_HIT := 45.0       ## each part of the giant, as it clicks into place
const SLAM_HIT := 105.0     ## the blow at the end, from each who takes part
const MORE := 0.12           ## this much stronger with every player after the second
## Who comes first: strings hold everybody still, music comes last. Classes that aren't here come between.
const ORDER := ["puppet", "tinker", "archer", "guard", "brawler", "maker"]

var world: Node
## The call that is open: {by, until, in: [ids]}, or empty. On the host the truth, for others what it told.
var call_now := {}
var _rest := 0.0             ## host: no new call before this
var _busy := 0.0             ## the move itself runs until then
var _team: Array = []        ## the ids of those who take part in it

# --- Host ------------------------------------------------------------------------------------

## Somebody pressed: that opens a call, or joins the open one.
func host_press(id: int) -> void:
	if not host_can(id):
		return
	if not call_now.is_empty():
		if id not in call_now["in"] and _distance(id, call_now["in"][0]) <= NEAR * 1.4:
			Net.world_event.rpc("ult_joined", [id])
			_hurry()
	elif world.now() >= _rest and not host_mates(id).is_empty():
		Net.world_event.rpc("ult_call", [id, [id], CALL])

## Ready, on their feet, and nothing else going on.
func host_can(id: int) -> bool:
	return Net.is_host() and world.sheets.has(id) and not world.over and not world.sheets[id].down and world.sheets[id].ult >= 1.0 and world.now() >= _busy

## Others close by who could join.
func host_mates(id: int) -> Array:
	return world.sheets.keys().filter(func(other): return other != id and host_can(other) and _distance(id, other) <= NEAR)

func _distance(a: int, b: int) -> float:
	return world.sheets[a].pos.distance_to(world.sheets[b].pos) if world.sheets.has(a) and world.sheets.has(b) else INF

## Nobody is left to wait for: a blink, so everybody sees who is in, and off it goes.
func _hurry() -> void:
	if host_mates(call_now["in"][0]).all(func(id): return id in call_now["in"]):
		call_now.until = minf(call_now.until, world.now() + 0.35)

func _physics_process(_delta: float) -> void:
	if call_now.is_empty():
		return
	if not Net.is_host():
		if world.now() > call_now.until + 2.0:      # the host never leaves a call open this long
			call_now = {}
		return
	for id: int in call_now["in"].duplicate():
		if not host_can(id):
			Net.world_event.rpc("ult_unjoined", [id])
	if call_now.is_empty():
		return
	if world.over:
		_host_call_off()
	elif world.now() >= call_now.until:
		if call_now["in"].size() < 2:
			_host_call_off()
		else:
			_host_start(call_now["in"])

func _host_call_off() -> void:
	_rest = world.now() + AGAIN
	Net.world_event.rpc("ult_calloff", [])

## Somebody came (back) while a call is open.
func host_greet(id: int) -> void:
	if not call_now.is_empty() and id != Net.my_id():
		Net.world_event.rpc_id(id, "ult_call", [call_now.by, call_now["in"], call_now.until - world.now()])

static func in_order(who: Array) -> Array:
	var place := func(cls: String) -> float: return ORDER.find(cls) if cls in ORDER else 2.5
	who.sort_custom(func(a, b): return place.call(a[1]) < place.call(b[1]) if a[1] != b[1] else a[0] < b[0])
	return who

func _host_start(ids: Array) -> void:
	var who := in_order(ids.map(func(id): return [id, world.sheets[id]["class"]]))
	var pos: Vector3 = world.sheets[ids[0]].pos
	var slam := FinisherFx.slam_time(who.size())
	var might := {}
	for one in who:
		var s: Dictionary = world.sheets[one[0]]
		might[one[0]] = world.ults.might_of(one[0]) * (1.0 + MORE * (who.size() - 2))
		s.ult = 0.0
		s.ult_rest = world.now() + slam + 6.0
		s.safe_until = maxf(s.safe_until, world.now() + slam + 0.5)
		for what in ["ults", "combos"]:
			world.tally.add(one[0], what)
		s.perk.combos = s.perk.get("combos", 0) + 1
	Net.world_event.rpc("ult_together", [who, pos])
	for i in who.size():
		await get_tree().create_timer(FinisherFx.RISE if i == 0 else FinisherFx.beat(who.size())).timeout
		if _present(who).is_empty():
			return
		_host_part(who[i][1], _hand(who, i), pos, might[who[i][0]])
	await get_tree().create_timer(FinisherFx.WIND).timeout
	for i in who.size():
		if _present(who).is_empty():
			return
		world.host_blast(pos, REACH, SLAM_HIT * might[who[i][0]], _hand(who, i), 16.0 if i == 0 else 0.0)

func _present(who: Array) -> Array:
	return [] if world.over else who.filter(func(one): return world.sheets.has(one[0]))

## Who gets the credit: the one it belongs to, or somebody else of the party if that one has left.
func _hand(who: Array, i: int) -> int:
	return who[i][0] if world.sheets.has(who[i][0]) else _present(who)[0][0]

## Every class brings something of its own.
func _host_part(cls: String, id: int, pos: Vector3, might: float) -> void:
	world.host_blast(pos, REACH, PART_HIT * might * (1.5 if cls == "brawler" else 1.0), id, 12.0 if cls == "brawler" else 0.0)
	match cls:
		"puppet": world.ults.tie(pos, REACH, 3.5)
		"tinker": world.ults.zap(pos + Vector3.UP * 3.0, REACH, 35.0 * might, id, 6)
		"guard":
			for s in _friends_near(pos):
				world.sheets[s].shield = maxf(world.sheets[s].shield, 50.0)
		"maker":
			for s in _friends_near(pos):
				if world.sheets[s].down:
					world.host_help_up(s, 0.5)
				else:
					world.host_shield(s, world.sheets[s].stats.max_hp * 0.35, true, id, "ultimate")

func _friends_near(pos: Vector3) -> Array:
	return world.sheets.keys().filter(func(id): return world.sheets[id].pos.distance_to(pos) <= REACH)

# --- Everyone --------------------------------------------------------------------------------

func on_event(kind: String, d: Array) -> void:
	match kind:
		"ult_call":
			call_now = {"by": d[0], "in": d[1].duplicate(), "until": world.now() + d[2]}
			Sound.play("ult_ready")
		"ult_joined":
			if not call_now.is_empty() and d[0] not in call_now["in"]:
				call_now["in"].append(d[0])
		"ult_unjoined":
			if not call_now.is_empty():
				call_now["in"].erase(d[0])
				if call_now["in"].is_empty():
					call_now = {}
		"ult_calloff": call_now = {}
		"ult_together":
			call_now = {}
			_team = d[0].map(func(one): return one[0])
			_busy = world.now() + FinisherFx.slam_time(d[0].size()) + 1.0
			FinisherFx.stage(world, d[0], d[1])

## Whose number a hit adds to. All who take part strike as one, so they share one number on each enemy.
func credit(attacker: int) -> int:
	return Net.my_id() if world.now() < _busy and attacker in _team and Net.my_id() in _team else attacker

## Could the player at this PC open a call, or join the open one? What the button on the screen shows.
func offers() -> bool:
	var me: Player = world.local_player()
	if world.players.size() < 2 or me == null or not _ready_now(me):
		return false
	if not call_now.is_empty():
		return me.id not in call_now["in"] and world.players.has(call_now["in"][0]) and me.global_position.distance_to(world.players[call_now["in"][0]].global_position) <= NEAR * 1.4
	return world.players.values().any(func(p): return p != me and _ready_now(p) and p.global_position.distance_to(me.global_position) <= NEAR)

func _ready_now(player: Player) -> bool:
	return player.ult >= 1.0 and not player.is_down() and not world.over and world.now() >= _busy

## Does this key press mean "together"? While a call is open, the ultimate's own button joins too, so
## nobody spends theirs alone by mistake.
func wants(event: InputEvent) -> bool:
	if event.is_action_pressed("together"):
		return offers()
	return event.is_action_pressed("ultimate") and not call_now.is_empty() and (offers() or Net.my_id() in call_now["in"])
