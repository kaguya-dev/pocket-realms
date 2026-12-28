class_name BotCrew
extends Node
## Everything the bots of a mission know together: where the people went, whom they fight, who helps whom, what
## they were asked to do, and how much they have done already. Bots assist and never carry: above their share of
## the damage they hold back, nobody starts a fight for you, and a boss's last bit of health is yours. The host
## runs all of it; the others only hear their words.

const EVERY := 0.14            ## seconds between two thoughts of one bot
const AT_ONCE := 2             ## bots that may think in the same frame
const CRUMB := 0.8             ## metres between two marks of somebody's trail
const TRAIL := 90
const ACTIVE := 8.0            ## seconds after a blow in which somebody counts as fighting
const LISTENS := 26.0          ## how far an order carries
const ORDERS := {"wave": "come", "angry": "attack", "flex": "attack", "sleep": "wait", "cry": "heal"}
const ECHOES := ["dance", "cheer", "laugh", "clap"]      ## emotes they join in with
const CHAT := 11.0             ## seconds of silence after anybody said something
const OWN_CHAT := 26.0

var world: Node
var brains := {}               ## bot id -> BotBrain
var trails := {}               ## person's id -> where they walked, the newest last
var leads := {}                ## person's id -> [enemy id they hit last, when]
var _fight := -1
var _rescued := {}             ## island -> true: a bot has already saved everybody there
var _down_since := -1.0        ## nobody with a person behind them has been standing since then
var _quiet_until := 0.0
var _said := {}                ## bot id -> when it last said something
var _free := 0.0
var _acted := {}               ## person's id -> when they last did anything
var _wait_from := -1.0         ## the people are all in the next room, and some bots are nearly there

func _ready() -> void:
	Net.emoted.connect(_on_emoted)

func _physics_process(_delta: float) -> void:
	if not Net.is_host() or world.over:
		for brain: BotBrain in brains.values():
			brain.hands.rest()
		return
	_count_down_people()
	_who_is_here()
	_run_down(_delta)
	if brains.is_empty():
		return
	for id in world.people():
		_note_trail(id)
	if world.mission.state.fight != _fight:
		_room_changed(world.mission.state.fight)
	var thinks := 0
	for id in brains:
		var brain: BotBrain = brains[id]
		if is_paused():
			brain.hands.rest()
			continue
		brain.tick()
		if thinks < AT_ONCE and world.now() >= brain.next:
			thinks += 1
			var gone: float = clampf(world.now() - brain.last, 0.02, 0.4)
			brain.last = world.now()
			brain.next = world.now() + EVERY * randf_range(0.85, 1.15)
			brain.think(gone)

## Nobody moves while a film or a scene is on.
func is_paused() -> bool: return world.mission.scenes.on != "" or world.mission.films.holding()

func _who_is_here() -> void:
	for id in brains.keys():
		if not world.players.has(id):
			brains.erase(id)
	for id in world.players:
		if world.players[id].hands and not brains.has(id):
			brains[id] = BotBrain.new(self, world.players[id], brains.size())
			if brains.size() == 1:
				_later(3.0, func(): say(id, "hello"))

func _later(seconds: float, act: Callable) -> void:
	get_tree().create_timer(seconds).timeout.connect(func():
		if is_inside_tree() and not world.over:
			act.call())

func _note_trail(id: int) -> void:
	var s: Dictionary = world.sheets[id]
	var trail: Array = trails.get_or_add(id, [])
	if s.down or s.state in [Player.State.FALL, Player.State.LEAP] or s.pos.y < -0.8:
		return
	if trail.is_empty() or trail[-1].distance_to(s.pos) > CRUMB:
		if trail and trail[-1].distance_to(s.pos) > 7.0:      # moved by something: the way there is no way
			trail.clear()
		trail.append(s.pos)
		if trail.size() > TRAIL:
			trail.pop_front()

