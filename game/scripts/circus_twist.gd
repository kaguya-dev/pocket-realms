extends Node3D
## The circus' own trick: an audience that has paid. It watches every fight, and how it feels depends on the party: foes that fall and
## blows that are dodged in time make it cheer, hits and falls make it grumble. Now and then it throws something. If it likes the
## show, that is a present: whoever touches it opens it. If it doesn't, tomatoes come down on marked circles, two rounds of them, on
## friend and foe. In the great ring only presents fly, and only for a really good show: the rest is up to the boss.
## The host decides; the rest is only a picture. Who sits where: CircusStand.

const FIRST := 9.0                      ## seconds into a fight
const EVERY := Vector2(13.0, 19.0)
const FLY := 1.7
const LIES := 10.0                      ## seconds a present waits
const REACH := 1.5
const SPLAT := 1.6
const SPLAT_WAIT := 1.45
const ROUND := 1.1                      ## between two rounds of tomatoes
const HURT := 5.0                       ## for you, before armour; grows with the enemies' level
const FOE_SHARE := 0.1                  ## of a foe's health
const FOE_HELD := 1.4
const CANDY := 0.14                     ## of your health, as a shield
const GLOVE := 3.6
const PAYDAYS := 5                      ## so often coins come out in one mission
const CALM := 0.025                     ## how much the mood goes back to nothing in a second
const GOOD_SHOW := 0.35                 ## in the great ring
## What moves the audience, for one player; a big party has more to show and more to lose.
const FEEL := {"foe": 0.075, "champion": 0.25, "dodge": 0.09, "hurt": -0.13, "fall": -0.4}
const GIFTS := ["candy", "coins", "glove", "confetti"]
const NAMES := {"candy": "Candy for everybody!", "coins": "Tips!", "glove": "Boxing glove!", "confetti": "Confetti! Foes gape."}

var world: Node
var mood := 0.1                         ## -1 to 1; on every PC, only the host reckons
var _wait := FIRST
var _look := 0.0                        ## until the host looks around again
var _known := {}                        ## player -> [hit_at, rolled_at, down], as last seen
var _fallen := {}                       ## foes that have been cheered for
var _sent := 0.1
var _present := Vector3.INF
var _gift := ""
var _opens := 0.0                       ## not before
var _ends := 0.0
var _rounds := []                       ## tomatoes on their way: [when, spots]
var _paydays := 0
var _box: CircusPresent
var _told := {}

## See Warmup: everything that only this world throws.
func warm(stage: Node3D) -> void:
	Warmup.stand_still(stage, [CircusPresent.new(1.0, 2.0), CircusWall.new(4.0, 2.0, 1.0), CircusRoller.new(3.0, 1.0)])
	for what in ["tomato", "corn", "club", "ball0", "bomb", "rose", "present"]: HauntedKit.put(stage, CircusToss.shape(what), DesertKit.clay())
	HauntedKit.put(stage, CircusKit.splat(), DesertKit.clay())
	for text: String in NAMES.values(): Fx.pop_text(stage, stage.global_position, tr(text), Color.WHITE, 92)

func _ready() -> void: CircusStand.feel(mood)

func _physics_process(delta: float) -> void:
	if not Net.is_host() or world.over:
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_watch_show()
	_watch_tomatoes()
	if _present != Vector3.INF:
		_watch_present()
	var foes := _foes_about()
	if foes.is_empty():
		_wait = maxf(_wait, 4.0)       # never right at the start of a fight
		return
	_wait -= delta
	if _wait > 0.0 or _present != Vector3.INF or not _rounds.is_empty():
		return
	_wait = randf_range(EVERY.x, EVERY.y) / Rungs.twist()
	if mood >= (GOOD_SHOW if _in_ring() else 0.0):
		_give(foes)
	elif not _in_ring():
		_pelt(foes)

func _in_ring() -> bool:
	var plan: LevelPlan = world.realm.plan
	return world.host_targets().any(func(t): return plan.inside(plan.arena, t.pos))

func _foes_about() -> Array: return world.enemies.values().filter(func(e): return not e.is_dead() and e.state != Enemy.State.IDLE)

# --- Host: what the audience thinks --------------------------------------------------------------

