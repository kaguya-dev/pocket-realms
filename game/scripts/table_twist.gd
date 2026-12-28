extends Node3D
## Dicey Heights' own trick: now and then a giant die falls into a fight and decides something small. It
## lies there for a moment with its number up. Whoever walks into it kicks it over, and it shows another
## one; when its ring has closed, the number counts, for friend and foe. High is good for you, low is not.
## The Baron's Board has none: he rolls his own. The host decides; the rest is only a picture.

const FIRST := 8.0                      ## seconds into a fight
const EVERY := Vector2(14.0, 20.0)
const FALL := 1.3
const THINK := 3.6                      ## seconds to kick it
const LEAST := 1.7                      ## that stay after a kick
const KICKS := 3
const REACH := 1.55                     ## how near you kick it
const FAR := 2.8                        ## how far it rolls
const CRUSH := 1.7
const HURT := 5.0                       ## for you, before armour; grows with the enemies' level
const FLIP_WARN := 1.6
const FOE_SHARE := 0.2                  ## of a foe's health
const FOE_DIZZY := 2.2
const SNACK := 0.12                     ## of your health
const PAYDAYS := 5                      ## so often coins come out in one mission
const NAMES := ["Slippery squares!", "Everybody jump!", "Small change!", "Foes skip a turn!", "Snack break!", "Jackpot!"]

var world: Node
var _wait := FIRST                      ## host only: counts only during fights
var _spots := []                        ## host only: where the die lies, if there is one
var _number := 1
var _kicks := 0
var _lands_at := 0.0
var _due := 0.0
var _free_at := 0.0                     ## it can't be kicked before
var _squares := []                      ## host only: squares that are about to flip
var _flip_at := 0.0
var _paydays := 0
var _die: TableDie
var _told := false

## See Warmup: everything that only this world throws, deals or turns over.
func warm(stage: Node3D) -> void:
	var middle := stage.global_position
	Warmup.stand_still(stage, [TableDie.new(6, 1.0, 2.0), TableFlip.new([middle], 1.0), TableHands.new(1.0, 1.0, 4.0), TablePaint.new(3.0, 1.0, 1.0, 1.0, 0.0), TableFlyer.new(3.0),
		TableChain.new([middle, middle + Vector3.RIGHT], 1.0, 0.1)])
	for part: Node3D in stage.find_children("*", "GeometryInstance3D", true, false):
		if part.get_parent() is TableDie or part.get_parent() is TableFlip:
			part.visible = true
			if part.get_parent() is TableDie:
				part.position = Vector3.ZERO
	for what in [TableKit.small_die(), TablePawnLook.little()]:
		HauntedKit.put(stage, what, DesertKit.clay())
	for text in NAMES:
		Fx.pop_text(stage, middle, tr(text), Color.WHITE, 92)

func _physics_process(delta: float) -> void:
	if not Net.is_host() or world.over:
		return
	if not _squares.is_empty():
		if world.now() >= _flip_at:
			_flip()
		return
	if not _spots.is_empty():
		_watch()
		return
	var foes := _foes_about()
	if foes.is_empty():
		_wait = maxf(_wait, 4.0)       # never right at the start of a fight
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(EVERY.x, EVERY.y) / Rungs.twist()
		_throw(foes)

func _on_the_board() -> bool:
	var plan: LevelPlan = world.realm.plan
	return world.host_targets().any(func(t): return plan.inside(plan.arena, t.pos))

func _foes_about() -> Array:
	return [] if _on_the_board() else world.enemies.values().filter(func(e): return not e.is_dead() and e.state != Enemy.State.IDLE)

## Between the players and their foes, on open ground.
func _throw(foes: Array) -> void:
	var spot := _pick_spot(foes)
	if spot == Vector3.INF:
		return
	_spots = [spot]
	_number = randi_range(1, 6)
	_kicks = 0
	_lands_at = world.now() + FALL
	_free_at = _lands_at + 0.35
	_due = _lands_at + THINK
	Net.world_event.rpc("twist_die", [spot, _number, FALL, FALL + THINK])

