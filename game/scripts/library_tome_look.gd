class_name LibraryTomeLook
extends TableLook
## A thick open book standing upright, and out of its middle pops a paper knight, folded and pleated, with
## a lance that is really a pen. The covers are his cloak.

const COVER := LibraryKit.NAVY
const MAIL := Color("b9d2e4")
const PLATE := Color("e9f1f6")

var _covers: Array[MeshInstance3D] = []
var _knight: MeshInstance3D
var _lance: MeshInstance3D
var _open := 1.05                ## how far each cover is turned out
var _swing := 0.0
var _feet: Array[MeshInstance3D] = []

func _build(visual: CharacterVisual) -> void:
	_part("l_tome_spine", _spine)
	for side: float in [-1.0, 1.0]:
		_covers.append(_part("l_tome_cover%d" % int(side), _cover.bind(side), Vector3(side * 0.1, 0.3, -0.42)))
		_feet.append(_part("l_tome_foot", _foot, Vector3(side * 0.3, 0.12, 0.0)))
	_knight = _part("l_knight", _paper_knight, Vector3(0, 0.42, 0.12))
	_lance = _part("l_lance", _pen, Vector3(0.62, 1.02, 0.42))
	HauntedKit.move_key(visual, toy, Vector3(0, 1.1, -0.72), Vector3.ZERO, 1.25)

func move(age: float, speed: float, _delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 2.5, 0.0, 1.2)
	var beat := age * 7.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_covers[i].rotation.y = side * (_open + sin(age * 1.8) * 0.04 + sin(beat * 2.0) * 0.05 * fast)
		_feet[i].position = Vector3(side * 0.3, 0.12 + maxf(sin(beat + i * PI), 0.0) * 0.2 * fast, cos(beat + i * PI) * 0.18 * fast)
	_knight.rotation = Vector3(0.0, _swing * 0.4, sin(age * 5.0) * 0.16 if dizzy else sin(age * 1.8) * 0.03)
	_lance.position = Vector3(0.62, 1.02, 0.42).rotated(Vector3.UP, _swing)
	_lance.rotation.y = _swing
	if not (_tween and _tween.is_running()):
		toy.rotation.z = sin(beat) * 0.08 * fast + (sin(age * 4.0) * 0.1 if dizzy else 0.0)
		_lance.rotation.x = lerpf(_lance.rotation.x, 0.5 if dizzy else -0.55, 0.15)

