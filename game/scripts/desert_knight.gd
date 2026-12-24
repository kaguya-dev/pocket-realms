extends Enemy
## Sir Sandalot, a sandcastle that thinks it is a knight. He slaps with his spade, throws sand,
## swims under the floor and sends waves of sand along the lanes; later he turns out little towers
## and plays with a magnifying glass. Each phase is a fixed list of moves. At its end he has dried
## out and falls into a heap: the big chance to hit him.

const ARENA := 14.0
const LONG := 9.5
const WIDE := 3.2
const CLOD := 2.0
const RISE := 4.0
const LANE := 3.0
const PHASE_AT := [0.66, 0.33]
const BURIED := 5.4              ## metres down where nothing of him shows
const SLUMPED := 2.25            ## only his helmet looks out of the heap
const MOVES := [
	["spade", "clods", "burrow", "storm", "spade", "crumble"],
	["burrow", "towers", "spade", "glare", "clods", "storm", "crumble"],
	["storm", "glare", "burrow", "towers", "spade", "clods", "storm", "crumble"],
]
## Everything here is announced on the floor: whoever walks off the marks is never hit.
const FAIR := ["spade", "clods", "burrow", "storm"]

var home := Vector3.ZERO
var grit := DesertKit.SAND       ## what flies up around him
var rubble := "sand_fall"       ## how it sounds when he goes down
var phase := 0
var _next := 0
var _safe := true                ## can't be hurt: entrance and phase changes
var _too_far := 0.0
var _spot := Vector3.ZERO        ## where he will come up
var _parts: DesertKnightLook
var _bubble: MeshInstance3D
var _heap: MeshInstance3D
var _deep := BURIED              ## shown: how far he has sunk into the sand
var _deep_tween: Tween
var _shown_phase := 0
var _seen_through := false
var _age := 0.0

func _init() -> void:
	body_radius = 1.4
	_dead_for = 7.5

func setup(enemy_id: int, enemy_kind: String, spawn: Vector3) -> void:
	home = spawn * Vector3(1, 0, 1)
	super(enemy_id, enemy_kind, spawn)
	_ghost = true                # still under the sand
	_start_plan([[0.05, func(): _mark("circle", home, 0.0, 4.5, 0.0, 1.5)], [1.55, _arrive], [2.2, _greet], [3.7, _begin]])

func _build_visual() -> void:
	visual.setup(data.scene, [], Color(look.key))
	visual.scale = Vector3.ONE * float(look.size)
	_parts = load(data.dress).new(visual)
	visual.rotation.y = GameCamera.YAW
	visual.position.y = -BURIED
	visual.loop("Idle_Combat")
	_heap = HauntedKit.put(self, DesertKit.mound(), DesertKit.clay(0.05))
	_bubble = HauntedKit.put(self, HauntedKit.once("d_knight_bubble", func(): return HauntedKit.new().ball(3.6, Color.WHITE).mesh()), Toy.flat(Color("ffe6a8", 0.2)), Vector3.UP * 2.4, false)
	_bubble.visible = false
	world.camera.watch_boss(self, 5.6, 6.6)
	_sink_to(0.0, 0.35, 1.25, Tween.TRANS_BACK, Tween.EASE_OUT)

# --- Everyone --------------------------------------------------------------------------------

## The HUD shows his health, so no bar floats over his head.
func apply(pos: Vector3, yaw: float, new_state: int, new_hp: float) -> void:
	super(pos, yaw, new_state, new_hp)
	_bar.visible = false
	# Someone who joins in the middle of the fight missed the earlier phases.
	while not Net.is_host() and _shown_phase < 2 and hp <= max_hp * PHASE_AT[_shown_phase] + 0.5:
		_shown_phase += 1
		_parts.set_phase(_shown_phase)

func _show_state(new_state: int) -> void:
	super(new_state)
	visual.waddle = 0.3 if state == State.WALK else 0.0

## Paler than other enemies' flash: four friends hit it all the time.
func show_hit() -> void:
	visual.flash(Color(1, 1, 1, 0.4), 0.12)
	visual.squash(0.12)

