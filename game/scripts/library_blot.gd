class_name LibraryBlot
extends Node3D
## A puddle of ink. It doesn't hurt, it sticks: whoever stands in it is slow, toys and foes alike. Every PC
## has its own, so everybody slows down by themselves. It dries up after a while.

const SLOW := 0.6
const STAYS := 5.5
const MOST := 12                 ## puddles at once; the oldest makes room

static var _all: Array[LibraryBlot] = []

var _wait := 0.0                 ## seconds until the ink lands
var _wide := 1.0
var _age := 0.0
var _wet := false

## How fast somebody here can walk.
static func pace(at: Vector3) -> float:
	for blot in _all:
		if blot._wet and at.y < 1.0 and Vector2(at.x - blot.position.x, at.z - blot.position.z).length() < blot._wide:
			return SLOW
	return 1.0

func _init(wide: float, wait: float) -> void:
	_wide = wide
	_wait = wait

func _enter_tree() -> void:
	_all.append(self)
	if _all.size() > MOST:
		_all[0].dry()

func _exit_tree() -> void: _all.erase(self)

func _ready() -> void:
	position.y = 0.05
	rotation.y = float(int(position.x * 7.0 + position.z * 13.0) % 6)
	HauntedKit.put(self, HauntedKit.once("l_blot", _shape), Toy.shared_flat(Color.WHITE), Vector3.ZERO, false)
	visible = false
	scale = Vector3(0.1, 1, 0.1)

func _process(delta: float) -> void:
	_age += delta
	if not _wet and _age >= _wait:
		_wet = true
		visible = true
		create_tween().tween_property(self, "scale", Vector3(_wide, 1, _wide), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif _age >= _wait + STAYS:
		dry()

func dry() -> void:
	_all.erase(self)
	set_process(false)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(0.05, 1, 0.05), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)

## A splash of radius 1 with a pale wet edge. Blue all over: it is no warning.
static func _shape() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var many := 36
	for layer in [[1.0, 0.0, Color("8fd0f0")], [0.93, 0.008, Color("1c3672")], [0.7, 0.014, Color("274a92")]]:
		for i in many:
			var a: Vector3 = _edge(TAU * i / many) * layer[0]
			var b: Vector3 = _edge(TAU * (i + 1) / many) * layer[0]
			var up: Vector3 = Vector3.UP * layer[1]
			for k in 3:          # in rings, because the world curves under it
				FoeMark.quad(st, a * k / 3.0 + up, b * k / 3.0 + up, a * (k + 1) / 3.0 + up, b * (k + 1) / 3.0 + up, layer[2])
	for shine in [[-0.3, 0.32, 0.17], [-0.08, 0.46, 0.08]]:
		for i in 10:
			var middle := Vector3(shine[0], 0.02, shine[1])
			FoeMark.quad(st, middle, middle + LevelPlan.toward(TAU * i / 10.0) * shine[2], middle, middle + LevelPlan.toward(TAU * (i + 1) / 10.0) * shine[2], Color("cdeaff"))
	return st.commit()

static func _edge(a: float) -> Vector3:
	return LevelPlan.toward(a) * (0.9 + 0.07 * sin(a * 5.0) + 0.05 * sin(a * 9.0 + 1.0))
