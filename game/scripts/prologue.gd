class_name Prologue
extends Mission
## The evening everything stopped, to be played, before the very first mission of an account and again from the story
## book. It is the tutorial, too: no pages, the scene asks for one thing after the other, and goes on once it was done.
## Then somebody counts, and with every number something of yours stops. Nobody can win here, and nobody loses anything:
## the gear is borrowed (borrowed()), nothing is found, nobody winds down for good, and there is no defeat (is_real()).
## The host decides everything, as in a mission. `state.pro` is all a latecomer needs:
##   step  one of STEPS   springs  those that were picked up   did  ids of who has done what is asked
##   lost  how far he has counted   wind  0..1, how far the little toy is wound up   down  whether it lies there
## Net.mission.prologue is "first" (the wished mission follows) or "book" (back to the lobby).

const STEPS := ["open", "walk", "hit", "roll", "gadget", "ult", "shield", "friend", "stop", "count", "key", "end"]
const LEVEL := 30
const BEST := {"guard": "squire_blade", "brawler": "ruler_greatsword", "tinker": "crayon_staff", "puppet": "letter_openers", "engineer": "tin_wrench", "archer": "hanger_bow"}
const SPRINGS := [Vector3(-5.2, 0, 1.4), Vector3(4.8, 0, 3.2), Vector3(0.6, 0, -3.2), Vector3(-3.0, 0, 6.0), Vector3(6.2, 0, -2.4)]
const OPENS := 2.4             ## seconds until the globe has passed and the first picture may come
const PATIENCE := 40.0         ## with friends: so long one of them may look on without holding up the others
const BALL := 1.2              ## its radius
const BALL_WARN := 1.15
const BALL_ROLLS := 1.35
const SAFE_RING := 5.9         ## further out than this nothing falls down
const WIND_NEAR := 2.5
const WIND_TIME := 3.0
const PHASE := Vector2(9.0, 19.0)        ## seconds between two numbers, at least and at most
const ENOUGH := 0.62           ## of his health: hurt him that much and he counts sooner
const HELPLESS := 8.0          ## after "Four": nothing left but to walk

var pro_set: PrologueSet:
	get: return (world.realm as PrologueRoom).set_ if world else null

var _sign: PrologueSign
var _springs: Array[Node3D] = []
var _seen_step := ""
var _seen_lost := 0
var _friend_lies := false
var _left := false             ## it is over, and the next place is on its way

# Host only.
var _age := 0.0                ## seconds in this step
var _round := 0                ## how many waves, balls or blocks there were
var _next := 0.0
var _ball := {}                ## {from, to, at, hit}
var _turns: Array = []         ## friends who still have to be wound up, one group after the other

## Is one running? Everything that must not count asks this, or mission.is_real().
static func on() -> bool: return Net.phase == "mission" and Net.mission.get("prologue", "") != ""

## The best there is, for one evening: same class, same face, and a crown.
static func borrowed(own: Dictionary) -> Dictionary:
	var cls: String = own["class"]
	var equip := {}
	for one in [["weapon", BEST.get(cls, "squire_blade")], ["armor", "acorn_plate"], ["charm", "marble_heart"], ["hat", "royal_crown"]]:
		equip[one[0]] = {"id": one[1], "rarity": 3, "level": LEVEL, "affixes": [], "uid": ""}
	var talents := {}
	for perk: String in Stats.perks(cls):
		talents[perk] = 99
	var specs := {}
	for at in GameData.classes()[cls].specs:
		specs[at] = GameData.classes()[cls].specs[at].keys()[0]
	var look: Dictionary = own.look.duplicate(true)
	look.hide.hat = false
	return Loadout.clean({"class": cls, "look": look, "equip": equip, "abilities": ["turret" if cls == "engineer" else "whirl", "bomb"], "talents": talents,
		"level": LEVEL, "specs": specs, "ult": cls, "rides": own.get("rides", [])})

## Host: everybody gets the borrowed things. What they really wear waits in `real`, also through a crash.
static func lend(info: Dictionary) -> void:
	if not info.has("real"):
		info.real = info.loadout
		info.loadout = borrowed(info.loadout)

static func give_back(info: Dictionary) -> void:
	if info.has("real"):
		info.loadout = info.real
		info.erase("real")