func _sink_to(depth: float, seconds: float, wait := 0.0, how := Tween.TRANS_QUAD, ease := Tween.EASE_IN) -> void:
	if _deep_tween:
		_deep_tween.kill()
	_deep_tween = create_tween()
	_deep_tween.tween_interval(maxf(wait, 0.001))
	_deep_tween.tween_property(self, "_deep", depth, seconds).set_trans(how).set_ease(ease)

func _process(delta: float) -> void:
	super(delta)
	_age += delta
	visual.position.y = -_deep
	# The heap grows as he goes down, and it is all that shows of him while he swims.
	var big := smoothstep(0.2, 2.0, _deep)
	_heap.visible = big > 0.01
	_heap.scale = Vector3(2.5, 2.4 + sin(_age * 17.0) * 0.14, 2.5) * maxf(big, 0.01)
	_heap.rotation.y = _age * 0.7 if _deep > SLUMPED + 0.3 else _heap.rotation.y
	if state != State.DEAD:
		_look_through()

## While he blocks the view of your own toy, he turns see-through around it.
func _look_through() -> void:
	var me: Player = world.local_player()
	var hides := false
	if me:
		var to := (me.global_position - global_position) * Vector3(1, 0, 1)
		var away := Vector3(-sin(GameCamera.YAW), 0, -cos(GameCamera.YAW))
		hides = to.dot(away) > -1.5 and to.dot(away) < 11.0 and absf(to.cross(away).y) < 4.5
	if hides != _seen_through:
		_seen_through = hides
		_parts.set_ghost(hides)

