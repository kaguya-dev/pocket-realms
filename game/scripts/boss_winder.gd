extends Enemy
## The Grand Winder, a giant tin king. He fights inside a round arena around the spot where
## he was spawned. Each phase is a fixed list of moves, so players can learn it. At the end
## of the list his key has run down and he stands still: the big chance to hit him.

const SLAM := 3.7
const SLAM_AHEAD := 4.0
const HOP := 4.2
const CHARGE_WIDTH := 4.0
const CHARGE_SPEED := 15.0
const CHARGE_PAST := CHARGE_WIDTH * 0.5 + 0.4      ## he hits that far beyond the spot where he stops, so the mark shows it
const SPIN := "2H_Melee_Attack_Spinning"
const PHASE_AT := [0.66, 0.33]
const MOVES := [
	["slam", "rows", "charge", "marbles", "slam", "run_down"],
	["summon", "slam", "spiral", "charge", "hop", "marbles", "run_down"],
	["hop", "rings", "charge", "marbles", "slam", "spiral", "summon", "run_down"],
	["hours", "charge", "slam", "rings", "hours", "hop", "run_down"],
]

static var _volleys := 0

var home := Vector3.ZERO
var arena := 14.0            ## the floor it fights on; great bosses have more, see BossFinale
var marks: Array = PHASE_AT
var phase := 0
var finale := false          ## the fourth phase of a great boss
var _next := 0
var _safe := true           ## can't be hurt: entrance and phase changes
var _hurt := {}             ## players already hit by this charge
var _charges := 0
var _spinning := false
var _parts: BossLook
var _bubble: MeshInstance3D
var _key_wind := 1.0        ## shown: 1 = fully wound
var _rush_pose := SPIN      ## how he looks while he charges

func _init() -> void:
	body_radius = 1.5
	_dead_for = 6.5

func setup(enemy_id: int, enemy_kind: String, spawn: Vector3) -> void:
	home = spawn * Vector3(1, 0, 1)
	BossFinale.prepare(self, enemy_kind)
	super(enemy_id, enemy_kind, spawn)
	_ghost = true               # still up in the sky
	_start_plan([[0.05, func(): _mark("circle", home, 0.0, 5.0, 0.0, 1.3)], [1.35, _arrive], [2.0, _roar], [3.6, _begin]])

func _build_visual() -> void:
	visual.setup(data.scene, [], Color(look.key))
	visual.scale = Vector3.ONE * float(look.size)
	FoeLook.dress(visual, look)
	_parts = Toy.kept(data.dress).new(visual)
	visual.rotation.y = GameCamera.YAW
	visual.loop("2H_Melee_Idle")
	_bubble = Fx.film(self, 3.9, 3.9, Color("ffd98a"), 1.6)
	_drop_in()

## The HUD shows his health, so no bar floats over his head.
func apply(pos: Vector3, yaw: float, new_state: int, new_hp: float) -> void:
	super(pos, yaw, new_state, new_hp)
	_bar.visible = false

func _show_state(new_state: int) -> void:
	super(new_state)
	if state != State.DEAD and state != State.WALK:
		visual.loop(_rush_pose if _spinning else "2H_Melee_Idle")
	visual.waddle *= 0.6

## Paler than other enemies' flash: four friends hit it all the time.
func show_hit() -> void:
	visual.blink()
	visual.squash(0.12)

# --- Everyone: his big moments -------------------------------------------------------

## Falls out of the sky onto the middle of the arena.
func _drop_in() -> void:
	world.camera.watch_boss(self, 5.6, 6.0)
	visual.position.y = 26.0
	visual.once("Jump_Idle", 1.3, true)
	var tw := create_tween()
	tw.tween_interval(0.85)
	tw.tween_property(visual, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		visual.loop("2H_Melee_Idle")
		visual.once("Jump_Land", 0.6)
		visual.squash(2.2))