func is_real() -> bool: return false

func _init() -> void:
	scenes.free()
	scenes = Scenes.new()

func setup(the_world: Node) -> void:
	world = the_world
	plan = world.realm.plan
	state.pro = {"step": "", "springs": [], "did": [], "lost": 0, "wind": 0.0, "down": false}
	state.stages = 0
	hands._told = true      # his hands need no words
	for part: Node in [goals, spots, surprises, hands, weather, scenes, rival, films, eggs, vote]:      # the display asks some of them things
		part.set("mission", self)
		part.set("world", world)
	for part: Node in [scenes, hands, vote]:
		add_child(part)

## Those parts of a mission that have nothing to do here never came into the tree.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for part: Node in [goals, spots, surprises, hands, weather, scenes, rival, films, eggs, vote]:
			if is_instance_valid(part) and part.get_parent() == null:
				part.free()

func spawn_point(slot: int) -> Vector3: return plan.islands[0].arrivals[slot % 6] + Vector3.UP * 0.1

func map() -> Dictionary: return {}

func host_start() -> void:
	_running = true
	_go("open")

func heat() -> float:
	match state.pro.step:
		"count": return 1.0 if state.pro.lost > 0 else 0.7
		"hit", "gadget", "ult": return 0.6
	return 0.0

func host_enemy_died(_enemy: Enemy) -> void: pass

# --- Host: one thing after the other ----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _running or _left or not Net.is_host() or scenes.on != "" or world.now() < OPENS:
		return
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] -= delta
		if _later[i][0] <= 0.0:
			var act: Callable = _later.pop_at(i)[1]
			act.call()
	_roll_ball(delta)
	_age += delta
	_tick += delta
	if _tick < TICK:
		return
	_tick -= TICK
	_keep_safe()
	if has_method("_tick_" + state.pro.step):
		_note_did()
		call("_tick_" + state.pro.step)

func _go(step: String) -> void:
	_age = 0.0
	_round = 0
	_next = 0.0
	state.pro.step = step
	state.pro.did = []
	if has_method("_begin_" + step):
		call("_begin_" + step)
	_send()

func _then(step := "") -> void: _go(step if step else STEPS[STEPS.find(state.pro.step) + 1])

## Has this player done it, now or at any time before? Who knows how never waits.
func _did(id: int, step: String) -> bool:
	match step:
		"hit": return world.sheets[id].next_attack > 0.0
		"roll": return world.tally.of(id, "rolls") > 0.0
		"gadget": return world.tally.of(id, "gadgets") > 0.0
		"ult": return world.tally.of(id, "ults") > 0.0
		"shield": return _age > 2.0 and world.sheets[id].own >= world.sheets[id].own_max * 0.8
	return false

func _note_did() -> void:
	var now: Array = world.people().filter(_did.bind(state.pro.step))
	if now != state.pro.did:
		state.pro.did = now
		_send()

func _all_did() -> bool:
	return state.pro.did.size() >= world.people().size() or state.pro.did.size() > 0 and _age > PATIENCE

## Nobody ends here because of a blow, whatever happens to the others.
func _keep_safe() -> void:
	for id in world.sheets:
		var s: Dictionary = world.sheets[id]
		if s.down and state.pro.step != "friend":
			world._host_revive(id, 1.0)
		if state.pro.lost < 1 and not s.down:
			s.hp = maxf(s.hp, s.stats.max_hp * 0.5)

func _tick_open() -> void: scenes.host_play("open", _then)

func _tick_walk() -> void:
	for i in SPRINGS.size():
		if not i in state.pro.springs and world.people_targets().any(func(t): return ((t.pos - PrologueSet.spot(SPRINGS[i])) * Vector3(1, 0, 1)).length() < 1.4):
			state.pro.springs.append(i)
			_send()
	if state.pro.springs.size() == SPRINGS.size():
		_then()

func _tick_hit() -> void:
	if _call_foes(2, "mmmmm" if _round == 0 else "mmmrr") and world.living_enemies() == 0:
		_then()

func _tick_roll() -> void:
	if _round > 0 and _ball.is_empty() and _all_did():
		_then()
	elif _ball.is_empty() and _age > _next:
		_round += 1
		_next = _age + BALL_WARN + BALL_ROLLS + 0.9
		_send_ball()