func _room_changed(now_in: int) -> void:
	if now_in == -1 and _fight != -1:
		var up := brains.keys().filter(func(id): return not world.sheets[id].down)
		up.shuffle()
		if up:
			_later(randf_range(0.7, 1.4), func(): cheer(up[0], ["cheer", "clap"].pick_random(), "clear"))
		if up.size() > 1 and randf() < 0.5:
			_later(randf_range(1.2, 2.2), func(): cheer(up[1], "cheer"))
	_fight = now_in
	for brain: BotBrain in brains.values():
		brain.new_room()

# --- Whom to follow, whom to fight ------------------------------------------------------------

## People on their feet; a bot stays with the nearest, and several bots share several people.
func leader_of(brain: BotBrain) -> int:
	var up: Array = world.people().filter(func(id): return not world.sheets[id].down)
	if up.is_empty():
		up = world.people()
	if up.is_empty():
		return 0
	if up.size() > 1 and brain.leader in up:
		return brain.leader
	return up[brain.number % up.size()]

## Has this person done anything about the enemies lately?
func is_fighting(id: int) -> bool:
	if not world.sheets.has(id) or world.sheets[id].down:
		return false
	return world.now() - maxf(leads.get(id, [0, -INF])[1], world.sheets[id].next_attack) < ACTIVE

func anybody_fights() -> bool: return world.people().any(is_fighting)

## The enemy a bot should care about, or null. They join fights and never go looking for one.
func target_for(brain: BotBrain) -> Enemy:
	var me := brain.me.global_position
	var fights := anybody_fights()
	var best: Enemy = null
	var most := -4.0
	var led: Array = world.people().filter(is_fighting).map(func(id): return leads.get(id, [0])[0])
	for foe: Enemy in world.enemies.values():
		if foe.is_dead() or foe.global_position.y < -2.0:
			continue
		var far := foe.global_position.distance_to(me)
		var on_me: bool = foe._target.get("id", 0) == brain.me.id
		var mine: bool = brain.order == "attack" and brain.order_foe == foe.id
		if far > 24.0 or not mine and not fights and not (on_me and far < 3.4 + foe.body_radius):
			continue
		var points := 9.0 if mine else 0.0
		points += 2.5 if foe.id in led else 0.0
		points += 1.5 if foe.hp < foe.max_hp * 0.35 else 0.0
		points += 1.5 if on_me and far < 5.0 else 1.2 if foe._target.get("id", 0) in world.sheets and not Bots.is_id(foe._target.get("id", 0)) else 0.0
		points += 0.8 if brain.foe == foe else 0.0
		points -= far * 0.16
		if world.people().all(func(id): return world.sheets[id].pos.distance_to(foe.global_position) > 14.0):
			points -= 5.0
		if not is_boss(foe):
			for other: BotBrain in brains.values():
				points -= 1.6 if other != brain and other.foe == foe else 0.0
		if points > most:
			most = points
			best = foe
	return best

func is_boss(foe: Enemy) -> bool: return foe.kind == world.realm.plan.world.boss or foe.data.has("duel")

## The last bit of a boss is for people.
func is_yours(foe: Enemy) -> bool: return is_boss(foe) and foe.hp <= foe.max_hp * float(Bots.data().limits.boss_tail)

## Who lies there waiting for this bot: people first, and one helper is enough for a bot.
func to_help(brain: BotBrain) -> int:
	if Hardcore.no_help():
		return 0
	var fallen: Array = world.sheets.keys().filter(func(id): return world.sheets[id].down and not world.is_out(id))
	fallen.sort_custom(func(a, b): return not Bots.is_id(a) and Bots.is_id(b))
	var free: Array = brains.values().filter(func(b): return not world.sheets[b.me.id].down)
	for id in fallen:
		free.sort_custom(func(a, b): return a.me.global_position.distance_squared_to(world.sheets[id].pos) < b.me.global_position.distance_squared_to(world.sheets[id].pos))
		var many := 1 if Bots.is_id(id) else 2
		for i in mini(many, free.size()):
			if free[i] == brain:
				return id
		free = free.slice(many)
	return 0

