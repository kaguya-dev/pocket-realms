class_name Gadgets
extends Node
## What the six gadgets everybody can carry do; what an Engineer builds is in Engineer. Every number is in data/abilities.json: "numbers" is what a gadget does as it
## comes, each step you buy "gives" others in their place, and the third step is a choice of two.
## The host runs the rules; everybody shows GadgetFx. Nobody needs the twist of a gadget (a second press, a
## kick, a roll in the last second): without it, it is a plain and useful one.

const SMALL := 0.5           ## knockback from which on a toy is light enough to be gathered, stunned or tripped
const GRACE := 0.3           ## seconds a second press may be late, for guests
const KICK := 1.15           ## how near a toy has to run past a bomb
const TOUCH := 0.75          ## and how near a bomb has to come to an enemy, besides its own width
const PUDDLE := 3.2
## What grows with your gadget power, so the lobby can show the real number.
const GROWS := ["damage", "returned", "throw", "trap", "piece", "chord", "snap", "pop", "shield", "boing"]

var world: Node
var bombs := {}              ## everybody: number -> GadgetBomb
var _boxes: Array = []       ## host: [{id, pos, from, n, met}]
var _puddles: Array = []     ## host: [{pos, until, n, met}]
var _traps: Array = []       ## host: [{no, id, pos, until, n, might}]
var _next := 1

# --- Numbers and words ------------------------------------------------------------------

## What a gadget does with `step` steps bought, and `pick` (0 or 1) chosen for the last one.
static func numbers(id: String, step: int, pick: int) -> Dictionary:
	var kind: Dictionary = GameData.abilities()[id]
	var out: Dictionary = kind.numbers.duplicate()
	for i in mini(step, kind.steps.size()):
		out.merge(_step(kind, i, pick).gives, true)
	return out

static func _step(kind: Dictionary, i: int, pick: int) -> Dictionary:
	return kind.steps[i][clampi(pick, 0, 1)] if kind.steps[i] is Array else kind.steps[i]

static func of(loadout: Dictionary, id: String) -> Dictionary:
	return numbers(id, int(loadout.get("gadgets", {}).get(id, 0)), int(loadout.get("picks", {}).get(id, 0)))

static func of_player(id: int, gadget: String) -> Dictionary: return of(Net.players[id].loadout, gadget)

## How strong the gadgets of a toy with these stats are.
static func power(stats: Dictionary) -> float: return 1.0 + stats.focus + (stats.power + stats[stats.own[0]]) * 0.5

## A text of abilities.json in the player's language, with the numbers this toy really gets.
static func words(text: String, n: Dictionary, stats := {}) -> String:
	var shown := {}
	for key: String in n:
		var value: float = n[key] * (power(stats) if stats and key in GROWS else 1.0)
		if stats:
			match key:      # what is built has strengths of its own
				"cork": value *= Engineer.might(stats)
				"boing": value *= stats.building
				"stands": value += stats.standing
		var said := str(roundi(value)) if key == "cork" or key in GROWS or is_equal_approx(value, roundf(value)) else str(snappedf(value, 0.1))
		shown[key] = _local(said)
	return str(TranslationServer.translate(text)).format(shown)

static func number(value: float) -> String: return _local(str(roundi(value)) if is_equal_approx(value, roundf(value)) else str(value))

static func _local(said: String) -> String: return said.replace(".", ",") if TranslationServer.get_locale().begins_with("pt") else said

## What a gadget does right now, as "short" on its card or whole as "text". A last step may say it differently.
static func about(id: String, which: String, step: int, pick: int, stats := {}) -> String:
	var kind: Dictionary = GameData.abilities()[id]
	var text: String = kind[which]
	if step >= kind.steps.size():
		text = _step(kind, step - 1, pick).get("instead", {}).get(which, text)
	return words(text, numbers(id, step, pick), stats)

## [name, text] of one step.
static func step_words(id: String, i: int, pick: int, stats := {}) -> Array:
	var step := _step(GameData.abilities()[id], i, pick)
	return [str(TranslationServer.translate(step.name)), words(step.text, numbers(id, i + 1, pick), stats)]

static func overwound(what: String) -> float: return float(GameData.abilities().overwind.numbers[what]) / 100.0

# --- Host: using them -------------------------------------------------------------------

