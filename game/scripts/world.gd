extends Node3D
## The running mission: level, players, enemies, and the host's rules.
## Everything named host_* only ever runs on the host. What it decides reaches the others
## through snapshots (positions, health) and Net.world_event (things that happen).

## How hard everything hits, by difficulty, on top of its higher level. A first real evening on the hardest one
## ended without a single fall, so the top got more of it and the first got less.
const SNAPSHOT_RATE := 1.0 / 30.0
const PLAYER_ROW := 12
const ENEMY_ROW := 10
const HELPER_SLOT := 50      ## a player row that belongs to the found helper
const QUICK_LIMIT := 1.2     ## no dodge or leap, or one after the other, lasts longer

var players := {}          ## peer id -> Player
var enemies := {}          ## enemy id -> Enemy
var realm := Realm.new()
var mission := Mission.new()
var camera := GameCamera.new()
var hud := Hud.new()
var ults := Ultimates.new()      ## the ultimates
var combos := Combos.new()       ## two friends' moves together
var finisher := PartyFinisher.new()      ## everybody's ultimates as one
var close_calls := CloseCall.new()      ## rolling away in the last moment
var hunt := Hunt.new()                  ## host only: enemies that go for the player at the back
var healing := Healing.new()            ## host only: what gives life back, and the pauses of the belt
var perks := Perks.new()         ## class perks that change the rules
var skills := SkillMoves.new()   ## what a blow is, and the big moves
var archers := ArcherRules.new()
var twist: Node = null     ## the world's own trick, if it has one (data/worlds: scripts.twist)
var level := 1             ## enemy and loot level
var numbers := HitNumbers.new()  ## what jumps off whoever is hit
var crew := BotCrew.new()     ## the bots' minds, and what they say
var tally := Tally.new()   ## host: who did what, for goals and awards
var over := false

# Host only: peer id -> what the host knows about a player. See _new_sheet().
var sheets := {}
var _snapshot_timer := 0.0
var _clock := 0.0
var _next_enemy := 1
var _pace := 1.0             ## how much faster this mission runs
var _next_shot := 1
var _shots := {}
var _kinds: Array = GameData.enemies().keys()

func _ready() -> void:
	Toy.set_world_bend(true)
	level = int(Net.mission.get("level", 1))
	_pace = Modifiers.pace()
	Engine.time_scale *= _pace
	add_child(realm)
	realm.build(int(Net.mission.seed), false, Net.mission.world)
	realm.plan.world = realm.plan.world.merged({"boss": GameData.known_boss(Net.mission.world, Net.mission.get("boss"))}, true)
	realm.add_atmosphere()
	add_child(camera)
	ults.world = self
	add_child(ults)
	combos.world = self
	add_child(combos)
	finisher.world = self
	add_child(finisher)
	perks.world = self
	close_calls.world = self
	healing.world = self
	hunt.world = self
	add_child(numbers)
	skills.world = self
	archers.world = self
	ults.archer.world = self
	crew.world = self
	mission.setup(self)
	add_child(mission)
	add_child(crew)
	add_child(hud)
	hud.setup(self)
	if realm.plan.world.scripts.twist != "":
		twist = load(realm.plan.world.scripts.twist).new()
		twist.set("world", self)
		add_child(twist)
	GlobeIris.open_on(self, Warmup.mission.bind(self), realm.plan.world.name)
	Net.players_changed.connect(_match_players)
	Net.notice.connect(hud.toast)
	Net.mission_over.connect(_on_mission_over)
	Profile.levelled_up.connect(func(_l): Sound.play("level_up"); hud.toast("Level up!"))
	_match_players()
	Net.world = self
	Sound.music(realm.plan.world.music)
	if Net.is_host():
		mission.host_start.call_deferred()
		_send_first_state.call_deferred()
	else:
		Net.world_ready.rpc_id(1)

func _send_first_state() -> void:
	Net.mission_state.rpc(mission.state)

func _exit_tree() -> void:
	_normal_pace()
	if Net.world == self:
		Net.world = null

func _normal_pace() -> void:
	Engine.time_scale /= _pace
	_pace = 1.0

func _match_players() -> void:
	var before := party()
	for id in players.keys():
		if not Net.players.has(id):
			Fx.dust(self, players[id].global_position, Color.WHITE, 20, 0.5)
			players[id].queue_free()
			players.erase(id)
			if sheets.has(id):
				Net.comeback.keep(id, sheets[id], tally.take(id), mission.state.rested)
			sheets.erase(id)
	for id: int in Net.players:
		if players.has(id):
			continue
		var info: Dictionary = Net.players[id]
		var player := Player.new()
		player.setup(id, info, mission.spawn_point(info.slot))
		players[id] = player
		add_child(player)
		if player.is_local:
			camera.target = player
			camera.snap()
			camera.far_out()
		if Net.is_host():
			sheets[id] = _new_sheet(player)
			Net.comeback.restore(id, self)
	_fit_enemies(before, party())
	hud.refresh_party()

