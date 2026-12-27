class_name Life
extends RefCounted
## Host only: what happens to the health of players. Being hurt, falling, going down, getting up again, being
## mended and being given a shield all pass by here; how much a source may give is up to Healing. World keeps a short call for
## each of them, under the same name, so the rest of the game needs to know only the world.

var world: Node

## Hurts one player. Dodging, bubbles and protection against this type count. `push` throws them away from `from`.
func host_hurt_player(id: int, amount: float, from := Vector3.INF, push := 0.0, type := "phys") -> void:
	if world.mission.scenes.on != "" or world.mission.films.holding():
		return
	if id < 0 and not world.over:
		world.mission.hurt_helper(amount, from)
	if not world.sheets.has(id) or world.over or world.mission.films.holding():
		return
	var s: Dictionary = world.sheets[id]
	if s.state == Player.State.DODGE and not s.down and world.now() - s.get("rolled_at", -9.0) > 0.4:
		s.rolled_at = world.now()
		world.tally.add(id, "dodged")
	if s.state == Player.State.DODGE and not s.down and world.now() >= s.safe_until:
		world.close_calls.met(id, from)
	else:
		world.close_calls.touched(id, from)
	if s.down or s.state == Player.State.DODGE or s.state == Player.State.LEAP or world.now() < s.safe_until:
		return
	amount *= Balance.bite(world.level, s.level) * Modifiers.value("taken") * (1.0 - (s.stats.ward if type == "magic" else s.stats.armor)) * world.perks.taken(id) * world.ults.taken(s.pos)
	amount = world.guard.soak(id, amount)
	s.safe_until = world.now() + 0.35
	s.hit_at = world.now()
	world.perks.hurt_by(id, from, amount)
	if push > 0.0 and from.is_finite() and not world.perks.has(id, "rooted") and not world.perks.path(id, "unstoppable") and not (s.shield > 0.0 and world.perks.path(id, "living_fortress")):
		var dir: Vector3 = (s.pos - from) * Vector3(1, 0, 1)
		Net.world_event.rpc("push", [id, dir.normalized() * push])
	if amount < 0.5:
		Net.world_event.rpc("soak", [id])
		return
	Telemetry.host_hurts(id, from, minf(amount, s.hp))
	_host_lose_hp(id, amount)

func host_hurt_area(pos: Vector3, radius: float, amount: float, push := 6.0, type := "phys") -> void:
	for t in world.foe_targets():
		if ((t.pos - pos) * Vector3(1, 0, 1)).length() <= radius and absf(t.pos.y - pos.y) < 2.5:
			host_hurt_player(t.id, amount, pos, push, type)

func host_fell(id: int) -> void:
	if world.sheets.has(id) and not world.sheets[id].down and not world.over and world.mission.scenes.on == "" and not world.mission.films.holding():
		world.tally.add(id, "cliff")
		Telemetry.host_hurts(id, Vector3.INF, minf(GameData.combat().fall_damage, world.sheets[id].hp))
		_host_lose_hp(id, GameData.combat().fall_damage)

func _host_lose_hp(id: int, amount: float) -> void:
	var s: Dictionary = world.sheets[id]
	s.hp -= amount
	s.own_at = world.now()
	world.tally.add(id, "hurt", amount)
	world.ults.charge(id, amount * 1.5)
	if s.hp <= 0.0 and world.perks.last_stand(id):
		s.hp = 1.0
	Net.world_event.rpc("hurt", [id, roundi(amount)])
	world.perks.late.hurt(id)
	if s.hp <= 0.0:
		s.hp = 0.0
		s.down = true
		s.revive = 0.0
		s.bleed = 0.0
		s.own = 0.0
		world.tally.add(id, "downs")
		Net.world_event.rpc("down", [id])

## Health comes back from Healing.MENDS and by being helped up, and from nothing else.
func host_heal(id: int, amount: float, show := true, from := "") -> void:
	var s: Dictionary = world.sheets[id]
	if s.down or from not in Healing.MENDS:
		if from not in Healing.MENDS:
			push_error("%s may not mend, only give a shield" % from)
		return
	var gets := minf(amount, s.stats.max_hp - s.hp)
	Telemetry.host_heals(id, gets)
	world.healing.note(id, from, gets)
	s.hp += gets
	if show:
		Net.world_event.rpc("heal", [id, roundi(amount)])

