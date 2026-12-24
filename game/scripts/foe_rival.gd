extends Enemy
## The duel with Snatchet. Everything he does is shown first: dashes along lanes, a whirl in a circle,
## a fan of coat buttons, and then he must catch his breath. At two thirds and one third of his health he
## hides under one of three tin cups. Whoever knocks on the right one gets a long, free turn at him.

const MOVES := [["dash", "dash", "whirl", "rest"], ["dash", "buttons", "dash", "dash", "rest"], ["whirl", "buttons", "dash", "dash", "dash", "rest"]]
const PHASE_AT := [0.66, 0.33]
const WINDUP := [0.75, 0.65, 0.58]
const DASH := 9.0
const DASH_TIME := 0.3
const WIDTH := 1.7
const WHIRL := 3.6
const CUPS_APART := 3.9
const SWAPS := [5, 7]          ## how often the cups change places, by phase
const SWAP_TIME := [0.52, 0.42]
const HIDE := 1.5              ## until all three stand on the ground
const PICK := 7.0              ## seconds to choose
const FAR := Vector3(80, 0, 80)      ## where he "is" while nobody can see him

static var _volleys := 9000    ## far from the bosses' numbers

var phase := 0
var _next := 0
var _safe := true
var _hurt := {}
var _home := Vector3.ZERO
var _hidden := false
var _spots: Array = []         ## host: where the cups stand in the end
var _right := 0                ## host: and which one it is
var _choosing := false
var _cups: Array[Node3D] = []
var _middle := Node3D.new()    ## what the camera keeps in the picture, cups and all

func _init() -> void:
	_dead_for = 1.4

func setup(enemy_id: int, enemy_kind: String, spawn: Vector3) -> void:
	_home = spawn * Vector3(1, 0, 1)
	super(enemy_id, enemy_kind, spawn)
	_middle.top_level = true
	add_child(_middle)
	_middle.position = _home
	world.camera.watch_boss(_middle, 3.4, 5.0)
	_start_plan([[1.2, func():
		_safe = false
		_rest = 0.3]])

func _build_visual() -> void:
	visual.setup(data.scene, [], StoryProps.BRASS)
	visual.scale = Vector3.ONE * float(look.size)
	visual.set_meta("look", RivalLook.new(visual))
	visual.rotation.y = GameCamera.YAW
	visual.loop("Idle_Combat")
	visual.once("Taunt", 1.0)

## The HUD shows his health.
func apply(pos: Vector3, yaw: float, new_state: int, new_hp: float) -> void:
	super(pos, yaw, new_state, new_hp)
	_bar.visible = false

func show_hit() -> void:
	visual.flash(Color(1, 1, 1, 0.5), 0.12)
	visual.squash(0.5)

func _show_state(new_state: int) -> void:
	super(new_state)
	if state == State.WALK:
		visual.loop("Running_A")

## He only sits down: the scene afterwards does the rest.
func _show_death() -> void:
	world.camera.forget_boss()
	_clear_cups()
	visual.visible = true
	visual.waddle = 0.0
	visual.once("Hit_B", 0.4)
	visual.loop("Sit_Floor_Idle")
	FoeLook.dizzy(self, 1.4, 2.0)
	Fx.star(world, world.bent(global_position) + Vector3.UP, 4.0, UiKit.GOLD)
	Fx.dust(world, global_position, UiKit.CREAM, 16, 0.5)

func on_show(what: String, d: Array) -> void:
	match what:
		"snip": visual.get_meta("look").snip(d[0])
		"cups": _show_cups(d[0], d[1], d[2], d[3])
		"out": _pop_out(d[0], d[1])
		_: super(what, d)

# --- Everyone: the cups ------------------------------------------------------------------------------------------

static func cup_spots(middle: Vector3) -> Array:
	var across := LevelPlan.toward(GameCamera.YAW).cross(Vector3.UP)
	return [middle - across * CUPS_APART, middle, middle + across * CUPS_APART]