func _new_sheet(player: Player) -> Dictionary:
	return {"pos": player.position, "yaw": 0.0, "state": 0, "stats": player.stats, "level": Net.players[player.id].loadout.level,
		"hp": player.stats.max_hp, "down": false, "revive": 0.0, "bleed": 0.0, "shield": 0.0, "safe_until": 0.0,
		"quick_since": INF, "next_attack": 0.0, "charge_since": INF, "ready_at": [0.0, 0.0], "overwind_until": 0.0, "candy_until": 0.0, "next_item": 0.0, "item_ready": {}, "oil": 0.0,
		"class": Net.players[player.id].loadout["class"], "talents": Net.players[player.id].loadout.talents, "specs": Stats.specs(Net.players[player.id].loadout),
		"ult_id": Net.players[player.id].loadout.ult, "revived": 0, "hit_at": -9.0, "ult": 0.5 if Net.players[player.id].loadout.level >= 15 else 0.0, "ult_rest": 0.0, "concert_until": 0.0, "puppets_until": 0.0, "perk": {}}

## Ids of those with a person behind them. Bots help, but goals, chests and secrets are for people.
func people() -> Array: return sheets.keys().filter(func(id): return not Bots.is_id(id))

## How many people and how many bots play.
func party() -> Vector2i: return Vector2i(people().size(), sheets.size() - people().size())

func local_player() -> Player:
	return players.get(Net.my_id())

## Seconds of play in this mission. Pauses and speeds up together with everything else.
func now() -> float:
	return _clock

# --- Host: things level and enemy code can use ----------------------------------------

## Adds an enemy. opts: {hp: multiplier, damage: multiplier, mark: see Champion}
func spawn_enemy(kind: String, pos: Vector3, opts := {}) -> Enemy:
	var enemy := _add_enemy(_next_enemy, kind, pos, opts.get("mark", 0))
	var rule_hp := Modifiers.value("boss_hp" if kind == realm.plan.world.boss else "hp") * Champion.of(enemy.mark, "hp")
	_next_enemy += 1
	enemy.max_hp = enemy.data.hp * _party_health(enemy, party()) * (1.0 + 0.16 * (level - 1)) * rule_hp * opts.get("hp", 1.0)
	enemy.hp = enemy.max_hp
	enemy.damage = enemy.data.damage * Balance.by(Balance.BITE) * GameData.for_party("damage", party().x, party().y) * (1.0 + 0.11 * (level - 1)) * Modifiers.value("damage") * Champion.of(enemy.mark, "damage") * opts.get("damage", 1.0)
	return enemy

func _party_health(enemy: Enemy, who: Vector2i) -> float:
	return GameData.for_party("boss" if enemy.kind == realm.plan.world.boss or enemy.data.has("duel") else "health", who.x, who.y)

## Someone came or left: enemies already fighting get tougher or weaker, but keep how hurt they are.
func _fit_enemies(before: Vector2i, after: Vector2i) -> void:
	if before == after or before.x == 0 or after.x == 0:
		return
	for enemy: Enemy in enemies.values():
		if not enemy.is_dead():
			var change := _party_health(enemy, after) / _party_health(enemy, before)
			enemy.max_hp *= change
			enemy.hp *= change
			enemy.damage *= GameData.for_party("damage", after.x, after.y) / GameData.for_party("damage", before.x, before.y)

func living_enemies() -> int:
	return enemies.values().filter(func(e): return not e.is_dead()).size()

## Players who can be targeted right now: [{id, pos, hp}]
func host_targets() -> Array:
	var out := []
	for id in sheets:
		if not sheets[id].down:
			out.append({"id": id, "pos": sheets[id].pos, "hp": sheets[id].hp})
	return out

## Only those with a person behind them.
func people_targets() -> Array: return host_targets().filter(func(t): return not Bots.is_id(t.id))

## The same and the found helper, whose id is below zero: whom enemies may go for.
func foe_targets() -> Array: return host_targets() + mission.helper_target()

func host_nearest_target(from: Vector3, among := host_targets()) -> Dictionary:
	var best := {}
	for t in among:
		if best.is_empty() or from.distance_squared_to(t.pos) < from.distance_squared_to(best.pos):
			best = t
	return best

