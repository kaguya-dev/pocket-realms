extends FrozenFoe
## Snowblower: a snowman inside a big brass horn. He stays away from you and plays two tunes: three
## snowballs that land one beat apart, each where you stood when it flew, and one long icy blast.

const BALL := 1.55
const FLIGHT := FrozenBeat.BEAT * 2.0
const LEAST := 0.7
const BLAST := 7.4
const BLAST_ARC := 48.0
const BLAST_LEAST := 0.9

static var _last_blast := -9.0   ## when any of them blew, so two never sweep the same floor

var _blast_next := false
var _strafe_time := 0.0
var _hop := randf() * 3.0

func _process(delta: float) -> void:
	super(delta)
	visual.waddle = 0.0
	if state == State.DEAD:
		return
	# He has no feet, so he hops.
	_hop = _hop + delta * 7.0 if state == State.WALK else 0.0
	parts.toy.position.y = absf(sin(_hop)) * 0.24

func on_show(what: String, d: Array) -> void:
	match what:
		"breathe": parts.breathe(d[0])
		"toot": parts.toot()
		"ball":
			parts.toot()
			if world._shots.has(d[0]):
				_wrap(world._shots[d[0]]._ball)
		"blast":
			parts.toot()
			for i in 3:
				for k in 5:
					var way := LevelPlan.toward(d[0] + deg_to_rad(BLAST_ARC) * (k / 4.0 - 0.5) * 0.85)
					Fx.dust(world, global_position + way * (1.8 + i * 2.2), FrozenKit.SNOW if (i + k) % 2 else Color("bfeaff"), 4, 0.42 + i * 0.1)
				await get_tree().create_timer(0.05).timeout
		_: super(what, d)

func _show_death() -> void:
	super()
	parts.melt()

## Turns a flying spark into a snowball with a red berry in it.
static func _wrap(ball: MeshInstance3D) -> void:
	ball.mesh = HauntedKit.once("frozen_snowball", func():
		return HauntedKit.new().ball(0.34, FrozenKit.SNOW).ball(0.16, FrozenKit.SHADE, Vector3(0.2, 0.12, 0.12)).ball(0.13, FrozenKit.SHADE, Vector3(-0.18, -0.14, 0.16)).ball(0.08, FrozenKit.RED, Vector3(0, 0.26, -0.2)).mesh())
	var mat := FoeFx.ink_ball(Color.WHITE, 0.05)
	mat.set_shader_parameter("vertex_tint", true)
	CraftThings.wrap(ball, ball.mesh, mat)

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta)
	if to.length() < 4.6 and _rest < 2.2 and _rest > 0.0:
		return _walk(-to, data.speed * 1.1, delta)
	if to.length() > 9.5:
		return _walk(to, data.speed, delta)
	if _rest <= 0.0:
		if _blast_next and to.length() < BLAST - 0.6 and absf(world.now() - _last_blast) > 2.5:
			_blast(to)
		else:
			_throw()
		return Vector3.ZERO
	_strafe_time -= delta
	if _strafe_time <= 0.0:
		_strafe_time = randf_range(1.0, 2.0)
		_side = -_side
	return _walk(to.cross(Vector3.UP) * _side, data.speed * 0.5, delta)

func _throw() -> void:
	_blast_next = true
	var first := _on_beat(LEAST)
	_show_state(State.WINDUP)
	_tell("breathe", [first])
	_cry("foe_windup")
	var steps := []
	for i in 3:
		steps.append([first + i * FrozenBeat.BEAT, _ball])
	steps.append([steps[-1][0] + 0.9, func(): _end_turn(randf_range(1.3, 2.1))])
	_start_plan(steps)

func _ball() -> void:
	_show_state(State.ATTACK)
	_choose_target()
	if _target.is_empty():
		return
	var spot: Vector3 = _target.pos * Vector3(1, 0, 1)
	var to := (spot - global_position) * Vector3(1, 0, 1)
	visual.rotation.y = atan2(to.x, to.z)
	# Owner 0: once it flies, breaking him no longer takes the mark away.
	Net.world_event.rpc("foe_mark", [0, "circle", spot, 0.0, BALL, 0.0, FLIGHT])
	world.spawn_shot({"from": global_position + Vector3.UP * 2.2, "dir": to.normalized(), "speed": to.length() / FLIGHT, "life": FLIGHT, "radius": 0.0,
		"lob": 4.0, "splash": BALL, "damage": damage, "team": "foe", "look": "spark", "push": 4.0})
	_tell("ball", [world._next_shot - 1])
	_cry("foe_shoot")

func _blast(to: Vector3) -> void:
	_blast_next = false
	_last_blast = world.now()
	var yaw := atan2(to.x, to.z)
	var hit := _on_beat(BLAST_LEAST)
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("fan", global_position, yaw, BLAST, BLAST_ARC, hit)
	_tell("breathe", [hit])
	_cry("foe_windup")
	_start_plan([
		[hit, func():
			_show_state(State.ATTACK)
			_tell("blast", [yaw])
			_hurt_wedge(global_position, yaw, BLAST, BLAST_ARC, damage, 11.0)],
		[hit + 1.0, func(): _end_turn(randf_range(1.6, 2.4))],
	])
