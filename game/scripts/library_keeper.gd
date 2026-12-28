class_name LibraryKeeper
extends "res://scripts/desert_knight.gd"
## Keeper Shushworth, a reading lamp that runs a library. He rings his bell at you, drops whole words on
## your head, lets ladders fall, turns the page you stand on, and hushes the hall until even your gadgets
## are quiet. He shows up again and again, so everything here is announced on the floor.
## His lists of moves are in the world's data; "spade" is the blow he inherits, here with his bell.

const HIGH := 24.0                       ## he is let down on his own cord from up there
const HUSH := "SHHH!"
const WORDS := ["HUSH", "QUIET", "SILENCE"]      ## as long in Portuguese, so the letters fit the marks
const LETTER := 1.7
const SPELL_WAIT := 1.5
const SPELL := 0.2                       ## seconds between two letters
const QUIET_FOR := 4.0                   ## seconds that gadgets stay jammed
const HUSH_WAIT := 2.3
const RUNG := 1.7                        ## a ladder: how thick a rung is,
const APART := 4.7                       ## from one to the next,
const BROAD := 7.2                       ## and how broad the whole thing
const RAIL := 1.3

var _tip: Tween

func _init() -> void:
	super()
	grit = BossPaper.PAPER
	rubble = "map_open"

static func warm(stage: Node3D) -> void: BossPaper.warm(stage)

func _build_visual() -> void:
	super()
	_heap.mesh = BossPaper.heap()
	_heap.material_override = BossPaper.clay()
	_come_in()