func _tick_gadget() -> void:
	if _call_foes(99, "mmmmmmm", 1) and world.living_enemies() == 0:
		_then()

func _begin_ult() -> void:
	for id in world.sheets:
		world.sheets[id].ult_rest = 0.0

func _tick_ult() -> void:
	for id in world.people():
		if not id in state.pro.did:
			world.sheets[id].ult = 1.0
	if _call_foes(99, "mmmmmmrrr", 2) and world.living_enemies() == 0:
		_then()

## Waves of `kinds`, the next one when only `few` are left, until everybody did what is asked. True once no more come.
func _call_foes(most: int, kinds: String, few := 0) -> bool:
	if _round > 0 and (_round >= most or most == 99 and _all_did()):
		return true
	if world.living_enemies() > few or _age < _next:
		return false
	_round += 1
	_next = _age + 1.6
	var more := mini(world.people().size() - 1, 3)
	for i in kinds.length() + more:
		var kind: String = plan.world.kinds[kinds[i % kinds.length()]]
		var angle := PI + (i - (kinds.length() + more - 1) / 2.0) * 0.3
		var at := PrologueSet.spot(LevelPlan.toward(angle) * 7.6)
		_in(0.12 * i, func():
			Net.world_event.rpc("mission_foe", [at])
			world.spawn_enemy(kind, at + Vector3.UP * 0.1))
	return false

# --- The ball ---

func _send_ball() -> void:
	var up: Array = world.people_targets()
	if up.is_empty():
		return
	var rug: Dictionary = plan.islands[0]
	var to: Vector3 = (up[_round % up.size()].pos - rug.center) * Vector3(1, 0, 1)
	var way := LevelPlan.toward(GameCamera.YAW + PI / 2.0 + randf_range(-0.5, 0.5)) * (1.0 if _round % 2 else -1.0)
	var beside := to - way * to.dot(way)
	var half := sqrt(maxf(pow(rug.radius, 2.0) - beside.length_squared(), 9.0))
	_ball = {"from": rug.center + beside - way * half, "to": rug.center + beside + way * half, "at": -BALL_WARN, "hit": []}
	Net.world_event.rpc("mission_prologue", ["ball", _ball.from, _ball.to])

func _roll_ball(delta: float) -> void:
	if _ball.is_empty():
		return
	_ball.at += delta
	if _ball.at >= BALL_ROLLS:
		_ball = {}
		return
	if _ball.at < 0.0:
		return
	var pos: Vector3 = _ball.from.lerp(_ball.to, _ball.at / BALL_ROLLS)
	for t in world.host_targets():
		if not t.id in _ball.hit and ((t.pos - pos) * Vector3(1, 0, 1)).length() < BALL + 0.35:
			_ball.hit.append(t.id)
			world.host_hurt_player(t.id, 14.0, pos, 11.0)

# --- The shield: the clock misses a beat ---

func _begin_shield() -> void:
	_next = 2.2
	Net.world_event.rpc("mission_prologue", ["stutter"])
	for id in world.sheets:
		var s: Dictionary = world.sheets[id]
		s.own = 0.0
		s.shield = 0.0
		s.own_at = world.now()
		Net.world_event.rpc("soak", [id])

func _tick_shield() -> void:
	if _all_did() or _age > PATIENCE:
		_then()
	elif _age > _next:
		_next = _age + 1.5
		_round += 1
		for i in 3:
			var at: Vector3 = plan.islands[0].center + LevelPlan.toward(_round * 1.1 + i * TAU / 3.0) * randf_range(0.6, SAFE_RING - 1.9)
			Net.world_event.rpc("mission_prologue", ["block", at, (_round + i) % 5])
			_in(1.0, func(): world.host_hurt_area(at, 1.7, 8.0, 4.0))

# --- Winding somebody up: a toy when alone, each other with friends ---

func _begin_friend() -> void:
	Net.world_event.rpc("mission_prologue", ["stutter"])
	var people: Array = world.people()
	people.sort_custom(func(a, b): return Net.players[a].slot < Net.players[b].slot)
	_turns = []
	if people.size() > 1:
		for part in 2:
			_turns.append(range(people.size()).filter(func(i): return i % 2 == part).map(func(i): return people[i]))
		_next = 1.0
	else:
		state.pro.down = true
		state.pro.wind = 0.0

