class_name FoeWave
extends Node3D
## A shockwave: a low ridge that runs outward along the floor. Roll through it.
## The host's copy hurts whoever it passes.

const HALF := 0.42
const SEGMENTS := 72

var _reach := 10.0
var _speed := 9.0
var _damage := 0.0
var _radius := 1.0
var _mesh := MeshInstance3D.new()
var _passed := {}

func _init(reach: float, speed: float, damage: float) -> void:
	_reach = reach
	_speed = speed
	_damage = damage

func _ready() -> void:
	_mesh.material_override = Toy.flat(Color.WHITE)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)

func _physics_process(delta: float) -> void:
	_radius += _speed * delta
	if _radius >= _reach:
		queue_free()
		return
	_rebuild()
	if Net.is_host():
		_host_hurt()

func _host_hurt() -> void:
	for t in Net.world.host_targets():
		var d: float = ((t.pos - global_position) * Vector3(1, 0, 1)).length()
		if absf(d - _radius) < HALF and not _passed.has(t.id) and t.pos.y < global_position.y + 1.0:
			_passed[t.id] = true
			Net.world.host_hurt_player(t.id, _damage, global_position, 7.0)

func _rebuild() -> void:
	# A tent with ink feet; it sinks into the floor at the end of its run.
	var height := 0.55 * smoothstep(0.0, 0.25, (_reach - _radius) / _reach)
	var profile := [[-HALF - 0.12, 0.05, Fx.INK], [-HALF, height * 0.35, Fx.INK], [-HALF, height * 0.35, Color("ff6b4a")], [0.0, height, Color("ffd23f")],
		[HALF, height * 0.35, Color("ff6b4a")], [HALF, height * 0.35, Fx.INK], [HALF + 0.12, 0.05, Fx.INK]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SEGMENTS:
		var a := Vector3(sin(TAU * i / SEGMENTS), 0, cos(TAU * i / SEGMENTS))
		var b := Vector3(sin(TAU * (i + 1) / SEGMENTS), 0, cos(TAU * (i + 1) / SEGMENTS))
		for k in [0, 2, 3, 5]:
			var near: Array = profile[k]
			var far: Array = profile[k + 1]
			for corner in [[a, near], [b, near], [a, far], [b, near], [b, far], [a, far]]:
				st.set_color(corner[1][2].srgb_to_linear())
				st.add_vertex(corner[0] * maxf(_radius + corner[1][0], 0.0) + Vector3.UP * corner[1][1])
	_mesh.mesh = st.commit()

func clear() -> void:
	queue_free()
