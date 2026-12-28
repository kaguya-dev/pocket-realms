class_name BotBrain
extends RefCounted
## One bot's choices, a few times a second. In this order: out of a warning, help somebody up, do what it was
## asked, care for people who are hurt, fight beside them, else stay near. It only decides; BotHands and Player do.
## The levels and moods in data/bots.json change how soon, how often and how near, never how hard it hits.

const SIDES := [1.75, -1.75, 0.9, -0.9, 0.0]      ## places around a person, 0 is up the screen: nobody stands before the camera
const FAR_OFF := 19.0          ## more than a screen behind: it hops after them
const STUCK := 4.0             ## seconds without getting any nearer, and it hops, too
const WEAK := 0.35             ## part of the health below which it keeps out of trouble
const WIND := 1.45             ## from here it winds a friend up
const STEPS := [0.5, 1.0, 1.5, 2.1]     ## detours around solid things, in radians

var crew: BotCrew
var world: Node
var me: Player
var hands: BotHands
var sense: BotSense
var number := 0
var level: Dictionary
var mood: Dictionary
var next := 0.0                ## when it thinks again, and when it last did: BotCrew
var last := 0.0
var leader := 0
var foe: Enemy
var order := ""                ## "come", "attack", "wait" or "heal"
var order_foe := 0

var _order_by := 0
var _order_until := 0.0
var _order_spot := Vector3.ZERO
var _tap := 0.0
var _pressing := true          ## goes for it, or takes a step back
var _turn_over := 0.0          ## when that changes
var _idle_until := 0.0
var _behind := 0.0             ## seconds it has been too far off without getting nearer
var _was_far := 0.0
var hops := 0                  ## how often it had to jump after somebody, for tests
var _hop_at := 0.0
var _ult_at := -1.0
var _let_go := 0.0             ## a bow: when to let go of the string
var _oiled := false            ## and has had its own
var _helps := false            ## busy winding somebody up
var _snacked := false          ## has already handed out its drop of oil in this room
var _was_down := false
var _hp := 0.0
var _hides := false            ## its shield broke: it keeps back until that is whole again
var _side := 1.0
var _look_at := 0.0

func _init(the_crew: BotCrew, player: Player, index: int) -> void:
	crew = the_crew
	world = crew.world
	me = player
	hands = me.hands
	number = index
	level = Bots.level(me.id)
	mood = Bots.mood(me.id)
	sense = BotSense.new(world, {"react": level.react, "sees": level.sees})
	sense.room = level.room
	_side = 1.0 if index % 2 else -1.0
	next = world.now() + index * BotCrew.EVERY / 5.0

func new_room() -> void:
	_snacked = false
	_oiled = false
	foe = null
	if order == "wait" or order == "attack":
		order = ""

func pause(seconds: float) -> void:
	_idle_until = world.now() + seconds
	hands.rest()

func obey(what: String, by: int, whom: Enemy) -> void:
	order = what
	_order_by = by
	_order_until = world.now() + {"come": 8.0, "attack": 14.0, "wait": 45.0, "heal": 5.0}[what]
	_order_spot = me.global_position
	order_foe = whom.id if whom else 0
	_snacked = _snacked and what != "heal"

func _sheet() -> Dictionary: return world.sheets[me.id]

func _where(id: int) -> Vector3: return world.sheets[id].pos

static func _flat(v: Vector3) -> Vector3: return v * Vector3(1, 0, 1)

# --- Every frame: only what can't wait for a thought ---------------------------------------------

func tick() -> void:
	if hands.hold and me.charge.time >= _let_go:
		hands.hold = false

# --- Thinking -----------------------------------------------------------------------------------