func on_show(what: String, d: Array) -> void:
	match what:
		"dive":
			visual.squash(1.2)
			Fx.dust(world, global_position, grit, 16, 0.7)
			_sink_to(BURIED, 0.4)
		"rise":
			_sink_to(0.0, 0.3, maxf(d[0] - 0.12, 0.0), Tween.TRANS_BACK, Tween.EASE_OUT)
			await get_tree().create_timer(d[0]).timeout
			if state != State.DEAD:
				visual.squash(-1.0)
				Fx.dust(world, global_position, grit, 26, 0.9)
		"slap":
			for lane in d:
				_throw_up_sand(lane[0], lane[1])
		"clod": DesertKit.wrap(world, d[0], DesertTowerLook.ball(), 1.25)
		"surge": FoeFx.add(world, id, DesertSurge.new(d[2], LANE), d[0], d[1])
		"glare": FoeFx.add(world, id, DesertGlare.new(d[1], d[2], d[3], d[4], d[5]), d[0])
		"crumble":
			_sink_to(SLUMPED, 0.6, 0.0, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
			visual.squash(1.5)
			visual._loop = ""
			visual.loop("Unarmed_Idle")
			Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 3.0, data.get("tired", "DRIED OUT!"), Color("ffe08a"), 120)
			Fx.dust(world, global_position, grit, 30, 0.8)
			Sound.play(rubble, global_position)
			FoeLook.dizzy(self, d[0], 3.4)
		"rebuild":
			_sink_to(0.0, 0.35, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
			visual.once("Cheer", 1.2)
			visual.squash(-0.9)
			Fx.dust(world, global_position, grit, 24, 0.8)
		"safe": _bubble.visible = d[0]
		"phase": _show_phase(d[0])
		_: super(what, d)

## A row of sand spouts where the spade came down.
func _throw_up_sand(yaw: float, seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	if state == State.DEAD:
		return
	var way := Vector3(sin(yaw), 0, cos(yaw))
	for i in 4:
		Fx.dust(world, global_position + way * (2.0 + i * 2.2), grit, 8, 0.55)

func _show_phase(number: int) -> void:
	_sink_to(0.0, 0.3, 0.0, Tween.TRANS_BACK, Tween.EASE_OUT)
	if _shown_phase < number:
		var lost: MeshInstance3D = _parts.towers[number - 1]
		BossLook.fling(lost, world, global_position * Vector3(1, 0, 1) + Vector3(4.0 - 8.0 * (number - 1), 0.3, 2.5), 7.0, 1.0, Vector3(1.4, 3.0, 0.4), 1.5)
	_shown_phase = number
	_parts.set_phase(number)
	visual.once("Taunt_Longer", 2.0)
	visual.flash(Color("fff0d2"), 1.0)
	Fx.star(world, world.bent(global_position) + Vector3.UP * 3.0, 11.0, DesertKit.SUN)
	Fx.ring(world, global_position, 11.0, DesertKit.SUN)
	world.camera.shake(0.4)
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 4.5, data.get("shouts", ["EN GARDE!", "FOR THE CASTLE!"])[number - 1], Color("ffd98a"), 150)

## He falls apart piece by piece. Then somebody very small climbs out of the heap and gives up.
func _show_death() -> void:
	world.camera.forget_boss()
	_bubble.visible = false
	_parts.set_ghost(false)
	Sound.play("boss_die", global_position)
	visual._busy = false
	visual.once("Hit_B", 1.5, true)
	for i in 4:
		Fx.dust(world, global_position + Vector3.UP * (3.0 - i * 0.6), grit, 14, 0.7)
		Fx.star(world, world.bent(global_position) + Vector3(randf_range(-1.5, 1.5), randf_range(2.0, 4.5), randf_range(-1.5, 1.5)), 3.0 + i, DesertKit.SUN)
		visual.flash(Color("fff0d2"), 0.3)
		visual.squash(0.9)
		visual.rotation.z = [0.12, -0.16, 0.1, 0.0][i]
		_sink_to(0.35 * (i + 1), 0.2)
		world.camera.shake(0.1 + i * 0.04)
		await get_tree().create_timer(0.36).timeout
	var ground := global_position * Vector3(1, 0, 1)
	BossLook.fling(_parts.helmet, world, ground + Vector3(3.2, 0.2, 2.6), 7.5, 1.1, Vector3(PI, 2.0, 0.3))
	BossLook.fling(_parts.spade, world, ground + Vector3(-3.4, 0.4, 2.4), 8.0, 1.0, Vector3(PI / 2, 1.0, 0))
	BossLook.fling(visual.key, world, ground + Vector3(4.2, 0.8, -1.8), 11.0, 1.7)
	_sink_to(BURIED, 0.7)
	Fx.star(world, world.bent(global_position) + Vector3.UP * 2.5, 13.0, DesertKit.SUN)
	Fx.ring(world, global_position, 12.0, Color("fff0d2"))
	Fx.dust(world, global_position, grit, 40, 1.1)
	Sound.play(rubble, global_position)
	world.camera.shake(0.45)
	await get_tree().create_timer(1.3).timeout
	_send_driver_home()

## So that was who sat inside: one little crab, waving a white flag.
func _send_driver_home() -> void:
	var crab := DesertCrabLook.driver()
	add_child(crab)
	var front := Vector3(sin(GameCamera.YAW), 0, cos(GameCamera.YAW))
	var side := front.cross(Vector3.UP)
	crab.rotation.y = GameCamera.YAW
	crab.position = Vector3(0, 0.2, 0)
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 1.0, "I give up!", Color.WHITE, 92)
	var arm: Node3D = crab.get_node("Arm")
	var wave := crab.create_tween().set_loops(10)
	wave.tween_property(arm, "rotation:z", -0.45, 0.16).set_trans(Tween.TRANS_SINE)
	wave.tween_property(arm, "rotation:z", 0.45, 0.16).set_trans(Tween.TRANS_SINE)
	var tw := crab.create_tween()
	tw.tween_property(crab, "position:y", 2.4, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(crab, "position:y", 1.05, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.3)
	tw.tween_property(crab, "position", front * 2.6, 0.35)
	tw.tween_property(crab, "position", front * 2.6 + side * 5.0, 1.1)
	tw.tween_property(crab, "position:y", -1.6, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

# --- Host: life ------------------------------------------------------------------------------

func host_damage(amount: float, _push: Vector3) -> bool:
	if _safe:
		return false
	hp -= amount
	if phase < 2 and hp <= max_hp * PHASE_AT[phase]:
		hp = max_hp * PHASE_AT[phase]       # one big hit can't skip a phase
		_next_phase()
	elif hp <= 0.0:
		for other: Enemy in world.enemies.values():
			if other != self and not other.is_dead() and other.global_position.distance_to(home) < ARENA + 3.0:
				other._host_die()           # his towers fall with him
		_host_die()
		return true
	return false

func _set_safe(on: bool) -> void:
	_safe = on
	_tell("safe", [on])

func _arrive() -> void:
	_tell("ghost", [false])
	Net.world_event.rpc("boom", [global_position, 4.5, "boss_slam"])
	world.host_hurt_area(home, 4.5, damage * 0.6, 12.0)

func _greet() -> void:
	_cry("boss_roar")
	_tell("act", ["Cheer", 1.4])

func _begin() -> void:
	_set_safe(false)
	_rest = 0.4

func _next_phase() -> void:
	_drop_plan()
	phase += 1
	_next = 0
	_too_far = 0.0
	_set_safe(true)
	_tell("phase", [phase])
	_cry("boss_phase")
	for t in world.host_targets():
		var away: Vector3 = (t.pos - global_position) * Vector3(1, 0, 1)
		if away.length() < 8.0:
			Net.world_event.rpc("push", [t.id, away.normalized() * 13.0])
	_start_plan([[2.4, _begin]])

# --- Host: choosing moves --------------------------------------------------------------------

## Keeps him on the arena floor. Tied up or asleep, he comes out of the sand first.
func _host_think(delta: float) -> Vector3:
	var motion := super(delta)
	var next := (global_position + motion * delta - home) * Vector3(1, 0, 1)
	return motion if next.length() < ARENA - 1.7 or next.dot(motion) < 0.0 else Vector3.ZERO

func _drop_plan() -> void:
	if not _plan.is_empty() and _deep > 0.5 and hp > 0.0:
		_tell("rise", [0.0])
	super()

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 4.0)
	if _rest <= 0.0:
		var moves: Array = data.get("moves", MOVES)[phase]
		var move: String = moves[_next % moves.size()]
		# He slides up to you for the spade, but not forever.
		if move == "spade" and to.length() > 6.5 and _too_far < 2.0:
			_too_far += delta
			return _walk(to, data.speed * (1.2 + 0.2 * phase), delta)
		_too_far = 0.0
		_next += 1
		call("_do_" + move)
		return Vector3.ZERO
	return _walk(to, data.speed, delta) if to.length() > 4.5 else _stay()

## A different player for every move, so nobody has him all the time.
func _choose_target() -> void:
	var all: Array = world.host_targets()
	for t in all:
		if not _target.is_empty() and t.id == _target.id:
			_target = t
			return
	_target = {} if all.is_empty() else all.pick_random()

func _finish_move(rest: float) -> void:
	_target = {}
	_choose_target()
	_show_state(State.IDLE)
	_rest = rest * (0.95 - 0.15 * phase)

func _clamped(pos: Vector3, margin: float) -> Vector3:
	return home + ((pos - home) * Vector3(1, 0, 1)).limit_length(ARENA - margin)

func _look_at_target() -> float:
	if not _target.is_empty():
		var to := _to_target()
		visual.rotation.y = atan2(to.x, to.z)
	return visual.rotation.y

# --- Host: moves -----------------------------------------------------------------------------

## Slaps the ground with the flat of his spade, again and again, each time where you are now.
## The last slap of the later phases splits into three.
func _do_spade() -> void:
	var each := 1.15 - 0.08 * phase
	var slaps := 3 if phase == 2 else 2
	var steps := []
	for i in slaps:
		steps.append([i * (each + 0.45) + 0.001, _raise_spade.bind(each, phase > 0 and i == slaps - 1)])
	steps.append([slaps * (each + 0.45) + 1.0, _finish_move.bind(0.6)])
	_start_plan(steps)

func _raise_spade(seconds: float, split: bool) -> void:
	_choose_target()
	var yaw := _look_at_target()
	_show_state(State.WINDUP)
	_tell("strike", ["2H_Melee_Attack_Chop", seconds, 0.38, 0.49])
	_cry("foe_windup")
	var lanes := []
	for turn: float in _slaps(split):
		_mark("lane", global_position, yaw + turn, LONG, WIDE, seconds)
		lanes.append([yaw + turn, seconds])
	_tell("slap", lanes)
	_also(seconds, func():
		_show_state(State.ATTACK)
		Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1) + Vector3(sin(yaw), 0, cos(yaw)) * 4.0, 2.4, "land"])
		_hurt_lanes(lanes.map(func(lane): return [global_position, lane[0], LONG]), WIDE, damage, 10.0))