## Takes the lance far back to one side, and through.
func sweep(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(self, "_swing", -1.5, seconds * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_lance, "rotation:x", 0.0, seconds * 0.6)
	tw.parallel().tween_property(toy, "rotation:y", -0.25, seconds * 0.7)
	tw.tween_interval(maxf(seconds * 0.3 - 0.07, 0.01))
	tw.tween_property(self, "_swing", 1.4, 0.14)
	tw.parallel().tween_property(toy, "rotation:y", 0.3, 0.14)
	tw.tween_interval(0.25)
	tw.tween_property(self, "_swing", 0.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "rotation:y", 0.0, 0.4)

## The knight folds away, the book jumps and lands on its front edge; then he is back.
func slam(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(self, "_open", 0.2, seconds * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_knight, "scale", Vector3(0.35, 0.8, 0.35), seconds * 0.3)
	tw.parallel().tween_property(_lance, "scale", Vector3.ONE * 0.05, seconds * 0.2)
	tw.tween_property(toy, "position:y", 1.1, seconds * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "rotation:x", -0.35, seconds * 0.35)
	tw.tween_interval(maxf(seconds * 0.25 - 0.1, 0.01))
	tw.tween_property(toy, "position:y", 0.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(toy, "rotation:x", 0.35, 0.1)
	tw.parallel().tween_property(self, "_open", 1.5, 0.1)
	tw.tween_interval(0.3)
	tw.tween_callback(rest)

func rest() -> void:
	super()
	_tween.tween_property(self, "_open", 1.05, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "_swing", 0.0, 0.2)
	_tween.tween_property(_knight, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_lance, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## The story ends: he folds flat and the book falls shut on its back.
func fall() -> void:
	super()
	_tween.tween_property(_knight, "scale", Vector3(1, 1, 0.05), 0.25)
	_tween.tween_property(_lance, "scale", Vector3.ONE * 0.03, 0.2)
	_tween.tween_property(self, "_open", 0.1, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

static func _spine() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.5, 1.75, 0.16), COVER.darkened(0.12), Vector3(0, 1.15, -0.5))
	for y: float in [0.55, 1.15, 1.75]:
		kit.box(Vector3(0.54, 0.1, 0.2), LibraryKit.BRASS, Vector3(0, y, -0.5))
	return kit.mesh()

## A cover that lies along +Z when it is shut, with its half of the pages inside.
static func _cover(side: float) -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.1, 1.85, 1.3), COVER, Vector3(side * 0.16, 0.85, 0.62)).box(Vector3(0.16, 1.66, 1.16), LibraryKit.PAPER, Vector3(side * 0.04, 0.85, 0.58))
	for i in 5:
		kit.box(Vector3(0.165, 0.025, 1.165), LibraryKit.EDGE, Vector3(side * 0.04, 0.2 + i * 0.32, 0.582))
	for y: float in [0.03, 1.67]:
		kit.box(Vector3(0.13, 0.22, 0.24), LibraryKit.BRASS, Vector3(side * 0.16, y, 1.17))
	# Writing on the inside, a star on the outside.
	for i in 6:
		kit.box(Vector3(0.012, 0.035, 0.7 if i % 3 else 0.45), LibraryKit.NAVY.lightened(0.35), Vector3(side * -0.045, 1.42 - i * 0.2, 0.62))
	return LibraryKit.pour(func(star): LibraryKit.star(star, 0.36, Vector3.ZERO, Basis.IDENTITY, LibraryKit.BRASS), kit, Vector3(side * 0.22, 0.9, 0.65), Vector3(0, side * PI / 2.0, 0)).mesh()

static func _foot() -> Mesh:
	return HauntedKit.new().tube(0.11, 0.13, 0.3, MAIL.darkened(0.2), Vector3(0, 0.12, -0.05)).ball(0.2, MAIL, Vector3(0, 0, 0.06), Vector3(1, 0.62, 1.5)).mesh()

static func _paper_knight() -> Mesh:
	var kit := HauntedKit.new()
	# A pleated skirt: strips that stand in a ring.
	for i in 12:
		var a := TAU * i / 12.0
		kit.box(Vector3(0.23, 0.52, 0.05), PLATE if i % 2 else MAIL, Vector3(sin(a) * 0.38, 0.22, cos(a) * 0.38), Vector3(-0.32, a, 0))
	kit.tube(0.36, 0.44, 0.52, MAIL, Vector3(0, 0.66, 0)).ring(0.37, 0.05, LibraryKit.BRASS, Vector3(0, 0.44, 0))
	kit.box(Vector3(0.52, 0.5, 0.1), PLATE, Vector3(0, 0.68, 0.38), Vector3(-0.1, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.22, PLATE, Vector3(side * 0.5, 0.88, 0), Vector3(1, 0.85, 1)).tube(0.1, 0.12, 0.42, MAIL, Vector3(side * 0.58, 0.68, 0.16), Vector3(-0.7, 0, 0)).ball(0.14, LibraryKit.OAK, Vector3(side * 0.6, 0.55, 0.36))
	# A bucket of a helmet with a slit, two bright eyes and a plume of torn pages.
	kit.tube(0.36, 0.33, 0.56, PLATE, Vector3(0, 1.26, 0.02)).tube(0.33, 0.1, 0.16, MAIL, Vector3(0, 1.61, 0.02)).ring(0.36, 0.035, LibraryKit.BRASS, Vector3(0, 1.01, 0.02))
	kit.box(Vector3(0.52, 0.17, 0.12), HauntedKit.INK, Vector3(0, 1.31, 0.32)).box(Vector3(0.07, 0.46, 0.07), LibraryKit.BRASS, Vector3(0, 1.22, 0.385))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.07, LibraryKit.GLOW, Vector3(side * 0.13, 1.31, 0.375), Vector3(1.2, 0.75, 0.5))
		kit.box(Vector3(0.24, 0.06, 0.06), PLATE.darkened(0.12), Vector3(side * 0.14, 1.42, 0.37), Vector3(0, 0, side * 0.3))
	for i in 5:
		kit.box(Vector3(0.05, 0.42 - 0.04 * i, 0.2), [LibraryKit.TEAL, LibraryKit.PAPER][i % 2], Vector3(0, 1.84 - 0.05 * i, 0.12 - i * 0.14), Vector3(-0.35 * i, 0, 0))
	return kit.mesh()

## A pen for a lance, its nib toward +Z.
static func _pen() -> Mesh:
	var flat := Vector3(PI / 2.0, 0, 0)
	var kit := HauntedKit.new().tube(0.06, 0.085, 1.5, LibraryKit.OAK, Vector3(0, 0, 0.35), flat).tube(0.16, 0.2, 0.12, LibraryKit.BRASS, Vector3(0, 0, 0.12), flat)
	kit.tube(0.11, 0.11, 0.2, LibraryKit.BRASS, Vector3(0, 0, 1.16), flat).tube(0.14, 0.0, 0.62, PLATE, Vector3(0, 0, 1.56), flat, Vector3(1, 1, 0.45))
	return kit.box(Vector3(0.02, 0.09, 0.36), HauntedKit.INK, Vector3(0, 0, 1.5)).mesh()
