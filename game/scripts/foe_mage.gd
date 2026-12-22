extends Enemy
## Doodler: keeps its distance and alternates slow bolts with a lobbed blob that lands on a
## marked circle. Backs away when you come close, so corner it.

const WINDUP := 0.75
const SPEED := 7.5
const BLOB := 1.9
const FLIGHT := 1.15

var _lob_next := false
var _strafe_time := 0.0

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta)
	if to.length() < 5.0 and _rest < 2.2:
		return _walk(-to, data.speed * 1.1, delta)
	if to.length() > 9.5:
		return _walk(to, data.speed, delta)
	if _rest <= 0.0:
		_cast(to)
		return Vector3.ZERO
	_strafe_time -= delta
	if _strafe_time <= 0.0:
		_strafe_time = randf_range(1.0, 2.0)
		_side = -_side
	return _walk(to.cross(Vector3.UP) * _side, data.speed * 0.5, delta)

func _cast(to: Vector3) -> void:
	_show_state(State.WINDUP)
	_cry("foe_windup")
	_tell("charge", [WINDUP])
	if _lob_next:
		_tell("strike", ["Throw", WINDUP, 0.42, 0.55])
		_start_plan([
			[WINDUP, _lob],
			[WINDUP + 0.8, func(): _end_turn(randf_range(1.6, 2.4))],
		])
	else:
		_tell("strike", ["Spellcast_Shoot", WINDUP, 0.25, 0.35])
		var steps := [[WINDUP, _shoot]]
		if world.level >= 4:
			steps.append([WINDUP + 0.35, _shoot])
		steps.append([WINDUP + 0.8, func(): _end_turn(randf_range(1.4, 2.2))])
		_start_plan(steps)
	_lob_next = not _lob_next
	visual.rotation.y = atan2(to.x, to.z)

func _shoot() -> void:
	_show_state(State.ATTACK)
	_choose_target()
	if _target.is_empty():
		return
	var dir := _to_target().normalized()
	visual.rotation.y = atan2(dir.x, dir.z)
	_fire({"dir": dir, "speed": SPEED, "life": 1.9, "radius": 0.35})

func _lob() -> void:
	_show_state(State.ATTACK)
	_choose_target()
	if _target.is_empty():
		return
	var to := _to_target()
	# Owner 0: once the blob flies, breaking the Doodler no longer takes the mark away.
	Net.world_event.rpc("foe_mark", [0, "circle", _target.pos * Vector3(1, 0, 1), 0.0, BLOB, 0.0, FLIGHT])
	_fire({"dir": to.normalized(), "speed": to.length() / FLIGHT, "life": FLIGHT, "radius": 0.0, "lob": 4.5, "splash": BLOB})

func _fire(opts: Dictionary) -> void:
	opts.merge({"from": global_position + Vector3.UP * 1.1, "damage": damage, "team": "foe", "look": "thorn", "push": 4.0})
	world.spawn_shot(opts)
	Net.world_event.rpc("foe_bolt", [world._next_shot - 1])
	_cry("foe_shoot")

func on_show(what: String, d: Array) -> void:
	if what != "charge":
		super(what, d)
		return
	# A bubble of paint swells at the tip of the staff.
	var blob := MeshInstance3D.new()
	blob.mesh = Fx.ball(0.42, FoeFx.ink_ball(Color("d8ff5e"), 0.06))
	blob.position = Vector3(-0.55, 2.7, 0.5)
	blob.scale = Vector3.ONE * 0.1
	visual.add_child(blob)
	var tw := blob.create_tween()
	tw.tween_property(blob, "scale", Vector3.ONE, d[0]).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(blob.queue_free)
