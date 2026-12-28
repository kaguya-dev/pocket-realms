class_name Perks
## Class perks that change the rules rather than just a number. Host only.
## Plain number perks live in data/classes.json under "gives" and are added up by Stats.

const NEAR := 6.0

var world: Node:
	set(value):
		world = value
		late = LatePerks.new(value)
var late: LatePerks

func points(id: int, perk: String) -> int:
	return int(world.sheets[id].talents.get(perk, 0)) if world.sheets.has(id) else 0

func has(id: int, perk: String) -> bool:
	return points(id, perk) > 0

## Class paths that change a rule: "rule" in data/classes.json.
func path(id: int, rule: String) -> bool:
	return world.sheets.has(id) and world.sheets[id].specs.any(func(s): return s.get("rule", "") == rule)

## Friends (and yourself) close to this player, who are still up.
func _near(id: int) -> Array:
	return world.sheets.keys().filter(func(other): return not world.sheets[other].down and world.sheets[other].pos.distance_to(world.sheets[id].pos) < NEAR)

## Multiplies damage this player takes.
func taken(id: int) -> float:
	var out := 1.0
	for other in _near(id):
		if other != id and has(other, "bodyguard"):
			out = 0.85
	out *= world.engineer.taken(id)
	if world.ults.engineer.in_walker(id):
		out *= 0.5
	if path(id, "phantom") and world.now() < world.sheets[id].perk.get("phantom", 0.0):
		out *= 0.6
	if world.now() < world.sheets[id].perk.get("absorb", 0.0):
		out *= 1.0 - 0.07 * points(id, "shock_absorber")
	return out * late.taken(id)

func hurt_by(id: int, from: Vector3, _amount: float) -> void:
	var spikes := points(id, "spiky_shell")
	if spikes == 0 or not from.is_finite():
		return
	for enemy: Enemy in world.enemies.values():
		if not enemy.is_dead() and enemy.global_position.distance_to(from) < 0.6 + enemy.body_radius:
			world.host_strike(enemy, 9.0 * spikes, id, Vector3.ZERO, false, false, true)
			return

func last_stand(id: int) -> bool:
	var s: Dictionary = world.sheets[id]
	var often := path(id, "last_wall")
	if not (often or has(id, "last_stand")) or world.now() < s.perk.get("stand_again", 0.0):
		return false
	s.perk.stand_again = world.now() + (30.0 if often else 60.0)
	s.safe_until = world.now() + 1.5
	Net.world_event.rpc("last_stand", [id])
	return true

## Multiplies damage this player deals.
func dealt(id: int, enemy: Enemy, heavy: bool, spark: bool) -> float:
	var s: Dictionary = world.sheets[id]
	var out: float = 1.0 + 0.03 * points(id, "momentum") * momentum(id) + world.close_calls.dealt(id)
	if heavy:
		out += 0.10 * points(id, "heavy_hands") + (0.2 if path(id, "crusher") else 0.0)
	if spark:
		out += 0.08 * points(id, "big_sparks")
	if has(id, "bounce_back") and s.hp < s.stats.max_hp * 0.4:
		out += 0.25
	if has(id, "finisher") and enemy.hp < enemy.max_hp * 0.3:
		out += 0.40
	if has(id, "goggles") and not world.enemies.values().any(func(e): return not e.is_dead() and e.global_position.distance_to(s.pos) < 4.0 + e.body_radius):
		out += 0.15
	var duet := 0
	for other in _near(id):
		duet = maxi(duet, points(other, "side_by_side"))
	if _near(id).any(func(other): return path(other, "captain")):
		out += 0.08
	if world.now() < s.perk.get("march", 0.0):
		out += 0.3
	return out + 0.04 * duet + late.dealt(id, enemy, heavy, spark) + world.engineer.dealt(id) + world.archers.dealt(id, enemy)

func sure_crit(id: int) -> bool:
	var s: Dictionary = world.sheets[id]
	if has(id, "smoke_step") and s.perk.get("smoke", false):
		s.perk.smoke = false
		return true
	return late.sure_crit(id)

func dodged(id: int) -> void:
	world.sheets[id].perk.smoke = true
	world.sheets[id].perk.phantom = world.now() + 2.3
	late.dodged(id)
	world.archers.dodged(id)

func landed(id: int, enemy: Enemy, amount: float, heavy: bool, spark: bool, crit: bool) -> void:
	var s: Dictionary = world.sheets[id]
	s.perk.absorb = world.now() + 1.5
	late.landed(id, crit)
	if heavy and has(id, "shield_bash"):
		var before: float = s.shield
		s.shield = maxf(s.shield, minf(s.shield + 4.0 * points(id, "shield_bash"), 40.0))
		share(id, s.shield - before)
	if spark and randf() < 0.12 * points(id, "static") + (1.0 if path(id, "storm") else 0.0):
		for other: Enemy in world.enemies.values():
			if other != enemy and not other.is_dead() and other.global_position.distance_to(enemy.global_position) < 5.0:
				world.host_strike(other, amount * 0.6, id, Vector3.ZERO, false, false, true)
				Net.world_event.rpc("ult_arc", [enemy.global_position, other.global_position])
				break
	if crit and has(id, "quick_thread") and s.own < s.own_max:
		s.own_at -= 0.3 * points(id, "quick_thread")

func beat(id: int, enemy: Enemy, heavy: bool, echo: bool, spark := false) -> void:
	var s: Dictionary = world.sheets[id]
	late.beat(id, enemy, spark, echo)
	world.archers.beaten(id, enemy)
	if has(id, "momentum"):
		s.perk.stacks = mini(momentum(id) + 1, 5)
		s.perk.stacks_until = world.now() + 6.0
	if has(id, "loose_strings"):
		Net.world_event.rpc("dodge_ready", [id])
	if heavy and not echo and has(id, "rubble"):
		Net.world_event.rpc("boom", [enemy.global_position, 2.8, "land"])
		for other: Enemy in world.enemies.values():
			if other != enemy and not other.is_dead() and other.global_position.distance_to(enemy.global_position) < 2.8 + other.body_radius:
				world.host_strike(other, 22.0, id, Vector3.ZERO, false, false, true)

func momentum(id: int) -> int:
	var perk: Dictionary = world.sheets[id].perk
	return perk.get("stacks", 0) if world.now() < perk.get("stacks_until", 0.0) else 0

func used_gadget(id: int, slot := 0) -> void:
	late.used_gadget(id, slot)
	if has(id, "overclock"):
		world.sheets[id].perk.overclock = world.now() + 4.0
	if has(id, "spare_sparks"):
		for other in _near(id):
			world.host_shield(other, 8.0, other == id, id, "perk")

## Helping Hands: friends near you get a third of a shield you got.
func share(id: int, amount: float) -> void:
	if amount > 0.0 and has(id, "helping_hands"):
		for other in _near(id):
			if other != id:
				world.host_shield(other, amount / 3.0, false, id, "shared")
