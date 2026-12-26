class_name FoeVolley
extends Node3D
## Many slow bolts fired at once, drawn together so big patterns stay cheap.
## Only the host's copy hits; it tells the others which bolt broke.

const RADIUS := 0.42
const HOLD := 0.3          ## seconds the bolts swell where they start, harmless, so nobody standing close is hit out of nowhere

var volley := 0
var _angles := PackedFloat32Array()
var _speed := 5.0
var _life := 3.0
var _damage := 0.0
var _age := -HOLD           ## below zero they still swell
var _gone := {}
var _bolts := MultiMeshInstance3D.new()
var _spots := MultiMeshInstance3D.new()

func _init(number: int, angles: PackedFloat32Array, speed: float, life: float, damage: float) -> void:
	volley = number
	_angles = angles
	_speed = speed
	_life = life
	_damage = damage

func _ready() -> void:
	for pair in [[_bolts, Fx.ball(RADIUS, FoeFx.bolt_ball(Color("ff5fa8"), 0.09))], [_spots, FoeMark.disc_mesh(RADIUS * 1.1, Color(Fx.INK, 0.5))]]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = pair[1]
		many.instance_count = _angles.size()
		pair[0].multimesh = many
		pair[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pair[0].custom_aabb = AABB(Vector3(-25, -6, -25), Vector3(50, 12, 50))
		add_child(pair[0])
	_spots.material_override = Toy.flat(Color.WHITE)
	_place()

func _offset(i: int) -> Vector3:
	return Vector3(sin(_angles[i]), 0, cos(_angles[i])) * (1.6 + _speed * maxf(_age, 0.0))

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _life or _gone.size() >= _angles.size():
		queue_free()
		return
	_place()
	if Net.is_host() and _age >= 0.0:
		_host_hit()

## They are full size just before they fly.
func _grown() -> float:
	return smoothstep(-HOLD, -0.05, _age)

func _place() -> void:
	var size := _grown() * smoothstep(_life, _life - 0.2, _age)
	for i in _angles.size():
		var s := maxf(size, 0.001)
		var at := Vector3.DOWN * 90.0 if _gone.has(i) else _offset(i)
		_bolts.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), at + Vector3.UP * 0.95))
		_spots.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), at + Vector3.UP * 0.08))

func _host_hit() -> void:
	for t in Net.world.host_targets():
		for i in _angles.size():
			var to: Vector3 = (t.pos - global_position - _offset(i)) * Vector3(1, 0, 1)
			if not _gone.has(i) and to.length() < RADIUS + 0.3 and absf(t.pos.y - global_position.y) < 1.5:
				Net.world.host_hurt_player(t.id, _damage, t.pos - _offset(i), 3.0, "magic")
				Net.world_event.rpc("foe_pop", [volley, i])

func pop(i: int) -> void:
	_gone[i] = true
	Fx.dust(get_parent(), global_position + _offset(i) + Vector3.UP * 0.8, Color("ff5fa8"), 5, 0.24)

func clear() -> void:
	for i in _angles.size():
		if not _gone.has(i):
			pop(i)
	queue_free()
