extends FrozenFoe
## Maestro Tusk, a walrus who conducts from the top of his own music box. Every blow falls on the
## beat: slices of floor in three-four time, organ pipes, waltzing notes, a slide across the ice.
## At the end of each piece his box runs down and he dozes off: the big chance to hit him.

const BATON_REACH := 7.0
const BATON_ARC := 118.0
const PIPE := 1.8
const SLIDE_WIDE := 3.0
const SLIDE_TIME := 0.42
const WEDGES := 4                ## per round; as many stay free in between
const WEDGE_REACH := 13.2
const LAND := 4.5
const NAP := 5.0
const PHASE_AT := [0.66, 0.33]
const MOVES := [
	["baton", "pipes", "slide", "notes", "baton", "snooze"],
	["stage", "baton", "notes", "chorus", "slide", "pipes", "snooze"],
	["slide", "stage", "pipes", "notes", "baton", "chorus", "stage", "snooze"],
	["spotlight", "baton", "pipes", "slide", "spotlight", "notes", "snooze"],
]
## Everything here is announced on the floor: whoever walks off the marks is never hit.
const FAIR := ["baton", "pipes", "slide", "stage"]

static var _volleys := 1000      ## apart from the numbers other bosses use

var home := Vector3.ZERO
var arena := 14.0            ## the floor it fights on; great bosses have more, see BossFinale
var marks: Array = PHASE_AT
var phase := 0
var finale := false          ## the fourth phase of a great boss
var _next := 0
var _safe := true                ## can't be hurt: entrance and phase changes
var _too_far := 0.0
var _shell: MeshInstance3D
var _lean := 0.0                 ## shown
var _glide := 0.0                ## shown: how fast he moves
var _last := Vector3.ZERO
var _depth := 0.0                ## shown: how far below the floor he still is
var _puff := 0.0
var _over := false
var _poses := 0

func _init() -> void:
	body_radius = 1.6
	_dead_for = 7.0

func setup(enemy_id: int, enemy_kind: String, spawn: Vector3) -> void:
	home = spawn * Vector3(1, 0, 1)
	BossFinale.prepare(self, enemy_kind)
	super(enemy_id, enemy_kind, spawn)
	_ghost = true                # still under the floor
	_start_plan([[0.05, func(): _mark("circle", home, 0.0, LAND, 0.0, 1.5)], [1.55, _arrive], [2.2, _greet], [3.7, _begin]])

