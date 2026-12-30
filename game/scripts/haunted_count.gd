extends Enemy
## Count Cobweb, a giant vampire marionette. Somebody up there pulls his strings: he hovers, gets
## yanked into the sky and dropped on you, and turns in a whirl of cape. Each phase is a fixed list
## of moves. At its end his strings are tangled and he sits on the floor: the big chance to hit him.

const CAPE_REACH := 6.3
const CAPE_ARC := 190.0
const LAND := 4.0
const WEB_WIDE := 2.0
const RUSH_WIDE := 3.0
const RUSH_TIME := 0.32
const HANG := 0.55               ## how high his feet dangle
const PHASE_AT := [0.66, 0.33]
const MOVES := [
	["cape", "bats", "drop", "web", "cape", "tangle"],
	["mirror", "cape", "bats", "summon", "drop", "web", "tangle"],
	["drop", "mirror", "bats", "web", "cape", "summon", "mirror", "tangle"],
	["cobweb", "drop", "cape", "mirror", "cobweb", "bats", "tangle"],
]
## Everything here is announced on the floor: whoever walks off the marks is never hit.
const FAIR := ["cape", "drop", "web", "mirror"]

const CLOSE := ["cape", "flutter", "clap"]     ## moves he comes near for

static var _volleys := 0

var home := Vector3.ZERO
var arena := 14.0            ## the floor it fights on; great bosses have more, see BossFinale
var marks: Array = PHASE_AT
var phase := 0
var finale := false          ## the fourth phase of a great boss
var _next := 0
var _safe := true                ## can't be hurt: entrance and phase changes
var _too_far := 0.0
var _spot := Vector3.ZERO        ## where the drop will land
var _parts: HauntedCountLook
var _bubble: MeshInstance3D
var _lift := HANG                ## shown: height of his feet
var _slack := 0.0                ## shown: how loose the strings hang
var _limp := false
var _away := false               ## shown: hidden among his shadows
var _age := 0.0
var _lean := Vector3.ZERO
var _last := Vector3.ZERO
var _lift_tween: Tween
var _spin := 0.0

func _init() -> void:
	body_radius = 1.4
	_dead_for = 6.5

func setup(enemy_id: int, enemy_kind: String, spawn: Vector3) -> void:
	home = spawn * Vector3(1, 0, 1)
	BossFinale.prepare(self, enemy_kind)
	super(enemy_id, enemy_kind, spawn)
	_ghost = true                # still up in the sky
	_start_plan([[0.05, func(): _mark("circle", home, 0.0, 4.5, 0.0, 1.5)], [1.55, _arrive], [2.2, _greet], [3.7, _begin]])

func _build_visual() -> void:
	visual.setup(data.scene, [], Color(look.key))
	visual.scale = Vector3.ONE * float(look.size)
	_parts = Toy.kept(data.dress).new(visual)
	_parts.hang(self)
	visual.rotation.y = GameCamera.YAW
	visual.loop("Jump_Idle")
	_bubble = Fx.film(self, 4.0, 4.0, Color("c9a8ff"), 1.6)
	world.camera.watch_boss(self, 6.0, 7.0)
	_lift = 24.0
	_move_to(HANG, 0.55, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN)

# --- Everyone: hanging on strings ------------------------------------------------------------

## The HUD shows his health, so no bar floats over his head.
func apply(pos: Vector3, yaw: float, new_state: int, new_hp: float) -> void:
	super(pos, yaw, new_state, new_hp)
	_bar.visible = false

func _show_state(new_state: int) -> void:
	super(new_state)
	if state != State.DEAD:
		visual.loop("Sit_Floor_Idle" if _limp else "Jump_Idle")
	visual.waddle = 0.0

## Paler than other enemies' flash: four friends hit it all the time.
func show_hit() -> void:
	visual.blink()
	visual.squash(0.12)
	_lean += Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12))

func _move_to(height: float, seconds: float, wait := 0.0, how := Tween.TRANS_QUAD, ease := Tween.EASE_OUT) -> void:
	if _lift_tween:
		_lift_tween.kill()
	_lift_tween = create_tween()
	_lift_tween.tween_interval(maxf(wait, 0.001))
	_lift_tween.tween_property(self, "_lift", height, seconds).set_trans(how).set_ease(ease)

