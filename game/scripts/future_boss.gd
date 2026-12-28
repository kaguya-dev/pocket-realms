extends FutureFoe
## Rebootron, a giant arcade machine. It fights inside a round arena around the spot where it
## was spawned, and plays a fixed list of games in every phase, so players can learn them. All of
## them are about the floor: laser lanes, falling blocks, lasers that turn like a clock. At the end
## of the list it overheats and has to reboot: the big chance to hit it.

const PHASE_AT := [0.66, 0.33]
const PUNCH := 2.7
const SCAN_WIDTH := 2.8
const MOVES := [
	["punch", "scan", "blocks", "punch", "sweep", "overheat"],
	["coins", "scan", "sweep", "punch", "blocks", "overheat"],
	["blocks", "sweep", "coins", "scan", "punch", "overheat"],
	["grid", "punch", "sweep", "blocks", "grid", "overheat"],
]

const CENTRED := ["sweep", "bass"]

var home := Vector3.ZERO
var arena := 14.0            ## the floor it fights on; great bosses have more, see BossFinale
var marks: Array = PHASE_AT
var phase := 0
var finale := false          ## the fourth phase of a great boss
var _next := 0
var _safe := true           ## can't be hurt: entrance and phase changes
var _bubble: MeshInstance3D
var _walked := 0.0
var _clockwise := false

func _init() -> void:
	body_radius = 1.5
	_dead_for = 6.0

func setup(enemy_id: int, enemy_kind: String, spawn: Vector3) -> void:
	home = spawn * Vector3(1, 0, 1)
	BossFinale.prepare(self, enemy_kind)
	super(enemy_id, enemy_kind, spawn)
	_ghost = true               # still up in the sky
	_start_plan([[0.05, func(): _mark("circle", home, 0.0, 5.0, 0.0, 1.3)], [1.35, _arrive], [2.0, _greet], [3.6, _begin]])

func _build_visual() -> void:
	super()
	visual.scale = Vector3.ONE
	visual.rotation.y = GameCamera.YAW
	_bubble = Fx.film(self, 3.9, 3.8, Color("8ff7ff"), 1.6)
	_drop_in()

## The HUD shows its health, so no bar floats over its head.
func apply(pos: Vector3, yaw: float, new_state: int, new_hp: float) -> void:
	super(pos, yaw, new_state, new_hp)
	_bar.visible = false
	# Someone who joins in the middle of the fight missed the earlier phases.
	while not Net.is_host() and BossFinale.step(self) < marks.size() and hp <= max_hp * marks[BossFinale.step(self)] + 0.5:
		BossFinale.climb(self)
		toy.set_phase(BossFinale.step(self))

## Paler than other enemies' flash: four friends hit it all the time.
func show_hit() -> void:
	visual.blink()
	visual.squash(0.1)

# --- Everyone: its big moments -------------------------------------------------------

## Falls out of the sky onto the middle of the arena.
func _drop_in() -> void:
	world.camera.watch_boss(self, 5.4, 6.0)
	visual.position.y = 26.0
	var tw := create_tween()
	tw.tween_interval(0.85)
	tw.tween_property(visual, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(visual.squash.bind(2.0))

func on_show(what: String, d: Array) -> void:
	match what:
		"punch": toy.punch(d[0], d[1], d[2], d[3])
		"sweep":
			toy.screen.show_face("aim")
			FoeFx.add(world, id, FutureSweep.new(home, arena - 0.4, d[1], d[2], d[3], d[4], d[5]), global_position * Vector3(1, 0, 1), d[0])
		"block": FoeFx.add(world, id, FutureBlock.new(d[0], d[3], d[4], d[5]), d[1], d[2])
		"overheat":
			toy.pose("hot", d[0])
			visual.squash(1.0)
			Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 4.0, "OVERHEATED!", Color("9fe8e0"), 120)
			FoeLook.dizzy(self, d[0], 6.0)
		"reboot":
			toy.pose("load", d[0])
			visual.squash(0.6)
		"safe": _bubble.visible = d[0]
		"phase":
			toy.pose("cool", 0.0)
			toy.set_phase(d[0])
			visual.flash(Color(toy.phases[d[0]], 0.3), 0.45)
			visual.squash(1.8)
			Fx.star(world, world.bent(global_position) + Vector3.UP * 3.0, 11.0, toy.phases[d[0]])
			Fx.ring(world, global_position, 11.0, toy.phases[d[0]])
			world.camera.shake(0.4)
			Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 4.5, ["LEVEL 2!", "FINAL LEVEL!", "BONUS LEVEL!!!"][d[0] - 1], Color("ffc53d"), 150)
			BossFinale.show(world, self, d[0])
		_: super(what, d)