func host_use(id: int, slot: int, pos: Vector3, yaw: float, aim: Vector3) -> void:
	if not world.sheets.has(id) or world.over:
		return
	var s: Dictionary = world.sheets[id]
	var gadget: String = Net.players[id].loadout.abilities[slot]
	var kind: Dictionary = GameData.abilities()[gadget]
	if s.down or pos.distance_to(s.pos) > 4.0 or s.level < kind.level or not Engineer.may_carry(s["class"], gadget):
		return
	var n := of_player(id, gadget)
	var might: float = power(s.stats) * (1.3 if world.now() < s.candy_until else 1.0)
	aim = (aim * Vector3(1, 0, 1)).limit_length(9.0)
	var open: Dictionary = s.perk.get("open", {})
	if not open.is_empty() and open.slot == slot and open.gadget == gadget and world.now() < open.until + GRACE:
		_shut(id)
		if gadget == "bubble":
			_pop(id, slot, n, might)
		else:
			Net.world_event.rpc("ability", [id, gadget, pos, yaw, aim])
			_leap(id, slot, n, might, pos, aim, true)
		return
	if world.now() < s.ready_at[slot]:
		return
	s.ready_at[slot] = world.now() + kind.cooldown * (1.0 - s.stats.cooldown) * Weather.value("gadgets") * 0.93
	Net.world_event.rpc("ability", [id, gadget, pos, yaw, aim])
	world.perks.used_gadget(id, slot)
	world.tally.add(id, "gadgets")
	if Engineer.is_piece(gadget):
		world.engineer.build(id, slot, gadget, n, kind.cooldown * (1.0 - s.stats.cooldown) * Weather.value("gadgets"), pos, yaw, aim)
		return
	world.combos.host_note(id, gadget, pos + aim if gadget in ["bomb", "leap"] else pos, gadget in ["bomb", "leap", "music_box"])
	match gadget:
		"whirl": _whirl(id, n, might)
		"leap": _leap(id, slot, n, might, pos, aim, false)
		"bomb": _throw(id, n, might, pos, aim)
		"music_box": _play(id, n, might, pos)
		"overwind": _wind_up(id, slot, n, might)
		"bubble": _blow(id, slot, n, might)

## Stands still with the game, as Photo mode does.
func _wait(seconds: float) -> void: await get_tree().create_timer(seconds, false).timeout

func _gone(id: int) -> bool: return world.over or not world.sheets.has(id) or world.sheets[id].down

## For a while the same button does something more.
func _open(id: int, slot: int, gadget: String, seconds: float) -> void:
	world.sheets[id].perk.open = {"slot": slot, "gadget": gadget, "until": world.now() + seconds}
	Net.world_event.rpc("gad_again", [id, slot, seconds])

func _shut(id: int) -> void:
	var open: Dictionary = world.sheets[id].perk.get("open", {})
	if not open.is_empty():
		world.sheets[id].perk.open = {}
		Net.world_event.rpc("gad_again", [id, open.slot, 0.0])

static func is_small(enemy: Enemy) -> bool: return enemy.data.knockback >= SMALL

func _near(pos: Vector3, radius: float) -> Array:
	return world.enemies.values().filter(func(e): return not e.is_dead() and _flat(e.global_position - pos).length() < radius + e.body_radius)

static func _flat(way: Vector3) -> Vector3: return way * Vector3(1, 0, 1)

## Small toys see stars, and forget what they were about to do. Big ones only blink.
func stun(enemy: Enemy, seconds: float, stars := true) -> void:
	if seconds <= 0.0 or enemy.is_dead() or not is_small(enemy):
		return
	enemy._drop_plan()
	enemy._attacking = 0
	enemy._stun = maxf(enemy._stun, seconds)
	enemy._show_state(Enemy.State.STAGGER)
	if stars:
		enemy._tell("dizzy", [seconds])

func _blast(id: int, pos: Vector3, radius: float, amount: float, push: float, seconds := 0.0) -> int:
	var met := _near(pos, radius)
	world.host_blast(pos, radius, amount, id, push)
	for enemy: Enemy in met:
		stun(enemy, seconds)
	return met.size()

# --- Host: Whirl ---

