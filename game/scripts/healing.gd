class_name Healing
extends RefCounted
## Host only: how much comes back, from what, and how soon and how often a thing from the belt works. Health
## comes back from MENDS alone (World.host_heal) and by being helped up; everything else gives a shield
## (World.host_shield, see OwnShield). The numbers in the texts of items and perks are what you get; only
## gifts without a number in their text (pickups, friends, helpers, music) get smaller with the difficulty.
## The numbers are in Balance.

const MENDS := ["oil_can", "checkpoint"]
const EXACT := ["second_wind", "kills", "oil_post", "shared"]      ## their texts say how much
const OIL_STEPS := 6
const OIL_STEP := 0.5        ## seconds

var world: Node
var got := {}                ## player id -> {source: health or shield really given}, for the tests
var _sips := {}              ## player id -> [[when, how much], ...] of the last second

func note(id: int, from: String, amount: float) -> void:
	if amount > 0.0:
		var mine: Dictionary = got.get_or_add(id, {})
		mine[from] = mine.get(from, 0.0) + amount

## What is left of a gift of `amount`.
func part(id: int, healer: int, from: String) -> float:
	if from in EXACT:
		return 1.0
	if healer in [0, id]:
		return Balance.by(Balance.GIFT)
	return Balance.by(Balance.FRIEND) * (Balance.MUSIC if from == "music_box" else 1.0)

## Shield on hit ("lifesteal"): never more than a sip a second, however many enemies one swing meets, and never more than your own shield holds.
func sip(id: int, amount: float) -> void:
	var s: Dictionary = world.sheets[id]
	var room: float = s.stats.max_hp * Balance.by(Balance.SIP) * Modifiers.value("sips")
	var last: Array = _sips.get(id, []).filter(func(one): return world.now() - one[0] < 1.0)
	for one in last:
		room -= one[1]
	var gets: float = world.guard.give(id, minf(amount * Modifiers.value("sips"), room), false)
	if gets > 0.0:
		last.append([world.now(), gets])
		note(id, "shield: hits", gets)
	_sips[id] = last

# --- The belt ---

## Seconds until this thing works again after it was used.
static func rest(item: String) -> float: return float(GameData.consumables()[item].rest) * Balance.by(Balance.REST)

## True if the thing may be used now, and then its pause begins. Somebody who asks too early hears how long it takes.
func host_take(id: int, item: String) -> bool:
	var ready: Dictionary = world.sheets[id].item_ready
	var left: float = ready.get(item, 0.0) - world.now()
	if item == "oil_can" and world.sheets[id].cans < 1:
		return false
	if left > 0.1:      # the slot on somebody's screen may be a moment ahead of this clock
		_tell(id, item, left, true)
		return false
	ready[item] = world.now() + rest(item)
	if item == "oil_can":
		world.sheets[id].cans -= 1
	return true

## How many Oil Cans everybody may use in one mission.
static func cans() -> int: return int(GameData.combat().cans)

## For somebody who may use more of them in this mission. They still have to own them.
func host_more_cans(id: int, many: int) -> void: world.sheets[id].cans += many

## For somebody who comes back: leaving makes nothing ready.
func host_greet(id: int) -> void:
	if world.sheets.has(id):
		for item in world.sheets[id].item_ready:
			var left: float = world.sheets[id].item_ready[item] - world.now()
			if left > 0.0:
				_tell(id, item, left, false)

func _tell(id: int, item: String, left: float, refused: bool) -> void:
	if id == 1:
		world.on_event("belt_rest", [id, item, left, refused])
	else:
		Net.world_event.rpc_id(id, "belt_rest", [id, item, left, refused])

func host_oil(id: int) -> void: world.sheets[id].oil = OIL_STEPS * OIL_STEP

## An Oil Can works bit by bit. Being hit doesn't stop it, falling does.
func tick(delta: float) -> void:
	for id in world.sheets:
		var s: Dictionary = world.sheets[id]
		if s.oil <= 0.0:
			continue
		if s.down:
			s.oil = 0.0
			continue
		var before := ceili(s.oil / OIL_STEP - 0.001)
		s.oil = maxf(s.oil - delta, 0.0)
		for step in range(ceili(s.oil / OIL_STEP - 0.001), before):
			var amount: float = s.stats.max_hp * Balance.OIL / OIL_STEPS
			world.host_heal(id, amount, false, "oil_can")
			if step % 2 == 0:
				Net.world_event.rpc("heal", [id, roundi(amount * 2.0)])
