class_name BossLadder
extends Node3D
## A library ladder that stands up at the edge of the hall and falls along +Z. Only a picture; the host
## decides who gets hurt. `first` is where its lowest rung comes down.

const RISE := 0.35
const FALL := 0.3
const LIE := 0.55

var _length := 1.0
var _first := 1.0
var _wait := 1.0
var _age := 0.0
var _hinge := Node3D.new()

func _init(length: float, first: float, wait: float) -> void:
	_length = length
	_first = first
	_wait = wait

func _ready() -> void:
	add_child(_hinge)
	var wood := BossPaper.clay()
	for side: float in [-1.0, 1.0]:
		var rail := HauntedKit.put(_hinge, HauntedKit.once("lb_rail", func(): return HauntedKit.new().box(Vector3(0.55, 1.0, 0.34), BossPaper.WALNUT, Vector3(0, 0.5, 0)).mesh()), wood, Vector3(side * (LibraryKeeper.BROAD - LibraryKeeper.RAIL) * 0.5, 0, 0))
		rail.scale.y = _length
	var on := _first
	while on < _length - 0.5:
		HauntedKit.put(_hinge, HauntedKit.once("lb_rung", _rung), wood, Vector3(0, on, 0))
		on += LibraryKeeper.APART
	_pose()

static func _rung() -> Mesh:
	var wide := LibraryKeeper.BROAD - LibraryKeeper.RAIL
	var kit := HauntedKit.new().box(Vector3(wide, 0.95, 0.24), BossPaper.WALNUT.lightened(0.16))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.7, 0.5, 0.46), BossPaper.BRASS, Vector3(side * wide * 0.5, 0, 0))
	return kit.mesh()

func _process(delta: float) -> void:
	_age += delta
	if _age > _wait + LIE + 0.3:
		queue_free()
		return
	_pose()

func _pose() -> void:
	var up := clampf(_age / RISE, 0.0, 1.0)
	var fall := clampf((_age - _wait + FALL) / FALL, 0.0, 1.0)
	var gone := clampf((_age - _wait - LIE) / 0.3, 0.0, 1.0)
	var bounce := sin(clampf((_age - _wait) / 0.22, 0.0, 1.0) * PI) * 0.025
	# It leans back a little before it comes down.
	_hinge.rotation.x = lerpf(-0.12 * smoothstep(0.0, 1.0, _age / maxf(_wait - FALL, 0.1)), PI / 2.0, fall * fall) - bounce
	_hinge.position.y = 0.2 - 0.6 * gone
	_hinge.scale = Vector3(1.0 - 0.9 * gone, maxf(1.0 - pow(1.0 - up, 3.0), 0.02), 1.0)

func clear() -> void:
	queue_free()