func _whirl(id: int, n: Dictionary, might: float) -> void:
	for i in int(n.turns):
		await _wait(n.every)
		if _gone(id):
			return
		var at: Vector3 = world.sheets[id].pos
		_turn_bolts(id, at, n, might)
		if i == int(n.turns) - 1 and n["throw"] > 0.0:
			_blast(id, at, n.radius, n["throw"] * might, 17.0, n.stun)
		else:
			world.host_blast(at, n.radius, n.damage * might, id, 0.0)
			_gather(at, n.gathers)

func _gather(at: Vector3, radius: float) -> void:
	for enemy: Enemy in _near(at, radius):
		var to := _flat(at - enemy.global_position)
		if not is_small(enemy) or to.length() < 1.5 or not enemy._ground_at(enemy.global_position + to * 0.5):
			continue
		enemy._drop_plan()
		enemy.velocity = to.normalized() * minf((to.length() - 1.4) * 6.0, 17.0) + Vector3.UP * enemy.velocity.y
		enemy._stun = maxf(enemy._stun, 0.3)

## Enemy bolts bounce off. With the first step they go back to where they came from.
func _turn_bolts(id: int, at: Vector3, n: Dictionary, might: float) -> void:
	for shot: Shot in world._shots.values():
		if not shot.is_foes() or _flat(shot.global_position - at).length() > n.bolts:
			continue
		var from := shot.global_position
		var back := _flat(-shot._dir).normalized()
		shot.host_stop()
		Net.world_event.rpc("gad_turned", [from])
		if n.returned <= 0.0:
			continue
		var foe := AimHelp.nearest(from, 13.0, back)
		if foe.is_finite():
			back = _flat(foe - from).normalized()
		world.spawn_shot({"from": from, "dir": back, "speed": 17.0, "life": 0.8, "radius": 0.8, "damage": n.returned * might, "team": "player",
			"owner": id, "push": 6.0, "look": "spark_ball", "type": world.own_type(id)})

# --- Host: Spring Leap ---

func _leap(id: int, slot: int, n: Dictionary, might: float, pos: Vector3, aim: Vector3, second: bool) -> void:
	Net.world_event.rpc("gad_landing", [id, pos + aim.limit_length(n.far), n.radius])
	if not second and n.trap > 0.0:
		_traps.append({"no": _next, "id": id, "pos": pos, "until": world.now() + n.trap_lasts, "from": world.now() + 0.4, "n": n, "might": might})
		Net.world_event.rpc("gad_trap", [_next, id, pos, n.trap_lasts])
		_next += 1
	await _wait(Player.LEAP_TIME)
	if _gone(id):
		return
	var at: Vector3 = world.sheets[id].pos
	var met := _blast(id, at, n.radius, n.damage * might, 9.0, n.stun)
	Net.world_event.rpc("boom", [at, n.radius, "land"])
	if met > 0 and n.again > 0.0 and not second:
		_open(id, slot, "leap", n.again)

func _tick_traps() -> void:
	for trap: Dictionary in _traps.duplicate():
		var met: bool = world.now() > trap.from and not _near(trap.pos, 0.9).is_empty()
		if met:
			_blast(trap.id, trap.pos, trap.n.trap_radius, trap.n.trap * trap.might, 15.0, trap.n.trap_stun)
		if met or world.now() > trap.until or not world.sheets.has(trap.id):
			_traps.erase(trap)
			Net.world_event.rpc("gad_trap_end", [trap.no, met])

# --- Host: Wind-up Bomb ---

func _throw(id: int, n: Dictionary, might: float, pos: Vector3, aim: Vector3) -> void:
	Net.world_event.rpc("gad_bomb", [_next, id, pos + Vector3.UP * 1.4, pos + aim, n.radius])
	if bombs.has(_next):
		bombs[_next].arm(n, might)
	_next += 1

## A pop next to a bomb rolls it on, too.
func _roll_bombs(from: Vector3, radius: float) -> void:
	for bomb: GadgetBomb in bombs.values():
		if bomb.is_lying() and _flat(bomb.global_position - from).length() < radius:
			bomb.host_roll(_flat(bomb.global_position - from).normalized() * GadgetBomb.FAST)

# --- Host: Music Box ---

