class_name FutureSweep
extends Node3D
## Lasers that turn around the boss like the hands of a clock. First they are marked on the
## floor, and a pale wedge with arrows always shows where they go next. Walk along or roll through.
## The host's copy hurts whoever they touch.

const WIDTH := 1.1
const AHEAD := 0.75          ## how far the wedge reaches ahead of the laser, in radians
const AGAIN := 1.0           ## seconds before the same player can be hit again

var _home := Vector3.ZERO    ## middle of the arena
var _reach := 13.6
var _arms := 1
var _turn := 0.6             ## radians per second; the sign is the direction
var _warn := 1.3
var _last := 5.0
var _damage := 0.0
var _age := 0.0
var _beams: Array[FutureBeam] = []
var _hit := {}

func _init(home: Vector3, reach: float, arms: int, turn: float, warn: float, last: float, damage: float) -> void:
	_home = home
	_reach = reach
	_arms = arms
	_turn = turn
	_warn = warn
	_last = last
	_damage = damage

func _ready() -> void:
	for i in _arms:
		var arm := Node3D.new()
		arm.rotation.y = i * TAU / _arms
		add_child(arm)
		var length := _length(arm)
		var mark := FoeMark.new("lane", length, WIDTH, _warn)
		arm.add_child(mark)
		var wedge := MeshInstance3D.new()
		wedge.mesh = _wedge(length, signf(_turn))
		wedge.material_override = Toy.shared_flat(Color.WHITE)
		wedge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wedge.position.y = 0.05
		arm.add_child(wedge)
		var beam := FutureBeam.new(length, WIDTH)
		beam.set_process(false)
		beam.visible = false
		arm.add_child(beam)
		beam.set_process(false)
		_beams.append(beam)

func _length(arm: Node3D) -> float:
	var dir := arm.global_basis.z
	var from := (global_position - _home) * Vector3(1, 0, 1)
	var along := from.dot(dir)
	return maxf(-along + sqrt(maxf(along * along - from.length_squared() + _reach * _reach, 0.0)), 1.0)

func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _warn:
		return
	var on := _age - _warn
	if on >= _last:
		queue_free()
		return
	# It starts and stops gently, so nobody standing beside it gets surprised.
	rotation.y += _turn * smoothstep(0.0, 0.5, on) * delta
	var thick := smoothstep(0.0, 0.15, on) * smoothstep(_last, _last - 0.25, on) * (1.0 + 0.1 * sin(_age * 40.0))
	for beam in _beams:
		var length := _length(beam.get_parent())
		beam.visible = true
		beam.stretch(length, thick)
		if Net.is_host():
			_host_hurt(beam.get_parent().global_rotation.y, length)

func _host_hurt(yaw: float, length: float) -> void:
	for t in Net.world.host_targets():
		var to: Vector3 = ((t.pos - global_position) * Vector3(1, 0, 1)).rotated(Vector3.UP, -yaw)
		if absf(to.x) < WIDTH / 2.0 + 0.1 and to.z > 0.5 and to.z < length and _age > _hit.get(t.id, -9.0) + AGAIN:
			_hit[t.id] = _age
			# Throws you out behind the laser, not along in front of it.
			var from: Vector3 = t.pos + Vector3(signf(_turn), 0, 0).rotated(Vector3.UP, yaw)
			Net.world.host_hurt_player(t.id, _damage, from, 7.0, "magic")

func clear() -> void:
	queue_free()

static func _wedge(length: float, side: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 8
	var rings := 10
	for i in steps:
		for k in rings:
			var spot := func(u: int, v: int) -> Vector3:
				var a := side * AHEAD * u / steps
				return Vector3(sin(a), 0, cos(a)) * lerpf(1.6, length, float(v) / rings)
			var fade := Color("ff5f8f", 0.42 * (1.0 - float(i) / steps))
			FoeMark.quad(st, spot.call(i, k), spot.call(i + 1, k), spot.call(i, k + 1), spot.call(i + 1, k + 1), fade)
	# Arrows that point the way it turns.
	for r: float in [4.0, 7.5, 11.0]:
		if r < length - 0.5:
			var a := side * (0.18 + 0.9 / r)
			var mid := Vector3(sin(a), 0, cos(a)) * r + Vector3.UP * 0.02
			var go := Vector3(cos(a), 0, -sin(a)) * side
			var out := Vector3(sin(a), 0, cos(a))
			for wing: float in [-0.75, 0.75]:
				FoeMark.quad(st, mid + go * 0.5, mid + out * wing - go * 0.25, mid, mid + out * wing - go * 0.75, Color("fff0d2", 0.9))
	return st.commit()
