class_name BossSnowball
extends Node3D
## One run of the yeti's snowball along a marked lane (starts here, runs toward +Z). It grows on the
## way. The host's copy hurts whoever it rolls over.

var _length := 20.0
var _from := 1.0             ## radius at the start, and at the end
var _to := 1.2
var _wait := 1.3
var _time := 1.33
var _damage := 0.0
var _last := false
var _age := 0.0
var _gone := 0.0
var _body: MeshInstance3D
var _hit := {}

func _init(length: float, from: float, to: float, wait: float, time: float, damage: float, last: bool) -> void:
	_length = length
	_from = from
	_to = to
	_wait = wait
	_time = time
	_damage = damage
	_last = last

## Packed snow with twigs, a carrot and a lost mitten in it, so that one sees it roll.
static func ball() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(1.0, FrozenKit.SNOW)
	for i in 16:
		var y := 1.0 - (i + 0.5) / 8.0
		var out := Vector3(sin(i * 2.4) * sqrt(1.0 - y * y), y, cos(i * 2.4) * sqrt(1.0 - y * y))
		kit.ball(0.34, FrozenKit.SHADE if i % 3 == 0 else FrozenKit.SNOW, out * 0.78)
	for way: Vector3 in [Vector3(1, 0.2, 0.3), Vector3(-0.6, 0.7, -0.5), Vector3(0.1, -0.8, 0.7)]:
		kit.tube(0.05, 0.03, 0.7, Color("8a5a3c"), way.normalized() * 1.1, Vector3(way.z * 1.5, 0, -way.x * 1.5))
	kit.tube(0.13, 0.0, 0.6, Color("ff8a3d"), Vector3(0, 0.55, 1.05), Vector3(PI / 2 - 0.4, 0, 0))
	kit.ball(0.2, FrozenKit.RED, Vector3(-0.75, -0.3, 0.7), Vector3(1.1, 1.3, 0.7)).ball(0.1, FrozenKit.RED, Vector3(-0.98, -0.2, 0.55))
	return kit.mesh()

func _ready() -> void:
	_body = HauntedKit.put(self, HauntedKit.once("boss_snowball", ball), BossBits.clay(0.06))
	_body.visible = false
	_place(0.0)

func _place(share: float) -> void:
	var size := lerpf(_from, _to, share)
	_body.scale = Vector3.ONE * size
	_body.position = Vector3(0, size, _gone)

func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _wait:
		# The first one is rolled together on the spot; later ones take over from the run before.
		_body.visible = _from < 1.0
		_body.scale = Vector3.ONE * maxf(_from * smoothstep(0.0, _wait * 0.8, _age), 0.05)
		_body.position.y = _body.scale.x
		return
	_body.visible = true
	var share := minf((_age - _wait) / _time, 1.0)
	var step := _length * share - _gone
	_gone += step
	_place(share)
	_body.rotation.x += step / _body.scale.x
	if Net.is_host():
		for t in Net.world.host_targets():
			var at := to_local(t.pos)
			if not _hit.has(t.id) and Vector2(at.x, at.z - _gone).length() < _body.scale.x + 0.25 and absf(at.y) < 2.0:
				_hit[t.id] = true
				Net.world.host_hurt_player(t.id, _damage, to_global(Vector3(-signf(at.x) * 0.5, 0, _gone - 1.0)), 9.0)
	if share >= 1.0:
		_stop()

func _stop() -> void:
	Fx.dust(Net.world, _body.global_position, FrozenKit.SNOW, 26 if _last else 9, 0.7)
	if _last:
		Sound.play("land", global_position, 0.6)
	queue_free()

func clear() -> void:
	queue_free()

func covers(pos: Vector3) -> bool:
	var at := to_local(pos)
	return _age >= _wait and absf(at.x) < _to + 0.6 and at.z > _gone - _to - 0.6 and at.z < _length + _to + 0.5