func _process(delta: float) -> void:
	super(delta)
	if state == State.DEAD:
		return
	_age += delta
	# He trails behind the hand that carries him, like any marionette.
	var speed := ((global_position - _last) * Vector3(1, 0, 1) / maxf(delta, 0.001)).limit_length(14.0)
	_last = global_position
	_lean = _lean.lerp(speed * 0.022, 1.0 - exp(-5.0 * delta))
	var idle := 0.0 if _limp else 1.0
	visual.position.y = _lift + sin(_age * 2.1) * 0.13 * idle
	var side := _lean.rotated(Vector3.UP, -visual.rotation.y)
	visual.rotation.x = -side.z + (0.0 if _limp else sin(_age * 1.3) * 0.03)
	visual.rotation.z = side.x + sin(_age * 1.7) * 0.05 * idle
	_parts.cape.rotation.y = _spin
	_parts.cape.scale = Vector3.ONE * (1.0 + 0.35 * absf(sin(_spin * 0.5)))
	if not _away:
		_parts.pull(_lean * 3.0, sin(_age * 1.7) * 0.08 + side.x, _slack)
		_parts.bar.position.y += maxf(_lift - HANG, 0.0)

func _hide_away(on: bool) -> void:
	_away = on
	visual.visible = not on
	_parts.show_strings(not on)

func on_show(what: String, d: Array) -> void:
	match what:
		"cape":                  # gathers it, then whirls it around when the mark is full
			_parts.glow(1.2)
			visual.once("Spellcast_Raise", d[1] * 1.3)
			visual.squash(0.4)
			await get_tree().create_timer(d[1] - 0.06).timeout
			if state == State.DEAD or _limp:
				return
			Fx.slash(self, d[0], CAPE_REACH * 1.12, 175.0, false, 0.0, true)
			create_tween().tween_property(self, "_spin", 0.0, 0.4).from(TAU).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			visual.squash(-0.8)
		"yank":                  # up out of sight
			visual.squash(-1.2)
			_move_to(17.0, 0.4, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
		"fall":
			_move_to(HANG, 0.32, maxf(d[0] - 0.32, 0.0), Tween.TRANS_QUAD, Tween.EASE_IN)
			await get_tree().create_timer(d[0]).timeout
			visual.squash(1.6)
		"act":
			visual.once(d[0], d[1])
		"bats":
			FoeFx.add(world, id, HauntedBats.new(d[0], d[1], d[2], d[3], d[4], d[5]), global_position * Vector3(1, 0, 1))
		"web": _snap_web(d[0], d[1], d[2])
		"away":
			_hide_away(true)
			Fx.dust(world, global_position, Color("7a55c8"), 24, 1.0)
			Fx.star(world, world.bent(global_position) + Vector3.UP * 3.0, 6.0, Color("b18cff"))
		"back":
			global_position = d[0]
			visual.rotation.y = d[1]
			_last = d[0]
			_hide_away(false)
			visual.squash(-1.0)
			Fx.dust(world, global_position, Color("7a55c8"), 14, 0.8)
		"shadow":
			FoeFx.add(world, id, HauntedShadow.new(d[2], d[3], RUSH_TIME), d[0], d[1])
		"tangle":
			_go_limp(true)
			Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 3.0, "TANGLED!", Color("c9a8ff"), 120)
			Fx.dust(get_parent(), global_position, Color("cfc4d8"), 14, 0.6)
			FoeLook.dizzy(self, d[0], 3.6)
		"untangle":
			_go_limp(false)
			visual.once("Cheer", 1.2)
			visual.squash(-0.8)
		"safe": _bubble.visible = d[0]
		"phase": _show_phase(d[0])
		_: super(what, d)