## Down on a cord, a short stop to look around, and the rest of the way in one go.
func _come_in() -> void:
	_deep_tween.kill()
	_deep = -HIGH
	visual.position.y = HIGH
	var cord := HauntedKit.put(visual, HauntedKit.once("lb_cord", func(): return HauntedKit.new().tube(0.035, 0.035, 16.0, BossPaper.DARK, Vector3(0, 8.0, 0)).mesh()), BossPaper.clay(), Vector3.UP * 2.7)
	_parts.light(0.0)
	_deep_tween = create_tween()
	_deep_tween.tween_property(self, "_deep", -3.4, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_deep_tween.tween_property(self, "_deep", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.25)
	_deep_tween.tween_callback(func():
		visual.squash(1.8)
		create_tween().tween_property(cord, "position:y", 22.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_flicker())
	_deep_tween.tween_interval(0.8)
	_deep_tween.tween_callback(cord.queue_free)

## Click, click, on.
func _flicker() -> void:
	for step in [[1.4, 0.07], [0.1, 0.16], [1.6, 0.05], [0.2, 0.2]]:
		_parts.light(step[0])
		await get_tree().create_timer(step[1]).timeout
	_parts.set_phase(_shown_phase)

# --- Everyone --------------------------------------------------------------------------------

## He is taller than the knight, so he goes down further, or his lamp would stick out of the heap.
func _sink_to(depth: float, seconds: float, wait := 0.0, how := Tween.TRANS_QUAD, ease := Tween.EASE_IN) -> void:
	super(depth * 1.4 if depth == BURIED else depth, seconds, wait, how, ease)

func on_show(what: String, d: Array) -> void:
	match what:
		"hush": FoeFx.add(world, id, BossHush.new(d[0], d[1]), home)
		"shhh": _show_hush()
		"jam": _show_jam(d[0])
		"word": _show_word(d[0], d[1], d[2])
		"ladder": FoeFx.add(world, id, BossLadder.new(d[2], d[3], d[4]), d[0], d[1])
		"page": FoeFx.add(world, id, BossPage.new(d[1], arena - 0.8), home, d[0])
		"crumble":
			_show_tired(d[0])
			visual._loop = ""
			visual.loop("Unarmed_Idle")
			Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 3.4, data.get("tired", "LOST MY PLACE!"), Color("ffe08a"), 120)
			Fx.dust(world, global_position, grit, 24, 0.7)
			Sound.play(rubble, global_position)
		"rebuild":
			_show_awake()
			visual.once("Cheer", 1.2)
			visual.squash(-0.9)
		"phase":
			_show_awake()
			super(what, d)
		_: super(what, d)

## He has lost his place and looks for it with his nose in the drawers.
func _show_tired(seconds: float) -> void:
	_tilt(0.5, 0.5, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
	_parts.open(true)
	FoeLook.dizzy(self, seconds, 5.2)

func _show_awake() -> void:
	_tilt(0.0, 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)
	_parts.open(false)

func _tilt(angle: float, seconds: float, how: Tween.TransitionType, ease: Tween.EaseType) -> void:
	if _tip:
		_tip.kill()
	_tip = create_tween()
	_tip.tween_property(visual, "rotation:x", angle, seconds).set_trans(how).set_ease(ease)

func _show_hush() -> void:
	Fx.ring(world, global_position, arena, BossPaper.PAPER)
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 3.6, HUSH, BossPaper.PAPER, 150)
	Sound.play("map_close", global_position)
	visual.squash(-1.2)

func _show_jam(player_id: int) -> void:
	if world.players.has(player_id):
		Fx.pop_text(world, world.bent(world.players[player_id].global_position) + Vector3.UP * 0.6, "Gadgets hushed!", Color("a9bdf0"), 70)

## Everybody reads it in their own language.
func _show_word(which: int, spots: Array, wait: float) -> void:
	var word := tr(WORDS[which])
	for i in spots.size():
		FoeFx.add(world, id, BossLetter.new(word[i % word.length()], i, wait + i * SPELL), spots[i], GameCamera.YAW)

## So that was who sat inside: a bookworm, and it was not even done.
func _send_driver_home() -> void:
	var worm := Node3D.new()
	add_child(worm)
	HauntedKit.put(worm, LibraryKeeperLook.worm(), DesertKit.clay(0.03))
	_run_home(worm, "But I was only on page nine!", 6, 0.55)

## Hops out, says something, and leaves by the side of the picture.
func _run_home(who: Node3D, words: String, hops: int, high: float) -> void:
	var front := BossBits.toward(GameCamera.YAW)
	var side := front.cross(Vector3.UP)
	who.rotation.y = GameCamera.YAW
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 1.2, tr(words), Color.WHITE, 88)
	var tw := who.create_tween()
	tw.tween_property(who, "position:y", 1.7, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(who, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.5)
	tw.tween_property(who, "rotation:y", GameCamera.YAW + PI * 0.35, 0.12)
	for i in hops:
		var from := front * minf(i, 1.0) - side * 1.1 * i
		var to := front - side * 1.1 * (i + 1)
		tw.tween_method(func(t: float):
			who.position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * high
			who.scale = Vector3(1, 1.0 + 0.2 * sin(t * TAU), 1), 0.0, 1.0, 1.3 / hops)
	tw.tween_property(who, "scale", Vector3.ONE * 0.03, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

# --- Host: moves -----------------------------------------------------------------------------

func _drop_plan() -> void:
	if not _plan.is_empty() and state == State.STAGGER and hp > 0.0:
		_tell("rebuild")
	super()

## Back to the middle of the hall, whoever stands there.
func _go_home(seconds: float) -> Array:
	return [[0.001, func():
			_tell("ghost", [true])
			_motion = (home - global_position) * Vector3(1, 0, 1) / seconds],
		[seconds, func():
			_motion = Vector3.ZERO
			global_position = home + Vector3.UP * 0.05
			_tell("ghost", [false])]]

## One finger up, and the whole hall is hushed: it hurts a little, and gadgets forget how to work for a
## while. Big books stand up around him first; behind one of those nobody hears it.
func _do_hush() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var steps := _go_home(0.7)
	var turn := randf() * TAU
	for i in 1 + phase:
		steps.append([0.75 + i * (HUSH_WAIT + 0.8), _hush.bind(turn + i * PI / BossHush.SCREENS)])
	steps.append([steps[-1][0] + HUSH_WAIT + 0.9, _finish_move.bind(0.6)])
	_start_plan(steps)

func _hush(turn: float) -> void:
	_show_state(State.WINDUP)
	_tell("hush", [turn, HUSH_WAIT])
	_tell("strike", ["Spellcast_Raise", HUSH_WAIT, 0.4, 0.6])
	_cry("foe_windup")
	_also(HUSH_WAIT, func():
		_show_state(State.ATTACK)
		_tell("shhh")
		for t in world.host_targets():
			if not BossHush.hides(home, turn, t.pos):
				_hush_up(t.id))

## Whoever rolls or sits in a bubble hears nothing, either.
func _hush_up(player_id: int) -> void:
	var s: Dictionary = world.sheets[player_id]
	var had: float = s.hp
	world.host_hurt_player(player_id, damage * 0.65, home, 5.0, "magic")
	if s.hp >= had or s.down:
		return
	for i in s.ready_at.size():
		s.ready_at[i] = maxf(s.ready_at[i], world.now()) + QUIET_FOR * 0.93
	Net.world_event.rpc("gadget_wound", [player_id, -1, -QUIET_FOR])
	_tell("jam", [player_id])

## Whole words come down, letter by letter from left to right, right across where somebody stands.
func _do_word() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 2.2])
	_cry("boss_roar")
	var steps := []
	var each: float = SPELL_WAIT + WORDS[phase].length() * SPELL + 0.2      # one word at a time
	for i in 2 + int(phase > 0):
		steps.append([0.2 + i * each, _drop_word.bind(randf_range(-0.4, 0.4))])
	steps.append([steps[-1][0] + 3.9, _finish_move.bind(0.6)])
	_start_plan(steps)

