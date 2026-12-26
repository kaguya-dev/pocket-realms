class_name BossScenery
extends Node3D
## A row of paper scenery that stands up along a marked lane (starts here, runs toward +Z) and folds
## down again. It stays out of sight until then, or it would cover the warning. Only a picture; the host decides who gets hurt.

const STAY := 0.5
const PIECE := 2.4

var _length := 1.0
var _wide := 2.5
var _look := 0
var _wait := 1.0
var _age := 0.0
var _many := MultiMeshInstance3D.new()

func _init(length: float, wide: float, look: int, wait: float) -> void:
	_length = length
	_wide = wide
	_look = look % 3
	_wait = wait

func _ready() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = HauntedKit.once("lb_scenery%d" % _look, _cutout.bind(_look))
	multi.instance_count = maxi(roundi(_length / PIECE), 1) * 2
	_many.multimesh = multi
	_many.material_override = CraftThings.paint_for(multi.mesh, BossPaper.clay())
	_many.custom_aabb = AABB(Vector3(-4, -3, -2), Vector3(8, 8, _length + 4))
	add_child(_many)
	_pose()

## One flat piece, PIECE wide along X and standing up from y = 0: waves, trees or battlements.
static func _cutout(which: int) -> Mesh:
	var kit := HauntedKit.new()
	match which:
		0:
			kit.box(Vector3(PIECE, 1.0, 0.09), Color("4f8fc4"), Vector3(0, 0.5, 0))
			for i in 3:
				kit.tube(0.42, 0.42, 0.09, Color("4f8fc4"), Vector3((i - 1) * 0.8, 1.0, 0), Vector3(PI / 2.0, 0, 0)).tube(0.24, 0.24, 0.12, Color("a9d8f0"), Vector3((i - 1) * 0.8 + 0.08, 1.08, 0), Vector3(PI / 2.0, 0, 0))
		1:
			kit.box(Vector3(PIECE, 0.5, 0.09), BossPaper.PINE, Vector3(0, 0.25, 0))
			for i in 2:
				for k in 3:
					kit.tube(0.62 - k * 0.14, 0.0, 0.8, BossPaper.PINE.lightened(0.1 * k), Vector3((i - 0.5) * 1.2, 0.75 + k * 0.42, 0.01 * k), Vector3.ZERO, Vector3(1, 1, 0.07))
		2:
			kit.box(Vector3(PIECE, 1.3, 0.09), Color("e0c48c"), Vector3(0, 0.65, 0))
			for i in 3:
				kit.box(Vector3(0.44, 0.42, 0.09), Color("e0c48c"), Vector3((i - 1) * 0.8, 1.48, 0)).box(Vector3(0.22, 0.46, 0.12), BossPaper.NAVY, Vector3((i - 1) * 0.8, 0.8, 0))
	return kit.box(Vector3(PIECE, 0.1, 0.13), BossPaper.PAPER, Vector3(0, 0.05, 0)).mesh()

func _process(delta: float) -> void:
	_age += delta
	if _age > _wait + STAY + 0.3:
		queue_free()
		return
	_pose()

## Two rows, one behind the other, hinged at the floor.
func _pose() -> void:
	var up := clampf((_age - _wait + 0.06) / 0.14, 0.0, 1.0)
	var down := clampf((_age - _wait - STAY) / 0.25, 0.0, 1.0)
	var turn := lerpf(-PI / 2.0, 0.0, up + 0.18 * sin(up * PI)) - PI / 2.0 * down * down
	_many.visible = up > 0.0
	var half := _many.multimesh.instance_count / 2
	for i in half * 2:
		var back := i / half
		var basis := Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, turn)
		var fit := _length / half / PIECE
		_many.multimesh.set_instance_transform(i, Transform3D(basis * Basis.from_scale(Vector3(fit * 0.98, 0.8 + 0.3 * back, 1)), Vector3((0.6 - 1.2 * back) * -0.5 * _wide * 0.8, 0.1 + 0.03 * back, _length * (i % half + 0.5) / half)))

func clear() -> void:
	queue_free()