func _pick_spot(foes: Array) -> Vector3:
	var players: Array = world.people_targets()
	if players.is_empty():
		return Vector3.INF
	var around: Vector3 = players.pick_random().pos
	if not foes.is_empty():
		around = around.lerp(foes.pick_random().global_position, 0.5)
	for attempt in 24:
		var spot := (around + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.0, 4.5)) * Vector3(1, 0, 1)
		if _is_open(spot, CRUSH):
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

func _watch() -> void:
	var spot: Vector3 = _spots[0]
	if _lands_at > 0.0 and world.now() >= _lands_at:
		_lands_at = 0.0
		Net.world_event.rpc("boom", [spot, CRUSH, "land"])
		world.host_hurt_area(spot, CRUSH, _hurt(), 8.0)
	if world.now() >= _due:
		_spots = []
		if _foes_about().is_empty():
			Net.world_event.rpc("twist_count", [0, spot, []])      # nobody left to play with
		else:
			_count(spot)
		return
	if _kicks >= KICKS or world.now() < _free_at:
		return
	for t in world.people_targets():
		var away: Vector3 = (spot - t.pos) * Vector3(1, 0, 1)
		if away.length() < REACH and absf(t.pos.y - spot.y) < 1.6:
			_kick(spot, away)
			return

func _hurt() -> float: return HURT * (1.0 + 0.11 * (world.level - 1))

func _kick(spot: Vector3, away: Vector3) -> void:
	var way := away.normalized() if away.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var to := spot
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 2.2, -2.2]:
		var there := spot + way.rotated(Vector3.UP, turn) * FAR
		if _is_open(there, 1.0):
			to = there
			break
	_kicks += 1
	_number = 1 + (_number - 1 + randi_range(1, 5)) % 6        # always another one
	_spots = [to]
	_free_at = world.now() + TableDie.ROLL + 0.25
	_due = maxf(_due, world.now() + LEAST)
	Net.world_event.rpc("twist_kick", [to, _number, _due - world.now()])

## What each number does.
func _count(spot: Vector3) -> void:
	var foes := _foes_about()
	var squares := []
	match _number:
		1: squares = _pick_squares(world.host_targets().map(func(t): return t.pos), 3)
		2: squares = _pick_squares(world.host_targets().map(func(t): return t.pos) + foes.map(func(e): return e.global_position), 2)
		3: _pay(spot, 1.0)
		4: _hold(foes, 2.6)
		5:
			for t in world.host_targets():
				world.host_shield(t.id, world.sheets[t.id].stats.max_hp * SNACK, true, 0, "pickup")
		6:
			_pay(spot, 1.6)
			for foe: Enemy in foes:
				_toss(foe)
			_hold(foes, FOE_DIZZY)
	if not squares.is_empty():
		_squares = squares
		_flip_at = world.now() + FLIP_WARN
	Net.world_event.rpc("twist_count", [_number, spot, squares])

func _hold(foes: Array, seconds: float) -> void:
	for foe: Enemy in foes:
		if not foe.is_dead():
			foe.tied_until = maxf(foe.tied_until, world.now() + seconds)

## "" would mean "whatever player 0 deals"; a board is as solid as it gets.
func _toss(foe: Enemy) -> void:
	world.host_strike(foe, foe.max_hp * FOE_SHARE, 0, Vector3.ZERO, true, false, true, "phys")

func _pay(spot: Vector3, times: float) -> void:
	_paydays += 1
	if _paydays <= PAYDAYS:
		world.host_give_loot(spot, func(stats: Dictionary): return {"gold": roundi(randi_range(3, 6) * times * (1.0 + stats.gold_find) * (1.0 + 0.2 * (world.level - 1)) * Modifiers.value("gold")), "xp": 0, "items": [], "consumables": []})

## The squares these places are on, and neighbours of the first few; a free one always lies next to them.
func _pick_squares(places: Array, near: int) -> Array:
	var out := []
	for at: Vector3 in places.slice(0, 8):
		var island := _island_at(at)
		if island.is_empty():
			continue
		var here := TableFlip.square_at(island.center, at)
		_add_square(out, island, here)
		for k in near:
			_add_square(out, island, here + Vector3([1, -1, 1, -1][k], 0, [1, -1, -1, 1][k]) * TableFlip.SIZE)      # corners only, like a chessboard
	return out

