class_name OwnShield
extends RefCounted
## Host only: the shield every toy has of its own. It takes a blow before health does, and comes back by itself
## after a moment without being hurt, so stepping back in time is worth something. Shields from tricks
## (`shield` in the sheet) lie on top of it, are used up first and fade as always (Gadgets).
## Whatever used to mend, apart from Healing.MENDS, fills this one first (World.host_shield). The numbers are
## in "shield" in data/combat.json and SHIELD_ in balance.gd. In a sheet: own, own_max, own_at (when it was last hurt).

var world: Node

static func rules() -> Dictionary: return GameData.combat().shield

static func most(max_hp: float) -> float: return roundf(max_hp * float(rules().part))

## What a new sheet starts with.
static func fresh(max_hp: float) -> Dictionary: return {"own": most(max_hp), "own_max": most(max_hp), "own_at": -99.0}

## How much is there after `delta` more seconds, when the last blow was `since` seconds ago.
static func grown(own: float, own_max: float, since: float, delta: float) -> float:
	return minf(own + own_max / Balance.by(Balance.SHIELD_FILL) * delta, own_max) if since >= Balance.by(Balance.SHIELD_WAIT) else own

func fill(id: int) -> void: world.sheets[id].own = world.sheets[id].own_max

## Takes what it can of a blow and returns the rest. Tricks go first.
func soak(id: int, amount: float) -> float:
	var s: Dictionary = world.sheets[id]
	s.own_at = world.now()
	world.tally.add(id, "soaked", minf(s.shield + s.own, amount))
	for layer in ["shield", "own"]:
		var part := minf(s[layer], amount)
		s[layer] -= part
		amount -= part
	return amount

func tick(delta: float) -> void:
	for id in world.sheets:
		var s: Dictionary = world.sheets[id]
		if not s.down:
			s.own = grown(s.own, s.own_max, world.now() - s.own_at, delta)

## Growing right now: what the display shows.
func is_coming(s: Dictionary) -> bool: return not s.down and s.own < s.own_max and world.now() - s.own_at >= Balance.by(Balance.SHIELD_WAIT)

## Fills the own shield, and what is left over lies on top like a trick's, up to a point. Returns what was really given.
func give(id: int, amount: float, on_top := true) -> float:
	var s: Dictionary = world.sheets[id]
	if s.down or amount <= 0.0:
		return 0.0
	var gets := minf(amount, s.own_max - s.own)
	s.own += gets
	if on_top:
		var room: float = maxf(s.stats.max_hp * float(rules().on_top) - s.shield, 0.0)
		var extra := minf(amount - gets, room)
		s.shield += extra
		gets += extra
	return gets

## Every how many seconds somebody's new level may fill it, whatever their PC says.
const LEVEL_EVERY := 5.0

func levelled(id: int) -> void:
	var s: Dictionary = world.sheets[id]
	if not s.down and world.now() - s.perk.get("levelled", -INF) >= LEVEL_EVERY:
		s.perk.levelled = world.now()
		fill(id)
