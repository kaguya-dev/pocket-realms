extends "res://scripts/desert_knight.gd"
## Baron Boardom, who has never lost a game, because he changes the rules in time. He hammers with a die
## on a stick, throws a giant die that says how many small ones follow, turns the squares of his board
## over, calls his pawns and lets the clock run. In the end it is his own rule that costs him a turn.
## His lists of moves are in the world's data; "spade" is the blow he inherits, here with his mace.

const HIGH := 30.0               ## he drops in from up there
const DICE := 6                  ## never more small dice than this at once
const PATTERNS := 4
const PIECES := ["ROOK!", "BISHOP!", "QUEEN!"]
const GAME := [0, 1, 0, 1, 2]    ## the pieces of a checkmate, one after the other

var _tip: Tween

func _init() -> void:
	super()
	grit = TableKit.IVORY
	rubble = "die_roll"

func _build_visual() -> void:
	super()
	_heap.mesh = TableKit.heap()      # not the desert's sand
	_deep = -HIGH
	visual.position.y = HIGH
	_sink_to(0.0, 0.5, 1.05, Tween.TRANS_QUAD, Tween.EASE_IN)

# --- Everyone --------------------------------------------------------------------------------

func on_show(what: String, d: Array) -> void:
	match what:
		"clod": DesertKit.wrap(world, d[0], TableKit.small_die(), 1.5)
		"die": FoeFx.add(world, id, TableDie.new(d[1], d[2], d[3], false), d[0])
		"count":
			for node in get_tree().get_nodes_in_group("foe_things"):
				if node is TableDie and node.get_meta("owner") == id:
					node.finish()
		"squares": FoeFx.add(world, id, TableFlip.new(d[0], d[1], _board_colors()), Vector3.ZERO)
		"flip": _show_flip(d)
		"piece": Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 4.2, tr(PIECES[d[0]]), Color("ffe08a"), 130)
		"hands": FoeFx.add(world, id, TableHands.new(d[1], d[2], d[3], d[4], arena - 0.8), d[0])
		"crumble":
			_tilt(1.18, 0.55, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
			visual.squash(1.2)
			visual._loop = ""
			visual.loop("Unarmed_Idle")
			Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 3.0, data.get("tired", "SKIP A TURN!"), Color("ffe08a"), 120)
			Fx.dust(world, global_position, grit, 24, 0.7)
			Sound.play(rubble, global_position)
			FoeLook.dizzy(self, d[0], 3.6)
		"rebuild":
			_tilt(0.0, 0.4, Tween.TRANS_BACK, Tween.EASE_OUT)
			visual.once("Cheer", 1.2)
			visual.squash(-0.9)
		"phase":
			_tilt(0.0, 0.2, Tween.TRANS_QUAD, Tween.EASE_OUT)
			super(what, d)
		_: super(what, d)

## Tips over backwards on the edge of his foot, like any piece that lost.
func _tilt(angle: float, seconds: float, how: Tween.TransitionType, ease: Tween.EaseType) -> void:
	if _tip:
		_tip.kill()
	_tip = create_tween()
	_tip.tween_property(visual, "rotation:x", -angle, seconds).set_trans(how).set_ease(ease)

func _drop_plan() -> void:
	if not _plan.is_empty() and visual.rotation.x < -0.1 and hp > 0.0:
		_tell("rebuild")
	super()

func _board_colors() -> Array:
	var plan: LevelPlan = world.realm.plan
	var colors: Dictionary = plan.islands[plan.arena].colors
	return [Color(colors.patch), Color(colors.grass)]

func _show_flip(spots: Array) -> void:
	Sound.play("tile_flip", home)
	for i in range(0, spots.size(), maxi(spots.size() / 6, 1)):
		Fx.dust(world, spots[i], grit, 5, 0.45)