func on_show(what: String, d: Array) -> void:
	match what:
		"spin":
			_spinning = d[0]
			_show_state(state)
			if d[0]:
				visual._busy = false
				visual.loop(_rush_pose)
				visual._play_loop(2.0)
		"hop":
			visual.once("Jump_Full_Long", d[0] * 1.2)
			visual.squash(-1.5)
			var tw := create_tween()
			tw.tween_property(visual, "position:y", 7.0, d[0] * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(visual, "position:y", 0.0, d[0] * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(visual.squash.bind(1.6))
		"key":
			create_tween().tween_property(self, "_key_wind", d[0], d[1])
		"droop":
			visual._busy = false
			visual.loop("2H_Melee_Idle")
			visual._play_loop()
			visual.squash(1.0)
			_bow(0.5, 0.7)       # hangs forward like a doll
			Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 3.5, "WOUND DOWN!", Color("9fe8e0"), 120)
			Fx.dust(get_parent(), global_position, Color("cfc4d8"), 14, 0.6)
			FoeLook.dizzy(self, d[0], 4.6)
		"rewind":
			visual._busy = false
			visual.loop("2H_Melee_Idle")
			visual.once("Cheer", 1.2)
			_bow(0.0, 0.4)
			visual.squash(0.8)
		"safe":
			_bubble.visible = d[0]
		"phase":
			_bow(0.0, 0.3)
			_parts.glow_gems(0.9 * d[0])
			visual.key_speed = 1.0
			visual._busy = false
			visual.once("Taunt_Longer", 2.0)
			visual.flash(Color("ffd23f", 0.3), 0.45)
			visual.squash(1.8)
			Fx.star(world, world.bent(global_position) + Vector3.UP * 3.0, 11.0, Color("ffc53d"))
			Fx.ring(world, global_position, 11.0, Color("ffc53d"))
			world.camera.shake(0.45)
			Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 4.5, ["TICK!", "TOCK!!", "DING DONG!!!"][d[0] - 1], Color("ffc53d"), 170)
			for i in 5 * d[0]:
				_loose_gear(3.0)
			BossFinale.show(world, self, d[0])
		_: super(what, d)

func _bow(angle: float, seconds: float) -> void:
	create_tween().tween_property(visual, "rotation:x", angle, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	super(delta)
	if state == State.DEAD:
		return
	visual.key_speed = _key_wind * (1.6 + phase * 0.8)

func _loose_gear(from_height: float) -> void:
	var gear := BossLook.gear([Color("ffc53d"), Color("5fd0e8"), Color("ff7eb0")].pick_random())
	add_child(gear)
	gear.position.y = from_height
	gear.scale = Vector3.ONE * randf_range(0.9, 1.7)
	var side := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 7.5)
	BossLook.fling(gear, world, global_position * Vector3(1, 0, 1) + side + Vector3.UP * 0.2, randf_range(5.0, 9.0), randf_range(0.8, 1.3), Vector3(TAU * 1.5, 3, 0.4), 2.0)

## He sputters, bursts, and his key shoots into the sky.
func _show_death() -> void:
	world.camera.forget_boss()
	_bubble.visible = false
	visual.waddle = 0.0
	Sound.play("boss_die", global_position)
	visual._busy = false
	visual.once("Hit_B", 1.5, true)
	visual.key_speed = 14.0
	for i in 4:
		Fx.star(world, world.bent(global_position) + Vector3(randf_range(-1.5, 1.5), randf_range(1.5, 5.0), randf_range(-1.5, 1.5)), 3.0 + i, Color("ff7a45"))
		visual.flash(Color("fff0d2", 0.45), 0.25)
		visual.squash(0.9)
		_loose_gear(4.0)
		world.camera.shake(0.12 + i * 0.05)
		await get_tree().create_timer(0.36).timeout
	var ground := global_position * Vector3(1, 0, 1)
	visual.once("Death_C_Skeletons", 1.1, true)
	Fx.star(world, world.bent(global_position) + Vector3.UP * 3.0, 14.0, Color("ffc53d"))
	Fx.ring(world, global_position, 12.0, Color("fff0d2"))
	Fx.dust(world, global_position, Color("fff0d2"), 40, 1.1)
	world.camera.shake(0.6)
	Sound.play("boss_slam", global_position)
	for i in 12:
		_loose_gear(3.5)
	BossLook.fling(_parts.crown, world, ground + Vector3(2.6, 0.45, 3.4), 9.0, 1.3, Vector3(TAU + 0.25, 4, 0.2))
	BossLook.fling(_parts.mallet, world, ground + Vector3(-3.6, 0.6, 1.0), 6.0, 1.0)
	BossLook.fling(_parts.key, world, ground + Vector3(4.5, 0.8, -1.5), 15.0, 2.2)

# --- Host: life ----------------------------------------------------------------------

