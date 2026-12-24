class_name LibraryInkLook
extends TableLook
## A bottle of ink that is always about to spill. Its hat is a cork, its weapon the quill it holds.

const GLASS := Color("7cc4e4")
const WET := Color("2a4c9c")

var _quill: MeshInstance3D
var _wave: MeshInstance3D

func _build(visual: CharacterVisual) -> void:
	_part("l_ink", _body)
	_wave = _part("l_ink_wave", func(): return HauntedKit.new().tube(0.27, 0.27, 0.1, WET.lightened(0.12)).ball(0.13, WET.lightened(0.12), Vector3(0.08, 0.05, 0.02), Vector3(1, 0.8, 1)).mesh(), Vector3(0, 1.24, 0))
	_quill = _part("l_ink_quill", _feather, Vector3(0.62, 0.72, 0.16))
	_quill.rotation = Vector3(0.1, 0, -0.35)
	HauntedKit.move_key(visual, toy, Vector3(0, 0.62, -0.56), Vector3.ZERO, 0.95)

func move(age: float, speed: float, _delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 2.5, 0.0, 1.2)
	toy.rotation.z = sin(age * 9.0) * 0.15 * fast + (sin(age * 5.0) * 0.2 if dizzy else 0.0)
	toy.position.y = absf(sin(age * 9.0)) * 0.12 * fast
	_wave.position.y = 1.24 + sin(age * 5.0) * 0.03
	_wave.rotation = Vector3(sin(age * 4.0) * 0.12, age, sin(age * 3.1) * 0.12)

## The quill goes into the bottle, comes out dripping, and flicks.
func dip(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(_quill, "position", Vector3(0.1, 1.75, 0), seconds * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_quill, "rotation", Vector3(0, 0, 0.1), seconds * 0.3)
	tw.tween_property(_quill, "position:y", 1.2, seconds * 0.2)
	tw.parallel().tween_property(toy, "scale", Vector3(1.1, 0.88, 1.1), seconds * 0.2)
	tw.tween_property(_quill, "position", Vector3(0.45, 1.7, -0.3), seconds * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_quill, "rotation", Vector3(-1.0, 0, -0.2), seconds * 0.35)
	tw.parallel().tween_property(toy, "scale", Vector3.ONE, seconds * 0.3)
	tw.tween_property(_quill, "rotation:x", 1.3, 0.08)
	tw.parallel().tween_property(_quill, "position", Vector3(0.35, 1.3, 0.6), 0.08)
	tw.tween_interval(0.15)
	tw.tween_callback(rest)

func rest() -> void:
	super()
	_tween.tween_property(_quill, "position", Vector3(0.62, 0.72, 0.16), 0.25)
	_tween.tween_property(_quill, "rotation", Vector3(0.1, 0, -0.35), 0.25)

static func _body() -> Mesh:
	var kit := HauntedKit.new()
	# A round bottle, full to the shoulders, with a collar of brass.
	kit.tube(0.5, 0.56, 0.16, GLASS.darkened(0.1), Vector3(0, 0.24, 0)).tube(0.565, 0.565, 0.5, WET, Vector3(0, 0.54, 0)).ball(0.57, GLASS, Vector3(0, 0.8, 0), Vector3(1, 0.5, 1))
	kit.tube(0.33, 0.3, 0.2, GLASS.lightened(0.1), Vector3(0, 1.1, 0)).ring(0.31, 0.055, LibraryKit.BRASS, Vector3(0, 1.21, 0))
	# The label is its face.
	kit.ball(0.47, LibraryKit.PAPER, Vector3(0, 0.55, 0.21), Vector3(0.94, 0.62, 0.86))
	DesertKit.eyes(kit, 0.16, 0.125, Vector3(0, 0.63, 0.57))
	TableLook.brows(kit, 0.16, 0.115, Vector3(0, 0.64, 0.58))
	kit.ball(0.08, WET, Vector3(0, 0.42, 0.59), Vector3(1.4, 0.7, 0.5)).ball(0.055, WET, Vector3(0.1, 0.35, 0.585), Vector3(0.7, 1.4, 0.5))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.07, 0.08, 0.2, LibraryKit.NAVY, Vector3(side * 0.22, 0.12, 0)).ball(0.15, LibraryKit.NAVY, Vector3(side * 0.22, 0.06, 0.07), Vector3(1, 0.6, 1.4))
	for i in 3:              # it has been spilling for years
		kit.ball(0.1, WET, Vector3(sin(i * 2.0 + 2.3) * 0.5, 0.95 - 0.07 * i, cos(i * 2.0 + 2.3) * 0.5), Vector3(0.8, 1.7, 0.6))
	return kit.mesh()

static func _feather() -> Mesh:
	return LibraryKit.pour(func(kit): LibraryDressing._quill(kit, 1.15, Color("f4efe0"), Vector3(0, -0.3, 0)), HauntedKit.new().ball(0.07, WET, Vector3(0, -0.3, 0), Vector3(1, 1.5, 1))).mesh()

static func drop() -> Mesh:
	return HauntedKit.once("l_drop", func(): return HauntedKit.new().ball(0.24, WET.lightened(0.15)).tube(0.17, 0.0, 0.3, WET.lightened(0.15), Vector3(0, 0.26, 0)).ball(0.07, Color("cdeaff"), Vector3(-0.09, 0.08, 0.18)).mesh())