func _build_visual() -> void:
	visual.setup(data.scene, [], Color(look.key))
	visual.scale = Vector3.ONE * float(look.size)
	parts = load(data.dress).new(visual)
	visual.rotation.y = GameCamera.YAW
	_shell = Fx.film(self, 3.7, 3.6, Color("bfeaff"), 1.6)
	world.camera.watch_boss(self, 5.6, 7.0)
	# He comes up through the floor like the figure in a music box when the lid opens.
	_depth = 6.5
	parts.strike("wide")
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(self, "_depth", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(visual, "rotation:y", GameCamera.YAW + TAU, 0.5)

# --- Everyone ----------------------------------------------------------------------------------

## The HUD shows his health, so no bar floats over his head.
func apply(pos: Vector3, yaw: float, new_state: int, new_hp: float) -> void:
	super(pos, yaw, new_state, new_hp)
	_bar.visible = false

func _show_state(new_state: int) -> void:
	super(new_state)
	visual.waddle = 0.0

## Paler than other enemies' flash: four friends hit it all the time.
func show_hit() -> void:
	visual.blink()
	visual.squash(0.12)

func _process(delta: float) -> void:
	super(delta)
	var here := global_position * Vector3(1, 0, 1)
	_glide = lerpf(_glide, minf(here.distance_to(_last) / maxf(delta, 0.001), 30.0), 1.0 - exp(-8.0 * delta))
	_last = here
	visual.position.y = -_depth
	parts.move(delta, FrozenBeat.time(world) / FrozenBeat.BEAT if not _over else 0.0, clampf(_glide * 0.03, 0.0, 0.42))
	if state == State.DEAD:
		return
	_puff -= delta
	if _glide > 9.0 and _puff <= 0.0:
		_puff = 0.03
		Fx.dust(world, global_position, FrozenKit.SNOW, 5, 0.5)

func on_show(what: String, d: Array) -> void:
	if what in ["rest", "nap", "pose", "phase"]:
		_poses += 1              # an older pose has nothing to say any more
	match what:
		"rest":
			parts.rest()
			parts.tempo = 1.0
		"pose":
			parts.strike(d[0])
			if d.size() > 1:     # and strikes down when the mark is full
				var mine := _poses
				await get_tree().create_timer(d[1]).timeout
				if mine == _poses and state != State.DEAD:
					parts.strike("")
					visual.squash(-0.8)
		"slice": Fx.slash(self, d[0], BATON_REACH * 1.12, BATON_ARC, d[1] % 2 == 1, 0.0, true)
		"pipes":
			FoeFx.add(world, id, FrozenRise.pipes(PIPE, d[1]), d[0])
			Sound.play("frost_pipe", d[0])
		"stage": FoeFx.add(world, id, FrozenRise.field(d[0], 360.0 / (WEDGES * 2), arena - 0.8), home)
		"notes":
			FoeFx.add(world, id, FrozenNotes.new(d[0], d[1], d[2], d[3], d[4]), global_position * Vector3(1, 0, 1))
			visual.squash(-0.4)
		"nap":
			parts.strike("limp")
			visual.squash(1.4)
			create_tween().tween_property(parts, "tempo", 0.0, 0.8)
			Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 0.6, "OUT OF TUNE!", Color("bfeaff"), 120)
			var aside := LevelPlan.toward(GameCamera.YAW + PI / 2.0) * 2.4 + Vector3.UP * 0.8      # beside his head
			for i in 4:
				await get_tree().create_timer(d[0] / 4.4).timeout
				if state != State.STAGGER:
					return
				Fx.pop_text(world, world.bent(global_position) + aside, "Zz" if i % 2 else "z", Color("f6fbff"), 90 + i * 8)
		"wake":
			parts.rest()
			parts.tempo = 1.0
			visual.squash(-1.0)
		"safe": _shell.visible = d[0]
		"phase": _show_phase(d[0])
		_: super(what, d)

func _show_phase(number: int) -> void:
	parts.strike("up")
	parts.tempo = 1.0 + number * 0.8
	parts.glow(0.3 + number * 0.6)
	visual.flash(Color("8fd8f8", 0.3), 0.45)
	Fx.star(world, world.bent(global_position) + Vector3.UP * 3.0, 11.0, Color("8fd8f8"))
	Fx.ring(world, global_position, 11.0, Color("bfeaff"))
	world.camera.shake(0.4)
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 4.0, data.get("shouts", ["HRMPH!", "FORTISSIMO!!", "ENCORE!!!"])[number - 1], Color("ffd98a"), 150)
	BossFinale.show(world, self, number)