## So that was who sat inside: one little pawn. It wants a rematch.
func _send_driver_home() -> void:
	var pawn := Node3D.new()
	add_child(pawn)
	var mat := DesertKit.clay(0.03)
	HauntedKit.put(pawn, TablePawnLook.little(), mat)
	var arm := HauntedKit.put(pawn, HauntedKit.once("t_white_flag", func(): return DesertKit.flag(HauntedKit.new(), 1.1, Color.WHITE, Vector3.ZERO, 1.7).mesh()), mat, Vector3(0.5, 0.6, 0.15))
	var front := LevelPlan.toward(GameCamera.YAW)
	var side := front.cross(Vector3.UP)
	pawn.rotation.y = GameCamera.YAW
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 1.0, tr("Best of three?"), Color.WHITE, 92)
	var wave := arm.create_tween().set_loops(10)
	wave.tween_property(arm, "rotation:z", -0.45, 0.16).set_trans(Tween.TRANS_SINE)
	wave.tween_property(arm, "rotation:z", 0.45, 0.16).set_trans(Tween.TRANS_SINE)
	var tw := pawn.create_tween()
	tw.tween_property(pawn, "position:y", 1.6, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pawn, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.5)
	for i in 5:        # one square at a time
		var from := front * 1.0 * minf(i, 1.0) + side * 1.2 * i
		var to := front * 1.0 + side * 1.2 * (i + 1)
		tw.tween_method(func(t: float): pawn.position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 0.7, 0.0, 1.0, 0.26)
	tw.tween_property(pawn, "scale", Vector3.ONE * 0.03, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

# --- Host: moves -----------------------------------------------------------------------------

## The giant die lands beside somebody and shows a number: so many small ones come down after it, and
## one more in every phase.
func _do_roll() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var steps := []
	for i in 2 + int(phase > 0):
		steps.append([0.05 + i * 3.1, _tell.bind("strike", ["Throw", 0.5, 0.42, 0.55])])
		steps.append([0.3 + i * 3.1, _throw_die])
	steps.append([steps[-1][0] + 3.6, _finish_move.bind(0.6)])
	_start_plan(steps)

func _throw_die() -> void:
	_target = {}
	_choose_target()
	_look_at_target()
	var number := randi_range(1, DICE)
	var spot := _clamped(home if _target.is_empty() else _target.pos, 2.5)
	if spot.distance_to(global_position * Vector3(1, 0, 1)) < body_radius + 1.6:
		spot = _clamped(global_position + BossBits.toward(visual.rotation.y) * 3.4, 2.5)
	_mark("circle", spot, 0.0, 2.3, 0.0, 1.15)
	_tell("die", [spot, number, 1.15, 2.0])
	_also(1.15, func():
		_show_state(State.ATTACK)
		Net.world_event.rpc("boom", [spot, 2.3, "land"])
		world.host_hurt_area(spot, 2.3, damage * 0.9, 9.0))
	_also(1.75, func():
		_tell("count")
		_throw_small(number + phase))

func _throw_small(many: int) -> void:
	var spots := []
	for t in world.host_targets().slice(0, 3):
		_add_clod(spots, _clamped(t.pos, 1.0))
	for i in 20:
		if spots.size() < mini(many, DICE + 1):
			_add_clod(spots, home + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * (arena - 2.0))
	_lob(spots)

## The squares turn over by a pattern, and then the others do. The next square is always free.
func _do_squares() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 2.0])
	_cry("boss_roar")
	var rounds := 2 + phase
	var each := 2.15 - 0.15 * phase
	var pattern := randi() % PATTERNS
	var steps := []
	for i in rounds:
		if i and i % 2 == 0:
			pattern = (pattern + 1 + randi() % (PATTERNS - 1)) % PATTERNS
		steps.append([0.2 + i * each, _warn_squares.bind(pattern, i % 2, 1.6 - 0.1 * phase)])
	steps.append([steps[-1][0] + 2.7, _finish_move.bind(0.6)])
	_start_plan(steps)

func _warn_squares(pattern: int, other: int, seconds: float) -> void:
	_show_state(State.WINDUP)
	_warn(squares(home, pattern, other, arena), seconds)

func _warn(spots: Array, seconds: float) -> void:
	_tell("squares", [spots, seconds])
	_cry("foe_windup")
	_also(seconds, func():
		_show_state(State.ATTACK)
		_tell("flip", spots)
		for t in world.host_targets():
			if TableFlip.on_one(spots, t.pos, 0.05) and t.pos.y < 1.5:
				world.host_hurt_player(t.id, damage * 0.8, TableFlip.square_at(home, t.pos), 7.0))