func _tick_friend() -> void:
	if state.pro.down:
		var near: Array = world.people_targets().filter(func(t): return ((t.pos - PrologueSet.spot(PrologueSet.FRIEND)) * Vector3(1, 0, 1)).length() < WIND_NEAR)
		var was: float = state.pro.wind
		state.pro.wind = clampf(was + (TICK / WIND_TIME * near.size() if near else -TICK * 0.12), 0.0, 1.0)
		if state.pro.wind >= 1.0:
			state.pro.down = false
			_next = _age + 1.6
		if state.pro.wind != was:
			_send()
		return
	var fallen: Array = world.people().filter(func(id): return world.sheets[id].down)
	if fallen:
		var alone: bool = fallen.size() == world.people().size()
		for id in fallen:
			world.sheets[id].bleed = 0.0      # nobody gives up on them
			if alone or _age > _next + 20.0:
				world._host_revive(id, 1.0)
		if not alone and _age <= _next + 20.0:
			return
		_next = _age + 1.2
	elif _age > _next:
		if _turns.is_empty():
			_then()
			return
		_next = _age + 1.2
		var group: Array = _turns.pop_front().filter(func(id): return world.sheets.has(id))
		if world.people().size() < 2 or group.size() == world.people().size():
			_turns = []
			return
		for id in group:
			var s: Dictionary = world.sheets[id]
			s.merge({"down": true, "hp": 0.0, "own": 0.0, "shield": 0.0, "revive": 0.0, "bleed": 0.0, "revived": 0}, true)
			Net.world_event.rpc("down", [id])

# --- He counts ---

func _begin_stop() -> void:
	for id in world.sheets:
		var s: Dictionary = world.sheets[id]
		s.merge({"down": false, "hp": s.stats.max_hp, "own": s.own_max, "ult": 1.0, "ready_at": [0.0, 0.0]}, true)

func _tick_stop() -> void: scenes.host_play("stop", _then)

func _begin_count() -> void:
	var he: Enemy = world.spawn_enemy("counter", plan.boss_spot + Vector3.UP * 0.1)
	state.boss = he.id

func _tick_count() -> void:
	var he: Enemy = world.enemies.get(state.boss)
	_take_away()
	if he == null:      # can't be, but nobody may get stuck here
		_then()
		return
	var enough: bool = he.hp <= he.max_hp * ENOUGH and _age > PHASE.x or _age > (HELPLESS if state.pro.lost >= 4 else PHASE.y)
	if not enough:
		return
	_age = 0.0
	if state.pro.lost >= 4:
		_then()
		return
	state.pro.lost += 1
	he.host_count()
	_take_away()
	_send()

## One: the ultimate. Two: the gadgets. Three: the weapon. Four: the shield, and rolling. Five is for the key.
func _take_away() -> void:
	for id in world.sheets:
		var s: Dictionary = world.sheets[id]
		if state.pro.lost >= 1:
			s.ult = 0.0
		if state.pro.lost >= 2:
			s.ready_at = [INF, INF]
		if state.pro.lost >= 3:
			s.next_attack = INF
		if state.pro.lost >= 4:
			s.own = 0.0
			s.shield = 0.0
			s.own_at = world.now()

func _begin_key() -> void:
	_later.clear()
	state.boss = -1
	for foe: Enemy in world.enemies.values():
		foe.gone = true

func _tick_key() -> void: scenes.host_play("key", _then)

func _tick_end() -> void: scenes.host_play("end", host_leave)

## The end, or the party voted to skip it all.
func host_leave() -> void:
	if _left:
		return
	_left = true
	Net.world_event.rpc("mission_prologue", ["over"])
	Net.after_prologue()

# --- Everyone ---------------------------------------------------------------------------------------------------------

func on_event(kind: String, data: Array) -> void:
	if kind != "mission_prologue":
		super(kind, data)
		return
	match data[0]:
		"ball": _show_ball(data[1], data[2])
		"block": _show_block(data[1], data[2])
		"stutter":
			pro_set.stutter()
			world.camera.shake(0.3)
			Sound.play("gate_close")
		"over": _show_over()

