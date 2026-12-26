class_name FrozenNotes
extends FoeVolley
## A ring of brass notes that waltzes outward: on every beat they all hop one step and then hang still
## for a moment. That is when to slip between them.

const HOP := 0.55                ## share of a beat they spend moving

static func note() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.3, FrozenKit.GOLD, Vector3.ZERO, Vector3(1.15, 0.85, 0.7), Vector3(0, 0, 0.35))
	kit.tube(0.05, 0.05, 0.75, FrozenKit.GOLD, Vector3(0.27, 0.4, 0))
	kit.ball(0.13, FrozenKit.RED, Vector3(0.4, 0.68, 0), Vector3(1.4, 0.7, 0.6), Vector3(0, 0, -0.6))
	return kit.mesh()

func _ready() -> void:
	_age = -FrozenBeat.BEAT          # they swell for one whole beat and hop off on the next
	super()
	_bolts.multimesh.mesh = HauntedKit.once("frozen_note", note)
	var mat := FoeFx.bolt_ball(Color.WHITE, 0.08)
	mat.set_shader_parameter("vertex_tint", true)
	CraftThings.twin(mat, true, 0.25)
	_bolts.material_override = CraftThings.paint_for(_bolts.multimesh.mesh, mat)

func _grown() -> float:
	return smoothstep(-FrozenBeat.BEAT, -0.1, _age)

func _offset(i: int) -> Vector3:
	var beats := maxf(_age, 0.0) / FrozenBeat.BEAT
	var steps := floorf(beats) + smoothstep(0.0, HOP, fposmod(beats, 1.0))
	return LevelPlan.toward(_angles[i]) * (1.8 + _speed * FrozenBeat.BEAT * steps)

func _place() -> void:
	super()
	var hop := sin(clampf(fposmod(maxf(_age, 0.0) / FrozenBeat.BEAT, 1.0) / HOP, 0.0, 1.0) * PI)
	var size := maxf(_grown() * smoothstep(_life, _life - 0.2, _age), 0.001)
	for i in _angles.size():
		if not _gone.has(i):
			var turn := Basis(Vector3.UP, GameCamera.YAW) * Basis(Vector3.BACK, 0.25 - hop * 0.5)
			_bolts.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * size), _offset(i) + Vector3.UP * (0.8 + hop * 0.45)))
