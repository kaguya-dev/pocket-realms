class_name BossBale
extends Node3D
## A bale of straw that rolls along a marked lane (starts here, runs toward +Z). It waits until the
## mark is full. The host's copy hurts whoever it rolls over.

const ROUND := 1.15
const HALF := 1.25           ## half as wide as the lane, about

static var _straw: Mesh

var _length := 20.0
var _speed := 11.0
var _wait := 1.3
var _damage := 0.0
var _age := 0.0
var _gone := 0.0
var _body: MeshInstance3D
var _hit := {}

func _init(length: float, speed: float, wait: float, damage: float) -> void:
	_length = length
	_speed = speed
	_wait = wait
	_damage = damage

static func straw() -> Mesh:
	var gold := Color("f5c84e")
	var side := Vector3(0, 0, PI / 2)
	var kit := HauntedKit.new().tube(ROUND, ROUND, HALF * 2.0 - 0.2, gold, Vector3.ZERO, side)
	for x: float in [-1.0, 1.0]:
		for i in 3:
			kit.tube(ROUND * (0.92 - i * 0.3), ROUND * (0.92 - i * 0.3), 0.06, gold.darkened(0.22) if i % 2 == 0 else gold.lightened(0.25), Vector3(x * (HALF - 0.1 + i * 0.03), 0, 0), side)
		kit.ring(ROUND, 0.06, Color("c4553a"), Vector3(x * 0.55, 0, 0), side)
	# Loose straws show how fast it rolls.
	for i in 14:
		var a := i * 2.4
		kit.tube(0.07, 0.0, 0.42, gold.lightened(0.15), Vector3((i % 5 - 2) * 0.45, sin(a) * ROUND, cos(a) * ROUND), Vector3(PI / 2 - a, 0, 0))
	return kit.mesh()

func _ready() -> void:
	if _straw == null:
		_straw = straw()
	_body = HauntedKit.put(self, _straw, BossBits.clay(0.06))
	_body.position.y = ROUND
	_body.scale = Vector3.ONE * 0.1
	create_tween().tween_property(_body, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _wait:
		_body.rotation.x = -0.25 * smoothstep(0.0, _wait, _age)       # leans back before it goes
		return
	var step := _speed * smoothstep(-0.1, 0.3, _age - _wait) * delta
	_gone += step
	_body.position.z = _gone
	_body.position.y = ROUND + absf(sin(_gone * 0.9)) * 0.14
	_body.rotation.x += step / ROUND
	if Net.is_host():
		for t in Net.world.host_targets():
			var at := to_local(t.pos)
			if not _hit.has(t.id) and absf(at.x) < HALF + 0.1 and absf(at.z - _gone) < 1.1 and absf(at.y) < 1.8:
				_hit[t.id] = true
				Net.world.host_hurt_player(t.id, _damage, to_global(Vector3(-signf(at.x) * 0.5, 0, _gone - 1.0)), 9.0)
	if _gone >= _length:
		_burst()

func _burst() -> void:
	Fx.dust(Net.world, _body.global_position, Color("ffe08a"), 12, 0.6)
	queue_free()

func clear() -> void:
	_burst()

func covers(pos: Vector3) -> bool:
	var at := to_local(pos)
	return absf(at.x) < HALF + 0.45 and at.z > _gone - 1.6