func think(delta: float) -> void:
	var s := _sheet()
	leader = crew.leader_of(self)
	if s.down or leader == 0:
		hands.rest()
		_was_down = s.down
		return
	if _was_down:
		_was_down = false
		crew.say(me.id, "up")
	if order != "" and (world.now() > _order_until or not world.sheets.has(_order_by)):
		order = ""
	var at := me.global_position
	if _hop_after(at, delta):
		return
	if sense.holds_still():
		hands.rest()
		return
	var way := sense.way_out(at)
	if way != Vector3.ZERO:
		hands.hold = false
		hands.way = way
		if randf() < delta * 3.0 * level.rolls:
			hands.press(&"roll")
		return
	if sense.sudden(at) and randf() < level.rolls:
		hands.press(&"roll")
	if s.hp < _hp - 1.0 and s.hp < me.max_hp * 0.35:
		crew.say(me.id, "hurt")
	_hp = s.hp
	if s.own >= s.own_max * 0.9:
		_hides = false
	elif s.own < s.own_max * 0.05 and not _hides:
		_hides = randf() < delta * 4.0 * level.sees
	if world.now() < _idle_until and _flat(_where(leader) - at).length() < 6.0:
		hands.way = Vector3.ZERO
		hands.hold = false
		return
	if randf() < delta * level.idle * mood.idle:      # its mind wanders
		_idle_until = world.now() + randf_range(0.4, 1.4)
	if crew.is_deserted():
		_guard(at)
		return
	_oil(s)
	var fallen := crew.to_help(self)
	_helps = fallen != 0
	if _helps:
		_wind_up(fallen, at)
		return
	_support(delta, at)
	_twists(at)
	_warn()
	if order == "come":
		foe = null
		_stay_near(at, _order_by, 1.7)
		return
	foe = crew.target_for(self)
	if foe:
		_fight(delta, at)
		return
	hands.hold = false
	me.aim_override = Vector3.ZERO
	if order == "wait" and world.mission.state.fight == -1:
		_go(at, _order_spot, 0.8)
		return
	_stay_near(at, leader, 0.0)

## Nobody plays: it stands by, gives way, and runs down (BotCrew).
func _guard(at: Vector3) -> void:
	foe = null
	hands.hold = false
	me.aim_override = Vector3.ZERO
	_stay_near(at, leader, 0.0)

## A bit of polish for itself, which is a shield: one a room, and only when it really needs it.
func _oil(s: Dictionary) -> void:
	if _oiled or s.hp > s.stats.max_hp * WEAK or world.mission.state.fight == -1:
		return
	_oiled = true
	world.host_shield(me.id, s.stats.max_hp * float(Bots.data().snack.own), true, 0, "snack")

# --- Staying with the others ------------------------------------------------------------------------

func _room(pos: Vector3) -> int:
	var plan: LevelPlan = world.realm.plan
	for i in plan.islands.size():
		if plan.inside(i, pos, -0.4):
			return i
	return -1

## Beside a person, each bot on a side of its own; behind them while they walk.
func _stay_near(at: Vector3, id: int, close: float) -> void:
	var there := _where(id)
	var room := _room(there)
	var walks: bool = world.sheets[id].state in [Player.State.RUN, Player.State.DODGE]
	if room == -1 or room != _room(at):
		_follow_trail(at, id)
		return
	var side: float = SIDES[number % SIDES.size()]
	var away: float = close if close > 0.0 else (2.4 + 0.45 * number) * float(mood.near)
	var spot := there + LevelPlan.toward(LevelPlan.UP + side) * away
	if walks:
		var yaw: float = world.sheets[id].yaw
		spot = there - LevelPlan.toward(yaw) * (1.5 + 0.5 * number) + LevelPlan.toward(yaw).cross(Vector3.UP) * _side * (0.8 + 0.35 * number)
	_go(at, _on_ground(room, spot, there), 0.7 if walks else 1.1)
	if hands.way == Vector3.ZERO and world.now() > _look_at:
		_look_at = world.now() + randf_range(3.0, 8.0)
		_glance(there, id)

func _glance(there: Vector3, id: int) -> void:
	if me.visual.life:
		me.visual.life.interest = world.players[id].visual
		me.visual.life.interest_left = randf_range(1.0, 2.2)
	var to := there - me.global_position
	me.create_tween().tween_property(me.visual, "rotation:y", me.visual.rotation.y + angle_difference(me.visual.rotation.y, atan2(to.x, to.z)), 0.25)