## His concert is over. The box coughs up its last notes and stops, he takes a bow, and nods off
## face down on it.
func _show_death() -> void:
	_over = true
	_poses += 1
	world.camera.forget_boss()
	_shell.visible = false
	Sound.play("boss_die", global_position)
	parts.strike("up")
	for i in 4:
		parts.tempo = 5.0 - i * 1.6
		visual.squash(0.9)
		visual.rotation.z = [0.12, -0.14, 0.1, 0.0][i]
		_loose_note()
		Fx.star(world, world.bent(global_position) + Vector3(randf_range(-1.5, 1.5), randf_range(2.0, 4.5), randf_range(-1.5, 1.5)), 3.0 + i, Color("ffd98a"))
		world.camera.shake(0.1 + i * 0.04)
		await get_tree().create_timer(0.36).timeout
	parts.tempo = 0.0
	var ground := global_position * Vector3(1, 0, 1)
	BossLook.fling(parts.baton, world, ground + Vector3(3.2, 0.3, 2.4), 8.0, 0.9, Vector3(0.1, 2.2, 1.4))
	parts.strike("bow")
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 3.0, "BRAVO!", Color("ffd98a"), 150)
	await get_tree().create_timer(1.5).timeout
	Fx.ring(world, global_position, 12.0, Color("f6fbff"))
	Fx.dust(world, global_position, FrozenKit.SNOW, 40, 1.1)
	world.camera.shake(0.45)
	Sound.play("boss_slam", global_position)
	visual.squash(2.0)
	BossLook.fling(visual.key, world, ground + Vector3(4.5, 0.8, -1.5), 5.0, 1.4)
	create_tween().tween_property(parts.upper, "position", Vector3(0, FrozenMaestroLook.SEAT - 0.12, 0.3), 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for i in 12:
		_loose_note()

## Brass notes set free, on their way up.
func _loose_note() -> void:
	var mat := FoeFx.ink_ball(Color.WHITE, 0.05)
	mat.set_shader_parameter("vertex_tint", true)
	var node := HauntedKit.put(world, HauntedKit.once("frozen_note", FrozenNotes.note), mat, global_position + Vector3(randf_range(-1.8, 1.8), randf_range(1.0, 3.5), randf_range(-1.8, 1.8)), false)
	node.rotation.y = GameCamera.YAW
	node.scale = Vector3.ONE * randf_range(0.8, 1.3)
	var way := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 7.0)
	var time := randf_range(1.5, 2.4)
	var tw := node.create_tween().set_parallel()
	tw.tween_property(node, "position", node.position + way + Vector3.UP * randf_range(6.0, 11.0), time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "rotation:z", randf_range(-0.8, 0.8), time)
	tw.tween_property(node, "scale", Vector3.ONE * 0.05, 0.4).set_delay(time - 0.4)
	tw.chain().tween_callback(node.queue_free)

# --- Host: life ------------------------------------------------------------------------------

func host_damage(amount: float, _push: Vector3) -> bool:
	if _safe:
		return false
	hp -= amount
	if BossFinale.is_due(self):
		_next_phase()
	elif hp <= 0.0:
		for other: Enemy in world.enemies.values():
			if other != self and not other.is_dead() and other.global_position.distance_to(home) < arena + 3.0:
				other._host_die()           # his chorus leaves with him
		_host_die()
		return true
	return false

func _set_safe(on: bool) -> void:
	_safe = on
	_tell("safe", [on])

func _arrive() -> void:
	_tell("ghost", [false])
	Net.world_event.rpc("boom", [global_position, LAND, "boss_slam"])
	world.host_hurt_area(home, LAND, damage * 0.6, 12.0)

func _greet() -> void:
	_cry("boss_roar")
	_tell("rest")

func _begin() -> void:
	_set_safe(false)
	_tell("rest")
	_rest = 0.4

func _next_phase() -> void:
	_drop_plan()
	BossFinale.climb(self)
	_next = 0
	_too_far = 0.0
	_set_safe(true)
	_tell("phase", [BossFinale.step(self)])
	_cry("boss_phase")
	for t in world.host_targets():
		var away: Vector3 = (t.pos - global_position) * Vector3(1, 0, 1)
		if away.length() < 8.0:
			Net.world_event.rpc("push", [t.id, away.normalized() * 13.0])
	_start_plan([[BossFinale.PAUSE if finale else 2.4, _begin]])

# --- Host: choosing moves --------------------------------------------------------------------

## Keeps him on the arena floor.
func _host_think(delta: float) -> Vector3:
	var motion := super(delta)
	var next := (global_position + motion * delta - home) * Vector3(1, 0, 1)
	return motion if next.length() < arena - 1.8 or next.dot(motion) < 0.0 else Vector3.ZERO

