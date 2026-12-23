class_name FutureBeam
extends Node3D
## A laser that flashes along a marked lane (starts here, runs toward +Z). Only a picture: whoever
## fires it does the hurting.

const LIFE := 0.34

static var _tube: Mesh
static var _strip: Mesh

var _length := 5.0
var _width := 1.0
var _seconds := LIFE
var _age := 0.0
var _layers: Array[MeshInstance3D] = []

func _init(length: float, width: float, seconds := LIFE) -> void:
	_length = length
	_width = width
	_seconds = seconds

func _ready() -> void:
	if _tube == null:
		_tube = _build(8, 1.0)
		_strip = _build(2, 0.0)
	for look in [[_strip, Color("ff5f8f", 0.6), 0.5, 0.1], [_tube, Color("ff3f7f", 0.4), 0.3, 0.55], [_tube, Color("ff8fc0", 0.75), 0.19, 0.55], [_tube, Color("fffbe8"), 0.1, 0.55]]:
		var node := MeshInstance3D.new()
		node.mesh = look[0]
		node.material_override = Toy.shared_flat(look[1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position.y = look[3]
		node.set_meta("thick", look[2])
		node.extra_cull_margin = 3.0
		add_child(node)
		_layers.append(node)
	stretch(_length, 1.0)

## Also used by a beam that stays on: see FutureSweep.
func stretch(length: float, thick: float) -> void:
	_length = length
	for node in _layers:
		var w: float = node.get_meta("thick") * _width * maxf(thick, 0.02)
		node.scale = Vector3(w, minf(w, node.get_meta("thick") * 1.4), length)      # wide ones stay low, so you see over them

func _process(delta: float) -> void:
	_age += delta
	if _age >= _seconds:
		queue_free()
		return
	var t := _age / _seconds
	stretch(_length, (1.25 - t * 0.3 + sin(_age * 70.0) * 0.08) * (1.0 - smoothstep(0.6, 1.0, t)))

func clear() -> void:
	queue_free()

## A tube one metre long and one thick, cut into many rings because the world curves under it.
static func _build(sides: int, tall: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 20:
		for i in sides:
			var a := TAU * i / sides
			var b := TAU * (i + 1) / sides
			var p := Vector3(cos(a), sin(a) * tall, 0)
			var q := Vector3(cos(b), sin(b) * tall, 0)
			FoeMark.quad(st, p + Vector3.BACK * k / 20.0, q + Vector3.BACK * k / 20.0, p + Vector3.BACK * (k + 1) / 20.0, q + Vector3.BACK * (k + 1) / 20.0, Color.WHITE)
	return st.commit()