func _watch_show() -> void:
	var before := mood
	mood = move_toward(mood, 0.0, CALM * 0.25)
	var many := sqrt(maxf(world.people().size(), 1.0))
	for id: int in world.people():
		var s: Dictionary = world.sheets[id]
		var now := [float(s.get("hit_at", -99.0)), float(s.get("rolled_at", -99.0)), bool(s.down)]
		var last: Array = _known.get(id, now)
		if now[0] > last[0]: feels("hurt", many)
		if now[1] > last[1]: feels("dodge", many)
		if now[2] and not last[2]: feels("fall", many)
		_known[id] = now
	for foe: Enemy in world.enemies.values():
		if foe.is_dead() and not _fallen.has(foe.id):
			_fallen[foe.id] = true
			feels("champion" if foe.mark != Champion.NONE else "foe", many)
	if absf(mood - _sent) > 0.1 or signf(mood) != signf(before):
		_sent = mood
		Net.world_event.rpc("twist_mood", [snappedf(mood, 0.01)])

func feels(what: String, many := 1.0) -> void: mood = clampf(mood + FEEL[what] / many, -1.0, 1.0)

# --- Host: presents ------------------------------------------------------------------------------

func _give(foes: Array) -> void:
	var spot := _pick_spot(foes)
	if spot == Vector3.INF:
		return
	_present = spot
	_gift = GIFTS.pick_random()
	if _gift == "coins":
		_paydays += 1
		if _paydays > PAYDAYS: _gift = "candy"
	_opens = world.now() + FLY + 0.15
	_ends = world.now() + FLY + LIES
	Net.world_event.rpc("twist_present", [spot, FLY, LIES, randf()])

## Between the players and their foes, on open ground.
func _pick_spot(foes: Array) -> Vector3:
	var players: Array = world.people_targets()
	if players.is_empty():
		return Vector3.INF
	var around: Vector3 = players.pick_random().pos
	if not foes.is_empty():
		around = around.lerp(foes.pick_random().global_position, 0.4)
	for attempt in 24:
		var spot := (around + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(1.0, 5.5)) * Vector3(1, 0, 1)
		if _is_open(spot, 1.2):
			return spot
	return Vector3.INF

func _is_open(spot: Vector3, room: float) -> bool:
	var island := _island_at(spot, room + 0.6)
	return not island.is_empty() and LevelPlan.is_clear(island, spot - island.center, room * 0.8)

func _island_at(spot: Vector3, room := 0.0) -> Dictionary:
	var plan: LevelPlan = world.realm.plan
	for index in plan.islands.size():
		if plan.inside(index, spot, room):
			return plan.islands[index]
	return {}

func _watch_present() -> void:
	if world.now() >= _ends:
		_present = Vector3.INF
		Net.world_event.rpc("twist_open", [Vector3.INF, "", 0])
		return
	if world.now() < _opens:
		return
	for t in world.people_targets():
		if ((t.pos - _present) * Vector3(1, 0, 1)).length() < REACH and absf(t.pos.y - _present.y) < 1.8 and not world.sheets[t.id].down:
			_open(t.id)
			return

func _open(by: int) -> void:
	var spot := _present
	_present = Vector3.INF
	Net.world_event.rpc("twist_open", [spot, _gift, by])
	match _gift:
		"candy":
			for t in world.host_targets():
				world.host_shield(t.id, world.sheets[t.id].stats.max_hp * CANDY, true, 0, "pickup")
		"coins":
			world.host_give_loot(spot, func(stats: Dictionary): return {"gold": roundi(randi_range(4, 8) * (1.0 + stats.gold_find) * (1.0 + 0.2 * (world.level - 1)) * Modifiers.value("gold")), "xp": 0, "items": [], "consumables": []})
		"glove":
			for foe: Enemy in _foes_about():
				var away: Vector3 = (foe.global_position - spot) * Vector3(1, 0, 1)
				if away.length() < GLOVE + foe.body_radius:
					world.host_strike(foe, foe.max_hp * FOE_SHARE * (0.2 if foe.kind == world.realm.plan.world.boss else 2.0), 0, away.normalized() * 14.0, true, false, true, "phys")
		"confetti": _hold(2.6)

func _hold(seconds: float) -> void:
	for foe: Enemy in _foes_about(): foe.tied_until = maxf(foe.tied_until, world.now() + seconds)

# --- Host: tomatoes ------------------------------------------------------------------------------

func _hurt() -> float: return HURT * (1.0 + 0.11 * (world.level - 1))

func _pelt(_foes: Array) -> void:
	for i in 2: _rounds.append([world.now() + i * ROUND, []])

func _watch_tomatoes() -> void:
	for one: Array in _rounds.duplicate():
		if one[1].is_empty():
			if world.now() < one[0]: continue
			one[1] = _pick_targets()
			if one[1].is_empty():
				_rounds.erase(one)
				continue
			one[0] = world.now() + SPLAT_WAIT
			Net.world_event.rpc("twist_tomatoes", [one[1], SPLAT_WAIT])
		elif world.now() >= one[0]:
			_rounds.erase(one)
			_splat(one[1])