func _host_move(delta: float) -> Vector3:
	if _safe:
		_begin()                 # somebody tied him up before he was ready
	var to := _to_target()
	_face(to, delta, 4.0)
	if _rest <= 0.0:
		var moves: Array = data.get("moves", MOVES)[BossFinale.step(self)]
		var move: String = moves[_next % moves.size()]
		# He glides up to you for his baton, but not forever.
		if move == "baton" and to.length() > 4.5 and _too_far < 2.5:
			_too_far += delta
			return _walk(to, data.speed * (1.3 + 0.2 * phase), delta)
		_too_far = 0.0
		_next += 1
		call("_do_" + move)
		return Vector3.ZERO
	return _walk(to, data.speed, delta) if to.length() > 4.8 else _stay()

## A different player for every move, so nobody has him all the time.
func _choose_target() -> void:
	var all: Array = world.host_targets()
	for t in all:
		if not _target.is_empty() and t.id == _target.id:
			_target = t
			return
	_target = {} if all.is_empty() else all.pick_random()

func _choose_another() -> void:
	_target = {}
	_choose_target()

func _finish_move(rest: float) -> void:
	_choose_another()
	_show_state(State.IDLE)
	_tell("rest")
	_rest = rest * (1.0 - 0.15 * phase)

func _clamped(pos: Vector3, margin: float) -> Vector3:
	return home + ((pos - home) * Vector3(1, 0, 1)).limit_length(arena - margin)

# --- Host: moves -----------------------------------------------------------------------------

## One, two, three: his baton cuts the floor around him into three slices, one per beat. The slice
## that has just been cut is the safe one. In the last phase he takes it again, backwards.
func _do_baton() -> void:
	var yaw := visual.rotation.y
	if not _target.is_empty():
		yaw = atan2(_to_target().x, _to_target().z)
	var first := _on_beat(1.05 - 0.05 * phase)
	var turn := TAU / 3.0 * _side
	_side = -_side
	var steps := []
	_show_state(State.WINDUP)
	_tell("pose", ["up", first])
	_cry("foe_windup")
	for i in 3:
		_cut_slice(steps, yaw + turn * i, first + i * FrozenBeat.BEAT, i)
	if phase == 2:
		var again := first + 5.0 * FrozenBeat.BEAT
		steps.append([first + 2.0 * FrozenBeat.BEAT + 0.05, func():
			_tell("pose", ["up", again - first - 2.0 * FrozenBeat.BEAT - 0.05])
			for i in 3:
				_mark("fan", global_position, yaw - turn * i, BATON_REACH, BATON_ARC, again + i * FrozenBeat.BEAT - _clock)])
		for i in 3:
			_cut_slice(steps, yaw - turn * i, again + i * FrozenBeat.BEAT, i, false)
	steps.append([steps[-1][0] + 1.4, _finish_move.bind(0.6)])
	_start_plan(steps)

func _cut_slice(steps: Array, yaw: float, at: float, number: int, mark_now := true) -> void:
	if mark_now:
		_mark("fan", global_position, yaw, BATON_REACH, BATON_ARC, at)
	steps.append([at, func():
		_show_state(State.ATTACK)
		visual.rotation.y = yaw
		_tell("slice", [yaw, number])
		_hurt_wedge(global_position, yaw, BATON_REACH, BATON_ARC, damage, 9.0)])

## An organ rises through the floor, a few pipes on every beat, always where somebody has just been.
func _do_pipes() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["wide"])
	_cry("boss_roar")
	var first := _on_beat(0.5)
	var steps := []
	for i in 5 + 2 * phase:
		steps.append([first + i * FrozenBeat.BEAT, _call_pipes.bind(i)])
	steps.append([steps[-1][0] + 2.0 * FrozenBeat.BEAT + 0.8, _finish_move.bind(0.6)])
	_start_plan(steps)