func _go_limp(on: bool) -> void:
	_limp = on
	_parts.knot.visible = on
	visual._busy = false
	visual._loop = ""
	visual.loop("Sit_Floor_Idle" if on else "Jump_Idle")
	_move_to(0.0 if on else HANG, 0.45, 0.0, Tween.TRANS_BOUNCE if on else Tween.TRANS_BACK)
	create_tween().tween_property(self, "_slack", 1.0 if on else 0.0, 0.5)
	visual.squash(1.4)

func _show_phase(number: int) -> void:
	_hide_away(false)
	_go_limp(false)
	_parts.glow(0.8 + number * 0.6)
	visual.once("Taunt_Longer", 2.0)
	visual.flash(Color("ff5f7e", 0.3), 0.45)
	Fx.star(world, world.bent(global_position) + Vector3.UP * 3.0, 11.0, Color("b18cff"))
	Fx.ring(world, global_position, 11.0, Color("b18cff"))
	world.camera.shake(0.4)
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 4.5, ["BLEH!", "BLEH BLEH!!", "BLEH BLEH BLEH!!!"][number - 1], Color("ff8fa0"), 170)
	BossFinale.show(world, self, number)

## A thread across the arena goes tight and vanishes.
func _snap_web(from: Vector3, yaw: float, length: float) -> void:
	var mat := Toy.flat(Color("fff6df"))
	var thread := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.14, length)
	box.subdivide_depth = 24
	thread.mesh = box
	thread.material_override = mat
	thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	thread.position = from + Vector3(sin(yaw), 0, cos(yaw)) * length * 0.5 + Vector3.UP * 0.9
	thread.rotation.y = yaw
	world.add_child(thread)
	var tw := thread.create_tween()
	tw.tween_property(thread, "scale", Vector3(1.9, 1.9, 1), 0.05)
	tw.tween_property(thread, "scale", Vector3(0.1, 0.1, 1), 0.3)
	tw.tween_callback(thread.queue_free)