func _process(delta: float) -> void:
	Sound.heat(heat())
	if _sign == null and world.hud._own:
		_sign = PrologueSign.new(self)
		world.hud._frame.add_child(_sign)
	_clear_display()
	for spring in _springs:
		if is_instance_valid(spring):
			spring.rotate_y(delta * 2.0)
	var me: Player = world.local_player()
	if me and state.pro.lost >= 2:
		me.ability_wait.fill(maxf(me.ability_wait[0], 60.0))
		me.again.fill(0.0)

## No purse, no map, nothing from the belt: only what is being learned.
func _clear_display() -> void:
	var hud: Hud = world.hud
	hud._right.visible = false
	hud.mini.visible = false
	hud.top_taken = _sign.bottom() if _sign else 0.0
	if hud.belt.any(func(slot): return slot.visible):
		for slot in hud.belt:
			slot.visible = false
		hud._tray.arrange()
		if hud._touch:
			hud._touch.arrange()
		hud._place_desk()

func _show_state(instant: bool) -> void:
	var pro: Dictionary = state.pro
	if pro.step != _seen_step:
		var before := _seen_step
		_seen_step = pro.step
		_learn(before)
		if pro.step == "count":
			Sound.music("boss")
		if instant and STEPS.find(pro.step) >= STEPS.find("count"):      # came in late
			pro_set.stand_still(0.0)
	_show_springs(pro)
	if pro.down != _friend_lies:
		_friend_lies = pro.down
		pro_set.friend_down(pro.down)
	if pro.down:
		pro_set.friend_key(5.0 if pro.wind > 0.0 else 0.0)
	if pro.lost > _seen_lost:
		_show_count(pro.lost, instant)
	if _sign:
		_sign.refresh()

## What was done here needs no note in the first mission.
func _learn(step: String) -> void:
	var what: String = {"walk": "move", "hit": "attack", "roll": "dodge", "gadget": "gadgets", "ult": "ultimate"}.get(step, "")
	if what != "" and not what in Settings.get_value("learned"):
		Settings.set_value("learned", Settings.get_value("learned") + [what])

func _show_springs(pro: Dictionary) -> void:
	if pro.step != "walk":
		for spring in _springs:
			if is_instance_valid(spring):
				spring.queue_free()
		_springs.clear()
		return
	if _springs.is_empty():
		for i in SPRINGS.size():
			var spring := StoryProps.put(self, "pro_spring", func(kit: HauntedKit):
				for k in 5:
					kit.ring(0.36, 0.075, StoryProps.BRASS, Vector3(0, 0.12 + k * 0.17, 0), Vector3(0.14, 0, 0)), PrologueSet.spot(SPRINGS[i]) + Vector3.UP * 0.05, 0.035, 0.25)
			_springs.append(spring)
	for i in _springs.size():
		if i in pro.springs and is_instance_valid(_springs[i]) and _springs[i].visible:
			_springs[i].visible = false
			Fx.star(world, _springs[i].global_position + Vector3.UP * 0.6, 1.8, UiKit.GOLD)
			Sound.play("item", _springs[i].global_position)

func _show_ball(from: Vector3, to: Vector3) -> void:
	var way := (to - from) * Vector3(1, 0, 1)
	FoeFx.add(world, 0, FoeMark.new("lane", way.length(), BALL * 2.0, BALL_WARN), from * Vector3(1, 0, 1), atan2(way.x, way.z))
	var ball := StoryProps.put(self, "pro_ball", func(kit: HauntedKit):
		kit.ball(BALL, StoryProps.CREAM)
		for turn: float in [0.0, PI / 2.0]:
			kit.ring(BALL * 0.985, 0.13, StoryProps.RED, Vector3.ZERO, Vector3(turn, 0, 0))
		kit.ring(BALL * 0.985, 0.13, StoryProps.TEAL, Vector3.ZERO, Vector3(0, 0, PI / 2.0)), from + Vector3.UP * BALL - way.normalized() * 2.4, 0.04)
	var axis := Vector3.UP.cross(way.normalized())
	var tw := ball.create_tween()
	tw.tween_interval(BALL_WARN)
	tw.tween_method(func(k: float):
		ball.position = from.lerp(to, k) + Vector3.UP * BALL
		ball.basis = Basis(axis, way.length() * k / BALL), 0.0, 1.0, BALL_ROLLS)
	tw.tween_property(ball, "position", way.normalized() * 6.0, 0.5).as_relative()
	tw.parallel().tween_property(ball, "scale", Vector3.ONE * 0.05, 0.5)
	tw.tween_callback(ball.queue_free)

