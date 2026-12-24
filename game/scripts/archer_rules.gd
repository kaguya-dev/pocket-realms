class_name ArcherRules
extends RefCounted
## Host only: what the Elastic Archer's perks and paths change, and the rubber band every dodge leaves behind.

const FAR := Vector2(4.0, 10.0)      ## from how far "far away" starts to count, and where it counts in full
const RHYTHM := 0.06                 ## faster per perfect shot in a row
const RHYTHM_LASTS := 5.0
const BAND_REST := 6.0
const BAND_LASTS := 3.0
const BAND_REACH := 1.7

var world: Node

## How much of the bonus for far away enemies counts here, 0..1.
func far(id: int, enemy: Enemy) -> float:
	return clampf(inverse_lerp(FAR.x, FAR.y, enemy.global_position.distance_to(world.sheets[id].pos)), 0.0, 1.0)

## Adds to the multiplier of any damage.
func dealt(id: int, enemy: Enemy) -> float:
	var most: float = 0.06 * world.perks.points(id, "long_shot") + (0.15 if world.perks.path(id, "far_sight") else 0.0)
	return most * far(id, enemy) if most > 0.0 else 0.0

## Multiplies the damage of a perfect shot.
func perfect(id: int) -> float:
	return 1.0 + 0.08 * world.perks.points(id, "steady_hand") + (0.25 if world.perks.path(id, "deadeye") else 0.0)

## Perfect shots in a row, up to five, for the perk "In Rhythm".
func rhythm(s: Dictionary) -> int:
	return mini(s.perk.get("row", 0), 5) if s.talents.has("in_rhythm") and world.now() < s.perk.get("row_until", 0.0) else 0

## A dart leaves the bow. Only perfect ones keep the row going; missing doesn't end it.
func shot(id: int, step: int) -> void:
	var perk: Dictionary = world.sheets[id].perk
	perk.row = (perk.get("row", 0) + 1 if world.now() < perk.get("row_until", 0.0) else 1) if step == Charge.PERFECT else 0
	perk.row_until = world.now() + RHYTHM_LASTS

## A perfect shot hits somebody.
func landed(enemy: Enemy, id: int) -> void:
	if not world.sheets.has(id):
		return
	var perk: Dictionary = world.sheets[id].perk
	world.tally.add(id, "perfect")
	if perk.get("row", 0) > world.tally.of(id, "best_row"):
		world.tally.add(id, "best_row", perk.row - world.tally.of(id, "best_row"))
	if world.perks.has(id, "sticky_cups"):
		perk.cups = perk.get("cups", 0) + 1
		if perk.cups % 4 == 0 and not enemy.is_dead() and enemy.data.knockback > 0.0:
			world.ults.tie(enemy.global_position, 0.1, 2.0)

func beaten(id: int, enemy: Enemy) -> void:
	if world.sheets[id]["class"] == "archer" and far(id, enemy) > 0.5:
		world.tally.add(id, "far_kills")

## Every dodge leaves a stretched rubber band that flings back the first ones who run into it.
func dodged(id: int) -> void:
	var s: Dictionary = world.sheets[id]
	if s["class"] != "archer" or world.now() < s.perk.get("band_again", 0.0):
		return
	var trapper: bool = world.perks.path(id, "trapper")
	s.perk.band_again = world.now() + BAND_REST * (0.5 if trapper else 1.0)
	var at: Vector3 = s.pos
	Net.world_event.rpc("archer_band", [at, s.yaw, BAND_LASTS])
	var end: float = world.now() + BAND_LASTS
	while world.now() < end and not world.over and world.sheets.has(id):
		var near: Array = world.enemies.values().filter(func(e): return not e.is_dead() and ((e.global_position - at) * Vector3(1, 0, 1)).length() < BAND_REACH + e.body_radius)
		if not near.is_empty():
			Net.world_event.rpc("archer_twang", [at])
			for enemy: Enemy in near:
				var away: Vector3 = ((enemy.global_position - s.pos) * Vector3(1, 0, 1)).normalized()
				world.host_strike(enemy, 14.0 * Stats.might(s.stats, "phys"), id, away * 20.0, false, false, true, "phys")
				if trapper:
					world.ults.tie(enemy.global_position, 0.1, 2.0)
			return
		await world.get_tree().physics_frame
