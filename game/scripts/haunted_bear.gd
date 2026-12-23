extends "res://scripts/foe_brute.gd"
## Mummy Bear: slow and hard to stop. Up close he pounds a circle, like any brute. From further
## away he throws his bandage along a lane; if it catches you, it pulls you to him.

const LASH := 8.5
const LASH_WIDE := 1.7
const LASH_WINDUP := 1.0

var _parts: HauntedBearLook
var _lash_wait := 1.5
var _strip: Node3D

func _build_visual() -> void:
	super()
	_parts = HauntedBearLook.new(visual)

func on_show(what: String, d: Array) -> void:
	if what != "lash":
		super(what, d)
		return
	# The bandage shoots out, then snaps back.
	if _strip:
		_strip.queue_free()
	_strip = Node3D.new()
	add_child(_strip)
	_strip.position.y = 1.0
	_strip.rotation.y = d[0]
	var mat := FoeFx.ink_ball(Color.WHITE, 0.05)
	mat.set_shader_parameter("vertex_tint", true)
	var band := HauntedKit.put(_strip, HauntedKit.once("lash", _build_strip), mat)
	band.scale.z = 0.05
	var tw := _strip.create_tween()
	tw.tween_property(band, "scale:z", d[1], 0.09)
	tw.tween_interval(0.16)
	tw.tween_property(band, "scale:z", 0.05, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_strip.hide)

## One metre of bandage in many pieces, because the world curves under it.
func _build_strip() -> Mesh:
	return HauntedKit.new().sheet(func(u: float, v: float) -> Vector3: return Vector3((0.5 - u) * 0.62, sin(v * 26.0) * 0.07, v),
		func(_u: float, v: float) -> Color: return HauntedBearLook.WRAP if int(v * 16.0) % 2 else HauntedBearLook.WRAP_SHADE, 2, 32).mesh()

func _host_move(delta: float) -> Vector3:
	_lash_wait = maxf(_lash_wait - delta, 0.0)
	var to := _to_target()
	if _lash_wait <= 0.0 and to.length() > 4.0 and to.length() < LASH - 0.5 and _way_is_free(to) and _ask_turn():
		_lash(to)
		return Vector3.ZERO
	return super(delta)

func _way_is_free(to: Vector3) -> bool:
	var from := global_position + Vector3.UP * 0.8
	return _ray(from, from + to).is_empty()

func _lash(to: Vector3) -> void:
	var yaw := atan2(to.x, to.z)
	_lash_wait = randf_range(5.0, 8.0)
	visual.rotation.y = yaw
	_show_state(State.WINDUP)
	_mark("lane", global_position, yaw, LASH, LASH_WIDE, LASH_WINDUP)
	_tell("strike", ["Throw", LASH_WINDUP, 0.42, 0.55])
	_cry("foe_windup")
	_start_plan([
		[LASH_WINDUP, _catch.bind(yaw)],
		[LASH_WINDUP + 1.5, _stand_up],
	])

func _catch(yaw: float) -> void:
	_show_state(State.ATTACK)
	_tell("lash", [yaw, LASH])
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	for t in world.host_targets():
		var at: Vector3 = (t.pos - global_position) * Vector3(1, 0, 1)
		var along := at.dot(dir)
		if along > 0.0 and along < LASH and absf(at.cross(dir).y) < LASH_WIDE * 0.5 + 0.15 and absf(t.pos.y - global_position.y) < 2.0:
			# Pushed from behind, so it lands next to him.
			world.host_hurt_player(t.id, damage * 0.5, t.pos + dir, minf(along * 2.0, 12.0))