## All squares of one half of a pattern: chessboard, rows, columns or rings.
static func squares(middle: Vector3, pattern: int, other: int, reach := 14.0) -> Array:
	var out := []
	for x in range(-6, 6):
		for z in range(-6, 6):
			var at := Vector3(x + 0.5, 0, z + 0.5) * TableFlip.SIZE
			var ring := maxi(absi(2 * x + 1), absi(2 * z + 1)) / 2
			if at.length() < reach - 0.6 and posmod([x + z, z, x, ring][pattern], 2) == other:
				out.append(middle * Vector3(1, 0, 1) + at)
	return out

## The finale. He calls a piece, and it takes every square it could move to from where somebody stands: rows and columns,
## then diagonals, then both. A knight's move away nothing can reach you.
func _do_checkmate() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 2.0])
	_cry("boss_roar")
	var steps := []
	for i in GAME.size():
		steps.append([0.3 + i * 2.2, _call_piece.bind(GAME[i])])
	steps.append([steps[-1][0] + 2.9, _finish_move.bind(0.6)])
	_start_plan(steps)

func _call_piece(piece: int) -> void:
	_show_state(State.WINDUP)
	_tell("piece", [piece])
	var all: Array = world.host_targets()
	all.shuffle()
	# Two pieces for three friends and more, but never two queens: that would leave no room.
	var from := all.slice(0, 2 if all.size() > 2 and piece < 2 else 1).map(func(t): return TableFlip.square_at(home, _clamped(t.pos, 2.0)))
	_warn(taken(squares(home, 0, 0, arena) + squares(home, 0, 1, arena), from, piece), 1.7)

## The squares that a piece on one of these places can take, its own among them.
static func taken(board: Array, from: Array, piece: int) -> Array:
	return board.filter(func(at): return from.any(func(f):
		var way: Vector3 = ((at - f) / TableFlip.SIZE).round().abs()
		return piece != 1 and (way.x == 0.0 or way.z == 0.0) or piece != 0 and way.x == way.z))

## His pawns drop in. One after the other: several new toys in a single frame make the game stutter.
func _do_recruit() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Taunt", 1.2])
	_cry("boss_roar")
	var helpers: int = world.living_enemies() - 1
	var start := randf() * TAU
	var steps := []
	for i in clampi(2 + phase / 2 + world.party().x / 2 - helpers, 0, 5):
		var spot := home + BossBits.toward(start + i * TAU / 5.0 * 2.0) * 9.0
		_mark("circle", spot, 0.0, 1.3, 0.0, 1.0)
		steps.append([1.0 + i * 0.08, func():
			world.host_hurt_area(spot, 1.3, damage * 0.4, 7.0)
			world.spawn_enemy("t_recruit", spot)])
	steps.append([1.9, _finish_move.bind(0.4)])
	_start_plan(steps)

## Two hands turn against each other over the whole board. Walk with one of them, or cross behind it.
func _do_clock() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 1.8])
	_cry("boss_roar")
	var each := 1.3 - 0.1 * phase
	var ticks := 5 + phase
	var start := randf() * TAU
	var way := 1.0 if randf() < 0.5 else -1.0
	_tell("hands", [home, start, way, each, ticks])
	var steps := []
	for i in ticks:
		var lanes := []
		var at := TableHands.angles(start, way, i)
		for k in 2:
			lanes.append([home, at[k], arena - 0.8 if k == 0 else TableHands.SHORT])
		steps.append([i * each + 0.001, func():
			for lane in lanes:
				_mark("lane", lane[0], lane[1], lane[2], TableHands.WIDE, each)])
		steps.append([(i + 1) * each, func():
			_show_state(State.ATTACK)
			_hurt_lanes(lanes, TableHands.WIDE, damage * 0.75, 6.0)])
	steps.append([ticks * each + 0.7, _finish_move.bind(0.6)])
	_start_plan(steps)