## Over a bridge the way they went, one after the other.
func _follow_trail(at: Vector3, id: int) -> void:
	var trail: Array = crew.trails.get(id, [])
	var here := -1
	var near := 9.0
	for i in range(trail.size() - 1, -1, -1):
		var far := _flat(trail[i] - at).length()
		if far < near - 0.4:
			near = far
			here = i
		if near < 1.6:
			break
	if here == -1:
		_walk(at, _where(id) - at)
		return
	var left := (trail.size() - 1 - here) * BotCrew.CRUMB
	if left < 1.4 + number * 0.7:
		hands.way = Vector3.ZERO
		var room := _room(_where(id))
		if room != -1:      # they stand in a room already: don't stop on the doorstep
			_walk(at, _on_ground(room, _where(id) + LevelPlan.toward(LevelPlan.UP + SIDES[number % SIDES.size()]) * 2.4, _where(id)) - at)
		return
	_walk(at, trail[mini(here + (2 if near < 1.6 else 0), trail.size() - 1)] - at)

## The nearest good place to this one: on the island, off the rim, not inside something.
func _on_ground(room: int, spot: Vector3, otherwise: Vector3) -> Vector3:
	var plan: LevelPlan = world.realm.plan
	if room == -1:
		return otherwise
	var island: Dictionary = plan.islands[room]
	for i in 4:
		if plan.inside(room, spot, 1.3) and LevelPlan.is_clear(island, spot - island.center, 0.5):
			return spot
		spot = spot.lerp(otherwise, 0.34)
	return otherwise

## Too far behind, or on the wrong side of a gate that shut: one hop and it is there. True when it hopped.
func _hop_after(at: Vector3, delta: float) -> bool:
	var there := _where(leader)
	var far := _flat(there - at).length()
	var state: Dictionary = world.mission.state
	var shut_out: bool = state.fight != -1 and not world.realm.plan.inside(state.fight, at, -0.3) and world.realm.plan.inside(state.fight, there)
	if order == "wait" and not shut_out and far < 40.0 or world.sheets[leader].down and not shut_out:
		_behind = 0.0
		return false
	var stuck: bool = far > 6.0 and foe == null and not _helps and not (state.fight != -1 and _room(at) == _room(there)) and far > _was_far - 0.05
	_was_far = minf(_was_far + delta * 0.3, far) if stuck else far
	_behind = _behind + delta if stuck or shut_out or far > FAR_OFF or at.y < -2.0 else maxf(_behind - delta * 2.0, 0.0)
	if _behind < (1.5 if shut_out or far > FAR_OFF else STUCK) or world.now() < _hop_at:
		return false
	hops += 1
	_hop_at = world.now() + 3.0
	_behind = 0.0
	var room := _room(there)
	if room == -1 and shut_out:
		return false
	var spot := _on_ground(room, there + LevelPlan.toward(LevelPlan.UP + SIDES[number % SIDES.size()]) * 2.2, there) + Vector3.UP * 0.15
	_sheet().pos = spot
	Net.world_event.rpc("mission_pull", [me.id, spot])
	hands.rest()
	if not shut_out:
		crew.say(me.id, "lost")
	return true

# --- Walking ------------------------------------------------------------------------------------------

func _go(at: Vector3, spot: Vector3, near_enough: float) -> void:
	var to := _flat(spot - at)
	if to.length() < (near_enough if hands.way == Vector3.ZERO else 0.35):
		hands.way = Vector3.ZERO
		return
	_walk(at, to)
	if to.length() < 1.6:
		hands.way *= 0.6

func _walk(at: Vector3, to: Vector3) -> void:
	var dir := (_flat(to).normalized() + _apart(at)).normalized()
	var pace := 1.35 if foe == null and _flat(to).length() > 3.5 else 1.0      # who is behind hurries
	hands.way = Vector3.ZERO
	if dir == Vector3.ZERO:
		return
	if _is_free(at, dir):
		hands.way = dir * pace
		return
	for step: float in STEPS:
		for side: float in [_side, -_side]:
			var turned := dir.rotated(Vector3.UP, step * side)
			if _is_free(at, turned):
				_side = side
				hands.way = turned * pace
				return