## Hurts one player. Dodging, bubbles and protection against this type count. `push` throws them away from `from`.
func host_hurt_player(id: int, amount: float, from := Vector3.INF, push := 0.0, type := "phys") -> void:
	if mission.scenes.on != "" or mission.films.holding():
		return
	if id < 0 and not over:
		mission.hurt_helper(amount, from)
	if not sheets.has(id) or over or mission.films.holding():
		return
	var s: Dictionary = sheets[id]
	if s.state == Player.State.DODGE and not s.down and now() - s.get("rolled_at", -9.0) > 0.4:
		s.rolled_at = now()
		tally.add(id, "dodged")
	if s.state == Player.State.DODGE and not s.down and now() >= s.safe_until:
		close_calls.met(id, from)
	else:
		close_calls.touched(id, from)
	if s.down or s.state == Player.State.DODGE or s.state == Player.State.LEAP or now() < s.safe_until:
		return
	amount *= Balance.bite(level, s.level) * Modifiers.value("taken") * (1.0 - (s.stats.ward if type == "magic" else s.stats.armor)) * perks.taken(id) * ults.taken(s.pos)
	var soaked := minf(s.shield, amount)
	s.shield -= soaked
	amount -= soaked
	s.safe_until = now() + 0.35
	s.hit_at = now()
	perks.hurt_by(id, from, amount)
	if push > 0.0 and from.is_finite() and not perks.has(id, "rooted") and not perks.path(id, "unstoppable") and not (s.shield > 0.0 and perks.path(id, "living_fortress")):
		var dir: Vector3 = (s.pos - from) * Vector3(1, 0, 1)
		Net.world_event.rpc("push", [id, dir.normalized() * push])
	if amount < 0.5:
		Net.world_event.rpc("soak", [id])
		return
	Telemetry.host_hurts(id, from, minf(amount, s.hp))
	_host_lose_hp(id, amount)

func host_hurt_area(pos: Vector3, radius: float, amount: float, push := 6.0, type := "phys") -> void:
	for t in foe_targets():
		if ((t.pos - pos) * Vector3(1, 0, 1)).length() <= radius and absf(t.pos.y - pos.y) < 2.5:
			host_hurt_player(t.id, amount, pos, push, type)

## Fires something. opts: from, dir, speed, life, radius, damage, team ("foe"/"player"),
## look ("spark", "spark_big", "thorn", "acorn", "bomb"), and optionally owner, splash, push, lob.
func spawn_shot(opts: Dictionary) -> void:
	var id := _next_shot
	_next_shot += 1
	Net.world_event.rpc("shot", [id, opts.look, opts.from, opts.dir, opts.speed, opts.life, opts.get("lob", 0.0)])
	if _shots.has(id):
		_shots[id].arm(opts)

func host_finish(victory: bool) -> void:
	if not over:
		mission.host_closing()
		over = true
		Net.finish_mission(victory)

## Your own luck, and half of the luckiest friend's.
func _shared_luck(id: int) -> float:
	var best := 0.0
	for other in sheets:
		if other != id:
			best = maxf(best, sheets[other].stats.luck)
	return minf(sheets[id].stats.luck + best / 2.0, Stats.CAPS.luck)

## Gives every player their own roll. `roll` receives the player's stats and returns a drop.
func host_give_loot(pos: Vector3, roll: Callable) -> void:
	for id in people():
		var stats: Dictionary = sheets[id].stats.duplicate()
		stats.luck = _shared_luck(id)
		var drop: Dictionary = roll.call(stats)
		tally.add(id, "gold", drop.gold)
		if id == 1:
			on_event("loot", [pos, drop])
		else:
			Net.world_event.rpc_id(id, "loot", [pos, drop])

# --- Host: players acting --------------------------------------------------------------

func host_player_state(id: int, pos: Vector3, yaw: float, state: int) -> void:
	if sheets.has(id):
		tally.add(id, "walked", minf(sheets[id].pos.distance_to(pos), 1.0))
		var before: Vector3 = sheets[id].pos
		sheets[id].pos = pos
		sheets[id].yaw = yaw
		var quick := state == Player.State.DODGE or state == Player.State.LEAP
		if not quick:
			sheets[id].quick_since = INF
		elif sheets[id].quick_since == INF:
			sheets[id].quick_since = now()
		if quick:
			skills.forget(id)
		if quick and now() - sheets[id].quick_since > QUICK_LIMIT:
			state = Player.State.RUN
		if state == Player.State.DODGE and sheets[id].state != state:
			close_calls.rolled(id, before)
			perks.dodged(id)
			tally.add(id, "rolls")
		# Only the host decides who is down; an old message must not undo a revive.
		sheets[id].state = Player.State.IDLE if state == Player.State.DOWN else state

func _haste(s: Dictionary) -> float:
	return 1.0 + s.stats.haste + (0.5 if now() < s.overwind_until else 0.0) + (0.2 if now() < s.concert_until else 0.0) + (0.25 if now() < s.perk.get("overclock", 0.0) else 0.0) + (0.2 if now() < s.perk.get("march", 0.0) else 0.0) + ArcherRules.RHYTHM * archers.rhythm(s)