func _show_block(at: Vector3, which: int) -> void:
	FoeFx.add(world, 0, FoeMark.new("circle", 1.7, 0.0, 1.0), at)
	var paint: Color = [StoryProps.RED, StoryProps.TEAL, StoryProps.BRASS, Color("8f7be8"), StoryProps.CREAM][which]
	var block := StoryProps.put(self, "pro_block_%d" % which, func(kit: HauntedKit):
		kit.box(Vector3.ONE * 1.5, paint)
		kit.box(Vector3(1.0, 1.0, 1.52), paint.lightened(0.25)), at + Vector3.UP * 16.0, 0.035)
	block.rotation = Vector3(0.3, which, 0.2)
	var tw := block.create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(block, "position:y", 0.75, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		block.rotation = Vector3(0, which, 0)
		Fx.dust(world, at, UiKit.CREAM, 10, 0.4)
		Sound.play("land", at)
		world.camera.shake(0.1))
	tw.tween_interval(0.8)
	tw.tween_property(block, "scale", Vector3.ONE * 0.05, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(block.queue_free)

## With every number something stops, and everybody sees whose it was.
func _show_count(n: int, instant: bool) -> void:
	_seen_lost = n
	var me: Player = world.local_player()
	for player: Player in world.players.values():
		player.stopped = n
		if n >= 3:
			player.visual.hold({})
			player.charge.cancel()
		if not instant:
			player.visual.flash(CounterLook.LIGHT, 0.5)
			player.visual.squash(1.0)
			player.visual.feel("worried", 3.0)
	var hud: Hud = world.hud
	var gone := Color(0.45, 0.45, 0.6, 0.35)
	if n >= 2:
		for gadget in hud.gadgets:
			gadget.stopped = true
			gadget._shade.queue_redraw()
	for one: Control in [[hud.ultimate], hud.gadgets, [], []][mini(n, 4) - 1]:
		if one:
			one.pivot_offset = one.size / 2.0
			one.create_tween().tween_property(one, "modulate", gone, 0.5)
	if instant:
		for one: Control in ([hud.ultimate] if n >= 1 else []) + (hud.gadgets if n >= 2 else []):
			one.modulate = gone
		return
	pro_set.count(n)
	Sound.play("boss_phase")
	Sound.play("gate_close")
	world.camera.shake(0.35)
	if me:
		Fx.ring(world, plan.islands[0].center, 9.0, CounterLook.LIGHT)

func _show_over() -> void:
	_left = true
	Profile.saw_scene("prologue")
	Profile.saw_scene("opening")
	if Net.players_changed.is_connected(world._match_players):
		Net.players_changed.disconnect(world._match_players)
	if _sign:
		_sign.visible = false

# --- Its films --------------------------------------------------------------------------------------------------------------

class Scenes extends StoryScenes:
	## The host's word is enough here: they are a part of the evening.
	func _wanted(_page: String) -> bool: return true

	func host_play(page: String, then: Callable) -> void:
		if on != "":
			return
		_then = then
		_left = SLOW
		for id in world.sheets:
			mission._pull_in(id)
		Net.world_event.rpc("mission_scene", ["play", page])

	func greet() -> void: _told = true

	func _show(page: String) -> void:
		on = page
		var me: Player = world.local_player()
		if me == null:
			return
		me.controls_enabled = false
		me.velocity = Vector3.ZERO
		for warning in get_tree().get_nodes_in_group("foe_things"):      # nothing on the floor that no longer comes
			warning.clear()
		for player: Player in world.players.values():
			player.visible = false
		for foe: Enemy in world.enemies.values():
			foe.visible = false
		_film = (mission as Prologue).pro_set.film(page, "full" if Story.mode() == "full" else "short", world)
		_film.hold = HOLD
		_film.vote = mission.vote
		if Net.is_host():
			_film.done.connect(func(cut):
				if not cut:
					_host_end())

	func _finish() -> void:
		super()
		(mission as Prologue).pro_set.film_over()
		for player: Player in world.players.values():
			player.visible = true
		for foe: Enemy in world.enemies.values():
			foe.visible = true