func _process(delta: float) -> void:
	super(delta)
	if state == State.DEAD:
		return
	visual.key_speed = 0.0 if toy.hanging else 1.5 + phase * 0.8

## The screen goes dark, then its fists fly off and it slumps to one side.
func _show_death() -> void:
	super()
	world.camera.forget_boss()
	_bubble.visible = false
	Sound.play("boss_die", global_position)
	for i in 4:
		Fx.star(world, world.bent(global_position) + Vector3(randf_range(-1.5, 1.5), randf_range(1.5, 5.0), randf_range(-1.5, 1.5)), 3.0 + i, FutureToy.CYAN)
		visual.flash(Color("fff0d2", 0.45), 0.25)
		visual.squash(0.8)
		world.camera.shake(0.1 + i * 0.05)
		await get_tree().create_timer(0.36).timeout
	var ground := global_position * Vector3(1, 0, 1)
	var tw := toy.root.create_tween()
	tw.tween_property(toy.root, "rotation", Vector3(-0.22, 0, 0.3), 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy.root, "position:y", -0.35, 0.5)
	Fx.star(world, world.bent(global_position) + Vector3.UP * 3.0, 13.0, FutureToy.HOT)
	Fx.ring(world, global_position, 12.0, Color("fff0d2"))
	Fx.dust(world, global_position, Color("fff0d2"), 30, 1.0)
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 4.0, "GAME OVER", Color("ffd23f"), 150)
	world.camera.shake(0.5)
	for i in 2:
		toy.fists[i].top_level = false
		BossLook.fling(toy.fists[i], world, ground + Vector3(4.2 - 8.0 * i, 0.55, 2.6 - i), 7.0, 1.1, Vector3(TAU, 2 + i, 0), 2.2)
	for i in 10:
		var gear := BossLook.gear([FutureToy.YELLOW, FutureToy.CYAN, FutureToy.HOT].pick_random())
		add_child(gear)
		gear.position.y = 3.0
		var side := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 10) * randf_range(3.0, 7.0)
		BossLook.fling(gear, world, ground + side + Vector3.UP * 0.2, randf_range(5.0, 8.0), randf_range(0.8, 1.3), Vector3(TAU * 1.5, 3, 0.4), 2.0)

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
				other._host_die()           # its helpers switch off with it
		_host_die()
		return true
	return false

func _set_safe(on: bool) -> void:
	_safe = on
	_tell("safe", [on])

func _arrive() -> void:
	_tell("ghost", [false])
	_boom(home, 5.0, "boss_slam")
	world.host_hurt_area(home, 5.0, damage * 0.6, 12.0)

func _greet() -> void:
	_cry("boss_roar")
	_tell("pose", ["raise", 1.3])

func _begin() -> void:
	_set_safe(false)
	_rest = 0.4

func _next_phase() -> void:
	_drop_plan()
	BossFinale.climb(self)
	_next = 0
	_set_safe(true)
	_tell("phase", [BossFinale.step(self)])
	_cry("boss_phase")
	for t in world.host_targets():
		var away: Vector3 = (t.pos - global_position) * Vector3(1, 0, 1)
		if away.length() < 8.0:
			Net.world_event.rpc("push", [t.id, away.normalized() * 13.0])
	_start_plan([[BossFinale.PAUSE if finale else 2.4, _begin]])

func _boom(spot: Vector3, radius: float, sound: String) -> void:
	Net.world_event.rpc("boom", [spot * Vector3(1, 0, 1), radius, sound])

# --- Host: choosing moves ------------------------------------------------------------

func _host_think(delta: float) -> Vector3:
	var motion := super(delta)
	# Stays near the middle, so every game fits on the floor around it.
	var after := (global_position + motion * delta - home) * Vector3(1, 0, 1)
	return motion if after.length() < 5.0 or after.dot(motion) < 0.0 else Vector3.ZERO

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 5.0)
	if _rest <= 0.0:
		var moves: Array = data.get("moves", MOVES)[BossFinale.step(self)]
		var move: String = moves[_next % moves.size()]
		# The turning lasers start from the middle, so it walks back there first.
		var back := (home - global_position) * Vector3(1, 0, 1)
		if move in CENTRED and back.length() > 0.8 and _walked < 3.0:
			_walked += delta
			return _walk(back, data.speed * 1.6, delta)
		_walked = 0.0
		_next += 1
		call("_do_" + move)
		return Vector3.ZERO
	return _walk(to, data.speed, delta) if to.length() > 3.5 else _stay()

func _choose_target() -> void:
	# A different player for every move, so nobody has it all the time.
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
	_tell("pose", ["face_angry" if phase else "face_happy", 0.0])
	_rest = rest * (1.0 - 0.15 * phase)