# --- Assist, don't carry -----------------------------------------------------------------------

## How much of its share of the damage a bot has used up: at 1 it holds back.
func pressure(id: int) -> float:
	var all := 0.0
	for one in world.sheets:
		all += world.tally.of(one, "damage")
	var limits: Dictionary = Bots.data().limits
	var many := maxi(brains.size(), 1)
	if _free == 0.0:
		_free = float(GameData.enemies()[world.realm.plan.world.kinds.m].hp) * (1.0 + 0.16 * (world.level - 1)) * Balance.by(Balance.TOUGH) * float(limits.free)
	return world.tally.of(id, "damage") / (all * minf(limits.one, limits.all / many) + _free / many)

## Host: what is left of a bot's blow. Mostly all of it, because a bot that is ahead holds back by itself; this
## is for what was already on its way.
func host_measure(id: int, foe: Enemy, amount: float) -> float:
	if not Bots.is_id(id):
		return amount
	var limits: Dictionary = Bots.data().limits
	if world.ults.is_calm(id) or world.now() < world.finisher._busy:
		amount *= float(limits.ult)
	if pressure(id) > 1.15:
		amount *= float(limits.weak)
	if is_boss(foe):
		amount = minf(amount, maxf(foe.hp - foe.max_hp * float(limits.boss_tail), 0.0))
	return amount

func host_struck(id: int, foe: Enemy, _amount: float) -> void:
	if not Bots.is_id(id) and world.sheets.has(id):
		leads[id] = [foe.id, world.now()]

## A bot's ultimate waits until somebody else has shown theirs.
func may_ult() -> bool: return world.people().any(func(id): return world.tally.of(id, "ults") > 0.0)

## Everybody with a person behind them lies on the floor: once a room, a bot may still save the day.
func may_rescue() -> bool:
	if brains.is_empty() or world.over or _down_since < 0.0 or _rescued.has(world.mission.state.at) or world.now() - _down_since > float(Bots.data().rescue_wait):
		return false
	return brains.keys().any(func(id): return not world.sheets[id].down) and world.people().any(func(id): return not world.is_out(id))

func _count_down_people() -> void:
	var people: Array = world.people()
	var all_down: bool = not people.is_empty() and people.all(func(id): return world.sheets[id].down)
	if all_down and _down_since < 0.0:
		_down_since = world.now()
	elif not all_down and _down_since >= 0.0:
		_down_since = -1.0
		_rescued[world.mission.state.at] = true

## Has every person been idle in a fight for a long while? Then the bots only guard, and their springs run down.
func is_deserted() -> bool:
	return world.mission.state.fight != -1 and not is_paused() and world.people().all(func(id): return world.now() - _acted.get(id, world.now()) > float(Bots.data().deserted.after))

func _run_down(delta: float) -> void:
	for id in world.people():
		var s: Dictionary = world.sheets[id]
		if s.down or is_paused() or world.mission.state.fight == -1 or s.state != Player.State.IDLE or s.next_attack > world.now() - 1.0 or not _acted.has(id):
			_acted[id] = world.now()
	if not is_deserted():
		return
	for id in brains:
		var s: Dictionary = world.sheets[id]
		if not s.down:
			say(id, "tired")
			s.hp -= s.stats.max_hp * float(Bots.data().deserted.loses) * delta
			if s.hp <= 0.0:
				world._host_lose_hp(id, 1.0)

## The next room shuts as soon as the people are in. Bots right behind them get a moment to walk in, too.
func may_shut(room: int) -> bool:
	var plan: LevelPlan = world.realm.plan
	var late: Array = brains.values().filter(func(b): return b.order != "wait" and world.sheets.has(b.leader) and not world.sheets[b.me.id].down)
	late = late.filter(func(b): return not plan.inside(room, b.me.global_position, 1.6) and b.me.global_position.distance_to(world.sheets[b.leader].pos) < 26.0)
	if late.is_empty():
		_wait_from = -1.0
		return true
	if _wait_from < 0.0:
		_wait_from = world.now()
	if world.now() - _wait_from < float(Bots.data().door_waits):
		return false
	_wait_from = -1.0
	return true