## The finale: two words at a time that cross where somebody stands, one read from left to right and one from top to bottom.
func _do_crossword() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 2.2])
	_cry("boss_roar")
	var steps := []
	for i in 4:
		steps.append([0.2 + i * 3.0, func():
			_drop_word(0.0)
			_drop_word(-PI / 2.0, true)])
	steps.append([steps[-1][0] + 3.9, _finish_move.bind(0.6)])
	_start_plan(steps)

## `same`: across the one before it, on the same player.
func _drop_word(lean: float, same := false) -> void:
	if not same:
		_target = {}
		_choose_target()
	_show_state(State.WINDUP)
	var many: int = WORDS[phase].length()
	var right := Vector3.UP.cross(BossBits.toward(GameCamera.YAW)).rotated(Vector3.UP, lean)
	var yaw := BossBits.yaw_of(right)
	var at := home if _target.is_empty() else _clamped(_target.pos, 1.2)
	# A line through that spot, moved along until the letter nearest to it lands right on it.
	var side := BossBits.toward(yaw + PI / 2.0)
	var line := BossBits.chord(home, arena - 1.5, yaw, side.dot(at - home))
	var each: float = clampf(line[1] / many, LETTER * 1.8, LETTER * 2.2)
	var along: float = (at - line[0]).dot(right)
	var first := clampi(roundi(along / each - many / 2.0), 0, maxi(floori(line[1] / each) - many + 1, 0)) * each
	first += fposmod(along - first, each) if along - first < many * each else 0.0
	var spots := []
	for i in many:
		var on := first + i * each
		if on > line[1] + 0.8:
			break
		var spot: Vector3 = line[0] + right * on
		spots.append(spot)
		_mark("circle", spot, 0.0, LETTER, 0.0, SPELL_WAIT + i * SPELL)
		_also(SPELL_WAIT + i * SPELL, func():
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [spot, LETTER, "land"])
			world.host_hurt_area(spot, LETTER, damage * 0.8, 7.0))
	_tell("word", [phase, spots, SPELL_WAIT])

## A ladder off the tallest shelf falls across the hall. Between two rungs there is room for a toy.
func _do_ladder() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 2.0])
	_cry("boss_roar")
	var steps := []
	var turn := randf() * TAU
	for i in 2 + phase:
		steps.append([0.2 + i * 2.0, _drop_ladder.bind(turn + i * PI / 2.0 + randf_range(-0.25, 0.25))])
	steps.append([steps[-1][0] + 2.5, _finish_move.bind(0.6)])
	_start_plan(steps)