func _clamped(pos: Vector3, margin: float) -> Vector3:
	return home + ((pos - home) * Vector3(1, 0, 1)).limit_length(arena - margin)

# --- Host: moves ---------------------------------------------------------------------

## Its fists fly out one after the other and come down on marked circles. Then both land
## together on a big one and get stuck for a moment.
func _do_punch() -> void:
	_show_state(State.WINDUP)
	var steps := []
	var count := 3 + phase
	var gap := 0.85 - 0.08 * phase
	for i in count:
		steps.append([0.05 + i * gap, _throw_fist.bind(i % 2)])
	var last := 0.05 + count * gap + 0.75
	steps.append([last, _throw_both])
	steps.append([last + 3.0, _finish_move.bind(0.5)])
	steps.sort_custom(func(a, b): return a[0] < b[0])
	_start_plan(steps)

func _throw_fist(which: int) -> void:
	var all: Array = world.host_targets()
	if all.is_empty():
		return
	var spot := _clamped(all.pick_random().pos, 1.5)
	_mark("circle", spot, 0.0, PUNCH, 0.0, 1.05)
	_tell("punch", [which, spot, 1.05, 0.12])
	_later(1.05, func():
		_boom(spot, PUNCH, "land")
		world.host_hurt_area(spot, PUNCH, damage * 0.8, 9.0))

func _throw_both() -> void:
	var all: Array = world.host_targets()
	var spot := _clamped(all.pick_random().pos if all else home, 3.0)
	_mark("circle", spot, 0.0, 4.2, 0.0, 1.35)
	for i in 2:
		_tell("punch", [i, spot + Vector3(0.95 - 1.9 * i, 0, 0).rotated(Vector3.UP, visual.rotation.y), 1.35, 1.5])
	_later(1.35, func():
		_boom(spot, 4.2, "boss_slam")
		world.host_hurt_area(spot, 4.2, damage * 1.1, 12.0))

## Adds a step to the plan that is already running.
func _later(seconds: float, what: Callable) -> void:
	_plan.append([_clock + seconds, what])
	_plan.sort_custom(func(a, b): return a[0] < b[0])

## Laser lanes across the whole arena, then the same through the gaps, then crosswise.
func _do_scan() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var windup := 1.3 - 0.1 * phase
	var volleys := 3 + phase
	var steps := []
	for i in volleys:
		var yaw := GameCamera.YAW + (PI / 2 if i % 4 > 1 else 0.0) + (PI / 4 if phase == 2 and i > 3 else 0.0)
		_scan(steps, 0.1 + i * (windup + 0.45), windup, yaw, 0.0 if i % 2 else SCAN_WIDTH)
	steps.append([0.1 + volleys * (windup + 0.45) + 0.4, _finish_move.bind(0.6)])
	_start_plan(steps)

## The finale. Lanes both ways at once: only small squares stay dark. The next ones are always right beside them, and they
## go around in a square.
func _do_grid() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var way := randi() % 4
	var steps := []
	for i in 6:
		steps.append([0.1 + i * 2.0, _light_grid.bind([[0, 0], [1, 0], [1, 1], [0, 1]][(i + way) % 4], 1.5)])
	steps.append([steps[-1][0] + 2.3, _finish_move.bind(0.6)])
	_start_plan(steps)

func _light_grid(shift: Array, windup: float) -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["raise", windup + 0.3])
	var lanes := []
	for way in 2:
		var yaw := GameCamera.YAW + PI / 2.0 * way
		for i in range(-3, 4):
			var line := BossBits.chord(home, arena - 0.4, yaw, i * SCAN_WIDTH * 2.0 + shift[way] * SCAN_WIDTH)
			if line[1] > 8.0:
				lanes.append([line[0], yaw, line[1]])
	for lane in lanes:
		_mark("lane", lane[0], lane[1], lane[2], SCAN_WIDTH, windup)
	_later(windup, func():
		_show_state(State.ATTACK)
		_cry("foe_shoot")
		for lane in lanes:
			_tell("beam", [lane[0], lane[1], lane[2], SCAN_WIDTH, FutureBeam.LIFE])
		BossBits.hurt_lanes(world, lanes, SCAN_WIDTH, damage * 0.8, 5.0))