func _is_free(at: Vector3, dir: Vector3) -> bool:
	if sense.is_warned(at + dir * 1.5):
		return false      # better round it, or to wait
	var from := at + Vector3.UP * 0.8
	return me._ground_at(at + dir * 1.1) and me.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 1.3, 1)).is_empty()

## Not on somebody else's toes.
func _apart(at: Vector3) -> Vector3:
	var push := Vector3.ZERO
	for id in world.sheets:
		if id == me.id or world.sheets[id].down:
			continue
		var off := _flat(at - _where(id))
		if off.length() < 1.5:
			push += (off.normalized() if off.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, number * 1.3)) * (1.5 - off.length()) * 0.8
	return push

# --- Helping ---------------------------------------------------------------------------------------------

func _wind_up(id: int, at: Vector3) -> void:
	hands.hold = false
	foe = null
	me.aim_override = Vector3.ZERO
	var to := _flat(_where(id) - at)
	if to.length() > 5.0 and not Bots.is_id(id):
		crew.say(me.id, "coming")
	if to.length() > WIND:
		_walk(at, to)
		if hands.way == Vector3.ZERO and not sense.is_warned(at + to.normalized() * 1.5):
			hands.way = to.normalized()
	else:
		hands.way = Vector3.ZERO
	_gadget("bubble", to.length() < 4.0)

## Shields, music and a bit of polish for people who need it, and have been doing something themselves.
func _support(delta: float, at: Vector3) -> void:
	var asked := order == "heal"
	if not asked and (world.mission.state.fight == -1 or randf() > delta * level.support * mood.support * 2.0):
		return
	var worst := 0
	var part := 0.97 if asked else 0.5      # of their own shield
	for id in world.people():
		var s: Dictionary = world.sheets[id]
		if not s.down and _flat(s.pos - at).length() < 9.0 and (s.own + s.shield) / s.own_max < part and (asked or crew.is_fighting(id)):
			part = (s.own + s.shield) / s.own_max
			worst = id
	if worst == 0:
		return
	var far := _flat(_where(worst) - at).length()
	if far > 4.0:
		if asked:
			_walk(at, _where(worst) - at)
		_gadget("bubble", far < 5.5)
		return
	if _build("oil_post", _where(worst)) or _gadget("music_box") or _gadget("bubble"):
		order = "" if asked else order
		return
	var snack: Dictionary = Bots.data().snack
	if not _snacked and (asked or part < float(snack.below)):
		_snacked = true
		order = "" if asked else order
		world.host_shield(worst, world.sheets[worst].stats.max_hp * float(snack.shield), true, 0, "snack")
		crew.say(me.id, "snack")

## Uses the gadget if it has it and it is ready.
func _gadget(what: String, wanted := true) -> bool:
	var slot: int = me.abilities.find(what)
	if not wanted or slot == -1 or me.ability_wait[slot] > 0.0 or not me.is_on_floor():
		return false
	if what in ["whirl", "leap", "bomb"] and foe == null:
		return false
	me._use_ability(slot)
	return true

# --- Building: an Engineer ---

## Something to build goes toward `spot`.
func _build(what: String, spot: Vector3) -> bool:
	if me.cls != "engineer" or me.abilities.find(what) == -1:
		return false
	var aim := me.aim_override
	me.aim_override = _flat(spot - me.global_position).limit_length(Engineer.REACH)
	if me.aim_override.length() < 0.2:
		me.aim_override = me.visual.basis.z
	var did := _gadget(what)
	me.aim_override = aim
	return did

## A turret between the party and the enemy, a wall against one that comes too close, a post where shields are low.
## With one piece at a time, nothing useful is folded up for another one.
func _build_something(at: Vector3, to: Vector3, far: float) -> void:
	if me.cls != "engineer":
		return
	var full: bool = world.engineer._of(me.id).size() >= Engineer.most(_sheet().level)
	if full:
		return
	if _sheet().own < me.own_max * 0.5 and _build("oil_post", at + me.visual.basis.z * 1.5):
		return
	if far < 4.0 and _build("spring_wall", at + to.normalized() * 1.8):
		return
	if far < 11.0:
		_build("turret", at + to.normalized() * minf(far * 0.45, 3.0))