# --- Being asked ----------------------------------------------------------------------------------

func _on_emoted(id: int, which: int) -> void:
	if not Net.is_host() or Bots.is_id(id) or not world.sheets.has(id) or brains.is_empty() or world.over:
		return
	var emote: String = Emotes.ids()[which]
	var near: Array = brains.values().filter(func(b): return not world.sheets[b.me.id].down and b.me.global_position.distance_to(world.sheets[id].pos) < LISTENS)
	if near.is_empty():
		return
	near.sort_custom(func(a, b): return a.me.global_position.distance_squared_to(world.sheets[id].pos) < b.me.global_position.distance_squared_to(world.sheets[id].pos))
	if ORDERS.has(emote):
		var what: String = ORDERS[emote]
		var foe := _pointed_at(id) if what == "attack" else null
		if what == "attack" and foe == null:
			return
		for brain: BotBrain in near:
			brain.obey(what, id, foe)
		_later(0.45, func(): say(near[0].me.id, "wait" if what == "wait" else "yes", true))
	elif emote in ECHOES:
		for i in near.size():
			if i == 0 or randf() < 0.6:
				_later(randf_range(0.5, 1.6), func(): cheer(near[i].me.id, emote))

## A person pointed at an enemy, see HudPointers: whoever is near goes for it. One answer for each enemy is enough.
func marked(id: int, foe_id: int) -> void:
	var foe: Enemy = world.enemies.get(foe_id)
	if foe == null or foe.is_dead() or Bots.is_id(id):
		return
	var near: Array = brains.values().filter(func(b): return not world.sheets[b.me.id].down and b.me.global_position.distance_to(foe.global_position) < LISTENS)
	var told := near.any(func(b): return b.order == "attack" and b.order_foe == foe_id)
	for brain: BotBrain in near:
		brain.obey("attack", id, foe)
	if near and not told:
		_later(0.45, func(): say(near[0].me.id, "yes", true))

## The enemy a person looks at.
func _pointed_at(id: int) -> Enemy:
	var s: Dictionary = world.sheets[id]
	var best: Enemy = null
	var least := INF
	for foe: Enemy in world.enemies.values():
		var to: Vector3 = (foe.global_position - s.pos) * Vector3(1, 0, 1)
		var cost := to.length() * (1.0 + 1.6 * absf(angle_difference(s.yaw, atan2(to.x, to.z))))
		if not foe.is_dead() and to.length() < 20.0 and cost < least:
			least = cost
			best = foe
	return best

# --- Words and gestures ----------------------------------------------------------------------------

## Now and then, and never two at once. `sure`: an answer to a person.
func say(id: int, topic: String, sure := false) -> void:
	if not world.players.has(id) or world.over or is_paused():
		return
	if not sure and (world.now() < _quiet_until or world.now() - _said.get(id, -INF) < OWN_CHAT / float(Bots.mood(id).talks)):
		return
	_quiet_until = world.now() + CHAT
	_said[id] = world.now()
	Net.world_event.rpc("bot_say", [id, topic, randi() % Bots.data().words[topic].size()])

## An emote, if it stands still and nobody is in its way.
func cheer(id: int, emote: String, words := "") -> void:
	if not world.players.has(id) or world.sheets[id].down or world.mission.state.fight != -1 or is_paused():
		return
	brains[id].pause(1.6)
	Net.as_bot(id, &"submit_emote", [Emotes.ids().find(emote)])
	if words != "":
		say(id, words)

func on_event(kind: String, d: Array) -> void:
	if kind == "bot_say" and world.players.has(d[0]) and Bots.data().words.has(d[1]):
		var list: Array = Bots.data().words[d[1]]
		BotBubble.over(world.players[d[0]], tr(list[posmod(int(d[2]), list.size())]))
