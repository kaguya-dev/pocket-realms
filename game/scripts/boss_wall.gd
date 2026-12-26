class_name BossWall
extends Node3D
## A row of sandstone blocks that shoots up along a full lane (starts here, runs toward +Z) and sinks
## back. Only a picture; the host decides who gets hurt.

const STAY := 0.5

var _length := 1.0
var _wide := 3.0
var _age := 0.0
var _many := MultiMeshInstance3D.new()

func _init(length: float, wide: float) -> void:
	_length = length
	_wide = wide

func _ready() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = HauntedKit.once("boss_wall", _block)
	multi.instance_count = maxi(roundi(_length / 1.9), 1)
	_many.multimesh = multi
	CraftThings.wrap(_many, _many.multimesh.mesh, BossBits.clay(0.05))
	_many.custom_aabb = AABB(Vector3(-3, -4, -2), Vector3(6, 9, _length + 4))
	add_child(_many)
	_place()

## One block, 1 m wide, 1.9 long and 2 high, with a picture cut into both sides.
static func _block() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.9, 2.0, 1.8), DesertKit.PACKED, Vector3(0, 1.0, 0)).box(Vector3(1.0, 0.3, 1.88), DesertKit.SAND.lightened(0.12), Vector3(0, 2.0, 0))
	for side: float in [-1.0, 1.0]:
		var x := side * 0.46
		kit.tube(0.3, 0.3, 0.05, DesertKit.TEAL, Vector3(x, 1.3, 0), Vector3(0, 0, PI / 2)).tube(0.14, 0.14, 0.07, DesertKit.SUN, Vector3(x, 1.3, 0), Vector3(0, 0, PI / 2))
		kit.box(Vector3(0.05, 0.12, 1.2), DesertKit.SHADE, Vector3(x, 0.65, 0))
	return kit.mesh()

func _process(delta: float) -> void:
	_age += delta
	if _age > STAY + 0.75:
		queue_free()
		return
	_place()

## The blocks come up one after the other, so the wall runs along its lane.
func _place() -> void:
	var count := _many.multimesh.instance_count
	for i in count:
		var t := _age - 0.12 * i / count
		var up := smoothstep(0.0, 0.1, t) + 0.12 * sin(clampf(t / 0.25, 0.0, 1.0) * PI)
		up *= 1.0 - smoothstep(STAY, STAY + 0.45, t)
		_many.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(_wide * 0.86, 1, _length / count / 1.9)), Vector3(0, -2.3 + 2.3 * up, _length * (i + 0.5) / count)))

func clear() -> void:
	queue_free()
