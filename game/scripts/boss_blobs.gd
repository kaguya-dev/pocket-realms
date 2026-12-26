class_name BossBlobs
extends Node3D
## Drops of ink that leap from one place to another and splash. Only a picture; the host decides who
## gets hurt. `hops` are [from, to, radius]. All drops are one MultiMesh.

const AIR := 0.85               ## seconds of flight, at the end of the warning

var _hops: Array = []
var _wait := 1.0
var _age := 0.0
var _drops := MultiMeshInstance3D.new()

func _init(hops: Array, wait: float) -> void:
	_hops = hops
	_wait = maxf(wait, AIR + 0.01)

func _ready() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = HauntedKit.once("lb_blob", _drop)
	many.instance_count = _hops.size()
	_drops.multimesh = many
	_drops.material_override = CraftThings.paint_for(many.mesh, BossPaper.clay())
	_drops.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 20, 60))
	global_position = _hops[0][1]        # the box above lies around it
	add_child(_drops)
	_pose()

## 1 m of ink with two eyes that look where it goes, toward +Z.
static func _drop() -> Mesh:
	var kit := HauntedKit.new().ball(0.5, BossPaper.WET, Vector3.ZERO, Vector3(1, 0.92, 1)).ball(0.16, BossPaper.SHINE, Vector3(-0.2, 0.34, 0.12), Vector3(1.3, 0.6, 1))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.15, Color.WHITE, Vector3(side * 0.18, 0.1, 0.42), Vector3(1, 1.15, 0.6)).ball(0.07, HauntedKit.INK, Vector3(side * 0.17, 0.09, 0.51), Vector3(1, 1.2, 0.5))
		kit.ball(0.1, BossPaper.WET, Vector3(side * 0.46, -0.2, -0.18))
	return kit.mesh()

func _process(delta: float) -> void:
	_age += delta
	if _age >= _wait:
		for i in _hops.size():
			if i < 6:
				Fx.dust(get_parent(), _hops[i][1], BossPaper.SHINE, 7, 0.5)
		FoeFx.add(get_parent(), get_meta("owner"), BossPrint.new(_hops.map(func(h): return ["circle", h[1], 0.0, h[2] * 0.86, 0.0]), 0.0), Vector3.ZERO)
		queue_free()
		return
	_pose()

func _pose() -> void:
	var t := clampf((_age - _wait + AIR) / AIR, 0.0, 1.0)
	for i in _hops.size():
		var from: Vector3 = _hops[i][0]
		var to: Vector3 = _hops[i][1]
		var size: float = _hops[i][2] * 0.85 * smoothstep(0.0, 0.3, _age)
		var stretch := 1.0 + 0.35 * sin(t * PI)
		var turn := Basis(Vector3.UP, BossBits.yaw_of(to - from + Vector3(0, 0, 0.001)))
		var at := from.lerp(to, t) + Vector3.UP * (size * 0.4 + sin(t * PI) * (3.0 + size))
		_drops.multimesh.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * maxf(size, 0.01)) * Basis.from_scale(Vector3(1.0 / stretch, stretch, 1.0 / stretch)), at - global_position))

func clear() -> void:
	queue_free()