func host_attack(id: int, step: int, pos: Vector3, yaw: float) -> void:
	if not sheets.has(id) or over:
		return
	var s: Dictionary = sheets[id]
	# Slight leniency, because packets don't arrive perfectly evenly.
	if s.down or now() < s.next_attack or pos.distance_to(s.pos) > 3.0:
		return
	var is_move := skills.host_move(id, step)
	step = is_move[0]
	var move: Dictionary = is_move[1]
	s.next_attack = now() + move.time * 0.75 / _haste(s)
	Net.world_event.rpc("attack", [id, step])
	await get_tree().create_timer(move.windup / _haste(s)).timeout
	if not sheets.has(id) or s.down:
		return
	var facing := Vector3(sin(yaw), 0, cos(yaw))
	var heavy: bool = move.get("heavy", false)
	var type: String = s.stats.type
	var amount: float = move.damage * Stats.might(s.stats, type) * (1.3 if now() < s.candy_until else 1.0)
	if step == Charge.SKILL:
		skills.host_do(id, players[id].weapon, move, facing, amount, type)
		return
	if Charge.is_bow(players[id].weapon):
		skills.host_shoot(id, step, move, facing, amount * (archers.perfect(id) if step == Charge.PERFECT else 1.0), type)
		return
	if move.has("bolt"):
		spawn_shot({"from": s.pos + Vector3.UP * 1.1 + facing * 0.7, "dir": facing, "speed": move.bolt, "life": move.range / move.bolt,
			"radius": 0.95 if heavy else 0.7, "damage": amount, "team": "player", "owner": id, "push": move.knockback,
			"heavy": heavy, "look": "spark_big" if heavy else "spark", "splash": 2.4 if heavy else 0.0,
			"spark": true, "type": type, "pierce": 1 if perks.has(id, "piercing") else 0})
		return
	for enemy: Enemy in enemies.values():
		if enemy.is_dead():
			continue
		var to: Vector3 = (enemy.global_position - s.pos) * Vector3(1, 0, 1)
		var close := to.length() < 0.9 + enemy.body_radius
		if to.length() > move.range * (1.0 + s.stats.range) + enemy.body_radius or absf(enemy.global_position.y - s.pos.y) > 2.0:
			continue
		if close or rad_to_deg(facing.angle_to(to)) <= move.arc / 2.0:
			host_strike(enemy, amount, id, (to.normalized() if to.length() > 0.9 else facing) * float(move.knockback), heavy, false, false, type)

## What an enemy takes of this type of damage: "resist" and "weak" in its data.
func _taken(enemy: Enemy, type: String) -> float:
	return float(GameData.combat().resist) if enemy.data.get("resist", "") == type else float(GameData.combat().weak) if enemy.data.get("weak", "") == type else 1.0

## The type of this player's gadgets and ultimates.
func own_type(id: int) -> String:
	return sheets[id].stats.own[0] if sheets.has(id) else "phys"

## Damage from a player to an enemy, with critical hits and life on hit. `type` is "phys", "magic",
## or "" for whatever the owner's class deals.
func host_strike(enemy: Enemy, amount: float, owner_id: int, push: Vector3, heavy := false, spark := false, echo := false, type := "") -> void:
	if enemy.is_dead() or over or mission.films.holding():
		return
	var crit := false
	if type == "":
		type = own_type(owner_id)
	var suits := _taken(enemy, type)
	amount *= suits * (1.35 if now() < enemy.tied_until else 1.0) * ults.archer.marked(enemy)
	if sheets.has(owner_id):
		var s: Dictionary = sheets[owner_id]
		crit = randf() < s.stats.crit or perks.sure_crit(owner_id)
		amount *= randf_range(0.9, 1.1) * perks.dealt(owner_id, enemy, heavy, spark) * ((2.0 + 0.2 * perks.points(owner_id, "deep_cuts") + (0.3 if perks.path(owner_id, "cutthroat") else 0.0)) if crit else 1.0)
	amount = crew.host_measure(owner_id, enemy, amount * Modifiers.value("dealt") * Balance.dealt(level, sheets[owner_id].level if sheets.has(owner_id) else level))
	if enemy.champion:
		amount = enemy.champion.host_soak(amount)
	var before := enemy.hp
	var killed := enemy.host_damage(amount, push)
	if not killed:
		amount = before - enemy.hp
	if amount <= 0.0:
		return      # it can't be hurt right now
	Telemetry.host_gives(owner_id, minf(amount, before))
	Net.world_event.rpc("hit", [enemy.id, roundi(amount), owner_id, heavy, killed, crit, signf(roundf((suits - 1.0) * 10.0))])
	if not killed and sheets.has(owner_id):
		hunt.struck(enemy, owner_id)
	if not echo:
		ults.archer.hit(enemy, minf(amount, before), killed)
	if sheets.has(owner_id):
		tally.add(owner_id, "damage", minf(amount, before))
		crew.host_struck(owner_id, enemy, minf(amount, before))
		if not sheets[owner_id].down:      # only from health the enemy really lost
			healing.sip(owner_id, minf(amount, before) * sheets[owner_id].stats.lifesteal)
		if crit:
			tally.add(owner_id, "crits")
		if killed:
			tally.add(owner_id, "kills")
			if heavy:
				tally.add(owner_id, "heavy_kills")
		if not echo:
			ults.charge(owner_id, amount)
			ults.echo(owner_id, enemy, amount, push)
			perks.landed(owner_id, enemy, amount, heavy, spark, crit)
		if killed:
			perks.beat(owner_id, enemy, heavy, echo, spark)

