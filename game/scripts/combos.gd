class_name Combos
extends Node
## Two friends' moves mix into something bigger. Recipes are in data/combos.json: gadget ids, the
## ultimate "guard", or "phys"/"magic" for any other ultimate of a class with that damage.
## The host notices them; everyone sees them.

const NEAR := 5.5            ## how close the two moves have to be
const REST := 5.0            ## seconds until the same recipe works again
## Seconds a move stays open for a friend to join in. The rest: SHORT.
const OPEN := {"music_box": 6.0, "overwind": 6.0, "bubble": 4.0, "ult": 7.0}
const SHORT := 4.0

var world: Node
var _moves: Array = []       ## host: [{tag, id, pos, until, stays}]
var _again := {}             ## recipe -> when it works again

static func recipes() -> Dictionary: return GameData._load("combos.json")

## A gadget or ultimate was used. `stays` = its effect stays in place instead of following the player.
func host_note(id: int, tag: String, pos: Vector3, stays := true, is_ult := false) -> void:
	_moves = _moves.filter(func(m): return world.now() < m.until and world.sheets.has(m.id))
	var mine := {"tag": tag, "id": id, "pos": pos, "stays": stays, "until": world.now() + float(OPEN["ult"] if is_ult else OPEN.get(tag, SHORT))}
	for other in _moves:
		var recipe := _find(tag, other.tag)
		if other.id == id or recipe == "" or world.now() < _again.get(recipe, 0.0) or _spot(other).distance_to(pos) > NEAR:
			continue
		_again[recipe] = world.now() + REST
		_moves.erase(other)      # each move mixes once
		_host_mix(recipe, id, other.id, _spot(other).lerp(pos, 0.5))
		return
	_moves.append(mine)
	Net.world_event.rpc("gad_open", [id, tag, pos, stays, mine.until - world.now()])

func _spot(move: Dictionary) -> Vector3: return move.pos if move.stays else world.sheets[move.id].pos

static func _find(a: String, b: String) -> String:
	for id in recipes():
		var of: Array = recipes()[id].of
		if (of[0] == a and of[1] == b) or (of[0] == b and of[1] == a):
			return id
	return ""

func _host_mix(recipe: String, a: int, b: int, pos: Vector3) -> void:
	var kind: Dictionary = recipes()[recipe]
	Net.world_event.rpc("ult_combo", [recipe, a, b, pos])
	for id in [a, b]:
		world.sheets[id].perk.combos = world.sheets[id].perk.get("combos", 0) + 1
		world.tally.add(id, "combos")
	var might: float = (_might(a) + _might(b)) / 2.0
	if kind.has("shield"):
		for id in world.sheets:
			if world.sheets[id].pos.distance_to(pos) < kind.radius:
				world.sheets[id].shield = maxf(world.sheets[id].shield, float(kind.shield))
				world.gadgets.renew(id)
	match kind.does:
		"march":
			for id in world.sheets:
				if world.sheets[id].pos.distance_to(pos) < kind.radius:
					world.sheets[id].perk.march = world.now() + float(kind.seconds)
		"tie":
			world.host_blast(pos, kind.radius, kind.damage * might, a, 0.0)
			world.ults.tie(pos, kind.radius, kind.seconds)
		_: _pulses(kind, a, b, pos, might)

func _might(id: int) -> float:
	var s: Dictionary = world.sheets[id]
	return 1.0 + s.stats.focus + (s.stats.power + s.stats[world.own_type(id)]) * 0.5

func _pulses(kind: Dictionary, a: int, b: int, pos: Vector3, might: float) -> void:
	for i in int(kind.times):
		var owner: int = a if i % 2 == 0 else b
		if world.over or not world.sheets.has(owner):
			return
		match kind.does:
			"blast":
				world.host_blast(pos, kind.radius, kind.damage * might, owner, 10.0 if i == int(kind.times) - 1 else 3.0)
				Net.world_event.rpc("ult_ring", [pos, kind.radius - 0.6 * (i % 2), world.sheets[owner]["class"]])
			"pull":
				world.ults.pull(pos, kind.radius)
				world.host_blast(pos, kind.radius * 0.6, kind.damage * might, owner, 0.0)
			"zap": world.ults.zap(pos + Vector3.UP * 0.5, kind.radius, kind.damage * might, owner, 3)
		await get_tree().create_timer(float(kind.every), false).timeout

# --- Everyone ------------------------------------------------------------------------

var _offers := [{}, {}, {}]  ## for each gadget, and the ultimate: {recipe, until, by}

## A friend's move is open. If something of yours that is ready mixes with it, you see how near you have to be,
## and what to press.
func show_open(id: int, tag: String, pos: Vector3, stays: bool, seconds: float) -> void:
	var me: Player = world.local_player()
	if me == null or id == me.id or not world.players.has(id):
		return
	var friend: Player = world.players[id]
	for i in 3:
		var recipe := _find(tag, me.abilities[i] if i < 2 else _own_tag(me))
		if recipe == "" or not _is_ready(me, i):
			continue
		var offer := {"recipe": recipe, "until": world.now() + seconds, "by": id}
		_offers[i] = offer
		var ring := FriendMark.ring(world, pos, NEAR, friend.cls, seconds, 0.8)
		var spot: Node3D = friend
		if stays:
			spot = ring
		else:
			ring.follow(friend)
		var sign := GadgetFx.Sign.new(recipes()[recipe].name, "ultimate" if i == 2 else "ability_%d" % (i + 1), spot, 1.6 if stays else 3.3)
		sign.until = func(): return offered(i) == recipe and _offers[i] == offer
		sign.tree_exiting.connect(func(): if is_instance_valid(ring) and ring.is_inside_tree(): ring.finish())
		world.add_child(sign)
		return      # one sign is enough

func _own_tag(me: Player) -> String: return "guard" if me.ult_id == "guard" else me.stats.own[0]

func _is_ready(me: Player, i: int) -> bool: return me.ult >= 1.0 if i == 2 else me.ability_wait[i] <= 0.0

## The recipe your gadget 0 or 1, or your ultimate (2), would make with a friend's right now, or "". For the display.
func offered(i: int) -> String:
	var me: Player = world.local_player()
	var offer: Dictionary = _offers[i]
	return offer.recipe if me and not offer.is_empty() and world.now() < offer.until and _is_ready(me, i) and world.players.has(offer.by) else ""

func show_mix(recipe: String, a: int, b: int, pos: Vector3) -> void:
	if not recipes().has(recipe):
		return
	_offers = _offers.map(func(offer): return {} if offer.get("by", 0) in [a, b] else offer)
	var kind: Dictionary = recipes()[recipe]
	var yours: bool = Net.my_id() in [a, b]
	Sound.play("ult_ready", pos)
	for who in [a, b]: world.ults.calm(who, 2.5)      # the old bursts would bury the seams
	UltCut.say(world, kind.name, Color(kind.color), [a, b], yours)
	# Two seams side by side, one in the colour of each.
	for i in 2:
		var who: int = [a, b][i]
		if world.players.has(who):
			FriendMark.ring(world, pos, kind.radius - 0.4 * i, world.players[who].cls, 1.4, 1.0 if yours else FriendMark.FRIEND)
	Fx.dust(world, pos, UltProp.CREAM, 14 if yours else 7, 0.4)
	if yours:
		world.camera.shake(0.12)