## His strings snap one by one, and he falls into a heap.
func _show_death() -> void:
	world.camera.forget_boss()
	_bubble.visible = false
	_hide_away(false)
	Sound.play("boss_die", global_position)
	visual._busy = false
	visual.once("Hit_B", 1.5, true)
	for i in 4:
		_parts.cut(i)
		Fx.star(world, world.bent(global_position) + Vector3(randf_range(-1.5, 1.5), randf_range(3.5, 6.0), randf_range(-1.5, 1.5)), 3.0 + i, Color("c9a8ff"))
		visual.flash(Color("fff0d2", 0.45), 0.25)
		visual.squash(0.9)
		visual.rotation.z = [0.25, -0.3, 0.2, 0.0][i]
		world.camera.shake(0.1 + i * 0.04)
		await get_tree().create_timer(0.36).timeout
	var ground := global_position * Vector3(1, 0, 1)
	visual.rotation.x = 0.0
	_move_to(0.0, 0.25, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	visual.once("Death_C_Skeletons", 1.1, true)
	get_tree().create_timer(1.3).timeout.connect(func():
		if is_instance_valid(visual) and visual.is_inside_tree():
			visual.create_tween().tween_property(visual, "position:y", visual.position.y - BossLook.gap(visual, global_position.y), 0.18).set_ease(Tween.EASE_IN))
	Fx.star(world, world.bent(global_position) + Vector3.UP * 3.0, 13.0, Color("b18cff"))
	Fx.ring(world, global_position, 12.0, Color("fff0d2"))
	Fx.dust(world, global_position, Color("d8c4f0"), 40, 1.1)
	world.camera.shake(0.5)
	Sound.play("boss_slam", global_position)
	BossLook.fling(_parts.bar, world, ground + Vector3(3.0, 0.3, 3.0), 8.0, 0.9, Vector3(0.1, 2.2, 0.15))
	BossLook.fling(_parts.bow, world, ground + Vector3(-2.6, 0.3, 2.8), 9.0, 1.3, Vector3(TAU, 4, 0.2))
	BossLook.fling(visual.key, world, ground + Vector3(4.5, 0.8, -1.5), 13.0, 2.0)
	for i in 10:
		_free_bat()

## The last of his bats flutter home.
func _free_bat() -> void:
	var mat := FoeFx.ink_ball(Color("8f6ae0"), 0.05)
	var node := HauntedKit.put(world, HauntedKit.once("bat", HauntedBats.bat), mat, global_position + Vector3.UP * 2.5, false)
	var way := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	node.rotation.y = atan2(way.x, way.z)
	node.scale = Vector3.ONE * randf_range(0.8, 1.3)
	var time := randf_range(1.6, 2.6)
	var tw := node.create_tween().set_parallel()
	tw.tween_property(node, "position", node.position + way * randf_range(6.0, 11.0) + Vector3.UP * randf_range(7.0, 12.0), time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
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
				other._host_die()           # his guests leave with him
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
	return motion if next.length() < arena - 1.7 or next.dot(motion) < 0.0 else Vector3.ZERO

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 4.0)
	if _rest <= 0.0:
		var moves: Array = data.get("moves", MOVES)[BossFinale.step(self)]
		var move: String = moves[_next % moves.size()]
		# He glides up to you for the cape, but not forever.
		if move in CLOSE and to.length() > 4.5 and _too_far < 2.5:
			_too_far += delta
			return _walk(to, data.speed * (1.3 + 0.2 * phase), delta)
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
	_rest = rest * (1.0 - 0.15 * phase)

func _clamped(pos: Vector3, margin: float) -> Vector3:
	return home + ((pos - home) * Vector3(1, 0, 1)).limit_length(arena - margin)

func _look_at_target() -> float:
	if not _target.is_empty():
		var to := _to_target()
		visual.rotation.y = atan2(to.x, to.z)
	return visual.rotation.y

# --- Host: moves -----------------------------------------------------------------------------

## Whirls his cape over half the floor around him, then over the other half. Step behind him,
## and back again.
func _do_cape() -> void:
	var yaw := _look_at_target()
	var each := 1.25 - 0.08 * phase
	var steps := []
	for i in (3 if phase == 2 else 2):
		steps.append([i * (each + 0.15) + 0.001, _raise_cape.bind(yaw + PI * i, each)])
		steps.append([i * (each + 0.15) + each, _sweep.bind(yaw + PI * i)])
	steps.append([steps[-1][0] + 1.5, _finish_move.bind(0.6)])
	_start_plan(steps)

func _raise_cape(yaw: float, seconds: float) -> void:
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("fan", global_position, yaw, CAPE_REACH, CAPE_ARC, seconds)
	_tell("cape", [yaw, seconds])
	_cry("foe_windup")

func _sweep(yaw: float) -> void:
	_show_state(State.ATTACK)
	_hurt_fan(yaw, CAPE_REACH, CAPE_ARC, damage, 11.0)

## Yanked into the sky, then dropped where you stand. The circle shows where.
func _do_drop() -> void:
	var steps := []
	for i in 2 + int(phase == 2):
		steps.append([i * 2.3 + 0.001, _yank])
		steps.append([i * 2.3 + 0.5, _aim_drop])
		steps.append([i * 2.3 + 1.65, _crash])
	steps.append([steps[-1][0] + 1.6, _finish_move.bind(0.6)])
	_start_plan(steps)

func _yank() -> void:
	_show_state(State.WINDUP)
	_tell("ghost", [true])
	_tell("yank")
	_cry("foe_windup")

func _aim_drop() -> void:
	_choose_target()
	_spot = _clamped(global_position if _target.is_empty() else _target.pos, 3.0)
	_look_at_target()
	_mark("circle", _spot, 0.0, LAND, 0.0, 1.15)
	_tell("fall", [1.15])
	_motion = (_spot - global_position) * Vector3(1, 0, 1) / 1.15

func _crash() -> void:
	_motion = Vector3.ZERO
	global_position = _spot + Vector3.UP * 0.05     # exactly on the mark, whatever was in the way
	_show_state(State.ATTACK)
	_tell("ghost", [false])
	Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1), LAND, "boss_slam"])
	world.host_hurt_area(global_position, LAND, damage * 1.1, 12.0)
	if phase > 0:
		Net.world_event.rpc("foe_wave", [id, global_position * Vector3(1, 0, 1), 12.0, 7.5, damage * 0.5])

