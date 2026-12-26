class_name TableBookLook
extends TableLook
## A fat rulebook. The two covers are its jaws: it stands on its spine's end, open a crack, and between
## the pages there are teeth of yellow notes.

const COVER := TableKit.FELT
const PAPER := TableKit.IVORY

var _left: MeshInstance3D
var _right: MeshInstance3D
var _open := 0.03

func _build(visual: CharacterVisual) -> void:
	_part("book_spine", _spine)
	var apart := 0.015 if LookParts.crafted else 0.1      # jaws that meet, so that the two halves make one face
	_left = _part("book_left", _cover.bind(-1.0), Vector3(-apart, 0.24, -0.38))
	_right = _part("book_right", _cover.bind(1.0), Vector3(apart, 0.24, -0.38))
	HauntedKit.move_key(visual, toy, Vector3(0, 1.0, -0.62), Vector3.ZERO, 1.2)

func move(age: float, speed: float, _delta: float, dizzy: bool) -> void:
	var fast := clampf(speed / 2.5, 0.0, 1.2)
	var gape := _open + sin(age * 2.2) * 0.03 + absf(sin(age * 7.0)) * 0.12 * fast + (0.5 + sin(age * 6.0) * 0.15 if dizzy else 0.0)
	_left.rotation.y = -gape
	_right.rotation.y = gape
	if not (_tween and _tween.is_running()):
		toy.rotation.z = sin(age * 7.0) * 0.09 * fast + (sin(age * 4.0) * 0.12 if dizzy else 0.0)
		toy.position.y = absf(sin(age * 7.0)) * 0.1 * fast

## Opens wide, waits, and snaps shut.
func bite(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(self, "_open", 1.35, seconds * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "position:z", -0.35, seconds * 0.7)
	tw.tween_interval(maxf(seconds * 0.3 - 0.08, 0.01))
	tw.tween_property(self, "_open", 0.02, 0.08)
	tw.parallel().tween_property(toy, "position:z", 0.6, 0.08)
	tw.tween_property(toy, "position:z", 0.0, 0.4)
	tw.parallel().tween_property(self, "_open", 0.03, 0.5)

## Jumps up open and lands on its face.
func flop(wait: float, fly: float) -> void:
	var tw := _new_tween()
	tw.tween_property(toy, "scale", Vector3(1.12, 0.8, 1.12), wait)
	tw.parallel().tween_property(self, "_open", 0.1, wait)
	tw.tween_property(toy, "scale", Vector3.ONE, 0.08)
	tw.parallel().tween_property(self, "_open", 1.5, fly * 0.5)
	tw.parallel().tween_property(toy, "position:y", 2.4, fly * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position:y", 0.45, fly * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(toy, "rotation:x", 1.35, fly * 0.45)
	tw.tween_interval(2.0)
	tw.tween_callback(rest)

func rest() -> void:
	super()
	_tween.tween_property(self, "_open", 0.03, 0.3)

func fall() -> void:
	super()
	_tween.tween_property(self, "_open", 1.55, 0.4)

static func _spine() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(0.44, 1.62, 0.14), COVER.darkened(0.14), Vector3(0, 1.05, -0.42))
	for y: float in [0.5, 1.05, 1.6]:
		kit.box(Vector3(0.48, 0.1, 0.18), TableKit.BRASS, Vector3(0, y, -0.42))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.11, 0.12, 0.24, TableKit.DARK, Vector3(side * 0.24, 0.16, -0.14)).ball(0.2, TableKit.DARK, Vector3(side * 0.24, 0.09, 0.0), Vector3(1, 0.6, 1.5))
	return kit.mesh()

## One cover with half of the pages; it turns around its back edge. The face is split over both.
static func _cover(side: float) -> Mesh:
	var kit := HauntedKit.new()
	kit.box(Vector3(0.1, 1.7, 1.12), COVER, Vector3(side * 0.2, 0.83, 0.52)).box(Vector3(0.17, 1.52, 0.98), PAPER, Vector3(side * 0.075, 0.83, 0.48))
	for i in 5:
		kit.box(Vector3(0.175, 0.03, 0.985), Color("d9c79c"), Vector3(side * 0.075, 0.3 + i * 0.27, 0.482))
	for y: float in [0.05, 1.61]:
		kit.box(Vector3(0.14, 0.18, 0.2), TableKit.BRASS, Vector3(side * 0.2, y, 1.0))
	# Eyes look out of the front edge of the pages, a brow made of cover above.
	kit.ball(0.17, Color.WHITE, Vector3(side * 0.13, 1.22, 0.98), Vector3(0.85, 1.1, 0.55)).ball(0.09, HauntedKit.INK, Vector3(side * 0.1, 1.2, 1.06), Vector3(0.9, 1.15, 0.5))
	kit.box(Vector3(0.32, 0.1, 0.14), HauntedKit.INK, Vector3(side * 0.15, 1.43, 1.03), Vector3(0, 0, side * 0.42))
	for i in 4:
		kit.tube(0.075, 0.0, 0.22, Color("ffe07a"), Vector3(side * 0.02, 0.28 + i * 0.19, 1.0), Vector3(0, 0, side * PI / 2.0))
	# Two bookmarks hang out, and the title is a sign nobody can read.
	kit.box(Vector3(0.03, 0.4, 0.12), TableKit.PLUM, Vector3(side * 0.06, 0.0, 0.7))
	var badge := LevelKit.new()
	TableKit.sign_(badge, 2 if side > 0.0 else 1, 0.32, Vector3.ZERO, Basis.IDENTITY, TableKit.BRASS)
	return TableKit.pour(badge, kit, Vector3(side * 0.26, 0.95, 0.52), Vector3(0, side * PI / 2.0, 0)).mesh()