## Everything else that is good for a toy: a shield. `giver` is who gets the credit; their "healing" counts.
func host_shield(id: int, amount: float, show := true, giver := 0, from := "other") -> void:
	var s: Dictionary = world.sheets[id]
	if s.down:
		return
	amount *= world.healing.part(id, giver, from)
	var known: bool = world.sheets.has(giver)
	if known:
		amount *= 1.0 + world.sheets[giver].stats.healing
	var gets: float = world.guard.give(id, amount, true, 25.0 if known and world.perks.has(giver, "soft_landing") else 0.0)
	if known:
		world.tally.add(giver, "healed", gets * (1.0 if id != giver else 0.3))
		world.ults.charge(giver, gets * 1.5)
		world.perks.late.shielded(giver, id, gets)
	world.healing.note(id, "shield: " + from + ("" if giver in [0, id] else " (friend)"), gets)
	if show and gets >= 1.0:
		Net.world_event.rpc("shielded", [id, roundi(gets)])

# --- Down, and up again ---

## With one life each nobody gets up, whoever asks.
func _host_revive(id: int, part: float) -> void:
	if Hardcore.on():
		return
	var s: Dictionary = world.sheets[id]
	s.down = false
	s.hp = s.stats.max_hp * part
	s.own = s.own_max if part >= 1.0 else 0.0
	s.own_at = world.now()
	Telemetry.host_heals(id, s.hp)
	s.safe_until = world.now() + 2.0
	Net.world_event.rpc("revive", [id])

## Nobody can help this one up any more; the checkpoint can.
func is_out(id: int) -> bool:
	return world.sheets[id].down and Hardcore.on() or world.sheets[id].down and world.sheets.size() > 1 and (world.sheets[id].revived >= int(GameData.combat().revives) or Net.mission.get("modifier", "") == "no_revive")

## A friend, a concert or a found bot gets somebody up. Counts toward the limit.
func host_help_up(id: int, part: float) -> void:
	if world.sheets.has(id) and world.sheets[id].down and not is_out(id):
		world.sheets[id].revived += 1
		_host_revive(id, part)

## Standing next to a fallen friend winds them back up, faster with more helpers. Nobody helps while
## being hit. If everyone is down, it's over.
func tick(delta: float) -> void:
	var anyone_up := false
	var times: Array = GameData.combat().revive_seconds
	for id in world.sheets:
		var s: Dictionary = world.sheets[id]
		if not s.down:
			anyone_up = anyone_up or not Bots.is_id(id)
			continue
		s.bleed += delta
		if is_out(id):
			s.revive = -1.0
			continue
		var helpers: int = world.mission.helper_near(s.pos) if world.mission.helper_may_wind(id) else 0
		var who := []
		var part: float = GameData.combat().revive_health
		for other in world.sheets:
			var o: Dictionary = world.sheets[other]
			if not o.down and o.pos.distance_to(s.pos) < 2.2 and world.now() - o.hit_at > 1.0:
				who.append(other)
				helpers += 2 if world.perks.has(other, "quick_tune") else 1
				if world.perks.path(other, "guardian_angel"):
					part = 0.5
		var speed: float = 1.0 / times[mini(helpers, times.size()) - 1] if helpers > 0 else -0.12
		s.revive = clampf(s.revive + delta * speed, 0.0, 1.0)
		if s.revive >= 1.0:
			host_help_up(id, part)
			for other in who:
				world.tally.add(other, "helped")
	# Alone, a few seconds of grace, so a spare key can still save the day, or a helper who is on its way.
	var grace := 1.5
	if world.people().size() == 1:
		grace = 1.5 if Hardcore.on() else 9.0 if world.mission.helper_target() and world.mission.helper_may_wind(world.people()[0]) else 4.0
	if not anyone_up and world.crew.may_rescue():
		anyone_up = true
	if not anyone_up and not world.sheets.is_empty() and world.people().all(func(id): return world.sheets[id].bleed > grace):
		world.host_finish(false)