## Rings of bats that curve left, then right. The gaps are wide; walk along with them.
func _do_bats() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Raise", 1.6])
	_mark("circle", global_position, 0.0, 2.6, 0.0, 1.0)
	_cry("boss_roar")
	var steps := [[1.0, func():
		_show_state(State.ATTACK)
		world.host_hurt_area(global_position, 2.6, damage * 0.5, 9.0)]]
	for i in 5 + phase:
		steps.append([1.0 + i * 0.8, _release.bind(i)])
	steps.append([steps[-1][0] + 1.5, _finish_move.bind(0.6)])
	_start_plan(steps)

func _release(i: int) -> void:
	var many := 9 + phase
	var angles := PackedFloat32Array()
	for k in many:
		angles.append((k + 0.5 * (i % 2)) * TAU / many)
	_volleys += 1
	_tell("bats", [_volleys, angles, 5.0, 3.0, damage * 0.5, 0.32 if i % 4 < 2 else -0.32])

## Threads across the whole arena: one through a player, the others beside it. When their lanes
## are full they snap tight.
func _do_web() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 2.4])
	_cry("boss_roar")
	var rounds := 2 + phase
	var steps := []
	var start := randf() * PI
	for i in rounds:
		steps.append([0.3 + i * 1.6, _stretch_web.bind(start + i * 1.1)])
	steps.append([0.3 + rounds * 1.6 + 0.6, _finish_move.bind(0.6)])
	_start_plan(steps)

func _stretch_web(yaw: float) -> void:
	_target = {}
	_choose_target()
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(dir.z, 0, -dir.x)
	var middle := 0.0 if _target.is_empty() else side.dot(_clamped(_target.pos, 2.0) - home)
	var lanes := []
	for i in range(-5, 6):
		var off := middle + i * 5.2
		if absf(off) < arena - 2.0:
			var half := sqrt(arena * arena - off * off)
			lanes.append([home + side * off - dir * half, yaw, half * 2.0])
			_mark("lane", lanes[-1][0], yaw, half * 2.0, WEB_WIDE, 1.25)
	_plan.push_front([_clock + 1.25, _tighten.bind(lanes)])
	_plan.sort_custom(func(a, b): return a[0] < b[0])

func _tighten(lanes: Array) -> void:
	_show_state(State.ATTACK)
	for lane in lanes:
		_tell("web", lane)
		_hurt_lane(lane[0], lane[1], lane[2], WEB_WIDE, damage * 0.8, 5.0)

func _hurt_lane(from: Vector3, yaw: float, length: float, wide: float, amount: float, push: float) -> void:
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	for t in world.host_targets():
		var at: Vector3 = (t.pos - from) * Vector3(1, 0, 1)
		var along := at.dot(dir)
		if along > -0.2 and along < length + 0.2 and absf(at.cross(dir).y) < wide * 0.5 + 0.1:
			world.host_hurt_player(t.id, amount, t.pos - dir, push)

## The finale. A whole cobweb over the floor: first its spokes snap tight, then its rings. Between two threads there is
## always room, only never at the same place twice.
func _do_cobweb() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 2.4])
	_cry("boss_roar")
	var turn := randf() * TAU
	var steps := []
	for i in 6:
		steps.append([0.3 + i * 1.85, _spin_web.bind(turn + (i / 2) * PI / 8.0, i % 2 == 1)])
	steps.append([steps[-1][0] + 2.4, _finish_move.bind(0.6)])
	_start_plan(steps)

func _spin_web(turn: float, rings: bool) -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	var lanes := []
	if rings:
		for far: float in [5.0, 9.7, 14.4]:
			for k in 6:
				lanes.append(BossBits.short_chord(home, arena - 0.2, turn + k * TAU / 6.0, far, far * 1.155))
	else:
		for k in 4:
			lanes.append(BossBits.short_chord(home, arena - 0.2, turn + k * PI / 4.0, 0.0, arena * 2.0))
	for lane in lanes:
		_mark("lane", lane[0], lane[1], lane[2], WEB_WIDE, 1.35)
	BossBits.later(self, 1.35, func():
		_show_state(State.ATTACK)
		for lane in lanes:
			_tell("web", lane)
		BossBits.hurt_lanes(world, lanes, WEB_WIDE, damage * 0.8, 5.0))

