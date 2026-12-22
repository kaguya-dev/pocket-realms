class_name MusicBox
extends Node3D
## The healing gadget: a little box that plays for six seconds. The host does the healing.

var _time := 0.0

func _init(pos: Vector3, _reach: float) -> void:
	position = pos

func _ready() -> void:
	var box := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3(0.8, 0.6, 0.6)
	box.mesh = cube
	box.position.y = 0.3
	box.material_override = Toy.solid(Color("ff7eb0"))
	add_child(box)
	var key := Toy.wind_up_key(Color("ffc53d"))
	key.position = Vector3(0.4, 0.35, 0)
	key.rotation.y = PI / 2
	add_child(key)

func _process(delta: float) -> void:
	var before := _time
	_time += delta
	scale = Vector3.ONE * (1.0 + sin(_time * 10.0) * 0.06)
	if floori(_time) != floori(before) or before == 0.0:
		Fx.ring(get_parent(), position, 4.5, Color("ff9ec4"))
	if _time > 6.0:
		queue_free()