func _call_pipes(number: int) -> void:
	_show_state(State.ATTACK)
	var spots := []
	for t in world.host_targets():
		spots.append(_clamped(t.pos, PIPE))
	spots.shuffle()
	spots = spots.slice(0, 3)
	if phase > 0 and number % 2 == 1 and not spots.is_empty():
		# Now and then one more beside somebody, so that running in a straight line isn't always right.
		spots.append(_clamped(spots[0] + LevelPlan.toward(number * 2.4 + 0.7) * PIPE * 2.6, PIPE))
	var time := 2.0 * FrozenBeat.BEAT
	for spot: Vector3 in spots:
		_mark("circle", spot, 0.0, PIPE, 0.0, time)
		_tell("pipes", [spot, time])
	_plan.push_front([_clock + time, func():
		for spot: Vector3 in spots:
			world.host_hurt_area(spot, PIPE, damage * 0.8, 6.0)])
	_plan.sort_custom(func(a, b): return a[0] < b[0])

## Rings of notes that hop outward on the beat and hang still in between.
func _do_notes() -> void:
	_show_state(State.WINDUP)
	var first := _on_beat(1.0)
	_tell("pose", ["up", first])
	_mark("circle", global_position, 0.0, 2.8, 0.0, first)
	_cry("boss_roar")
	var steps := [[first, func():
		_show_state(State.ATTACK)
		world.host_hurt_area(global_position, 2.8, damage * 0.5, 9.0)]]
	for i in 4 + phase:
		steps.append([first + i * 2.0 * FrozenBeat.BEAT, _release.bind(i)])
	steps.append([steps[-1][0] + 1.6, _finish_move.bind(0.6)])
	_start_plan(steps)

func _release(i: int) -> void:
	var many := 9 + phase
	var angles := PackedFloat32Array()
	for k in many:
		angles.append((k + 0.5 * (i % 2)) * TAU / many)
	_volleys += 1
	_tell("notes", [_volleys, angles, 4.6, FrozenBeat.BEAT * 4.5, damage * 0.5])

## Lies down on his box and shoots across the ice from rim to rim, once every other beat or so. Each
## run is marked while the one before it ends.
func _do_slide() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["wide"])
	_cry("foe_windup")
	_start_plan([])
	_aim_slide(0, 2 + phase, _on_beat(1.1))

func _aim_slide(number: int, many: int, at: float) -> void:
	_choose_another()
	var from := global_position * Vector3(1, 0, 1)
	var to: Vector3 = (home if _target.is_empty() else _target.pos) - from
	if to.length() < 2.0:
		to = home - from
	var dir := (to * Vector3(1, 0, 1)).normalized() if to.length() > 0.1 else Vector3.BACK
	var length := _way_to_edge(from, dir)
	if length < 4.0:             # his back is to the rim: go for the middle
		dir = (home - from).normalized()
		length = _way_to_edge(from, dir)
	var yaw := atan2(dir.x, dir.z)
	visual.rotation.y = yaw
	_mark("lane", from, yaw, length + 1.2, SLIDE_WIDE, at - _clock)
	_plan.append([at, func():
		_show_state(State.ATTACK)
		_tell("ghost", [true])
		_motion = dir * length / SLIDE_TIME
		_hurt_lane(from, yaw, length + 1.2, SLIDE_WIDE, damage, 9.0)])
	_plan.append([at + SLIDE_TIME, func():
		_motion = Vector3.ZERO
		global_position = from + dir * length + Vector3.UP * 0.05
		_tell("ghost", [false])
		_show_state(State.WINDUP)
		if number + 1 < many:
			_aim_slide(number + 1, many, _clock + _on_beat(1.1 - 0.05 * phase))
		else:
			_show_state(State.STAGGER)
			_tell("dizzy", [1.8])
			_plan.append([_clock + 2.0, _finish_move.bind(0.4)])])

func _way_to_edge(from: Vector3, dir: Vector3) -> float:
	var at := (from - home) * Vector3(1, 0, 1)
	var along := at.dot(dir)
	var edge := arena - 2.4
	return maxf(-along + sqrt(maxf(along * along - at.length_squared() + edge * edge, 0.0)), 0.5)