func _scan(steps: Array, start: float, windup: float, yaw: float, shift: float) -> void:
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	var across := Vector3(cos(yaw), 0, -sin(yaw))
	var lanes := []
	for i in 6:
		var x := (i - 3) * SCAN_WIDTH * 2.0 + shift
		var half := sqrt(maxf(pow(arena - 0.4, 2.0) - pow(absf(x), 2.0), 0.0))
		if half > 4.0:
			lanes.append([home + across * x - forward * half, half * 2.0])
	steps.append([start, func(): _tell("pose", ["raise", windup + 0.3])])
	# They appear one after the other, like lines on a screen, and all fire together.
	for i in lanes.size():
		steps.append([start + i * 0.05, func(): _mark("lane", lanes[i][0], yaw, lanes[i][1], SCAN_WIDTH, windup - i * 0.05)])
	steps.append([start + windup, func():
		_show_state(State.ATTACK)
		_cry("foe_shoot")
		for lane in lanes:
			_tell("beam", [lane[0], yaw, lane[1], SCAN_WIDTH, FutureBeam.LIFE])
			_hurt_lane(lane[0], yaw, lane[1], SCAN_WIDTH, damage * 0.8, 5.0)])

## Pieces from a falling-blocks game. They never touch each other, so there is always a way out.
func _do_blocks() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var steps := []
	for i in 3 + phase:
		steps.append([0.3 + i * (1.35 - 0.1 * phase), _drop_blocks])
	steps.append([steps[-1][0] + 2.0, _finish_move.bind(0.6)])
	_start_plan(steps)

func _drop_blocks() -> void:
	_tell("pose", ["raise", 0.9])
	var used := {}
	var spots := []
	for t in world.host_targets():
		spots.append(((t.pos - home) / FutureBlock.CELL).round())
	for i in 14:
		spots.append((Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * 5.0).round())
	var dropped := 0
	for spot: Vector3 in spots:
		var shape := randi() % FutureBlock.SHAPES.size()
		var turn := randi() % 4
		var cells := []
		for c in FutureBlock.SHAPES[shape]:
			cells.append((spot + Vector3(c[0], 0, c[1]).rotated(Vector3.UP, turn * PI / 2)).round())
		if dropped >= 5 + phase or not cells.all(func(c): return _free_cell(c, used)):
			continue
		for c: Vector3 in cells:
			used[Vector2i(int(c.x), int(c.z))] = true
		_tell("block", [shape, home + Vector3(spot.x, 0, spot.z) * FutureBlock.CELL, turn * PI / 2, 1.3, damage * 0.8, dropped == 0])
		dropped += 1

func _free_cell(cell: Vector3, used: Dictionary) -> bool:
	var at := cell * Vector3(1, 0, 1) * FutureBlock.CELL
	if at.length() > arena - 1.6 or (home + at).distance_to(global_position * Vector3(1, 0, 1)) < 2.6:
		return false
	for x in 3:
		for z in 3:
			if used.has(Vector2i(int(cell.x) + x - 1, int(cell.z) + z - 1)):
				return false
	return true

## Lasers that turn around it like the hands of a clock: one, then two. In the last phase they
## also turn back the other way.
func _do_sweep() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var last := 4.6
	var steps := [[0.05, _start_sweep.bind(last)]]
	if phase == 2:
		steps.append([1.4 + last + 0.3, _start_sweep.bind(last)])
	steps.append([steps[-1][0] + 1.4 + last + 0.3, _finish_move.bind(0.7)])
	_start_plan(steps)

func _start_sweep(last: float) -> void:
	_clockwise = not _clockwise
	var turn := (0.62 + 0.04 * phase) * (-1.0 if _clockwise else 1.0)
	_choose_target()
	# It starts well behind its target and comes from there.
	var yaw: float = visual.rotation.y if _target.is_empty() else atan2(_to_target().x, _to_target().z)
	_tell("sweep", [yaw - signf(turn) * 1.3, mini(1 + phase, 2), turn, 1.35, last, damage * 0.7])

func _do_coins() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["face_grin", 0.0])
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
		steps.append([0.9 + i * 0.06, func(): world.spawn_enemy("f_bot", spots[i], {"hp": 0.7})])
	steps.append([1.8, _finish_move.bind(0.4)])
	_start_plan(steps)

## Too many games at once. It stands there steaming until it has started up again.
func _do_overheat() -> void:
	_show_state(State.STAGGER)
	_tell("overheat", [5.0])
	_cry("boss_phase")
	_start_plan([
		[5.0, func():
			_show_state(State.WINDUP)
			_tell("reboot", [1.35])
			_mark("circle", global_position, 0.0, 5.0, 0.0, 1.35)
			_cry("foe_windup")],
		[6.35, func():
			_tell("pose", ["cool", 0.0])
			_boom(global_position, 5.0, "boss_slam")
			world.host_hurt_area(global_position, 5.0, damage * 0.8, 12.0)],
		[7.2, _finish_move.bind(0.4)],
	])
