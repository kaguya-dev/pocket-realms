class_name LibrarySpikes
extends Node3D
## Folded paper spikes that pop up along a marked lane (starts here, runs toward +Z), one row after the
## other, and fold away again. Only a picture; the host decides who gets hurt. All are one MultiMesh.

const EACH := 0.022
const STAY := 0.6

var _spots: Array = []           ## [place, turn, size, when]
var _age := 0.0
var _many := MultiMeshInstance3D.new()

func _init(length: float, wide: float) -> void:
	var rows := int(length / 0.95)
	for i in rows:
		var across := 2 if i % 2 else 3
		for k in across:
			_spots.append([Vector3((k - (across - 1) * 0.5) * wide * 0.33, 0, 0.5 + i * 0.95), 0.25 * sin(i * 2.3 + k), 0.8 + 0.3 * absf(sin(i * 1.7 + k * 2.0)), i * EACH])

func _ready() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = HauntedKit.once("l_spike", _spike)
	many.instance_count = _spots.size()
	_many.multimesh = many
	CraftThings.wrap(_many, _many.multimesh.mesh, DesertKit.clay(0.045))
	_many.custom_aabb = AABB(Vector3(-3, -1, -1), Vector3(6, 4, 12))
	add_child(_many)
	_pose()

func _process(delta: float) -> void:
	_age += delta
	_pose()
	if _age > STAY + 0.6:
		queue_free()

func _pose() -> void:
	for i in _spots.size():
		var one: Array = _spots[i]
		var t: float = _age - one[3]
		var up := clampf(t / 0.09, 0.0, 1.0) * (1.0 + 0.25 * sin(clampf(t / 0.3, 0.0, 1.0) * PI)) * (1.0 - smoothstep(STAY, STAY + 0.2, t))
		var turn := Basis(Vector3.UP, one[1]) * Basis(Vector3.RIGHT, (1.0 - minf(up, 1.0)) * 1.2)
		_many.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3(one[2], maxf(up, 0.01) * one[2], one[2])), one[0]))

## Two leaves of paper that meet in a point, with a gold fold.
static func _spike() -> Mesh:
	var kit := LevelKit.new()
	var tip := Vector3(0, 1.75, 0)
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			kit.tri(Vector3(0, 0, 0.24 * z), Vector3(0.4 * side, 0, 0), tip, LibraryKit.PAPER.lightened(0.5) if side > 0.0 else Color("bcd4e6"), Vector3(side, 0, z))
			kit.tri(Vector3(0, 0, 0.26 * z), Vector3(0.09 * side, 0, 0.2 * z), tip + Vector3(0, 0.04, 0), LibraryKit.BRASS, Vector3(side, 0, z))
	return TableKit.pour(kit, HauntedKit.new()).mesh()

func clear() -> void:
	queue_free()