func host_damage(amount: float, _push: Vector3) -> bool:
	if _safe:
		return false
	hp -= amount
	if BossFinale.is_due(self):
		_next_phase()
	elif hp <= 0.0:
		for other: Enemy in world.enemies.values():
			if other != self and not other.is_dead() and other.global_position.distance_to(home) < arena + 3.0:
				other._host_die()           # his helpers run on his key too
		_host_die()
		return true
	return false

func _set_safe(on: bool) -> void:
	_safe = on
	_tell("safe", [on])

func _arrive() -> void:
	_tell("ghost", [false])
	Net.world_event.rpc("boom", [global_position, 5.0, "boss_slam"])
	world.host_hurt_area(home, 5.0, damage * 0.6, 12.0)

func _roar() -> void:
	_cry("boss_roar")
	_tell("act", ["Taunt_Longer", 1.5])

func _begin() -> void:
	_set_safe(false)
	_rest = 0.4

func _next_phase() -> void:
	_drop_plan()
	BossFinale.climb(self)
	_next = 0
	_set_safe(true)
	_tell("key", [1.0, 0.3])
	_tell("phase", [BossFinale.step(self)])
	_cry("boss_phase")
	_shove_away(8.0)
	_start_plan([[BossFinale.PAUSE if finale else 2.4, _begin]])

func _shove_away(reach: float) -> void:
	for t in world.host_targets():
		var away: Vector3 = (t.pos - global_position) * Vector3(1, 0, 1)
		if away.length() < reach:
			Net.world_event.rpc("push", [t.id, away.normalized() * 13.0])

func _drop_plan() -> void:
	if _spinning:
		_tell("spin", [false])
	super()

# --- Host: choosing moves ------------------------------------------------------------

func _host_think(delta: float) -> Vector3:
	return _inside(super(delta), delta)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 5.0)
	if _rest <= 0.0:
		var moves: Array = data.get("moves", MOVES)[BossFinale.step(self)]
		var move: String = moves[_next % moves.size()]
		# He walks up to you for a slam, but not forever.
		if move == "slam" and to.length() > SLAM_AHEAD + 2.0 and _rest_over < 2.5:
			_rest_over += delta
			return _walk(to, data.speed * (1.2 + 0.2 * phase), delta)
		_rest_over = 0.0
		_next += 1
		call("_do_" + move)
		return Vector3.ZERO
	if to.length() > SLAM_AHEAD:
		return _walk(to, data.speed, delta)
	return _stay()

var _rest_over := 0.0

func _choose_target() -> void:
	# A different player for every move, so nobody has him all the time.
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
	_rest = rest * (1.0 - 0.15 * phase)

## Keeps him on the arena floor.
func _inside(motion: Vector3, delta: float) -> Vector3:
	var next := (global_position + motion * delta - home) * Vector3(1, 0, 1)
	return motion if next.length() < arena - 1.7 or next.dot(motion) < 0.0 else Vector3.ZERO

func _clamped(pos: Vector3, margin: float) -> Vector3:
	return home + ((pos - home) * Vector3(1, 0, 1)).limit_length(arena - margin)

func _look_at_target() -> float:
	var to := _to_target()
	visual.rotation.y = atan2(to.x, to.z)
	return visual.rotation.y

# --- Host: moves ---------------------------------------------------------------------

## The mallet comes down on a circle and sends a shockwave across the floor.
func _do_slam() -> void:
	var yaw := _look_at_target()
	var spot := global_position + Vector3(sin(yaw), 0, cos(yaw)) * SLAM_AHEAD
	var windup := 1.15 - 0.1 * phase
	_show_state(State.WINDUP)
	_mark("circle", spot, 0.0, SLAM, 0.0, windup)
	_tell("strike", ["2H_Melee_Attack_Chop", windup, 0.38, 0.49])
	_cry("foe_windup")
	var steps := [[windup, func():
		_show_state(State.ATTACK)
		_blow(spot, SLAM, 1.2)]]
	for i in phase:
		steps.append([windup + 0.75 * (i + 1), _wave.bind(spot)])
	steps.append([windup + 1.3 + 0.6 * phase, _finish_move.bind(0.8)])
	_start_plan(steps)

func _blow(spot: Vector3, radius: float, strength: float) -> void:
	Net.world_event.rpc("boom", [spot * Vector3(1, 0, 1), radius, "boss_slam"])
	world.host_hurt_area(spot, radius, damage * strength, 12.0)
	_wave(spot)

