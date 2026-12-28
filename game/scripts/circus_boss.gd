class_name CircusBoss
extends "res://scripts/desert_knight.gd"
## What the four stars of the Wind-Up Circus share: they come in from above, fall over instead of sinking into sand, leave a heap of
## props behind, and somebody small climbs out of it. "spade" is the blow they inherit, each with their own weapon.

const HIGH := 26.0

var _tip: Tween

func _init() -> void:
	super()
	grit = CircusKit.CREAM
	rubble = "gate_close"

static func warm(stage: Node3D) -> void:
	for what in [CircusClownLook.little(), CircusKit.heap()]: HauntedKit.put(stage, what, DesertKit.clay())

func _build_visual() -> void:
	super()
	_heap.mesh = CircusKit.heap()
	_come_in()

func _come_in() -> void:
	_deep = -HIGH
	visual.position.y = HIGH
	_sink_to(0.0, 0.5, 1.05, Tween.TRANS_QUAD, Tween.EASE_IN)
	_deep_tween.tween_callback(visual.squash.bind(1.8))

# --- Everyone --------------------------------------------------------------------------------

func on_show(what: String, d: Array) -> void:
	match what:
		"toss":           # [what, from, to, seconds, size]
			FoeFx.add(world, id, CircusToss.new(d[0], d[2], d[3], d[4]), d[1])
		"crumble":
			_tilt(1.1, 0.55, Tween.TRANS_BOUNCE, Tween.EASE_OUT)
			visual.squash(1.2)
			visual._loop = ""
			visual.loop("Unarmed_Idle")
			Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 3.4, data.get("tired", "OUT OF BREATH!"), Color("ffe08a"), 120)
			Fx.dust(world, global_position, grit, 24, 0.7)
			Sound.play(rubble, global_position)
			FoeLook.dizzy(self, d[0], 5.0)
		"rebuild":
			_tilt(0.0, 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)
			visual.once("Cheer", 1.2)
			visual.squash(-0.9)
		"phase":
			_tilt(0.0, 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
			super(what, d)
			_bouquets(3 + d[0] * 2)
		_: super(what, d)

## The audience loves a comeback.
func _bouquets(many: int) -> void:
	var plan: LevelPlan = world.realm.plan
	for i in many:
		var luck := fposmod(i * 0.41 + 0.1, 1.0)
		var spot := home + LevelPlan.toward(i * 2.4) * (4.5 + i * 0.7)
		FoeFx.add(world, 0, CircusToss.new("rose", spot, 1.2 + 0.15 * i, 1.2), CircusStand.from(plan, plan.islands[plan.arena], luck))

func _tilt(angle: float, seconds: float, how: Tween.TransitionType, ease: Tween.EaseType) -> void:
	if _tip: _tip.kill()
	_tip = create_tween()
	_tip.tween_property(visual, "rotation:x", -angle, seconds).set_trans(how).set_ease(ease)

func _drop_plan() -> void:
	if not _plan.is_empty() and visual.rotation.x < -0.1 and hp > 0.0: _tell("rebuild")
	velocity = Vector3(0, velocity.y, 0)      # stopped in the middle of a flight they would slide out of the ring
	super()

## Who sat inside: [mesh, what they say].
func _driver() -> Array: return [CircusClownLook.little(), "I only do the parades!"]

func _send_driver_home() -> void:
	var who := Node3D.new()
	add_child(who)
	HauntedKit.put(who, _driver()[0], DesertKit.clay(0.03))
	var front := BossBits.toward(GameCamera.YAW)
	var side := front.cross(Vector3.UP)
	who.rotation.y = GameCamera.YAW
	Fx.pop_text(world, world.bent(global_position) + Vector3.UP * 1.2, tr(_driver()[1]), Color.WHITE, 88)
	var tw := who.create_tween()
	tw.tween_property(who, "position:y", 1.7, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(who, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.5)
	for i in 6:
		var from := front * minf(i, 1.0) + side * 1.1 * i
		var to := front + side * 1.1 * (i + 1)
		tw.tween_method(func(t: float): who.position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 0.6, 0.0, 1.0, 0.22)
	tw.tween_property(who, "scale", Vector3.ONE * 0.03, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

# --- Host: what several of them do -------------------------------------------------------------

func _fresh_target() -> void:
	_target = {}
	_choose_target()

## From the rim to where somebody stands and on to the other rim: [start, yaw, length].
func _lane_through(yaw: float, most := 6.0) -> Array:
	var side := BossBits.toward(yaw + PI / 2.0)
	var off := 0.0 if _target.is_empty() else clampf(side.dot((_target.pos - home) * Vector3(1, 0, 1)), -most, most)
	var line := BossBits.chord(home, arena - 0.4, yaw, off)
	return [line[0], yaw, line[1]]

## Clowns out of a very small car. One after the other: several new toys in a single frame make the game stutter.
func _do_extras() -> void:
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
			world.spawn_enemy("c_extra", spot)])
	steps.append([1.9, _finish_move.bind(0.4)])
	_start_plan(steps)

## Things thrown at marked circles: everybody gets one, the rest go anywhere.
func _shower(what: String, many: int, radius: float, wait: float, strength: float, size: float) -> void:
	_show_state(State.WINDUP)
	var spots := []
	var add := func(spot: Vector3):
		if spots.size() < 12 and spots.all(func(o): return o.distance_to(spot) > radius * 2.0 + 1.3): spots.append(spot)
	for t in world.host_targets(): add.call(_clamped(t.pos, 1.0))
	for i in 24:
		if spots.size() < many: add.call(home + BossBits.toward(randf() * TAU) * sqrt(randf()) * (arena - 2.0))
	for spot: Vector3 in spots:
		_mark("circle", spot, 0.0, radius, 0.0, wait)
		_tell("toss", [what, global_position + Vector3.UP * 3.4, spot, wait, size])
	_also(wait, func():
		_show_state(State.ATTACK)
		for spot: Vector3 in spots:
			Net.world_event.rpc("boom", [spot, radius, "land"])
			world.host_hurt_area(spot, radius, damage * strength, 7.0))
