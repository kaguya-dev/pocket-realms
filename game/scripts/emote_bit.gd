class_name EmoteBit
extends MeshInstance3D
## A little paper shape that flies up from a toy: a note, a tear, a Z. Faces the camera and shrinks away.

const PER_TOY := 26              ## never more than this at once around one toy
static var _meshes := {}
static var _paint: ShaderMaterial

var _speed := Vector3.ZERO
var _fall := 0.0
var _size := 1.0
var _long := 1.0
var _age := 0.0
var _spin := 0.0
var _tilt := 0.0

## `way` and `at`: the speed is given as the toy sees it, the place in the world.
static func add(visual: CharacterVisual, shape: String, at: Vector3, way: Vector3, color: Color, size: float, seconds: float, fall: float) -> void:
	if visual.get_children().filter(func(c): return c is EmoteBit).size() >= PER_TOY:
		return
	var bit := EmoteBit.new()
	bit.top_level = true
	bit.mesh = _mesh(shape, color)
	bit.material_override = _material()
	bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bit._speed = visual.global_basis.orthonormalized() * way
	bit._fall = fall
	bit._size = size
	bit._long = seconds
	bit._spin = randf_range(-7.0, 7.0) if shape == "confetti" else 0.0
	bit._tilt = randf() * TAU if shape == "confetti" else atan2(-way.x, way.y) if shape in ["ray", "swish"] else randf_range(-0.25, 0.25)
	visual.add_child(bit)
	bit.global_position = at
	bit._show()

func _process(delta: float) -> void:
	_age += delta
	if _age >= _long:
		queue_free()
		return
	_speed.y -= _fall * delta
	global_position += _speed * delta
	_tilt += _spin * delta
	_show()

func _show() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var part := _age / _long
	var big := _size * smoothstep(0.0, 0.16, part + 0.02) * (1.0 - smoothstep(0.72, 1.0, part))
	global_basis = (camera.global_basis.orthonormalized() * Basis(Vector3.BACK, _tilt)).scaled_local(Vector3.ONE * maxf(big, 0.01))

static func _material() -> ShaderMaterial:
	if _paint == null:
		_paint = Toy.flat(Color.WHITE)
		_paint.render_priority = 3
	return _paint

## The shape in its colour on a slightly larger one in ink, both in one mesh.
static func _mesh(shape: String, color: Color) -> ArrayMesh:
	var key := shape + color.to_html()
	if not _meshes.has(key):
		var points := PackedVector3Array()
		var paints := PackedColorArray()
		for part in EmoteArt.shape(shape):
			for layer: Array in [[HudArt.grown(part, 0.07), Fx.INK], [part, color]]:
				for corner in Geometry2D.triangulate_polygon(layer[0]):
					points.append(Vector3(layer[0][corner].x, -layer[0][corner].y, 0))
					paints.append(Color(layer[1]).srgb_to_linear())
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_COLOR] = paints
		_meshes[key] = ArrayMesh.new()
		_meshes[key].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _meshes[key]