func host_blast(pos: Vector3, radius: float, amount: float, owner_id: int, push := 12.0, type := "") -> void:
	for enemy: Enemy in enemies.values():
		var to: Vector3 = (enemy.global_position - pos) * Vector3(1, 0, 1)
		if not enemy.is_dead() and to.length() <= radius + enemy.body_radius:
			host_strike(enemy, amount, owner_id, to.normalized() * push, true, false, false, type)

func host_ability(id: int, slot: int, pos: Vector3, yaw: float, aim: Vector3) -> void:
	if not sheets.has(id) or over:
		return
	var s: Dictionary = sheets[id]
	var ability: String = Net.players[id].loadout.abilities[slot]
	var kind: Dictionary = GameData.abilities()[ability]
	if s.down or now() < s.ready_at[slot] or pos.distance_to(s.pos) > 4.0 or s.level < kind.level:
		return
	s.ready_at[slot] = now() + kind.cooldown * (1.0 - s.stats.cooldown) * Weather.value("gadgets") * 0.93
	var might: float = (1.0 + s.stats.focus + (s.stats.power + s.stats[own_type(id)]) * 0.5) * (1.0 + 0.15 * int(Net.players[id].loadout.gadgets.get(ability, 0))) * (1.3 if now() < s.candy_until else 1.0)
	aim = (aim * Vector3(1, 0, 1)).limit_length(9.0)
	Net.world_event.rpc("ability", [id, ability, pos, yaw, aim])
	perks.used_gadget(id, slot)
	tally.add(id, "gadgets")
	combos.host_note(id, ability, pos + aim if ability in ["bomb", "leap"] else pos, ability in ["bomb", "leap", "music_box"])
	match ability:
		"whirl":
			for i in 3:
				await get_tree().create_timer(0.14).timeout
				if sheets.has(id):
					host_blast(s.pos, 3.5, 13.0 * might, id, 9.0 if i == 2 else 2.0)
		"leap":
			await get_tree().create_timer(Player.LEAP_TIME).timeout
			if sheets.has(id):
				host_blast(s.pos, 3.8, 34.0 * might, id, 16.0)
				Net.world_event.rpc("boom", [s.pos, 3.8, "land"])
		"bomb": _throw_bomb(id, pos, aim, 55.0 * might, 3.8)
		"music_box":
			for i in 12:
				await get_tree().create_timer(0.5).timeout
				for other in sheets:
					if not sheets[other].down and sheets[other].pos.distance_to(pos) < 4.5:
						host_heal(other, 4.0 * might, false, id, "music_box")
		"overwind": s.overwind_until = now() + 7.0 * (1.0 + 0.15 * int(Net.players[id].loadout.gadgets.get(ability, 0)))
		"bubble":
			for other in sheets:
				if sheets[other].pos.distance_to(pos) < 6.0:
					sheets[other].shield = maxf(sheets[other].shield, 35.0 * might)

func _throw_bomb(id: int, pos: Vector3, aim: Vector3, amount: float, radius: float) -> void:
	var time := 0.65
	spawn_shot({"from": pos + Vector3.UP * 1.4, "dir": aim.normalized(), "speed": aim.length() / time, "life": time, "lob": 3.0,
		"radius": 0.0, "damage": amount, "team": "player", "owner": id, "push": 15.0, "heavy": true, "look": "bomb", "splash": radius})

func host_consumable(id: int, item: String, pos: Vector3, aim: Vector3) -> void:
	if not sheets.has(id) or over:
		return
	var s: Dictionary = sheets[id]
	if now() < s.next_item or s.down != (item == "spare_key") or (item == "spare_key" and (sheets.size() > 1 or Modifiers.current() == "no_revive")):
		return
	if not healing.host_take(id, item):
		return
	s.next_item = now() + 0.5
	tally.add(id, "snacks")
	Net.world_event.rpc("used", [id, item, Healing.rest(item)])
	match item:
		"oil_can": healing.host_oil(id)
		"candy": s.candy_until = now() + 12.0
		"firecracker": _throw_bomb(id, pos, (aim * Vector3(1, 0, 1)).limit_length(9.0), 70.0 + 8.0 * level, 4.2)
		"spare_key": _host_revive(id, 0.6)

## `healer` is who gets the credit; their healing bonus counts.
func host_heal(id: int, amount: float, show := true, healer := 0, from := "other") -> void:
	var s: Dictionary = sheets[id]
	amount *= healing.part(id, healer, from)
	if sheets.has(healer):
		amount *= 1.0 + sheets[healer].stats.healing
		tally.add(healer, "healed", minf(amount, s.stats.max_hp - s.hp) * (1.0 if id != healer else 0.3))
		ults.charge(healer, minf(amount, s.stats.max_hp - s.hp) * 1.5)
		perks.late.healed(healer, id, amount)
		if perks.has(healer, "soft_landing"):
			s.shield = maxf(s.shield, minf(s.shield + s.hp + amount - s.stats.max_hp, 25.0))
	Telemetry.host_heals(id, minf(amount, s.stats.max_hp - s.hp), "", healer)
	healing.note(id, from + ("" if healer in [0, id] else " (friend)"), minf(amount, s.stats.max_hp - s.hp))
	s.hp = minf(s.hp + amount, s.stats.max_hp)
	if show:
		Net.world_event.rpc("heal", [id, roundi(amount)])