## Which ways one blow goes, beside straight at you.
func _slaps(split: bool) -> Array: return [-0.7, 0.0, 0.7] if split else [0.0]

## Adds a step to the plan that is running.
func _also(later: float, what: Callable) -> void:
	_plan.append([_clock + later, what])
	_plan.sort_custom(func(a, b): return a[0] < b[0])

## Lanes may overlap, but nobody is hurt twice.
func _hurt_lanes(lanes: Array, wide: float, amount: float, push: float, type := "phys") -> void:
	for t in world.host_targets():
		for lane in lanes:
			var dir := Vector3(sin(lane[1]), 0, cos(lane[1]))
			var at: Vector3 = (t.pos - lane[0]) * Vector3(1, 0, 1)
			var along := at.dot(dir)
			if along > -0.2 and along < lane[2] + 0.2 and absf(at.cross(dir).y) < wide * 0.5 + 0.1:
				world.host_hurt_player(t.id, amount, t.pos - dir, push, type)
				break

## Digs out sand and throws it at you by the spadeful. Shadows show where the lumps come down.
func _do_clods() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var rounds := 3 + phase
	var steps := []
	for i in rounds:
		steps.append([0.1 + i * 1.05, _tell.bind("strike", ["Throw", 0.5, 0.42, 0.55])])
		steps.append([0.6 + i * 1.05, _throw_clods])
	steps.append([0.6 + rounds * 1.05 + 1.3, _finish_move.bind(0.6)])
	_start_plan(steps)

