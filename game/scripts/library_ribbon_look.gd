class_name LibraryRibbonLook
extends TableLook
## A satin ribbon that stands on its own two tails. Its joints are separate pieces, so the whole of it can
## fly out straight, curl up, or end as a bow.

const SATIN := Color("8a7ae0")
const TRIM := Color("ffe08a")
const JOINTS := 7
const STEP := 0.27

var _joints: Array[MeshInstance3D] = []
var _head: MeshInstance3D
var _reach := 0.0                ## 0 = standing, 1 = all the way out
var _long := 1.0
var _rear := 0.0                 ## leaning back before it strikes
var _bow: MeshInstance3D

func _build(visual: CharacterVisual) -> void:
	for i in JOINTS:
		_joints.append(_part("l_satin%d" % mini(i, 1), _tail if i == 0 else _joint))
	_head = _part("l_satin_head", _face)
	_bow = _part("l_bow", _loops, Vector3(0, 0.95, 0.06))
	_bow.visible = false
	HauntedKit.move_key(visual, _head, Vector3(0, 0.0, -0.28), Vector3.ZERO, 0.8)
	_pose(0.0, 0.0, 0.0)

func _pose(age: float, fast: float, wobble: float) -> void:
	var before := Vector3.ZERO
	for i in JOINTS + 1:
		var t := float(i) / JOINTS
		var stand := Vector3(sin(age * 3.0 - i * 0.8) * (0.07 + 0.07 * fast) + sin(age * 5.0) * wobble * t, 0.2 + i * STEP * 0.93, sin(age * 2.2 - i * 0.9) * 0.08 - _rear * t * t * 0.9 + 0.22 * t * fast)
		var out := Vector3(sin(i * 1.7) * 0.06, 0.45 + sin(t * PI) * 0.22, t * (_long - 0.2))
		var at := stand.lerp(out, _reach)
		var node: MeshInstance3D = _joints[i] if i < JOINTS else _head
		node.position = at
		if i > 0:
			var way := at - before
			_joints[i - 1].basis = _along(way, 1.0 if i - 1 > 0 else 0.0)
		before = at
	_head.rotation = Vector3(-0.35 * _rear, 0, sin(age * 3.0) * 0.08)

## Turns a joint from here to the next one, and stretches it over the gap.
static func _along(way: Vector3, stretch: float) -> Basis:
	var up := way.normalized()
	var side := Vector3.RIGHT
	var back := side.cross(up).normalized()
	return Basis(side, up * lerpf(1.0, way.length() / STEP, stretch), back)

func move(age: float, speed: float, _delta: float, dizzy: bool) -> void:
	_pose(age, clampf(speed / 3.0, 0.0, 1.2), 0.3 if dizzy else 0.0)
	toy.position.y = absf(sin(age * 9.0)) * 0.1 * clampf(speed / 3.0, 0.0, 1.0) * (1.0 - _reach)

func lash(wait: float, length: float) -> void:
	_long = length / toy.global_basis.get_scale().x
	var tw := _new_tween()
	tw.tween_property(self, "_rear", 1.0, wait * 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(wait * 0.25 - 0.09, 0.01))
	tw.tween_property(self, "_reach", 1.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "_rear", 0.0, 0.09)
	tw.tween_interval(0.12)
	tw.tween_property(self, "_reach", 0.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## All that swinging about has consequences.
func tie(_seconds: float) -> void:
	_bow.visible = true
	_bow.scale = Vector3.ONE * 0.1
	_new_tween().tween_property(_bow, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_reach = 0.0
	_rear = 0.0

func rest() -> void:
	super()
	_tween.tween_property(self, "_reach", 0.0, 0.15)
	_tween.tween_property(self, "_rear", 0.0, 0.15)
	_bow.visible = false

func fall() -> void:
	super()
	_bow.visible = false
	_reach = 0.0
	_rear = 0.0

static func _joint() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.62, STEP * 1.06, 0.07), SATIN, Vector3(0, STEP * 0.5, 0))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.07, STEP * 1.06, 0.085), TRIM, Vector3(side * 0.25, STEP * 0.5, 0))
	return kit.mesh()

## The two points it walks on.
static func _tail() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.62, 0.16, 0.07), SATIN, Vector3(0, 0.2, 0))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.26, 0.42, 0.07), SATIN, Vector3(side * 0.2, 0.02, 0), Vector3(0, 0, side * 0.2)).box(Vector3(0.07, 0.42, 0.085), TRIM, Vector3(side * 0.29, 0.02, 0), Vector3(0, 0, side * 0.2))
		kit.ball(0.13, SATIN.darkened(0.25), Vector3(side * 0.25, -0.14, 0.06), Vector3(1, 0.6, 1.4))
	return kit.mesh()

## A brass clip that bites the end of the ribbon, with a tassel for hair.
static func _face() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.78, 0.46, 0.2), LibraryKit.BRASS, Vector3(0, 0.12, 0)).box(Vector3(0.66, 0.34, 0.22), SATIN.lightened(0.18), Vector3(0, 0.12, 0.005))
	DesertKit.eyes(kit, 0.16, 0.13, Vector3(0, 0.17, 0.12))
	TableLook.brows(kit, 0.16, 0.12, Vector3(0, 0.17, 0.13))
	kit.box(Vector3(0.24, 0.045, 0.04), HauntedKit.INK, Vector3(0, 0.0, 0.12))
	kit.ball(0.1, TRIM, Vector3(0, 0.42, 0)).tube(0.05, 0.05, 0.08, LibraryKit.BRASS, Vector3(0, 0.36, 0))
	for i in 7:
		var a := TAU * i / 7.0
		kit.tube(0.05, 0.025, 0.36, TRIM if i % 2 else TRIM.darkened(0.1), Vector3(sin(a) * 0.17, 0.4, cos(a) * 0.13), Vector3(cos(a) * 1.9, 0, -sin(a) * 1.9))
	return kit.mesh()

static func _loops() -> Mesh:
	var kit := HauntedKit.new().ball(0.17, SATIN.lightened(0.15), Vector3(0, 0, 0.1), Vector3(1, 1, 0.7))
	for side: float in [-1.0, 1.0]:
		kit.ring(0.27, 0.09, SATIN, Vector3(side * 0.36, 0.08, 0.06), Vector3(PI / 2.0, 0, 0), Vector3(1.2, 1, 0.8)).box(Vector3(0.18, 0.42, 0.05), SATIN.darkened(0.08), Vector3(side * 0.16, -0.28, 0.08), Vector3(0, 0, side * 0.4))
	return kit.mesh()