func host_fell(id: int) -> void:
	if sheets.has(id) and not sheets[id].down and not over and mission.scenes.on == "" and not mission.films.holding():
		tally.add(id, "cliff")
		Telemetry.host_hurts(id, Vector3.INF, minf(GameData.combat().fall_damage, sheets[id].hp))
		_host_lose_hp(id, GameData.combat().fall_damage)

func _host_lose_hp(id: int, amount: float) -> void:
	var s: Dictionary = sheets[id]
	s.hp -= amount
	tally.add(id, "hurt", amount)
	ults.charge(id, amount * 1.5)
	if s.hp <= 0.0 and perks.last_stand(id):
		s.hp = 1.0
	Net.world_event.rpc("hurt", [id, roundi(amount)])
	perks.late.hurt(id)
	if s.hp <= 0.0:
		s.hp = 0.0
		s.down = true
		s.revive = 0.0
		s.bleed = 0.0
		tally.add(id, "downs")
		Net.world_event.rpc("down", [id])

func _host_revive(id: int, part: float) -> void:
	var s: Dictionary = sheets[id]
	s.down = false
	s.hp = s.stats.max_hp * part
	Telemetry.host_heals(id, s.hp)
	s.safe_until = now() + 2.0
	Net.world_event.rpc("revive", [id])

## Nobody can help this one up any more; the checkpoint can.
func is_out(id: int) -> bool:
	return sheets[id].down and sheets.size() > 1 and (sheets[id].revived >= int(GameData.combat().revives) or Net.mission.get("modifier", "") == "no_revive")

## A friend, a concert or a found bot gets somebody up. Counts toward the limit.
func host_help_up(id: int, part: float) -> void:
	if sheets.has(id) and sheets[id].down and not is_out(id):
		sheets[id].revived += 1
		_host_revive(id, part)

## Standing next to a fallen friend winds them back up, faster with more helpers. Nobody helps while
## being hit. If everyone is down, it's over.
func _host_downed(delta: float) -> void:
	var anyone_up := false
	var times: Array = GameData.combat().revive_seconds
	for id in sheets:
		var s: Dictionary = sheets[id]
		if not s.down:
			anyone_up = anyone_up or not Bots.is_id(id)
			continue
		s.bleed += delta
		if is_out(id):
			s.revive = -1.0
			continue
		var helpers := mission.helper_near(s.pos) if mission.helper_may_wind(id) else 0
		var who := []
		var part: float = GameData.combat().revive_health
		for other in sheets:
			var o: Dictionary = sheets[other]
			if not o.down and o.pos.distance_to(s.pos) < 2.2 and now() - o.hit_at > 1.0:
				who.append(other)
				helpers += 2 if perks.has(other, "quick_tune") else 1
				if perks.path(other, "guardian_angel"):
					part = 0.5
		var speed: float = 1.0 / times[mini(helpers, times.size()) - 1] if helpers > 0 else -0.12
		s.revive = clampf(s.revive + delta * speed, 0.0, 1.0)
		if s.revive >= 1.0:
			host_help_up(id, part)
			for other in who:
				tally.add(other, "helped")
	# Alone, a few seconds of grace, so a spare key can still save the day, or a helper who is on its way.
	var grace := 1.5
	if sheets.size() == 1:
		grace = 9.0 if mission.helper_target() and mission.helper_may_wind(sheets.keys()[0]) else 4.0
	if not anyone_up and crew.may_rescue():
		anyone_up = true
	if not anyone_up and not sheets.is_empty() and people().all(func(id): return sheets[id].bleed > grace):
		host_finish(false)

func _physics_process(delta: float) -> void:
	_clock += delta
	if not Net.is_host():
		return
	if not over:
		_host_downed(delta)
		close_calls.tick()
		healing.tick(delta)
		hunt.tick()
	for enemy: Enemy in enemies.values():
		if enemy.gone:
			_remove_enemy(enemy.id)
	_snapshot_timer += delta
	if _snapshot_timer >= SNAPSHOT_RATE:
		_snapshot_timer = fmod(_snapshot_timer, SNAPSHOT_RATE)
		_send_snapshot()

