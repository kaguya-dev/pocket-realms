class_name LatePerks
## What toys get on the long road to level 50: gifts every toy receives, and the class paths of level 40 and
## 50 that change a rule. Host only, asked by Perks.

## level -> gift. Nobody chooses these; they are simply there from that level on.
const GIFTS := {
	5: {"name": "Second Wind", "text": "Falling below 30% health gives a shield of 12% of your health. Works every 90 seconds."},
	15: {"name": "Pre-wound", "text": "Your ultimate starts every mission half charged."},
	25: {"name": "Loose Change", "text": "Every twelfth enemy you beat makes both gadgets ready."},
	35: {"name": "Afterglow", "text": "For 6 seconds after your ultimate you deal 25% more damage and take 20% less."},
	45: {"name": "Mint Condition", "text": "Deal 12% more damage while your health is full."},
}

var world: Node

func _init(the_world: Node) -> void: world = the_world

func gift(id: int, level: int) -> bool: return world.sheets.has(id) and world.sheets[id].level >= level

func _path(id: int, rule: String) -> bool: return world.perks.path(id, rule)

## Counts up to `every`; true each time it gets there.
func _nth(id: int, what: String, every: int) -> bool:
	var perk: Dictionary = world.sheets[id].perk
	perk[what] = perk.get(what, 0) + 1
	if perk[what] < every:
		return false
	perk[what] = 0
	return true

## Hurts everything around a spot. Grows with the mission, or it would mean nothing at level 50.
func _burst(id: int, pos: Vector3, radius: float, amount: float, but: Enemy = null) -> void:
	Net.world_event.rpc("boom", [pos, radius, "land"])
	for other: Enemy in world.enemies.values():
		if other != but and not other.is_dead() and other.global_position.distance_to(pos) < radius + other.body_radius:
			world.host_strike(other, amount * (1.0 + 0.12 * (world.level - 1)), id, Vector3.ZERO, false, false, true)

func _low(s: Dictionary, part: float) -> bool: return s.hp < s.stats.max_hp * part

## Multiplies damage taken.
func taken(id: int) -> float:
	var s: Dictionary = world.sheets[id]
	var out := 1.0
	if _path(id, "last_banner") and _low(s, 0.5):
		out *= 0.75
	if world.now() < s.perk.get("glow", 0.0):
		out *= 0.8
	return out

## Added to the damage dealt: 0.25 is a quarter more.
func dealt(id: int, enemy: Enemy, heavy: bool, spark: bool) -> float:
	var s: Dictionary = world.sheets[id]
	var perk: Dictionary = s.perk
	var out := 0.0
	if world.now() < perk.get("glow", 0.0):
		out += 0.25
	if gift(id, 45) and s.hp >= s.stats.max_hp - 0.5:
		out += 0.12
	if s.specs.is_empty():
		return out
	if heavy and _path(id, "sentinel") and perk.get("stored", 0.0) > 0.0:
		if perk.get("let_go", 0.0) == 0.0:      # one swing may hit several
			perk.let_go = world.now() + 0.15
		if world.now() <= perk.let_go:
			out += perk.stored
		else:
			perk.stored = 0.0
			perk.let_go = 0.0
	if _path(id, "living_fortress") and s.shield > 0.0:
		out += 0.25
	if _path(id, "last_banner") and _low(s, 0.5):
		out += 0.2
	if _path(id, "one_two") and _nth(id, "blows", 10):
		out += 2.0
	if heavy and _path(id, "knockout") and enemy.hp < enemy.max_hp * 0.2 and enemy.champion == null and enemy.kind != world.realm.plan.world.boss:
		out += 30.0
	if spark and _path(id, "overload") and _nth(id, "sparks", 8):
		out += 3.0
	if _path(id, "ambush") and enemy.hp >= enemy.max_hp:
		out += 0.6
	if world.now() < perk.get("exit", 0.0):
		out += 0.25
	if _path(id, "ensemble"):
		out += 0.2 if world.sheets.size() == 1 else 0.08 * (world.perks._near(id).size() - 1)
	return out

func sure_crit(id: int) -> bool:
	var perk: Dictionary = world.sheets[id].perk
	var out: bool = perk.get("reaped", false)
	perk.reaped = false
	return out

func dodged(id: int) -> void:
	if _path(id, "perfect_exit"):
		world.sheets[id].perk.exit = world.now() + 3.0

func hurt(id: int) -> void:
	var s: Dictionary = world.sheets[id]
	if _path(id, "sentinel"):
		s.perk.stored = minf(s.perk.get("stored", 0.0) + 0.2, 0.6)
	if gift(id, 5) and s.hp > 0.0 and _low(s, 0.3) and world.now() >= s.perk.get("wind_again", 0.0):
		s.perk.wind_again = world.now() + 90.0
		world.host_shield(id, s.stats.max_hp * 0.12, true, 0, "second_wind")

func landed(id: int, enemy: Enemy, crit: bool) -> void:
	if crit and _path(id, "grand_finale"):
		_charge(id, 0.01)
	if _path(id, "crescendo") and _nth(id, "beats", 8):
		_burst(id, enemy.global_position, 3.2, 14.0, enemy)
		for other in world.perks._near(id):
			world.host_shield(other, 6.0, other == id, id, "perk")

func beat(id: int, enemy: Enemy, spark: bool, echo: bool) -> void:
	var s: Dictionary = world.sheets[id]
	if gift(id, 25) and _nth(id, "change", 12):
		_wind(id, -1, 99.0)
	if _path(id, "big_appetite") and not s.down:
		world.host_shield(id, s.stats.max_hp * 0.02, false, 0, "kills")
	if _path(id, "last_act") and not s.down:
		world.host_shield(id, s.stats.max_hp * 0.015, false, 0, "kills")
		s.perk.reaped = true
	if echo:
		return
	if _path(id, "earthshaker") and _nth(id, "quake", 5):
		_burst(id, s.pos, 4.5, 26.0)
	if spark and _path(id, "chain_reaction"):
		_burst(id, enemy.global_position, 3.0, 15.0, enemy)

func used_gadget(id: int, slot: int) -> void:
	if _path(id, "warden"):
		for other in world.perks._near(id):
			world.sheets[other].shield = maxf(world.sheets[other].shield, 15.0 + 0.5 * world.sheets[id].level)
	if _path(id, "twin_tools"):
		_wind(id, 1 - slot, 3.0)
	if _path(id, "perpetual"):
		_charge(id, 0.08)

func used_ult(id: int) -> void:
	if gift(id, 35):
		world.sheets[id].perk.glow = world.now() + 6.0

func shielded(giver: int, id: int, amount: float) -> void:
	if _path(giver, "harmony"):
		var s: Dictionary = world.sheets[id]
		s.shield = maxf(s.shield, minf(s.shield + amount * 0.5, 40.0))

## Multiplies how fast an ultimate charges.
func charging(id: int) -> float:
	return 1.35 if world.perks._near(id).any(func(other): return _path(other, "big_band")) else 1.0

func _charge(id: int, part: float) -> void:
	var s: Dictionary = world.sheets[id]
	if not s.down and world.now() > s.ult_rest:
		s.ult = minf(s.ult + part, 1.0)

## Gadgets are ready this much sooner; slot -1 means both.
func _wind(id: int, slot: int, seconds: float) -> void:
	for i in 2:
		if slot in [-1, i]:
			world.sheets[id].ready_at[i] -= seconds
	Net.world_event.rpc("gadget_wound", [id, slot, seconds])