func _wave(spot: Vector3) -> void:
	Net.world_event.rpc("foe_wave", [id, spot * Vector3(1, 0, 1), 13.0, 8.5, damage * 0.6])

## Jumps onto you, once or three times. The circle shows where he lands.
func _do_hop() -> void:
	var air := 1.1
	var steps := []
	for i in (3 if phase == 2 else 2):
		steps.append([i * 1.75 + 0.01, _hop.bind(air)])
		steps.append([i * 1.75 + air, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])
			_blow(global_position, HOP, 1.1)])
	steps.append([steps[-1][0] + 1.4, _finish_move.bind(0.8)])
	_start_plan(steps)

func _hop(air: float) -> void:
	_choose_target()
	if _target.is_empty():
		return
	_look_at_target()
	var spot := _clamped(_target.pos, 3.0)
	_show_state(State.ATTACK)
	_mark("circle", spot, 0.0, HOP, 0.0, air)
	_tell("ghost", [true])
	_tell("hop", [air])
	_cry("foe_windup")
	_motion = (spot - global_position) * Vector3(1, 0, 1) / air

## Spins straight across the arena, bumps into its edge and sees stars.
func _do_charge() -> void:
	_charges = 1 if phase < 2 else 2
	_aim_charge(1.15)

func _aim_charge(windup: float) -> void:
	_choose_target()
	var yaw := _look_at_target() if not _target.is_empty() else visual.rotation.y
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var length := _way_to_edge(dir)
	_hurt = {}
	_charges -= 1
	_show_state(State.WINDUP)
	_mark("lane", global_position, yaw, length + CHARGE_PAST, CHARGE_WIDTH, windup)
	_tell("strike", ["2H_Melee_Attack_Spin", windup + 0.2, 0.25, 0.3])
	_cry("foe_windup")
	var end := windup + length / CHARGE_SPEED
	_start_plan([
		[windup, func():
			_tell("ghost", [true])
			_tell("spin", [true])
			_show_state(State.ATTACK)
			_motion = dir * CHARGE_SPEED],
		[end, _bump],
	])

func _way_to_edge(dir: Vector3) -> float:
	var from := (global_position - home) * Vector3(1, 0, 1)
	var along := from.dot(dir)
	var edge := arena - 2.0
	return maxf(-along + sqrt(maxf(along * along - from.length_squared() + edge * edge, 0.0)), 1.0)

func _bump() -> void:
	_motion = Vector3.ZERO
	_tell("spin", [false])
	_tell("ghost", [false])
	Net.world_event.rpc("boom", [global_position, 3.0, "boss_slam"])
	if _charges > 0:
		_aim_charge(0.95)
		return
	_show_state(State.STAGGER)
	_tell("dizzy", [3.4])
	_start_plan([[3.4, _finish_move.bind(0.5)]])

func _physics_process(delta: float) -> void:
	super(delta)
	if not Net.is_host() or not _spinning or state == State.DEAD:
		return
	for t in world.host_targets():
		if not _hurt.has(t.id) and ((t.pos - global_position) * Vector3(1, 0, 1)).length() < CHARGE_WIDTH * 0.5 + 0.15:
			_hurt[t.id] = true
			world.host_hurt_player(t.id, damage * 1.2, global_position, 14.0)

## Fans of bolts; every second fan fills the gaps of the one before.
func _do_rows() -> void:
	var steps := _cast_steps()
	for i in 4:
		steps.append([1.0 + i * 0.7, func():
			_choose_target()
			var angles := PackedFloat32Array()
			var middle := _look_at_target() if not _target.is_empty() else visual.rotation.y
			for k in 7:
				angles.append(middle + (k - 3.0 + 0.5 * (i % 2)) * 0.27)
			_volley(angles, 6.0)])
	steps.append([4.0, _finish_move.bind(0.6)])
	_start_plan(steps)

## Arms of bolts that slowly turn. Walk along with them.
func _do_spiral() -> void:
	var steps := _cast_steps()
	var turn := 0.17 if randf() < 0.5 else -0.17
	var arms := 4 + phase
	for i in 16:
		steps.append([1.0 + i * 0.27, func():
			var angles := PackedFloat32Array()
			for k in arms:
				angles.append(k * TAU / arms + i * turn)
			_volley(angles, 5.0)])
	steps.append([5.8, _finish_move.bind(0.6)])
	_start_plan(steps)

