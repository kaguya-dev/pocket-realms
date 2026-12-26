class_name BossTrench
extends Node3D
## A trench that opens along a marked lane (starts here, runs toward +Z) and stays open for a while.
## The host's copy hurts whoever stands there when it opens, and a little whoever walks in later.

const EVERY := 0.8           ## seconds between two bites
const HOP := 0.55           ## who runs straight across isn't bitten

var _length := 20.0
var _wide := 2.7
var _wait := 1.35
var _stay := 3.4
var _damage := 0.0
var _age := 0.0
var _landed := false
var _pit := Node3D.new()
var _bitten := {}
var _grit := DesertKit.SAND

func _init(length: float, wide: float, wait: float, stay: float, damage: float) -> void:
	_length = length
	_wide = wide
	_wait = wait
	_stay = stay
	_damage = damage

func _ready() -> void:
	add_child(_pit)
	_pit.visible = false
	var floor_ := MeshInstance3D.new()
	floor_.mesh = _hole()
	floor_.material_override = FoeMark.paint()
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_.position.y = 0.06
	_pit.add_child(floor_)
	_add_edge()

## Heaps of dug-out sand along both sides.
func _add_edge() -> void:
	var heaps := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = DesertKit.mound()
	multi.instance_count = maxi(int(_length / 1.5), 1) * 2
	for i in multi.instance_count:
		var size := 0.42 + 0.16 * absf(sin(i * 2.7))
		var at := Vector3((_wide * 0.5 + 0.12) * (1 if i % 2 else -1), 0.0, (i / 2 + 0.5) * _length * 2.0 / multi.instance_count)
		multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3(size, size * 0.9, size)), at))
	heaps.multimesh = multi
	CraftThings.wrap(heaps, heaps.multimesh.mesh, DesertKit.clay(0.05))
	heaps.custom_aabb = AABB(Vector3(-4, -2, -2), Vector3(8, 5, _length + 4))
	_pit.add_child(heaps)

## Dark in the middle, with a red rim: don't step in it.
func _hole() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := _wide * 0.5
	var bands := [[-half, -half + 0.16, Color("ff4b4b")], [-half + 0.16, -half * 0.5, Color("9a5c34")], [-half * 0.5, half * 0.5, Color("5f3526")], [half * 0.5, half - 0.16, Color("9a5c34")], [half - 0.16, half, Color("ff4b4b")]]
	var parts := ceili(_length)
	for i in parts:
		var a := _length * i / parts
		var b := _length * (i + 1) / parts
		for band in bands:
			FoeMark.quad(st, Vector3(band[0], 0, a), Vector3(band[1], 0, a), Vector3(band[0], 0, b), Vector3(band[1], 0, b), band[2])
	return st.commit()

func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _wait:
		return
	if not _landed:
		_open()
	if _age > _wait + _stay:
		queue_free()
	elif Net.is_host():
		for t in Net.world.host_targets():
			if not _in(t.pos, -0.1) or absf(t.pos.y - global_position.y) > 0.8:
				_bitten.erase(t.id)
			elif not _bitten.has(t.id):
				_bitten[t.id] = _age + HOP - EVERY       # just stepped in
			elif _age > _bitten[t.id] + EVERY:
				_bitten[t.id] = _age
				Net.world.host_hurt_player(t.id, _damage * 0.3)

func _open() -> void:
	_landed = true
	if Net.is_host():
		BossBits.hurt_lane(Net.world, global_position, rotation.y, _length, _wide, _damage, 7.0)
		for t in Net.world.host_targets():
			_bitten[t.id] = _age + 0.4       # time to walk out
	for i in 5:
		Fx.dust(Net.world, to_global(Vector3(0, 0, _length * (i + 0.5) / 5.0)), _grit, 8, 0.6)
	_pit.visible = true
	_pit.scale = Vector3(0.1, 1, 1)
	var tw := create_tween()
	tw.tween_property(_pit, "scale:x", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(_stay - 0.55, 0.01))
	tw.tween_property(_pit, "scale:x", 0.05, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## `more` metres wider than it looks.
func _in(pos: Vector3, more: float) -> bool:
	var at := to_local(pos)
	return absf(at.x) < _wide * 0.5 * _pit.scale.x + more and at.z > -more and at.z < _length + more

func clear() -> void:
	queue_free()

func covers(pos: Vector3) -> bool:
	return _landed and _in(pos, 0.4)