## Vanishes among his own shadows. Each rushes along its lane, one after the other; the last one
## is the real Count, and he ends up dizzy.
func _do_mirror() -> void:
	_show_state(State.WINDUP)
	_tell("ghost", [true])
	_tell("away")
	_safe = true                 # nobody hits thin air
	_cry("foe_windup")
	var many := 3 + phase
	var start := randf() * TAU
	var steps := []
	for i in many:
		steps.append([0.45 + i * 0.75, _shadow.bind(start + i * TAU / many * 2.0, i == many - 1)])
	_start_plan(steps)

func _shadow(angle: float, real: bool) -> void:
	_target = {}
	_choose_target()
	var from := home + Vector3(sin(angle), 0, cos(angle)) * 10.5
	var to: Vector3 = (home if _target.is_empty() else _target.pos) - from
	if to.length() < 2.0:
		to = home - from
	var dir := (to * Vector3(1, 0, 1)).normalized()
	var yaw := atan2(dir.x, dir.z)
	var length := _way_to_edge(from, dir)
	_mark("lane", from, yaw, length + 1.0, RUSH_WIDE, 1.2)
	var hit := _hurt_lane.bind(from, yaw, length + 1.0, RUSH_WIDE, damage, 9.0)
	if not real:
		_tell("shadow", [from, yaw, length, 1.2])
		_plan.append([_clock + 1.2, hit])
	else:
		global_position = from + Vector3.UP * 0.05
		visual.rotation.y = yaw
		_tell("back", [from, yaw])
		_safe = false
		_plan.append([_clock + 1.2, func():
			hit.call()
			_show_state(State.ATTACK)
			_motion = dir * length / RUSH_TIME])
		_plan.append([_clock + 1.2 + RUSH_TIME, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])
			_show_state(State.STAGGER)
			_tell("dizzy", [2.6])])
		_plan.append([_clock + 3.9 + RUSH_TIME, _finish_move.bind(0.4)])
	_plan.sort_custom(func(a, b): return a[0] < b[0])

func _way_to_edge(from: Vector3, dir: Vector3) -> float:
	var at := (from - home) * Vector3(1, 0, 1)
	var along := at.dot(dir)
	var edge := arena - 2.2
	return maxf(-along + sqrt(maxf(along * along - at.length_squared() + edge * edge, 0.0)), 1.0)

## Invites a few bedsheets.
func _do_summon() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Taunt", 1.2])
	_cry("boss_roar")
	var helpers: int = world.living_enemies() - 1
	var steps := []
	# One after the other: several new toys in a single frame make the game stutter.
	for i in clampi(2 + world.party().x - helpers, 0, 6):
		var spot := home + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5 + randf()) * 8.0
		_mark("circle", spot, 0.0, 1.0, 0.0, 0.9)
		steps.append([0.9 + i * 0.06, func(): world.spawn_enemy("h_ghost", spot, {"hp": 0.7})])
	steps.append([1.8, _finish_move.bind(0.4)])
	_start_plan(steps)

## The strings are in a knot. He sits there until somebody up there has sorted them out.
func _do_tangle() -> void:
	_show_state(State.STAGGER)
	_tell("tangle", [5.0])
	_cry("boss_phase")
	_start_plan([
		[5.0, func():
			_show_state(State.WINDUP)
			_mark("circle", global_position, 0.0, 4.6, 0.0, 1.3)
			_cry("foe_windup")],
		[6.2, _tell.bind("untangle")],
		[6.3, func():
			_show_state(State.ATTACK)
			Net.world_event.rpc("boom", [global_position * Vector3(1, 0, 1), 4.6, "land"])
			world.host_hurt_area(global_position, 4.6, damage * 0.8, 12.0)],
		[7.3, _finish_move.bind(0.4)],
	])