## Closed rings with one wide gap that wanders.
func _do_rings() -> void:
	var steps := _cast_steps()
	var start := _look_at_target()
	for i in 4:
		steps.append([1.0 + i * 1.0, func():
			var gap := start + [0.0, 0.7, -0.1, -0.8][i] as float
			var angles := PackedFloat32Array()
			for k in 26:
				if absf(angle_difference(gap, start + k * TAU / 26)) > 0.42:
					angles.append(start + k * TAU / 26)
			_volley(angles, 5.0)])
	steps.append([5.4, _finish_move.bind(0.6)])
	_start_plan(steps)

func _cast_steps() -> Array:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 1.6])
	_mark("circle", global_position, 0.0, 2.6, 0.0, 1.0)
	_cry("foe_windup")
	return [[1.0, _blow_near]]

## The circle around his feet while he gathers his bolts is real, too.
func _blow_near() -> void:
	_show_state(State.ATTACK)
	world.host_hurt_area(global_position, 2.6, damage * 0.5, 9.0)

func _volley(angles: PackedFloat32Array, speed: float) -> void:
	_volleys += 1
	Net.world_event.rpc("foe_volley", [id, _volleys, global_position * Vector3(1, 0, 1), angles, speed, 17.0 / speed, damage * 0.5])
	_cry("foe_shoot")

## Marbles rain on marked circles: some on players, the rest anywhere.
func _do_marbles() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 2.6])
	_cry("boss_roar")
	var steps := []
	for i in 3 + phase:
		steps.append([0.4 + i * 0.95, _rain])
	steps.append([steps[-1][0] + 1.5, _finish_move.bind(0.5)])
	_start_plan(steps)

func _rain() -> void:
	var spots := []
	for t in world.host_targets():
		spots.append(_clamped(t.pos, 1.0))
	for i in 5 + phase:
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * (arena - 1.5)
		# Never so close together that there is nowhere to stand.
		if spots.all(func(s): return s.distance_to(spot) > 4.0):
			spots.append(spot)
	for i in spots.size():
		Net.world_event.rpc("foe_marble", [id, spots[i], 1.8, 1.2, damage * 0.8, i * 0.06])

## The finale. The floor is the dial of a clock and he strikes the hours: giant marbles come down on the outer ones,
## then on the inner ones. Step in, step out.
func _do_hours() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 2.6])
	_cry("boss_roar")
	var turn := randf() * TAU
	var steps := []
	for i in 6:
		steps.append([0.4 + i * 1.8, _strike_hours.bind(turn, i % 2 == 0)])
	steps.append([steps[-1][0] + 2.3, _finish_move.bind(0.5)])
	_start_plan(steps)

func _strike_hours(turn: float, outer: bool) -> void:
	_show_state(State.ATTACK)
	var many := 8 if outer else 5
	var far := arena - 3.6 if outer else 5.4
	for i in many:
		Net.world_event.rpc("foe_marble", [id, home + LevelPlan.toward(turn + i * TAU / many) * far, 3.4 if outer else 3.2, 1.5, damage * 0.8, i * 0.03])

func _do_summon() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Taunt", 1.2])
	_cry("boss_roar")
	var helpers := 0
	for other: Enemy in world.enemies.values():
		helpers += int(other != self and not other.is_dead())
	var spots := []
	for i in clampi(2 + world.party().x - helpers, 0, 6):
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5 + randf()) * 8.0
		spots.append(spot)
		_mark("circle", spot, 0.0, 1.0, 0.0, 0.9)
	# One after the other: several new toys in a single frame make the game stutter.
	var steps := []
	for i in spots.size():
		steps.append([0.9 + i * 0.06, func(): world.spawn_enemy("minion", spots[i], {"hp": 0.7})])
	steps.append([1.8, _finish_move.bind(0.4)])
	_start_plan(steps)

## His spring is empty. He hangs there until he manages to wind himself up again.
func _do_run_down() -> void:
	_show_state(State.STAGGER)
	_tell("key", [0.0, 0.8])
	_tell("droop", [5.0])
	_cry("boss_phase")
	_start_plan([
		[5.0, func():
			_show_state(State.WINDUP)
			_tell("key", [6.0, 0.8])
			_tell("rewind")
			_mark("circle", global_position, 0.0, 5.0, 0.0, 1.3)
			_cry("foe_windup")],
		[6.3, func():
			_tell("key", [1.0, 0.6])
			_blow(global_position, 5.0, 0.8)],
		[7.3, _finish_move.bind(0.4)],
	])
