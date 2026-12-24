class_name BossZap
extends Node3D
## Lightning along a marked lane (starts here, runs toward +Z). Only a picture; whoever fires it
## does the hurting.

const LIFE := 0.32
const STEP := 1.1

var _length := 5.0
var _age := 0.0
var _layers: Array[MeshInstance3D] = []

func _init(length: float) -> void:
	_length = length

func _ready() -> void:
	var line := PackedVector3Array()
	var many := maxi(ceili(_length / STEP), 2)
	for i in many + 1:
		var loose := 0.0 if i == 0 or i == many else 1.0
		line.append(Vector3(randf_range(-0.42, 0.42) * loose, 1.0 + randf_range(-0.35, 0.45) * loose, _length * i / many))
	for look in [[0.62, Color("4fb8ff", 0.55)], [0.34, Color("9ff4ff")], [0.14, Color.WHITE]]:
		var node := MeshInstance3D.new()
		node.mesh = _bolt(line, look[0])
		node.material_override = Toy.shared_flat(look[1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position.y = look[0] * -0.02
		node.extra_cull_margin = 3.0
		add_child(node)
		_layers.append(node)

## Flat ribbons, one lying and one standing, so it shows from every side.
static func _bolt(line: PackedVector3Array, wide: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size() - 1:
		for side: Vector3 in [Vector3(wide / 2.0, 0, 0), Vector3(0, wide / 2.0, 0)]:
			FoeMark.quad(st, line[i] - side, line[i] + side, line[i + 1] - side, line[i + 1] + side, Color.WHITE)
			FoeMark.quad(st, line[i] + side, line[i] - side, line[i + 1] + side, line[i + 1] - side, Color.WHITE)
	return st.commit()

func _process(delta: float) -> void:
	_age += delta
	visible = fmod(_age, 0.1) < 0.075 or _age < 0.12
	if _age >= LIFE:
		queue_free()

func clear() -> void:
	queue_free()