func _play(id: int, n: Dictionary, might: float, pos: Vector3) -> void:
	var box := {"id": id, "pos": pos, "from": world.now(), "n": n, "met": {}}
	_boxes.append(box)
	for i in int(n.beats):
		await _wait(n.every)
		if world.over or not world.sheets.has(id):
			break
		for other in world.sheets:
			if not world.sheets[other].down and world.sheets[other].pos.distance_to(pos) < n.radius:
				world.host_shield(other, n.heal * might, false, id, "music_box")
		if n.trips > 0.0:
			for enemy: Enemy in _near(pos, n.radius):
				if enemy._plan.is_empty():      # one who already swings finishes the blow its warning shows
					stun(enemy, n.trips, false)
	if n.chord > 0.0 and not world.over and world.sheets.has(id):
		_boxes.erase(box)      # the chord is no blow on the beat, its number is what the card says
		_blast(id, pos, n.radius, n.chord * might, 12.0, n.stun)
		Net.world_event.rpc("gad_chord", [id, pos, n.radius])
	await _wait(n.after)
	_boxes.erase(box)

## Multiplies a blow: on the beat, inside the circle of any music box, it hits harder.
func dealt(id: int) -> float:
	for box: Dictionary in _boxes:
		var n: Dictionary = box.n
		var beat: float = (world.now() - box.from + n.before) / float(n.every)
		if beat < 1.0 or fmod(beat, 1.0) * n.every > n.before + n.after or world.sheets[id].pos.distance_to(box.pos) > n.radius:
			continue
		if box.met.get(id, 0) != int(beat):
			box.met[id] = int(beat)
			Net.world_event.rpc("gad_on_beat", [id])
			if n.winds > 0.0:
				world.perks.late._wind(id, -1, n.winds)
		return 1.0 + n.bonus / 100.0
	return 1.0

# --- Host: Overwind ---

func _wind_up(id: int, slot: int, n: Dictionary, might: float) -> void:
	var s: Dictionary = world.sheets[id]
	s.overwind_until = world.now() + n.seconds
	s.perk.slack = 0.0
	s.perk.wound = {"n": n, "might": might, "extra": 0.0, "soft": false}
	_tell_wound(id)
	if n.other > 0.0:
		world.perks.late._wind(id, 1 - slot, n.other)
	if n.friends > 0.0:
		for other in world.sheets:
			if other != id and not world.sheets[other].down and world.sheets[other].pos.distance_to(s.pos) < n.near:
				world.sheets[other].overwind_until = maxf(world.sheets[other].overwind_until, world.now() + n.friends)

func _tell_wound(id: int) -> void:
	var s: Dictionary = world.sheets[id]
	Net.world_event.rpc("gad_wound", [id, s.overwind_until - world.now(), s.perk.wound.n.slack > 0.0])

func _tick_wound(id: int) -> void:
	var s: Dictionary = world.sheets[id]
	var wound: Dictionary = s.perk.get("wound", {})
	if wound.is_empty() or world.now() < s.overwind_until and not s.down:
		return
	s.perk.wound = {}
	if s.down:
		s.overwind_until = 0.0
		return
	var n: Dictionary = wound.n
	if n.snap > 0.0:
		_blast(id, s.pos, n.snap_radius, n.snap * wound.might, 16.0)
		Net.world_event.rpc("boom", [s.pos, n.snap_radius, "land"])
	if n.soft > 0.0:
		s.shield = maxf(s.shield, n.soft)
	if n.slack > 0.0 and not wound.soft:
		s.perk.slack = world.now() + n.slack
		Net.world_event.rpc("gad_slack", [id, n.slack])

## Rolling in the last second lets the spring run down softly.
func rolled(id: int) -> void:
	var s: Dictionary = world.sheets[id]
	var wound: Dictionary = s.perk.get("wound", {})
	if not wound.is_empty() and not wound.soft and s.overwind_until - world.now() < wound.n.last + 0.05 and wound.n.slack > 0.0:
		wound.soft = true
		Net.world_event.rpc("gad_soft", [id])

func beaten(id: int) -> void:
	var s: Dictionary = world.sheets[id]
	var wound: Dictionary = s.perk.get("wound", {})
	if wound.is_empty() or wound.soft or wound.extra >= wound.n.keeps_most or wound.n.keeps <= 0.0:
		return
	var more: float = minf(wound.n.keeps, wound.n.keeps_most - wound.extra)
	wound.extra += more
	s.overwind_until += more
	_tell_wound(id)