## The whole stage plays along: every other wedge of the floor lights up, and on the first beat of the
## bar ice shoots out of it. Then the others.
func _do_stage() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["up"])
	_cry("boss_roar")
	var every := 3.0 if phase < 2 else 2.0      # beats between two rounds
	var first := _on_beat(1.6)
	var turn := randf() * TAU
	var steps := []
	for i in 2 + phase:
		var yaws := range(WEDGES).map(func(k): return turn + (k + 0.5 * (i % 2)) * TAU / WEDGES)
		var at := first + i * every * FrozenBeat.BEAT
		var shown := 0.001 if i == 0 else at - every * FrozenBeat.BEAT + 0.02
		steps.append([shown, func():
			for yaw: float in yaws:
				_mark("fan", home, yaw, arena - 0.8, 180.0 / WEDGES, at - shown)])
		steps.append([at, func():
			_show_state(State.ATTACK)
			_tell("stage", [yaws])
			for yaw: float in yaws:
				_hurt_wedge(home, yaw, arena - 0.8, 180.0 / WEDGES, damage * 0.8, 3.0)])
	steps.append([steps[-1][0] + 1.0, _finish_move.bind(0.6)])
	_start_plan(steps)

## The finale. Two spotlights are the only places on the stage without ice, and they walk on by one wedge with every bar,
## always the same way around. Walk with yours.
func _do_spotlight() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["up"])
	_cry("boss_roar")
	var first := _on_beat(1.7)
	var turn := randf() * TAU
	var way := 1 if randf() < 0.5 else -1
	var many := WEDGES * 2
	var steps := []
	for i in 7:
		var yaws := range(many).filter(func(k): return posmod(k - i * way, WEDGES) != 0).map(func(k): return turn + k * TAU / many)
		var at := first + i * FrozenBeat.BAR
		var shown := 0.001 if i == 0 else at - FrozenBeat.BAR + 0.02
		steps.append([shown, func():
			for yaw: float in yaws:
				_mark("fan", home, yaw, arena - 0.8, 360.0 / many, at - shown)])
		steps.append([at, func():
			_show_state(State.ATTACK)
			_tell("stage", [yaws])
			for yaw: float in yaws:
				_hurt_wedge(home, yaw, arena - 0.8, 360.0 / many, damage * 0.8, 3.0)])
	steps.append([steps[-1][0] + 1.0, _finish_move.bind(0.6)])
	_start_plan(steps)

## Calls a few penguins of the chorus on stage.
func _do_chorus() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["wide", 1.2])
	_cry("boss_roar")
	var helpers: int = world.living_enemies() - 1
	var steps := []
	# One after the other: several new toys in a single frame make the game stutter.
	for i in clampi(2 + world.party().x - helpers, 0, 6):
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5 + randf()) * 8.0
		_mark("circle", spot, 0.0, 1.0, 0.0, 0.9)
		steps.append([0.9 + i * 0.06, func(): world.spawn_enemy("i_penguin", spot, {"hp": 0.7})])
	steps.append([1.8, _finish_move.bind(0.4)])
	_start_plan(steps)

## The spring of his box has run down. He dozes until it winds itself up again.
func _do_snooze() -> void:
	_show_state(State.STAGGER)
	_tell("nap", [NAP])
	_cry("boss_phase")
	_start_plan([
		[NAP, func():
			_show_state(State.WINDUP)
			_mark("circle", global_position, 0.0, 4.8, 0.0, 1.3)
			_cry("foe_windup")],
		[NAP + 1.2, _tell.bind("wake")],
		[NAP + 1.3, func():
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1), 4.8, "land"])
			world.host_hurt_area(global_position, 4.8, damage * 0.8, 12.0)],
		[NAP + 2.3, _finish_move.bind(0.4)],
	])