## Everybody, a foe or two, and one that was badly thrown; never so close together that there is nowhere to go.
func _pick_targets() -> Array:
	var out := []
	var wanted: Array = world.host_targets().map(func(t): return t.pos)
	var foes := _foes_about()
	foes.shuffle()
	wanted += foes.slice(0, 2).map(func(e): return e.global_position)
	for at: Vector3 in wanted.slice(0, 8):
		var spot := at * Vector3(1, 0, 1)
		if not _island_at(spot, 0.4).is_empty() and out.all(func(o): return o.distance_to(spot) > SPLAT * 1.5):
			out.append(spot)
	return out

func _splat(spots: Array) -> void:
	for spot: Vector3 in spots:
		Net.world_event.rpc("boom", [spot, SPLAT, "land"])
		world.host_hurt_area(spot, SPLAT, _hurt(), 4.0)
		for foe: Enemy in _foes_about():
			if ((foe.global_position - spot) * Vector3(1, 0, 1)).length() < SPLAT + foe.body_radius * 0.5:
				world.host_strike(foe, foe.max_hp * FOE_SHARE, 0, Vector3.ZERO, true, false, true, "phys")
				foe.tied_until = maxf(foe.tied_until, world.now() + FOE_HELD)

## Someone who arrives in the middle of it must see it too.
func host_greet(id: int) -> void:
	var now: float = world.now()
	Net.world_event.rpc_id(id, "twist_mood", [snappedf(mood, 0.01)])
	if _present != Vector3.INF:
		Net.world_event.rpc_id(id, "twist_present", [_present, maxf(_opens - now, 0.05), maxf(_ends - now, 0.5), 0.5])
	for one: Array in _rounds:
		if not one[1].is_empty() and one[0] - now > 0.3:
			Net.world_event.rpc_id(id, "twist_tomatoes", [one[1], one[0] - now])

# --- Everyone ------------------------------------------------------------------------------------

func on_event(kind: String, d: Array) -> void:
	match kind:
		"twist_mood": _show_mood(d[0])
		"twist_present": _show_present(d[0], d[1], d[2], d[3])
		"twist_open": _show_open(d[0], d[1])
		"twist_tomatoes": _show_tomatoes(d[0], d[1])

func _show_mood(now: float) -> void:
	mood = now
	CircusStand.feel(now)

func _say_once(what: String, words: String) -> void:
	if not _told.has(what):
		_told[what] = true
		world.hud.toast(tr(words))

func _stand_near(spot: Vector3, luck: float) -> Vector3:
	var island := _island_at(spot)
	return CircusStand.from(world.realm.plan, island, luck) if not island.is_empty() else spot + Vector3.UP * 9.0

func _show_present(spot: Vector3, fly: float, lies: float, luck: float) -> void:
	_say_once("present", "The audience loves you! Open the present before it closes.")
	if is_instance_valid(_box): _box.queue_free()
	_box = CircusPresent.new(fly, lies)
	add_child(_box)
	_box.global_position = spot
	if fly > 0.3: _box.fly_from(_stand_near(spot, luck))

func _show_open(spot: Vector3, gift: String) -> void:
	if is_instance_valid(_box): _box.open(gift)
	_box = null
	if gift == "":
		return
	Sound.play("chest_open", spot)
	Fx.pop_text(world, world.bent(spot) + Vector3.UP * 1.4, tr(NAMES[gift]), Color("ffe08a"), 92)
	Fx.dust(world, spot, CircusKit.GOLD, 14, 0.4)
	if gift == "glove": Fx.ring(world, spot, GLOVE, CircusKit.RED)
	if gift == "confetti":
		for color: Color in CircusKit.PARTY: Fx.dust(world, spot + Vector3.UP * 1.2, color, 8, 0.22)

func _show_tomatoes(spots: Array, wait: float) -> void:
	_say_once("tomatoes", "Tough audience! Tomatoes land in the circles. They hit foes, too.")
	for i in spots.size():
		var spot: Vector3 = spots[i]
		FoeFx.add(world, 0, FoeMark.new("circle", SPLAT, 0.0, wait), spot)
		FoeFx.add(world, 0, CircusToss.new("tomato", spot, wait, 1.7), _stand_near(spot, fposmod(i * 0.37 + spot.x * 0.13, 1.0)))