func is_slack(s: Dictionary) -> bool: return world.now() < s.perk.get("slack", 0.0)

# --- Host: shields. None stays for good ---

const SHIELD_STAYS := 8.0            ## seconds after it was last given
const SHIELD_GOES := 30.0            ## and then this much of it a second
var _shields := {}                   ## toy -> [how much it had, until when it stays]

## Somebody was given a shield again, even if it did not grow.
func renew(id: int) -> void: _shields[id] = [world.sheets[id].shield, world.now() + SHIELD_STAYS]

func _tick_shield(id: int, delta: float) -> void:
	var s: Dictionary = world.sheets[id]
	if not _shields.has(id) or s.shield > _shields[id][0] + 0.01:
		renew(id)
	elif s.shield > 0.0 and world.now() > _shields[id][1]:
		s.shield = maxf(s.shield - SHIELD_GOES * delta, 0.0)
	_shields[id][0] = s.shield

# --- Host: Soap Bubble ---

func _blow(id: int, slot: int, n: Dictionary, might: float) -> void:
	for other in world.sheets:
		if world.sheets[other].pos.distance_to(world.sheets[id].pos) < n.near:
			world.sheets[other].shield = maxf(world.sheets[other].shield, n.shield * might)
			renew(other)
	_open(id, slot, "bubble", n.again)

func _pop(id: int, slot: int, n: Dictionary, might: float) -> void:
	var s: Dictionary = world.sheets[id]
	if s.shield < 0.5:
		return
	var spots := [s.pos]
	s.shield *= n.stays / 100.0
	if n.friends > 0.0:
		for other in world.sheets:
			if other != id and not world.sheets[other].down and world.sheets[other].shield > 0.5 and world.sheets[other].pos.distance_to(s.pos) < n.near:
				spots.append(world.sheets[other].pos)
	for spot: Vector3 in spots:
		_blast(id, spot, n.radius, n.pop * might, n.push)
		_roll_bombs(spot, n.radius)
		Net.world_event.rpc("gad_pop", [id, spot, n.radius])
	if n.puddle > 0.0:
		_puddles.append({"pos": s.pos, "until": world.now() + n.puddle, "from": world.now() + 0.5, "slip": n.slip, "met": {}})
		Net.world_event.rpc("gad_puddle", [id, s.pos, n.puddle])
	if n.back > 0.0:
		world.perks.late._wind(id, slot, n.back)

func _tick_puddles() -> void:
	_puddles = _puddles.filter(func(p): return world.now() < p.until)
	for puddle: Dictionary in _puddles:
		if world.now() < puddle.from:
			continue      # whoever the pop pushes away leaves first
		for enemy: Enemy in _near(puddle.pos, PUDDLE):
			if not puddle.met.has(enemy.id) and enemy.is_on_floor():
				puddle.met[enemy.id] = true
				stun(enemy, puddle.slip)

func _physics_process(delta: float) -> void:
	if not Net.is_host() or world.over:
		return
	_tick_traps()
	_tick_puddles()
	for id in world.sheets:
		_tick_wound(id)
		_tick_shield(id, delta)
		var open: Dictionary = world.sheets[id].perk.get("open", {})
		if not open.is_empty() and (world.sheets[id].down or world.now() > open.until + GRACE or open.gadget == "bubble" and world.sheets[id].shield < 0.5):
			_shut(id)

# --- Everybody -------------------------------------------------------------------------

func on_event(kind: String, d: Array) -> void:
	match kind:
		"gad_bomb":
			var bomb := GadgetBomb.new()
			bomb.setup(world, d[0], d[1], d[2], d[3], d[4])
			bombs[d[0]] = bomb
			world.add_child(bomb)
		"gad_roll", "gad_kick":
			if bombs.has(d[0]):
				bombs[d[0]].roll(d[1], d[2], d[3], kind == "gad_kick")
		"gad_bang":
			if bombs.has(d[0]):
				bombs[d[0]].bang(d[1], d[2])
		"gad_open": world.combos.show_open(d[0], d[1], d[2], d[3], d[4])
		_: GadgetFx.on_event(world, kind, d)