## `swaps`: pairs of places that change. Everybody sees the same, so everybody can call out the answer.
func _show_cups(middle: Vector3, start: int, swaps: Array, pace: float) -> void:
	_clear_cups()
	var spots := cup_spots(middle)
	Fx.dust(world, global_position, UiKit.CREAM, 14, 0.5)
	var hero := RivalLook.toy()      # the enemy himself is already out of reach
	world.add_child(hero)
	hero.scale = visual.scale
	hero.global_position = spots[start]
	hero.rotation.y = GameCamera.YAW
	hero.once("Cheer", 1.2)
	visual.visible = false
	for i in 3:
		var cup := StoryProps.cup(world, [StoryProps.RED, StoryProps.TEAL, StoryProps.WOOL][i])
		cup.position = spots[i] + Vector3.UP * 13.0
		_cups.append(cup)
		var fall := cup.create_tween()
		fall.tween_interval(0.55 + i * 0.12)
		fall.tween_property(cup, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	hero.create_tween().tween_callback(hero.queue_free).set_delay(0.95 + start * 0.12)
	var at := [0, 1, 2]      # which cup stands where
	var tw := _cups[0].create_tween()
	tw.tween_interval(HIDE)
	for pair in swaps:
		var a: Node3D = _cups[at[pair[0]]]
		var b: Node3D = _cups[at[pair[1]]]
		tw.tween_method(_swap.bind(a, b, spots[pair[0]], spots[pair[1]]), 0.0, 1.0, pace * 0.86).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(pace * 0.14)
		var was: int = at[pair[0]]
		at[pair[0]] = at[pair[1]]
		at[pair[1]] = was

func _swap(k: float, a: Node3D, b: Node3D, from: Vector3, to: Vector3) -> void:
	var side := (to - from).cross(Vector3.UP).normalized() * sin(k * PI) * 1.7
	if is_instance_valid(a) and is_instance_valid(b):
		a.position = from.lerp(to, k) + side
		b.position = to.lerp(from, k) - side

func _clear_cups() -> void:
	for cup in _cups:
		if is_instance_valid(cup):
			Fx.dust(world, cup.position, UiKit.CREAM, 10, 0.4)
			cup.queue_free()
	_cups.clear()

func _exit_tree() -> void:
	_clear_cups()
	if state != State.DEAD:
		world.camera.forget_boss()

func _pop_out(found: bool, seconds: float) -> void:
	_clear_cups()
	visual.visible = true
	visual.squash(1.6)
	if found:
		visual._busy = false
		visual.loop("Unarmed_Idle")
		FoeLook.dizzy(self, seconds, 2.4 * float(look.size))
		Fx.star(world, world.bent(global_position) + Vector3.UP * 1.4, 4.5, UiKit.GOLD)

# --- Host -------------------------------------------------------------------------------------------------------------

func host_damage(amount: float, _push: Vector3) -> bool:
	if _safe:
		return false
	hp -= amount
	if phase < 2 and hp <= max_hp * PHASE_AT[phase]:
		hp = max_hp * PHASE_AT[phase]
		phase += 1
		_next = 0
		_hide()
	elif hp <= 0.0:
		_host_die()
		return true
	return false

## While he is under a cup his body is elsewhere, or a sword would find him by itself.
func _physics_process(delta: float) -> void:
	if not Net.is_host():
		return
	if world.mission.scenes.on != "":
		return
	if _hidden:
		_run_plan(delta)
		return
	super(delta)
	if state == State.ATTACK and _motion != Vector3.ZERO:
		for t in world.foe_targets():
			if not _hurt.has(t.id) and ((t.pos - global_position) * Vector3(1, 0, 1)).length() < WIDTH * 0.5 + 0.25:
				_hurt[t.id] = true
				world.host_hurt_player(t.id, damage, global_position, 6.0)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 12.0)
	if _rest > 0.0:
		var around := to.cross(Vector3.UP).normalized() * _side
		return _walk(around + to.normalized() * (to.length() - 5.0) * 0.5, data.speed * 0.7, delta)
	var moves: Array = MOVES[phase]
	if to.length() > 8.0 and moves[_next % moves.size()] != "buttons":
		return _walk(to, data.speed, delta)
	var move: String = moves[_next % moves.size()]
	_next += 1
	match move:
		"dash": _dash(to)
		"whirl": _whirl(0.95)
		"buttons": _buttons(to)
		"rest": _breathe()
	return Vector3.ZERO