func _send_snapshot() -> void:
	var player_rows := PackedFloat32Array()
	for id in sheets:
		var s: Dictionary = sheets[id]
		var buffs := (1 if now() < s.overwind_until else 0) + (2 if now() < s.candy_until else 0) + (4 if perks.momentum(id) > 0 else 0) \
			+ (8 if now() < s.puppets_until else 0) + (16 if now() < s.concert_until else 0) + (32 if now() < s.perk.get("march", 0.0) else 0) + Player.RHYTHM * archers.rhythm(s)
		player_rows.append_array([players[id].slot, s.pos.x, s.pos.y, s.pos.z, s.yaw, Player.State.DOWN if s.down else s.state, s.hp, s.stats.max_hp, s.shield, buffs, s.revive, s.ult])
	player_rows.append_array(mission.helper_row())
	var enemy_rows := PackedFloat32Array()
	for e: Enemy in enemies.values():
		var p := e.global_position
		enemy_rows.append_array([e.id, _kinds.find(e.kind), p.x, p.y, p.z, e.visual.rotation.y, e.state, e.hp, e.max_hp, e.mark])
	Net.snapshot.rpc(player_rows, enemy_rows)

func host_enemy_died(enemy: Enemy) -> void:
	var kind := enemy.data
	host_give_loot(enemy.global_position, func(stats): return Loot.from_enemy(kind, level, stats, enemy.mark))
	mission.host_enemy_died(enemy)

# --- Everyone: showing what the host decided -----------------------------------------

func _add_enemy(id: int, kind: String, pos: Vector3, mark := 0) -> Enemy:
	var info: Dictionary = GameData.enemies()[kind]
	var enemy: Enemy = Toy.kept(info.script).new() if info.has("script") else Enemy.new()
	enemy.world = self
	enemy.mark = mark
	enemy.setup(id, kind, pos)
	enemies[id] = enemy
	add_child(enemy)
	LobbyBook.note(kind, 0)
	return enemy

func _remove_enemy(id: int) -> void:
	enemies[id].queue_free()
	enemies.erase(id)

func _in_slot(slot: int) -> Player:
	for player: Player in players.values():
		if player.slot == slot:
			return player
	return null

func apply_snapshot(player_rows: PackedFloat32Array, enemy_rows: PackedFloat32Array) -> void:
	for i in range(0, player_rows.size(), PLAYER_ROW):
		var r := player_rows.slice(i, i + PLAYER_ROW)
		# Slots, not network ids: those are too big for 32-bit floats and would get rounded.
		if int(r[0]) == HELPER_SLOT:
			mission.show_helper(r)
			continue
		var player := _in_slot(int(r[0]))
		if player:
			player.push_state(Vector3(r[1], r[2], r[3]), r[4], int(r[5]), r[6], r[7], r[8], int(r[9]), r[10], r[11])
	var seen := {}
	for i in range(0, enemy_rows.size(), ENEMY_ROW):
		var r := enemy_rows.slice(i, i + ENEMY_ROW)
		var id := int(r[0])
		var pos := Vector3(r[2], r[3], r[4])
		seen[id] = true
		if not enemies.has(id):
			_add_enemy(id, _kinds[int(r[1])], pos, int(r[9]))
		enemies[id].max_hp = r[8]
		enemies[id].apply(pos, r[5], int(r[6]), r[7])
	if not Net.is_host():
		for id in enemies.keys():
			if not seen.has(id):
				_remove_enemy(id)

## A point as it appears on the curved world, for text and stars drawn without our shaders.
func bent(pos: Vector3) -> Vector3:
	return pos - Vector3.UP * Toy.drop(pos, camera._focus)

func on_event(kind: String, d: Array) -> void:
	Diary.heard(kind, d)
	Telemetry.heard(kind, d)
	if kind.begins_with("twist_"):
		if twist: twist.on_event(kind, d)
		return
	if kind.begins_with("bot_"):
		crew.on_event(kind, d)
	elif kind.begins_with("mission_"):
		mission.on_event(kind, d)
	elif kind.begins_with("archer_"):
		ArcherFx.on_event(self, kind, d)
	elif kind.begins_with("foe_"):
		FoeFx.on_event(self, kind, d)
	elif kind.begins_with("ult"):
		if kind == "ult" and Net.is_host():
			tally.add(d[0], "ults")
		ults.on_event(kind, d)
	elif kind == "loot":
		_show_loot(d[0], d[1])
	elif kind == "shot":
		var shot := Shot.new()
		shot.setup(self, d[0], d[1], d[2], d[3], d[4], d[5], d[6])
		_shots[d[0]] = shot
		add_child(shot)
	elif kind == "shot_end":
		if _shots.has(d[0]):
			_shots[d[0]].burst(d[1], d[2])
	elif kind == "boom":
		Fx.ring(self, d[0], d[1], Color("ffc53d"))
		Fx.dust(self, d[0], Color("fff0d2"), 16, 0.5)
		Sound.play(d[2], d[0])
		camera.shake(0.15)
	elif kind == "hit":
		_show_hit(d[0], d[1], d[2], d[3], d[4], d[5], d[6])
	elif players.has(d[0]):
		_player_event(kind, players[d[0]], d)

func forget_shot(id: int) -> void:
	_shots.erase(id)

