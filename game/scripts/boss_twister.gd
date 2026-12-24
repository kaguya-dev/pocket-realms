class_name BossTwister
extends Node3D
## A whirlwind that circles through the arena, in and out again. Dots on the floor show the way it
## takes next. This node stands in the middle; the host's copy hurts whoever it touches.

const WIDE := 1.7
const SPEED := 4.3
const AHEAD := 1.5           ## seconds of its way that are shown
const DOTS := 6

var _angle := 0.0
var _way := 1.0
var _wait := 1.4
var _time := 8.0
var _damage := 0.0
var _age := 0.0
var _body: MeshInstance3D
var _dots: Array[MeshInstance3D] = []
var _hit := {}

func _init(angle: float, way: float, wait: float, time: float, damage: float) -> void:
	_angle = angle
	_way = way
	_wait = wait
	_time = time
	_damage = damage

## Where it is after `t` seconds, seen from the middle. It always moves at about the same speed.
static func place(angle: float, way: float, t: float) -> Vector3:
	var far := 7.6 - 4.2 * cos(t * 0.72)         # how far out: 3.4 to 11.8
	# The turn that goes with it, added up in small steps.
	var turn := 0.0
	var step := 0.1
	var at := 0.0
	while at < t:
		turn += minf(step, t - at) * SPEED / (7.6 - 4.2 * cos((at + step * 0.5) * 0.72))
		at += step
	return BossBits.toward(angle + way * turn) * far

static func _funnel() -> Mesh:
	var kit := HauntedKit.new()
	for i in 7:
		var wide := 0.42 + i * 0.2 + (0.12 if i == 6 else 0.0)
		kit.ring(wide, 0.17 + i * 0.022, DesertKit.SAND.lightened(0.2) if i % 2 else DesertKit.PACKED, Vector3(sin(i * 1.7) * 0.14, 0.2 + i * 0.46, cos(i * 1.7) * 0.14), Vector3(0.12 * sin(i * 2.1), 0, 0.12 * cos(i * 2.1)))
		kit.ball(0.15, DesertKit.CREAM, Vector3(sin(i * 2.3) * (wide + 0.15), 0.25 + i * 0.46, cos(i * 2.3) * (wide + 0.15)))
	return kit.mesh()

func _ready() -> void:
	_body = HauntedKit.put(self, HauntedKit.once("boss_twister", _funnel), BossBits.clay(0.06))
	for i in DOTS:
		var dot := MeshInstance3D.new()
		dot.mesh = _dot()
		dot.material_override = Toy.shared_flat(Color.WHITE)
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
		_dots.append(dot)
	_show()

## A red disc with an ink rim, like the other warnings.
static func _dot() -> Mesh:
	return HauntedKit.once("boss_twister_dot", func():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 28:
			var a := BossBits.toward(TAU * i / 28)
			var b := BossBits.toward(TAU * (i + 1) / 28)
			for band in [[0.0, 0.8, Color("ff4460", 0.7)], [0.8, 0.91, Color("fff0d2")], [0.91, 1.0, Fx.INK]]:
				FoeMark.quad(st, a * band[0], b * band[0], a * band[1], b * band[1], band[2])
		return st.commit())

func _physics_process(delta: float) -> void:
	_age += delta
	if _age > _wait + _time:
		Fx.dust(Net.world, _body.global_position, DesertKit.SAND, 14, 0.7)
		queue_free()
		return
	_show()
	if _age >= _wait and Net.is_host():
		var here := _body.global_position
		for t in Net.world.host_targets():
			if ((t.pos - here) * Vector3(1, 0, 1)).length() < WIDE and absf(t.pos.y - here.y) < 2.0 and _age > _hit.get(t.id, -9.0) + 1.2:
				_hit[t.id] = _age
				Net.world.host_hurt_player(t.id, _damage, here, 8.0)

func _show() -> void:
	var t := maxf(_age - _wait, 0.0)
	var grown := smoothstep(0.0, _wait, _age) * smoothstep(_wait + _time, _wait + _time - 0.3, _age)
	_body.position = place(_angle, _way, t)
	_body.scale = Vector3.ONE * maxf(grown, 0.05) * 1.1
	_body.rotation.y = -_way * _age * 13.0
	# The dots stay where they are; the wind runs over them, and new ones appear in front.
	var gap := AHEAD / DOTS
	var first := ceilf(t / gap)
	for i in DOTS:
		var when := (first + i) * gap
		_dots[i].visible = when < _time
		_dots[i].position = place(_angle, _way, when) + Vector3.UP * (0.08 + i * 0.004)
		_dots[i].scale = Vector3.ONE * (0.85 * smoothstep(t + AHEAD + 0.05, t + AHEAD - 0.4, when) * smoothstep(0.0, 0.4, _age) + 0.01)

func clear() -> void:
	queue_free()

func covers(pos: Vector3) -> bool:
	var at := pos - global_position
	var t := maxf(_age - _wait, 0.0)
	for i in 6:
		if t + i * 0.2 < _time and ((place(_angle, _way, t + i * 0.2) - at) * Vector3(1, 0, 1)).length() < WIDE + 0.5:
			return true
	return false
