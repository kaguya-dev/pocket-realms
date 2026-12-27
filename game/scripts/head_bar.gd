class_name HeadBar
extends MeshInstance3D
## The small bar over a toy's head. All of them share one square and one material; see health_bar.gdshader.
##   HeadBar.new()              an enemy's: red, with square ends
##   HeadBar.new(color)         a friend's: round ends, in the friend's colour

static var _square: QuadMesh
static var _paint: ShaderMaterial
var _parts := Vector4(-1, -1, -1, -1)

func _init(color := Color.TRANSPARENT) -> void:
	if _square == null:
		_square = QuadMesh.new()
		_square.size = Vector2(1.4, 0.4)
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://shaders/health_bar.gdshader")
		show_patterns(FoeMark.patterns())
	mesh = _square
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	if color.a > 0.0:
		set_instance_shader_parameter(&"kind", 1.0)
		set_instance_shader_parameter(&"tint", color)

static func show_patterns(on: bool) -> void:
	if _paint: _paint.set_shader_parameter("patterns", float(on))

func show_parts(health: float, trail := 0.0, own := 0.0, trick := 0.0) -> void:
	var now := Vector4(health, trail, own, trick)
	var off := (now - _parts).abs()
	if maxf(maxf(off.x, off.y), maxf(off.z, off.w)) > 0.008 or now != _parts and now == now.round():
		_parts = now
		set_instance_shader_parameter(&"parts", now)