## Where something of its own waits to be wound up, near enough to be worth the way, or INF.
func _to_wind(at: Vector3) -> Vector3:
	if me.weapon != "wrench" or level.sees < 0.7:
		return Vector3.INF
	for p: Dictionary in world.engineer._of(me.id):
		if world.engineer.can_wind(p) and p.until - world.now() > 3.0 and _flat(p.pos - at).length() < 5.0 and not sense.is_warned(p.pos):
			return p.pos
	return Vector3.INF

## What a gadget does with a second press, and the soft stop of Overwind. Those who see little miss it.
func _twists(at: Vector3) -> void:
	for slot in 2:
		if me.again[slot] <= 0.0 or not me.is_on_floor() or randf() > level.sees * 0.5:
			continue
		if me.abilities[slot] == "leap":
			if is_instance_valid(foe) and not foe.is_dead() and crew.pressure(me.id) < 1.0 and _flat(foe.global_position - at).length() < 6.5 and me._ground_at(foe.global_position):
				me.aim_override = _flat(foe.global_position - at)
				me._use_ability(slot)
		elif me.abilities[slot] == "bubble":
			var near: int = world.gadgets._near(at, 3.2).size()
			if near > 2 and me.again[slot] < 3.0 or near > 0 and me.again[slot] < 0.8:
				me._use_ability(slot)
	var s := _sheet()
	var wound: Dictionary = s.perk.get("wound", {})
	if not wound.is_empty() and not wound.soft and wound.n.slack > 0.0 and s.overwind_until - world.now() < wound.n.last and hands.way != Vector3.ZERO and randf() < level.rolls:
		hands.press(&"roll")

## The middle of a Music Box that plays near here, away from any warning, or INF.
func _music(at: Vector3) -> Vector3:
	for box: Dictionary in world.gadgets._boxes:
		if _flat(box.pos - at).length() < 7.0 and not sense.is_warned(box.pos):
			return box.pos
	return Vector3.INF

## Calls out when somebody stands on a warning this bot has understood.
func _warn() -> void:
	for id in world.people():
		if not world.sheets[id].down and _flat(_where(id) - me.global_position).length() < 12.0 and sense.is_warned(_where(id)):
			crew.say(me.id, "danger")
			return

# --- Fighting ------------------------------------------------------------------------------------------------

func _fight(delta: float, at: Vector3) -> void:
	var to := _flat(foe.global_position - at)
	var far := to.length()
	var full := crew.pressure(me.id)
	var yours := crew.is_yours(foe)
	if yours:
		crew.say(me.id, "yours")
	var holds_back := yours or full > 1.0
	me.aim_override = to.rotated(Vector3.UP, randfn(0.0, 0.05 / maxf(level.sees, 0.2)))
	if world.now() > _turn_over:
		_pressing = not _pressing
		_turn_over = world.now() + (randf_range(level.press[0], level.press[1] + 0.4) * float(mood.press) if _pressing else randf_range(0.8, 1.8) / float(mood.press))
	var shoots: bool = me.moves[0].has("bolt")
	var keeps: float = level.keeps * float(mood.keeps) if shoots else 1.3 + foe.body_radius
	var weak: bool = _hp < me.max_hp * WEAK or _hides
	var goes := _pressing and not holds_back and not weak
	if not shoots and not goes:
		keeps += 4.0 if weak else 1.6      # near enough to be a bother, too far to be hit by accident
	var music := _music(at) if weak or shoots and far < keeps + 2.5 else Vector3.INF
	var piece := _to_wind(at) if not weak else Vector3.INF
	if music.is_finite():
		_go(at, music, 2.6)
	elif piece.is_finite():      # a bonk with the wrench, and back to work
		_go(at, piece, 1.4)
		if _flat(piece - at).length() < 2.4 and _tap <= 0.0:
			me.aim_override = _flat(piece - at)
			me.visual.rotation.y = atan2(me.aim_override.x, me.aim_override.z)
			_tap = 0.5
			hands.press(&"blow")
	else:
		_stand(at, to, far, keeps, shoots)
	var near := far < keeps + (3.5 if shoots else 1.0)
	if randf() < delta * level.gadget * 6.0:
		_build_something(at, to, far)
	_tap -= delta
	if goes and near:
		_strike(full)
	elif holds_back and not yours and foe._target.get("id", 0) == me.id and far < 1.8 + foe.body_radius and full < 1.15:
		_strike(full)      # it won't be pushed around, either
	else:
		hands.hold = false
	if near and not holds_back and randf() < delta * level.gadget:
		_trick(far)
	_big_moment(near, holds_back)

