class_name BossPage
extends Node3D
## A page as big as half the hall. It lifts off one side and comes down on the other, the side toward
## +Z. Only a picture; the host decides who gets hurt.

const LIFT := 0.7                  ## seconds from lying to lying
const ACROSS := 14
const OUT := 14
const SHEET := Color("d9ccb0")      ## darker than other paper: so much white would blind
const INK := Color("a08a78")

var _wait := 1.0
var _reach := 13.2
var _age := 0.0
var _down := false
var _sheet := MeshInstance3D.new()
var _paint: ShaderMaterial
var _index := PackedInt32Array()
var _colors := PackedColorArray()

func _init(wait: float, reach := 13.2) -> void:
	_reach = reach
	_wait = maxf(wait, LIFT + 0.01)

func _ready() -> void:
	_paint = DesertKit.clay(0.0)
	_paint.next_pass = null
	_sheet.material_override = _paint
	_sheet.custom_aabb = AABB(Vector3(-17, -4, -17), Vector3(34, 21, 34))
	_sheet.visible = false
	add_child(_sheet)
	for back in 2:
		var first := back * (ACROSS + 1) * (OUT + 1)
		for i in ACROSS + 1:
			for k in OUT + 1:
				_colors.append(INK if (k in [4, 6, 8, 10] and i > 2 and i < ACROSS - 2) else SHEET)
		for i in ACROSS:
			for k in OUT:
				var a := first + i * (OUT + 1) + k
				var b := a + OUT + 1
				_index.append_array([a, b, a + 1, b, b + 1, a + 1] if back else [a, a + 1, b, b, a + 1, b + 1])
	_bend(0.0)

func _process(delta: float) -> void:
	_age += delta
	var t := (_age - _wait + LIFT) / LIFT
	_sheet.visible = t > 0.0
	if t <= 0.0:
		return
	if t < 1.0:
		_bend(smoothstep(0.0, 1.0, t) * 0.55 + t * t * 0.45)
	elif not _down:
		_down = true
		_bend(1.0)
		var tw := create_tween()
		tw.tween_interval(0.18)
		tw.tween_property(_sheet, "scale", Vector3(1.0, 1.0, 0.02), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)

## 0 lies on the far side, 1 on this one. On its way it bends like paper: the edge comes last.
func _bend(t: float) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for back in 2:
		for i in ACROSS + 1:
			var x := (float(i) / ACROSS * 2.0 - 1.0) * _reach
			var far := sqrt(maxf(_reach * _reach - x * x, 0.0))
			var at := Vector3(x, 0.14, 0)
			for k in OUT + 1:
				var v := float(k) / OUT
				var turn := PI * clampf(t * 1.35 - v * 0.35, 0.0, 1.0)
				var way := Vector3(0, sin(turn), -cos(turn))
				if k:
					at += way * far / OUT
				verts.append(at + Vector3.UP * 0.02 * back)
				normals.append(Vector3(0, cos(turn), sin(turn)) * (1.0 if back == 0 else -1.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_sheet.mesh = mesh

func clear() -> void:
	queue_free()
