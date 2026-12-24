class_name RollDots
extends Node3D
## Three dots at your own feet: how many rolls you did in a row. They appear from the second one on. When all
## three are lit, the next roll is a short one.

const BACK := 0.95
var _dots: Array[ShaderMaterial] = []
var _left := 0.0

func _init() -> void:
	for i in Player.LONG_ROLLS:
		var dot := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.09
		disc.bottom_radius = 0.09
		disc.height = 0.01
		disc.radial_segments = 14
		disc.rings = 0
		dot.mesh = disc
		var paint := FoeMark.filling(UiKit.CREAM)
		paint.set_shader_parameter("stripes", 0.0)
		dot.material_override = paint
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dot.position = Vector3((i - (Player.LONG_ROLLS - 1) * 0.5) * 0.3, 0.06, BACK)
		add_child(dot)
		_dots.append(paint)
	rotation.y = GameCamera.YAW      # always below the toy on the screen
	visible = false

func show_row(row: int) -> void:
	visible = row >= 2
	_left = Player.ROW_PAUSE
	var lit := mini(row, Player.LONG_ROLLS)
	for i in _dots.size():
		_dots[i].set_shader_parameter("tint", Color(UiKit.CREAM, 0.22) if i >= lit else Color(UiKit.CORAL if row >= Player.LONG_ROLLS else UiKit.CREAM, 0.9))

func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		visible = false