func _add_square(out: Array, island: Dictionary, spot: Vector3) -> void:
	if not spot in out and LevelPlan.depth(island, spot - island.center) > TableFlip.SIZE * 0.75 and LevelPlan.is_clear(island, spot - island.center, TableFlip.SIZE * 0.45):
		out.append(spot)

func _flip() -> void:
	var squares := _squares
	_squares = []
	for t in world.host_targets():
		if TableFlip.on_one(squares, t.pos) and t.pos.y < 1.5:
			world.host_hurt_player(t.id, _hurt(), TableFlip.square_at(Vector3.ZERO, t.pos), 9.0)
	var thrown := []
	for foe: Enemy in world.enemies.values():
		if not foe.is_dead() and TableFlip.on_one(squares, foe.global_position, foe.body_radius * 0.4):
			thrown.append(foe.id)
			_toss(foe)
			_hold([foe], FOE_DIZZY)
	Net.world_event.rpc("twist_flip", [squares, thrown])

## Someone who arrives in the middle of it must see it too.
func host_greet(id: int) -> void:
	var now: float = world.now()
	if not _spots.is_empty():
		var fall := maxf(_lands_at - now, 0.05)
		Net.world_event.rpc_id(id, "twist_die", [_spots[0], _number, fall, maxf(_due - now, fall + 0.1)])
	elif not _squares.is_empty() and _flip_at - now > 0.3:
		Net.world_event.rpc_id(id, "twist_warn", [_squares, _flip_at - now])

# --- Everyone --------------------------------------------------------------------------------

func on_event(kind: String, d: Array) -> void:
	match kind:
		"twist_die": _drop(d[0], d[1], d[2], d[3])
		"twist_kick":
			if is_instance_valid(_die):
				_die.kick(d[0], d[1], d[2])
				Sound.play("die_roll", d[0])
		"twist_count": _show_count(d[0], d[1], d[2])
		"twist_warn": _warn(d[0], d[1])
		"twist_flip": _show_flip(d[0], d[1])

func _drop(spot: Vector3, number: int, fall: float, ends: float) -> void:
	if not _told:
		_told = true
		world.hud.toast(tr("A giant die! Don't like its number? Give it a kick."))
	if is_instance_valid(_die):
		_die.queue_free()
	_die = TableDie.new(number, fall, ends)
	add_child(_die)
	_die.global_position = spot
	if fall > 0.3:
		FoeFx.add(world, 0, FoeMark.new("circle", CRUSH, 0.0, fall), spot)

func _show_count(number: int, spot: Vector3, squares: Array) -> void:
	if is_instance_valid(_die):
		_die.finish()
	_die = null
	if number < 1 or number > NAMES.size():
		return
	Fx.pop_text(world, world.bent(spot) + Vector3.UP * 0.8, tr(NAMES[number - 1]), Color("ffe08a") if number > 2 else Color("ffb4c8"), 92)
	if number > 2:
		Fx.dust(world, spot, TableKit.BRASS, 12, 0.35)
	if not squares.is_empty():
		_warn(squares, FLIP_WARN)

func _warn(squares: Array, seconds: float) -> void:
	var colors: Dictionary = _island_at(squares[0]).get("colors", {"grass": "fff2d8", "patch": "4b9270"})
	add_child(TableFlip.new(squares, seconds, [Color(colors.patch), Color(colors.grass)]))

func _show_flip(squares: Array, thrown: Array) -> void:
	Sound.play("tile_flip", squares[0])
	for spot: Vector3 in squares.slice(0, 8):
		Fx.dust(world, spot, TableKit.IVORY, 6, 0.4)
	for id: int in thrown:
		if world.enemies.has(id):
			var foe: Enemy = world.enemies[id]
			var tw := foe.visual.create_tween()
			tw.tween_property(foe.visual, "position:y", 1.2 if foe.body_radius > 0.6 else 2.2, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(foe.visual, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			if not foe.is_dead():
				FoeLook.dizzy(foe, FOE_DIZZY, 2.45 * float(foe.look.size))
