class_name HauntedBats
extends FoeVolley
## A swarm of paper bats. They fly like any volley, but in a curve.

var _curl := 0.0
var _flap := 0.0

func _init(number: int, angles: PackedFloat32Array, speed: float, life: float, damage: float, curl: float) -> void:
	super(number, angles, speed, life, damage)
	_curl = curl

func _ready() -> void:
	super()
	_bolts.multimesh.mesh = HauntedKit.once("bat", bat)
	var mat := FoeFx.bolt_ball(Color.WHITE, 0.07)
	mat.set_shader_parameter("vertex_tint", true)
	_bolts.material_override = CraftThings.paint_for(_bolts.multimesh.mesh, mat)

static func bat() -> Mesh:
	var pink := Color("ff5fa8")
	var kit := HauntedKit.new().ball(0.27, pink)
	for side: float in [-1.0, 1.0]:
		kit.tube(0.1, 0.0, 0.2, pink, Vector3(side * 0.13, 0.27, 0))
		kit.ball(0.05, Color("fff6b0"), Vector3(side * 0.1, 0.06, 0.24))
		kit.ball(0.3, pink.lightened(0.12), Vector3(side * 0.4, 0.08, -0.04), Vector3(1.05, 0.22, 0.75), Vector3(0, 0, side * 0.35))
		kit.ball(0.2, pink.lightened(0.12), Vector3(side * 0.72, 0.1, -0.1), Vector3(1.05, 0.2, 0.75), Vector3(0, 0, -side * 0.35))
	return kit.mesh()

func _offset(i: int) -> Vector3:
	var flown := maxf(_age, 0.0)
	var a := _angles[i] + _curl * flown
	return Vector3(sin(a), 0, cos(a)) * (1.6 + _speed * flown)

func _place() -> void:
	super()
	_flap += 0.4
	var s := maxf(_grown() * smoothstep(_life, _life - 0.2, _age), 0.001)
	var flown := maxf(_age, 0.0)
	for i in _angles.size():
		if not _gone.has(i):
			var a := _angles[i] + _curl * flown + atan2(_curl * (1.6 + _speed * flown), _speed)
			var turn := Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.0 + sin(_flap + i) * 0.22, 1.0, 1.0) * s)
			_bolts.multimesh.set_instance_transform(i, Transform3D(turn, _offset(i) + Vector3.UP * (0.95 + sin(_flap * 0.5 + i) * 0.08)))