func _player_event(kind: String, player: Player, d: Array) -> void:
	var at := bent(player.global_position)
	match kind:
		"attack":
			if not player.moves_here():
				player.play_attack(d[1])
		"charge":
			if not player.moves_here():
				player.charge.show(d[1])
				if not d[1]:
					player.visual.unpose()
		"ability": player.play_ability(d[1], d[2], d[3], d[4])
		"used": player.play_consumable(d[1], d[2] if d.size() > 2 else 0.0)
		"belt_rest": player.belt_rests(d[1], d[2], d[3])
		"push": player.shove(d[1])
		"close_call":
			Fx.star(self, at + Vector3.UP * 1.2, 1.5, Color("ffe9a8"))
			if player.is_local:
				player.clear_rolls()
				Sound.play("frost_note_3", player.global_position, 0.35)
				hud.close_call(at)
		"dodge_ready":
			player.dodge_cooldown = 0.0
		"gadget_wound":
			player.wind_gadgets(d[1], d[2])
		"last_stand":
			Fx.pop_text(self, at, "Not yet!", Color("ffc53d"), 84)
		"heal":
			if HitNumbers.wanted(player.id):
				Fx.pop_text(self, at, "+%d" % d[1], Color("8be36a"), 64)
			Fx.sparkle(self, player.global_position, Color("8be36a"))
		"soak":
			Fx.star(self, at + Vector3.UP, 1.8, Color("9fe8e0"))
			Sound.play("bubble", player.global_position)
		"hurt":
			player.visual.flash(Color("ff5a4d"), 0.3)
			player.visual.squash(0.9)
			if HitNumbers.wanted(player.id):
				Fx.pop_text(self, at, "-%d" % d[1], Color("ff6b5e"), 76)
			Sound.play("hurt", player.global_position)
			if player.is_local:
				camera.shake(0.22)
				hud.hurt_flash()
		"down":
			Sound.play("down", player.global_position)
			if Net.players.size() > 1:
				hud.toast(tr("%s needs winding up!") % Net.players[player.id].name)
		"revive":
			Sound.play("revive", player.global_position)
			Fx.sparkle(self, player.global_position, Color("ffc53d"))

func _show_hit(enemy_id: int, damage: int, attacker: int, heavy: bool, killed: bool, crit: bool, suits := 0.0) -> void:
	if not enemies.has(enemy_id):
		return
	var enemy: Enemy = enemies[enemy_id]
	enemy.show_hit()
	var at := bent(enemy.global_position)
	numbers.hit(enemy, at, damage, finisher.credit(attacker), heavy or crit, crit, suits)
	var loud := (heavy or crit) and not ults.is_calm(attacker)
	Fx.star(self, at + Vector3.UP * 1.1, 3.2 if loud else 1.2 if ults.is_calm(attacker) else 1.8, Color("ff7a45") if loud else Color("ffc53d"))
	Sound.play("crit" if crit else "hit_heavy" if heavy else "hit", enemy.global_position, 1.0 if attacker == Net.my_id() else 0.4)
	if killed:
		LobbyBook.note(enemy.kind, 1)
		if HitNumbers.wanted(attacker):
			Fx.pop_text(self, at + Vector3.UP * 0.9, Fx.WORDS.pick_random(), Color("ff7eb0"), 84)
		Fx.dust(self, enemy.global_position, Color("fff0d2"), 18, 0.6)
		Sound.play("foe_die", enemy.global_position)
	if attacker == Net.my_id() and players.has(attacker):
		players[attacker].visual.hit_stop()
		camera.shake(0.14 if heavy else 0.05)
		camera.punch(22.0 if killed or heavy else 6.0)

## Coins and items hop out, then fly to you. They are already safe in your bag by then.
func _show_loot(pos: Vector3, drop: Dictionary) -> void:
	if not local_player():
		return
	for i in clampi(ceili(drop.gold / 4.0), 0 if drop.gold == 0 else 1, 10):
		Pickup.launch(self, pos, "gold", "", 0, i * 0.03)
	for item in drop.items:
		Pickup.launch(self, pos, "item", item.id, item.rarity)
	for id in drop.consumables:
		Pickup.launch(self, pos, "consumable", id, 0)
	Profile.collect(drop)
	for id in drop.consumables:
		hud.explain(id)

## Ultra Gems fly to you like items do.
func show_gems(many: int) -> void:
	Profile.add_gems(many)
	hud.toast(tr("+%d Ultra Gem") % many if many == 1 else tr("+%d Ultra Gems") % many)
	if local_player():
		for i in many:
			Pickup.launch(self, local_player().global_position, "gem", "", 3, i * 0.1)

func _on_mission_over(victory: bool) -> void:
	_normal_pace()
	over = true
	mission.films.close()
	Sound.music("")
	Sound.play("victory" if victory else "defeat")
	for player: Player in players.values():
		player.controls_enabled = false
		if victory and player.state != Player.State.DOWN:
			player.visual.once("Cheer", 1.6)
	hud.show_results(victory)