func _throw_clods() -> void:
	_show_state(State.ATTACK)
	_look_at_target()
	var spots := []
	for t in world.host_targets().slice(0, 3):
		_add_clod(spots, _clamped(t.pos, 1.0))
	for i in 12:
		if spots.size() < 4 + phase:
			_add_clod(spots, home + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * (ARENA - 2.0))
	_lob(spots)

func _lob(spots: Array) -> void:
	for spot: Vector3 in spots:
		var to := (spot - global_position) * Vector3(1, 0, 1)
		_mark("circle", spot, 0.0, CLOD, 0.0, 1.25)
		world.spawn_shot({"from": global_position + Vector3.UP * 3.2, "dir": to.normalized(), "speed": to.length() / 1.25, "life": 1.25, "radius": 0.0,
			"lob": 5.5, "splash": CLOD, "damage": damage * 0.75, "team": "foe", "look": "acorn", "push": 7.0})
		_tell("clod", [world._next_shot - 1])

## Always with room to stand between two of them.
func _add_clod(spots: Array, spot: Vector3) -> void:
	if spots.all(func(other): return other.distance_to(spot) > CLOD * 2.0 + 1.3):
		spots.append(spot)

## Sinks into the floor, swims to you as a heap and bursts out on a circle.
func _do_burrow() -> void:
	var steps := []
	for i in 2 + int(phase == 2):
		steps.append([i * 2.4 + 0.001, _dive])
		steps.append([i * 2.4 + 0.5, _aim_rise])
		steps.append([i * 2.4 + 1.7, _burst_out])
	steps.append([steps[-1][0] + 1.6, _finish_move.bind(0.6)])
	_start_plan(steps)

func _dive() -> void:
	_show_state(State.WINDUP)
	_tell("ghost", [true])
	_tell("dive")
	_cry("foe_windup")

func _aim_rise() -> void:
	_choose_target()
	_spot = _clamped(global_position if _target.is_empty() else _target.pos, 3.0)
	_look_at_target()
	_mark("circle", _spot, 0.0, RISE, 0.0, 1.2)
	_tell("rise", [1.2])
	_motion = (_spot - global_position) * Vector3(1, 0, 1) / 1.2

