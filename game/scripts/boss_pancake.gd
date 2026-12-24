class_name BossPancake
extends Node3D
## A giant pancake that lands on a marked circle, butter side up, and leaves hot syrup there for a
## while. The host's copy hurts whoever is under it, or stands in the syrup.

const FALL := 0.6
const STAY := 3.6
const EVERY := 0.8           ## seconds between two burns

static var _cake: Mesh
static var _syrup := {}

var _radius := 2.1
var _wait := 1.2
var _delay := 0.0
var _damage := 0.0
var _volume := 0.0
var _age := 0.0
var _mark: FoeMark
var _body: MeshInstance3D
var _pool: MeshInstance3D
var _landed := false
var _burnt := {}

func _init(radius: float, seconds: float, delay: float, damage: float, volume: float) -> void:
	_radius = radius
	_wait = seconds
	_delay = delay
	_damage = damage
	_volume = volume

static func cake() -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.92, 1.0, 0.1, Color("b87638"), Vector3(0, 0.05, 0)).tube(1.0, 0.93, 0.12, Color("eeb055"), Vector3(0, 0.15, 0)).tube(0.8, 0.8, 0.02, Color("ffcf80"), Vector3(0, 0.215, 0))
	return kit.box(Vector3(0.36, 0.14, 0.36), Color("ffe96b"), Vector3(0.05, 0.28, 0), Vector3(0, 0.5, 0)).mesh()

func _ready() -> void:
	if _cake == null:
		_cake = cake()
	_body = HauntedKit.put(self, _cake, BossBits.clay(0.06))
	_body.visible = false

func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _delay:
		return
	if not _mark and not _landed:
		_mark = FoeMark.new("circle", _radius, 0.0, _wait)
		add_child(_mark)
	var left := _delay + _wait - _age
	if left > 0.0:
		_body.visible = left < FALL
		_body.position.y = 15.0 * left / FALL
		_body.rotation = Vector3(left * 9.0, left * 2.0, 0)
		_body.scale = Vector3.ONE * _radius * 0.8
	elif not _landed:
		_land()
	elif left > -STAY:
		if Net.is_host():
			_burn()
	else:
		queue_free()

func _land() -> void:
	_landed = true
	var world := Net.world
	if Net.is_host():
		world.host_hurt_area(global_position, _radius, _damage, 7.0)
		for t in world.host_targets():
			_burnt[t.id] = _age + 0.4       # time to walk out
	if _volume > 0.0:
		Sound.play("land", global_position, _volume)
		world.camera.shake(0.07)
	Fx.dust(world, global_position, Color("ffcf80"), 8, 0.4)
	_body.position.y = 0.05
	_body.rotation = Vector3.ZERO
	_pool = MeshInstance3D.new()
	_pool.mesh = _pool_mesh()
	_pool.material_override = Toy.shared_flat(Color.WHITE)
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.position.y = 0.06
	add_child(_pool)
	_pool.scale = Vector3(0.5, 1, 0.5)
	var tw := create_tween()
	tw.tween_property(_pool, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_body, "scale", Vector3(0.62, 0.62, 0.62) * _radius, 0.12)
	tw.tween_interval(STAY - 0.56)
	tw.tween_property(_pool, "scale", Vector3(0.05, 1, 0.05), 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(_body, "scale", Vector3.ONE * 0.05, 0.4)

func _burn() -> void:
	var wide := _radius * _pool.scale.x
	for t in Net.world.host_targets():
		if ((t.pos - global_position) * Vector3(1, 0, 1)).length() < wide - 0.1 and absf(t.pos.y - global_position.y) < 0.8 and _age > _burnt.get(t.id, -9.0) + EVERY:
			_burnt[t.id] = _age
			Net.world.host_hurt_player(t.id, _damage * 0.35)

## Dark syrup with a bright red rim: don't step in it.
func _pool_mesh() -> Mesh:
	if not _syrup.has(_radius):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 40:
			var a := BossBits.toward(TAU * i / 40)
			var b := BossBits.toward(TAU * (i + 1) / 40)
			var edge := [0.0, _radius * 0.6, _radius - 0.32, _radius - 0.13, _radius]
			for k in 4:
				FoeMark.quad(st, a * edge[k], b * edge[k], a * edge[k + 1], b * edge[k + 1], [Color("c4621e", 0.95), Color("e07a26", 0.92), Color("ff4b4b"), Fx.INK][k])
		_syrup[_radius] = st.commit()
	return _syrup[_radius]

func clear() -> void:
	queue_free()

func covers(pos: Vector3) -> bool:
	return _age >= _delay and ((pos - global_position) * Vector3(1, 0, 1)).length() < _radius + 0.4
