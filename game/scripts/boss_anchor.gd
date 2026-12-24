class_name BossAnchor
extends Node3D
## The Captain's anchor on its chain. Flies along a lane (starts here, runs toward +Z) when the mark
## is full, sticks in the floor at its end, and stays there until he has pulled himself over.

const FLIGHT := 0.2
const LINKS := 16

static var _mesh: Mesh
static var _link: Mesh

var _length := 10.0
var _wait := 1.2
var _stay := 1.5
var _boss: Node3D
var _age := 0.0
var _body: MeshInstance3D
var _chain: Array[MeshInstance3D] = []

func _init(length: float, wait: float, stay: float, boss: Node3D) -> void:
	_length = length
	_wait = wait
	_stay = stay
	_boss = boss

func _ready() -> void:
	if _mesh == null:
		_mesh = Toy.kept("res://scripts/boss_pirate_look.gd").anchor()
		_link = HauntedKit.new().ring(0.17, 0.06, Color("9fb6cc"), Vector3.ZERO, Vector3.ZERO, Vector3(0.8, 1, 1.5)).mesh()
	var mat := BossBits.clay(0.045)
	_body = HauntedKit.put(self, _mesh, mat)
	_body.scale = Vector3.ONE * 2.3
	_body.visible = false
	for i in LINKS:
		_chain.append(HauntedKit.put(self, _link, mat, Vector3.ZERO, false))
		_chain[i].visible = false

func _process(delta: float) -> void:
	_age += delta
	var t := (_age - _wait + FLIGHT) / FLIGHT
	if t < 0.0:
		return
	if _age > _wait + _stay or not is_instance_valid(_boss):
		queue_free()
		return
	var flying := clampf(t, 0.0, 1.0)
	_body.visible = true
	# Its arms go first, and it lands leaning in the floor.
	_body.position = Vector3(0, lerpf(2.4, 0.9, flying), maxf(_length * flying - 2.2, 0.0))
	_body.rotation = Vector3(lerpf(PI / 2, PI / 2 + 0.55, flying), 0, 0)
	var ring := to_local(_body.to_global(Vector3(0, -0.5, 0)))
	var hand := to_local(_boss.global_position) + Vector3.UP * 2.2
	for i in LINKS:
		var part := (i + 0.5) / LINKS
		_chain[i].visible = hand.distance_to(ring) > 1.0
		_chain[i].position = hand.lerp(ring, part) + Vector3.DOWN * sin(part * PI) * 0.5
		_chain[i].rotation = Vector3(0, 0, PI / 2 * (i % 2))

func clear() -> void:
	queue_free()
