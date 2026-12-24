class_name Combos
extends Node
## Two friends' moves mix into something bigger. Recipes are in data/combos.json: gadget ids, the
## ultimate "guard", or "phys"/"magic" for any other ultimate of a class with that damage.
## The host notices them; everyone sees them.

const NEAR := 5.5            ## how close the two moves have to be
const REST := 5.0            ## seconds until the same recipe works again
## Seconds a move stays open for a friend to join in. The rest: SHORT.
const OPEN := {"music_box": 6.0, "overwind": 6.0, "bubble": 4.0, "ult": 7.0}
const SHORT := 2.5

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
				Net.world_event.rpc("ult_ring", [pos, kind.radius, kind.color])
			"pull":
				world.ults.pull(pos, kind.radius)
				world.host_blast(pos, kind.radius * 0.6, kind.damage * might, owner, 0.0)
			"zap": world.ults.zap(pos + Vector3.UP * 0.5, kind.radius, kind.damage * might, owner, 3)
		await get_tree().create_timer(float(kind.every)).timeout

# --- Everyone ------------------------------------------------------------------------

func show_mix(recipe: String, a: int, b: int, pos: Vector3) -> void:
	if not recipes().has(recipe):
		return
	var kind: Dictionary = recipes()[recipe]
	var color := Color(kind.color)
	Sound.play("ult_ready", pos)
	Fx.star(world, world.bent(pos) + Vector3.UP * 1.5, 7.0, color)
	Fx.ring(world, pos, kind.radius, color)
	Fx.pop_text(world, world.bent(pos) + Vector3.UP * 1.2, tr(kind.name) + "!", color.lightened(0.25), 118)
	for i in 10:
		Fx.puff(world, pos + LevelPlan.toward(i * 0.63) * 2.2 + Vector3.UP * randf_range(0.4, 2.0), color, 0.22)
	world.camera.shake(0.18)
	if Net.my_id() in [a, b]:
		var friend: int = b if Net.my_id() == a else a
		world.hud.toast(tr("%s with %s!") % [tr(kind.name), Net.players[friend].name if Net.players.has(friend) else "?"])
