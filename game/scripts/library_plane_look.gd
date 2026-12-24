class_name LibraryPlaneLook
extends TableLook
## Four folded planes in formation. Only the leader has a face; it is also the one that never goes itself.

const SHEET := Color("fff8e8")
const SHADE := Color("cfdcea")
const HOMES := [Vector3(-0.72, 0.95, -0.42), Vector3(0.72, 0.95, -0.42), Vector3(0, 1.75, -0.62)]
const FLY := 0.32

var _leader: MeshInstance3D
var _wings: Array[MeshInstance3D] = []
var _trips: Array = [null, null, null]       ## the tween of whoever is away

func _build(visual: CharacterVisual) -> void:
	_leader = _part("l_leader", _lead, Vector3(0, 1.15, 0.1))
	for i in 3:
		_wings.append(_part("l_wing%d" % i, wing.bind([LibraryKit.TEAL, LibraryKit.BRASS, LibraryKit.NAVY][i]), HOMES[i]))
	HauntedKit.move_key(visual, _leader, Vector3(0, 0.2, -0.45), Vector3(-0.5, 0, 0), 0.8)

func _is_away(i: int) -> bool: return _trips[i] != null and _trips[i].is_running()

func move(age: float, speed: float, _delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 4.0, 0.0, 1.2)
	_leader.position.y = 1.15 + sin(age * 2.6) * 0.12 - (0.45 if dizzy else 0.0)
	_leader.rotation = Vector3(0.14 * fast + (0.5 if dizzy else 0.0), sin(age * 5.0) * 0.4 if dizzy else 0.0, sin(age * 2.0) * 0.12 + (sin(age * 6.0) * 0.4 if dizzy else 0.0))
	for i in 3:
		if not _is_away(i):
			_wings[i].position = HOMES[i] + Vector3(sin(age * 1.7 + i * 2.0) * 0.08, sin(age * 2.6 + i * 1.6) * 0.14, 0)
			_wings[i].rotation = Vector3(0.14 * fast, 0, sin(age * 2.2 + i) * 0.2)

## Wingman `i` flies to the start of its lane, waits there nose down, and shoots along it.
func swoop(i: int, from: Vector3, yaw: float, length: float, wait: float) -> void:
	var plane := _wings[i]
	var start := plane.global_position
	var way := LevelPlan.toward(yaw)
	var high := from - way * 1.1 + Vector3.UP * 2.7
	var size: Vector3 = plane.global_basis.get_scale()
	var look := func(tilt: float) -> Basis: return Basis.from_euler(Vector3(tilt, yaw, 0)).scaled(size)
	plane.top_level = true
	plane.global_position = start
	var tw := plane.create_tween()
	_trips[i] = tw
	tw.tween_property(plane, "global_position", high, wait * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(plane, "global_basis", look.call(0.75), wait * 0.45)
	tw.tween_property(plane, "global_position", high - way * 0.5 + Vector3.UP * 0.25, maxf(wait * 0.5 - 0.1, 0.01)).set_trans(Tween.TRANS_BACK)
	tw.tween_property(plane, "global_position", from + Vector3.UP * 0.65, 0.1)
	tw.tween_property(plane, "global_basis", look.call(0.0), 0.02)
	tw.tween_property(plane, "global_position", from + way * length + Vector3.UP * 0.65, FLY)
	tw.tween_property(plane, "global_position", from + way * (length + 1.0) + Vector3.UP * 2.6, 0.22)
	tw.parallel().tween_property(plane, "global_basis", look.call(-1.2), 0.15)
	tw.tween_property(plane, "scale", Vector3.ONE * 0.05, 0.12)
	tw.tween_callback(_bring_home.bind(i))

func _bring_home(i: int) -> void:
	var plane := _wings[i]
	plane.top_level = false
	plane.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.05), HOMES[i])
	plane.create_tween().tween_property(plane, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func rest() -> void:
	super()
	for i in 3:
		if _is_away(i):
			_trips[i].kill()
			_bring_home(i)

## Down it comes, in a spin.
func fall() -> void:
	rest()
	var tw := _new_tween().set_parallel()
	tw.tween_property(toy, "rotation", Vector3(0.7, 3.4, 0.5), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(toy, "position", Vector3(0, -0.95, 0.3), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## A dart folded from one sheet, 1.1 m long, its nose toward +Z.
static func _fold(kit: LevelKit, size: float, mark: Color) -> void:
	var nose := Vector3(0, 0, 0.62) * size
	var keel := Vector3(0, -0.24, -0.42) * size
	var back := Vector3(0, 0.0, -0.5) * size
	for side: float in [-1.0, 1.0]:
		var tip := Vector3(side * 0.5, 0.1, -0.5) * size
		var inner := Vector3(side * 0.07, 0.02, -0.5) * size
		for face: float in [-1.0, 1.0]:
			var lift := Vector3.UP * 0.012 * face
			kit.tri(nose + lift, tip + lift, inner + lift, SHEET if face > 0.0 else SHADE, Vector3(0, face, 0))
			# A coloured edge, so that it can be told from the page below it.
			kit.quad(nose.lerp(tip, 0.25) + lift * 1.6, tip + lift * 1.6, tip.lerp(inner, 0.24) + lift * 1.6, nose.lerp(inner, 0.25).lerp(nose.lerp(tip, 0.25), 0.72) + lift * 1.6, mark, Vector3(0, face, 0))
			kit.tri(nose + Vector3(0.012 * face, 0, 0), keel + Vector3(0.012 * face, 0, 0), inner, SHADE.darkened(0.08), Vector3(side, 0, 0))
		kit.tri(back, keel, inner, SHADE.darkened(0.14), Vector3(side, 0, -1))

static func wing(mark: Color) -> Mesh:
	return LibraryKit.pour(func(kit): _fold(kit, 0.78, mark), HauntedKit.new()).mesh()

static func _lead() -> Mesh:
	var kit := LibraryKit.pour(func(sheet): _fold(sheet, 1.45, LibraryKit.GREEN), HauntedKit.new())
	# Flying goggles, a face and a scarf.
	kit.ball(0.27, SHEET, Vector3(0, 0.08, 0.16), Vector3(1.05, 0.95, 0.95))
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.13, 0.13, 0.38)
		kit.ball(0.115, Color.WHITE, at, Vector3(1, 1.05, 0.55)).ball(0.06, HauntedKit.INK, at + Vector3(-side * 0.015, 0, 0.055), Vector3(1, 1.1, 0.5))
		kit.ring(0.125, 0.024, LibraryKit.OAK, at + Vector3(0, 0, 0.02), Vector3(PI / 2.0, 0, 0)).box(Vector3(0.19, 0.055, 0.05), HauntedKit.INK, at + Vector3(0, 0.155, 0.02), Vector3(0, 0, side * 0.42))
		kit.box(Vector3(0.09, 0.03, 0.4), LibraryKit.GREEN, Vector3(side * 0.09, -0.02 + side * 0.03, -0.24), Vector3(0.1, side * 0.35, 0.1))
	kit.ball(0.05, HauntedKit.INK, Vector3(0, -0.02, 0.4), Vector3(1.6, 0.5, 0.5))
	return kit.ring(0.21, 0.055, LibraryKit.GREEN, Vector3(0, -0.02, 0.04), Vector3(PI / 2.0 - 0.3, 0, 0), Vector3(1.1, 1, 1)).mesh()
