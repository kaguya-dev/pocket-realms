class_name TableChain
extends Node3D
## A row of dominoes that stand up one after the other and then topple the same way. Only a picture;
## the host decides who gets hurt. All stones are one MultiMesh.

const TALL := 2.7
const APART := 2.2
const WIDE := 2.1
const FALL := 0.16

var _spots: Array = []           ## where each one stands, in the world
var _wait := 1.3                 ## seconds between standing up and falling
var _each := 0.1                 ## and between two of them
var _age := 0.0
var _stones := MultiMeshInstance3D.new()

func _init(spots: Array, wait: float, each: float) -> void:
	_spots = spots
	_wait = wait
	_each = each

func _ready() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = HauntedKit.once("t_big_domino", _stone)
	many.instance_count = _spots.size()
	_stones.multimesh = many
	_stones.material_override = CraftThings.paint_for(many.mesh, DesertKit.clay(0.05))
	_stones.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 12, 60))
	add_child(_stones)
	_pose()

static func _stone() -> Mesh:
	return TableKit.pour(TableKit.domino(LevelKit.new(), TALL, Vector3(0, TALL * 0.5, 0), Basis.IDENTITY.scaled(Vector3(1.4, 1, 1)), 5, 3), HauntedKit.new()).mesh()

func _process(delta: float) -> void:
	_age += delta
	_pose()
	if _age > _wait + _each * _spots.size() + 1.0:
		queue_free()

func _pose() -> void:
	for i in _spots.size():
		var t := _age - i * _each
		var up := clampf(t / 0.25, 0.0, 1.0)
		var over := clampf((t - _wait + FALL) / FALL, 0.0, 1.0)
		var gone := clampf((t - _wait - 0.45) / 0.3, 0.0, 1.0)
		var way := TableChain.way(_spots, i)
		var turn := Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, over * over * PI * 0.47)
		_stones.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * maxf(up * (1.0 - gone), 0.01)), _spots[i] + Vector3.UP * 0.05 - global_position))

## Each stone falls onto the next one.
static func way(spots: Array, i: int) -> Vector3:
	var at := mini(i, spots.size() - 2)
	return (spots[at + 1] - spots[at]).normalized()

func clear() -> void:
	queue_free()