func _burst_out() -> void:
	_motion = Vector3.ZERO
	global_position = _spot + Vector3.UP * 0.05     # exactly on the mark, whatever was in the way
	_show_state(State.ATTACK)
	_tell("ghost", [false])
	Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1), RISE, "boss_slam"])
	world.host_hurt_area(global_position, RISE, damage * 1.1, 12.0)
	if phase > 0:
		Net.world_event.rpc("foe_wave", [id, global_position * Vector3(1, 0, 1), 12.0, 7.5, damage * 0.5])

## The sand rolls across the whole arena, along two lanes out of three. The third is safe, and it is
## always the next one or the one after.
func _do_storm() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 2.2])
	_cry("boss_roar")
	var rounds := 2 + phase
	var steps := []
	var start := randf() * PI
	for i in rounds:
		steps.append([0.3 + i * 1.9, _raise_storm.bind(start + i * PI * 0.5 + randf_range(-0.2, 0.2))])
	steps.append([0.3 + rounds * 1.9 + 0.5, _finish_move.bind(0.6)])
	_start_plan(steps)

func _raise_storm(yaw: float) -> void:
	_target = {}
	_choose_target()
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(dir.z, 0, -dir.x)
	var middle := 0.0 if _target.is_empty() else side.dot(_clamped(_target.pos, 2.0) - home)
	var gap := 1 if randf() < 0.5 else 2
	var lanes := []
	for i in range(-9, 10):
		var off := middle + i * LANE
		if posmod(i, 3) == gap or absf(off) > ARENA - 1.6:
			continue
		var half := sqrt(ARENA * ARENA - off * off)
		lanes.append([home + side * off - dir * half, yaw, half * 2.0])
		_mark("lane", lanes[-1][0], yaw, half * 2.0, LANE, 1.45)
	_also(1.45, func():
		_show_state(State.ATTACK)
		for lane in lanes:
			_tell("surge", lane)
		_hurt_lanes(lanes, LANE, damage * 0.8, 6.0))

## Holds up his magnifying glass: a hot spot follows a player around. Keep walking.
func _do_glare() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 1.6])
	_cry("boss_roar")
	var warn := 1.3
	var last := 4.2 + 0.4 * phase
	var all: Array = world.host_targets()
	all.shuffle()
	for t in all.slice(0, 2):
		var spot := _clamped(t.pos, 1.0)
		_mark("circle", spot, 0.0, DesertGlare.RADIUS, 0.0, warn)
		_tell("glare", [spot, t.id, 3.2 + 0.3 * phase, warn, last, damage * 0.45])
	var steps := [[warn + last * 0.45, _raise_spade.bind(1.2, false)], [warn + last + 0.4, _finish_move.bind(0.5)]]
	_start_plan(steps)

## Turns his bucket over a few times. Every tower throws sand until somebody kicks it down.
func _do_towers() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Taunt", 1.2])
	_cry("boss_roar")
	var helpers: int = world.living_enemies() - 1
	var start := randf() * TAU
	var steps := []
	# One after the other: several new toys in a single frame make the game stutter.
	for i in clampi(2 + phase / 2 + world.sheets.size() / 2 - helpers, 0, 5):
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, start + i * TAU / 5 * 2.0) * 9.0
		_mark("circle", spot, 0.0, 1.3, 0.0, 1.0)
		steps.append([1.0 + i * 0.08, func():
			world.host_hurt_area(spot, 1.3, damage * 0.4, 7.0)
			world.spawn_enemy("d_tower", spot)])
	steps.append([1.9, _finish_move.bind(0.4)])
	_start_plan(steps)

## The sun has dried him out. He lies there until he has found enough damp sand to stand up.
func _do_crumble() -> void:
	_show_state(State.STAGGER)
	_tell("crumble", [5.0])
	_cry("boss_phase")
	_start_plan([
		[5.0, func():
			_show_state(State.WINDUP)
			_mark("circle", global_position, 0.0, 4.6, 0.0, 1.3)
			_cry("foe_windup")],
		[6.2, _tell.bind("rebuild")],
		[6.3, func():
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1), 4.6, "land"])
			world.host_hurt_area(global_position, 4.6, damage * 0.8, 12.0)],
		[7.3, _finish_move.bind(0.4)],
	])