func _strike(full: float) -> void:
	if Charge.is_bow(me.weapon):
		if not hands.hold and _tap <= 0.0:
			_tap = randf_range(level.tap[0], level.tap[1]) * (1.0 + full)
			_let_go = Charge.drawn(me.haste()) + randfn(0.12, 0.16 * (1.2 - level.sees))
			hands.hold = true
	elif _tap <= 0.0:
		_tap = randf_range(level.tap[0], level.tap[1]) * (1.0 + maxf(full, 0.0) * 1.2)
		hands.press(&"blow")

## Everybody a place of their own around the enemy, and never between it and the camera.
func _stand(at: Vector3, to: Vector3, far: float, keeps: float, shoots: bool) -> void:
	var room: int = world.mission.state.at
	var angle := LevelPlan.UP + float(SIDES[number % SIDES.size()]) * 1.15
	var there := foe.global_position
	if shoots:
		if far < keeps * 0.6:
			hands.way = sense.inward(at, -to + to.cross(Vector3.UP) * 0.6 * _side)
		elif far > keeps + 2.5:
			_walk(at, to)
		else:
			var spot := _on_ground(room, there + LevelPlan.toward(angle) * keeps, at)
			_go(at, spot, 2.2)
		return
	var spot := there + LevelPlan.toward(angle) * keeps
	if far < keeps + 2.0 and _flat(spot - at).length() > keeps * 1.2 and _pressing:
		spot = there - to.normalized() * keeps      # already beside it, that will do
	_go(at, _on_ground(room, spot, there - to.normalized() * keeps), 0.7)

## Gadgets that hit: for a crowd, or to break up what the enemy is about to do.
func _trick(far: float) -> void:
	var many := 0
	for one: Enemy in world.enemies.values():
		if not one.is_dead() and one.global_position.distance_to(foe.global_position) < 4.0:
			many += 1
	if many < 2 and not crew.is_boss(foe):
		return
	for what: String in ["bomb", "whirl", "leap", "overwind"]:
		var fits: bool = {"bomb": far < 8.5 and far > 2.0, "whirl": far < 3.4, "leap": far < 6.5 and me._ground_at(foe.global_position), "overwind": true}[what]
		if fits and _gadget(what):
			return

## Its ultimate comes after a person's, and rather for the others than for the show. Asked to join the shared
## one, it always does.
func _big_moment(near: bool, holds_back: bool) -> void:
	if me.ult < 1.0:
		_ult_at = -1.0
		return
	var call_now: Dictionary = world.finisher.call_now
	if not call_now.is_empty() and me.id not in call_now["in"]:
		Net.as_bot(me.id, &"submit_together")
		return
	if not crew.may_ult() or not call_now.is_empty():
		return
	if _ult_at < 0.0:
		_ult_at = world.now() + maxf(randfn(level.ult, level.ult * 0.3), 0.5)
	if world.now() < _ult_at or not near or not me.is_on_floor():
		return
	var helps: bool = me.ult_id in ["guard", "puppet_strings"]
	var needed: bool = world.people().any(func(id): return world.sheets[id].down or world.sheets[id].hp < world.sheets[id].stats.max_hp * 0.6 and _flat(_where(id) - me.global_position).length() < 7.0)
	var crowd: int = world.enemies.values().filter(func(e): return not e.is_dead() and e.global_position.distance_to(me.global_position) < 8.0).size()
	if helps and (needed or crowd >= 4) or not helps and not holds_back and (crowd >= 4 or crew.is_boss(foe)):
		Net.as_bot(me.id, &"submit_ultimate", [me.global_position, me.aim_override])
		_ult_at = -1.0
