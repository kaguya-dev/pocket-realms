class_name FoeWave
extends Node3D
## A shockwave: a low ridge that runs outward along the floor. Roll through it.
## The host's copy hurts whoever it passes.

const HALF := 0.42
const HOLD := 0.3          ## seconds the ridge rises where it starts, harmless, before it runs
const SEGMENTS := 72

static var _ring: Mesh

var _reach := 10.0
var _speed := 9.0
var _damage := 0.0
var _radius := 1.0
var _held := 0.0
var _mesh := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _passed := {}

func _init(reach: float, speed: float, damage: float) -> void:
	_reach = reach
	_speed = speed
	_damage = damage

func _ready() -> void:
	if _ring == null:
		_ring = _build()
	_mesh.mesh = _ring
	_mat.shader = preload("res://shaders/wave.gdshader")
	_mat.set_shader_parameter("stripes", float(FoeMark.patterns()))
	_mat.next_pass = FoeFx.seen_through()
	_mesh.material_override = _mat
	_mesh.custom_aabb = AABB(Vector3(-_reach - 1.0, -6, -_reach - 1.0), Vector3(_reach * 2.0 + 2.0, 8, _reach * 2.0 + 2.0))
	_show()
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)

func _physics_process(delta: float) -> void:
	if _held < HOLD:
		_held += delta
		_show()
		return
	_radius += _speed * delta
	if _radius >= _reach:
		queue_free()
		return
	_show()
	if Net.is_host():
		_host_hurt()

func _host_hurt() -> void:
	for t in Net.world.host_targets():
		var d: float = ((t.pos - global_position) * Vector3(1, 0, 1)).length()
		if absf(d - _radius) < HALF and not _passed.has(t.id) and t.pos.y < global_position.y + 1.0:
			_passed[t.id] = true
			Net.world.host_hurt_player(t.id, _damage, global_position, 7.0)

## It rises where it starts and sinks into the floor at the end of its run.
func _show() -> void:
	for mat: ShaderMaterial in [_mat, _mat.next_pass]:
		mat.set_shader_parameter("radius", _radius)
		mat.set_shader_parameter("height", 0.55 * smoothstep(0.0, 0.25, (_reach - _radius) / _reach) * smoothstep(0.0, HOLD, _held))

## A tent with ink feet, as the shader expects it: direction, distance from the crest, share of the height.
static func _build() -> Mesh:
	var red := Color("ff6b4a")
	var profile := [[-HALF - 0.12, -1.0, Fx.INK], [-HALF, 0.35, Fx.INK], [-HALF, 0.35, red], [0.0, 1.0, Color("ffd23f")],
		[HALF, 0.35, red], [HALF, 0.35, Fx.INK], [HALF + 0.12, -1.0, Fx.INK]]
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
				st.set_uv(Vector2(corner[1][0], corner[1][1]))
				st.add_vertex(corner[0])
	return st.commit()

func clear() -> void:
	queue_free()