func _dash(to: Vector3) -> void:
	var dir := to.normalized()
	var length := _free_length(dir)
	var wait: float = WINDUP[phase]
	visual.rotation.y = atan2(dir.x, dir.z)
	_hurt = {}
	_show_state(State.WINDUP)
	_mark("lane", global_position, visual.rotation.y, length, WIDTH, wait)
	_tell("strike", ["Dualwield_Melee_Attack_Stab", wait + 0.1, 0.2, 0.3])
	_tell("snip", [2])
	_cry("foe_windup")
	_start_plan([
		[wait, func():
			_show_state(State.ATTACK)
			_tell("ghost", [true])
			_motion = dir * maxf(length - 0.5, 0.0) / DASH_TIME],
		[wait + DASH_TIME, func():
			_motion = Vector3.ZERO
			_tell("ghost", [false])
			_show_state(State.IDLE)],
		[wait + DASH_TIME + 0.35, func(): _end_turn(0.05)]])

func _free_length(dir: Vector3) -> float:
	var length := 1.0
	while length < DASH and _ground_at(global_position + dir * (length + 0.6)):
		length += 0.5
	var from := global_position + Vector3.UP * 0.8
	var wall := _ray(from, from + dir * length)
	return length if wall.is_empty() else maxf(from.distance_to(wall.position) - body_radius, 0.5)

func _whirl(wait: float) -> void:
	_show_state(State.WINDUP)
	_mark("circle", global_position, 0.0, WHIRL, 0.0, wait)
	_tell("strike", ["2H_Melee_Attack_Spin", wait + 0.35, 0.3, 0.5])
	_cry("foe_windup")
	_start_plan([
		[wait, func():
			for t in world.foe_targets():
				if ((t.pos - global_position) * Vector3(1, 0, 1)).length() < WHIRL + 0.1:
					world.host_hurt_player(t.id, damage * 1.1, global_position, 9.0)],
		[wait + 0.6, func(): _end_turn(0.5)]])

func _buttons(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("fan", global_position, yaw, 3.0, 84.0, 0.7)
	_tell("act", ["Throw", 1.0])
	_start_plan([
		[0.7, func():
			var angles := PackedFloat32Array()
			for i in 5 + phase * 2:
				angles.append(yaw + (i - 2 - phase) * 0.27)
			_volleys += 1
			Net.world_event.rpc("foe_volley", [id, _volleys, global_position * Vector3(1, 0, 1), angles, 6.0, 2.2, damage * 0.7])],
		[1.2, func(): _end_turn(0.4)]])

## Out of breath: the moment to hit him.
func _breathe() -> void:
	_show_state(State.STAGGER)
	_tell("dizzy", [2.2])
	_start_plan([[2.2, func(): _end_turn(0.6)]])

# --- Host: three cups ---

func _hide() -> void:
	_drop_plan()
	_tell("ghost", [true])
	_safe = true
	_hidden = true
	_choosing = false
	_right = randi() % 3
	var start := _right
	var swaps := []
	for i in SWAPS[phase - 1]:
		var pair: Array = [[0, 1], [1, 2], [0, 2]].pick_random()
		while swaps and pair == swaps[-1]:
			pair = [[0, 1], [1, 2], [0, 2]].pick_random()
		swaps.append(pair)
		if _right in pair:
			_right = pair[1] if _right == pair[0] else pair[0]
	_spots = cup_spots(_home)
	var pace: float = SWAP_TIME[phase - 1]
	_tell("cups", [_home, start, swaps, pace])
	_tell_line(0)
	global_position = _home + FAR
	velocity = Vector3.ZERO
	var ready := HIDE + swaps.size() * pace + 0.15
	_start_plan([[ready, func(): _choosing = true], [ready + PICK, _come_out.bind(false)]])

func _tell_line(which: int) -> void: Net.world_event.rpc("mission_rival", ["say", Story.data().rival.duel[which]])

## A swing, a gadget or a shot came down here.
func host_struck(pos: Vector3, reach: float) -> void:
	if not _choosing:
		return
	for i in 3:
		if ((_spots[i] - pos) * Vector3(1, 0, 1)).length() < reach + 0.7:
			_choosing = false
			_start_plan([[0.25, _come_out.bind(i == _right)]])
			return

func _come_out(found: bool) -> void:
	_hidden = false
	_choosing = false
	global_position = _spots[_right] + Vector3.UP * 0.1
	_choose_target()
	_tell("ghost", [false])
	_tell("out", [found, 4.0])
	_tell_line(2 if found else 1)
	_safe = false
	if found:
		_show_state(State.STAGGER)
		_start_plan([[4.0, func(): _end_turn(0.5)]])
	else:
		_whirl.call_deferred(1.15)