func _drop_ladder(yaw: float) -> void:
	if BossBits.toward(yaw).dot(BossBits.toward(GameCamera.YAW)) < 0.0:
		yaw += PI       # stands on the far side, or it would hide the whole hall
	_target = {}
	_choose_target()
	_show_state(State.WINDUP)
	var side := BossBits.toward(yaw + PI / 2.0)
	var at := home if _target.is_empty() else _clamped(_target.pos, 1.0)
	var off := clampf(side.dot(at - home), -5.0, 5.0)
	var reach := arena - 0.4
	var half := sqrt(reach * reach - pow(absf(off) + BROAD * 0.5, 2.0))
	var start := home + side * off - BossBits.toward(yaw) * half
	var first := fposmod((at - start).dot(BossBits.toward(yaw)) - 1.0, APART) + 1.0
	var lanes := LibraryKeeper.ladder_lanes(start, yaw, half * 2.0, first)
	for lane in lanes:
		_mark("lane", lane[0], lane[1], lane[2], lane[3], 1.5)
	_tell("ladder", [start, yaw, half * 2.0, first, 1.5])
	_also(1.5, func():
		_show_state(State.ATTACK)
		Net.world_event.rpc("boom", [start + BossBits.toward(yaw) * half, 3.0, "land"])
		_hurt_strips(lanes, damage * 0.8, 6.0))

## Two rails and the rungs between them: [start, yaw, length, width] each.
static func ladder_lanes(start: Vector3, yaw: float, length: float, first: float) -> Array:
	var dir := BossBits.toward(yaw)
	var side := BossBits.toward(yaw + PI / 2.0)
	var out := []
	for way: float in [-1.0, 1.0]:
		out.append([start + side * way * (BROAD - RAIL) * 0.5, yaw, length, RAIL])
	var on := first
	while on < length - 0.5:
		out.append([start + dir * on - side * (BROAD * 0.5 - RAIL), yaw + PI / 2.0, BROAD - RAIL * 2.0, RUNG])
		on += APART
	return out

## Like _hurt_lanes, for lanes that bring their own width.
func _hurt_strips(lanes: Array, amount: float, push: float) -> void:
	for t in world.host_targets():
		for lane in lanes:
			var dir := BossBits.toward(lane[1])
			var at: Vector3 = (t.pos - lane[0]) * Vector3(1, 0, 1)
			var along := at.dot(dir)
			if along > -0.1 and along < lane[2] + 0.1 and absf(at.cross(dir).y) < lane[3] * 0.5 + 0.1:
				world.host_hurt_player(t.id, amount, t.pos - dir, push)
				break

## Jumps into the book that is the floor, and turns the page: half of the hall is under it, then the
## other half. Cross the fold in the middle. He comes out where the pages meet.
func _do_pages() -> void:
	var steps := [[0.001, func():
		_dive()
		_motion = (home - global_position) * Vector3(1, 0, 1) / 0.7]]
	steps.append([0.7, func():
		_motion = Vector3.ZERO
		global_position = home + Vector3.UP * 0.05])
	var yaw := randf() * TAU if _target.is_empty() else roundf((BossBits.yaw_of((_target.pos - home) * Vector3(1, 0, 1)) + randf_range(-0.7, 0.7)) * 8.0 / TAU) * TAU / 8.0
	var at := 0.8
	for i in 2 + phase:
		var wait := 2.4 if i == 0 else 1.7 - 0.1 * phase
		steps.append([at, _turn_page.bind(yaw + PI * (i % 2), wait)])
		at += wait + 0.35
	steps.append([at, func():
		_spot = home
		_mark("circle", home, 0.0, RISE, 0.0, 1.2)
		_tell("rise", [1.2])])
	steps.append([at + 1.2, _burst_out])
	steps.append([at + 2.6, _finish_move.bind(0.6)])
	_start_plan(steps)

func _turn_page(yaw: float, wait: float) -> void:
	_mark("fan", home, yaw, arena - 0.3, 180.0, wait)
	_tell("page", [yaw, wait])
	_cry("foe_windup")
	_also(wait, func():
		Net.world_event.rpc("boom", [home + BossBits.toward(yaw) * 6.0, 4.0, "land"])
		for t in world.host_targets():
			var to: Vector3 = (t.pos - home) * Vector3(1, 0, 1)
			if to.dot(BossBits.toward(yaw)) > 0.05 and to.length() < arena:
				world.host_hurt_player(t.id, damage * 0.85, home, 7.0))

## Overdue books come back by themselves. One after the other: several new toys in a single frame make
## the game stutter.
func _do_returns() -> void:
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
			world.spawn_enemy("l_return", spot)])
	steps.append([1.9, _finish_move.bind(0.4)])
	_start_plan(steps)
