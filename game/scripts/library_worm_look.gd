class_name LibraryWormLook
extends TableLook
## A worm that has read everything, with round glasses and a scholar's hat. Five soft rings follow the head.

const SKIN := Color("cfd96e")
const BELLY := Color("f3eeb8")
const RINGS := 5
const LOW := -1.75               ## so deep that only the crumbs show

var _rings: Array[MeshInstance3D] = []
var _head: MeshInstance3D
var _crumbs: MeshInstance3D
var _digging := false

func _build(visual: CharacterVisual) -> void:
	for i in RINGS:
		_rings.append(_part("l_ring%d" % (i % 2), _ring_shape.bind(i % 2)))
	_head = _part("l_worm_head", _head_shape)
	_crumbs = _part("l_crumbs", crumbs, Vector3.ZERO, visual._body)
	_crumbs.visible = false
	HauntedKit.move_key(visual, _rings[1], Vector3(0, 0.12, -0.32), Vector3.ZERO, 0.8)
	_pose(0.0, 0.0, false)

## From the tail on the floor up to the head, in a curve like a question mark.
func _pose(age: float, fast: float, dizzy: bool) -> void:
	var beat := age * 9.0
	for i in RINGS:
		var t := float(i) / RINGS
		var ring := _rings[i]
		var crawl := sin(beat - i * 0.9) * 0.09 * fast
		ring.position = Vector3(sin(age * 2.2 + i * 0.7) * 0.05, 0.22 + t * t * 0.86 + maxf(crawl, 0.0), -0.62 + 1.05 * sin(t * 1.9) + crawl)
		ring.scale = Vector3.ONE * lerpf(0.78, 1.0, t)
	var sway := sin(age * 5.0) * 0.2 if dizzy else sin(age * 2.2) * 0.05
	_head.position = Vector3(sway, 1.2 + absf(sin(beat * 0.5)) * 0.08 * fast, 0.36)
	_head.rotation = Vector3(0.12 * sin(age * 1.7), 0, sway * 1.4)

func move(age: float, speed: float, _delta: float, dizzy: bool) -> void:
	_pose(age, clampf(speed / 3.0, 0.0, 1.2), dizzy)
	if _digging:
		_crumbs.rotation.y = age * 7.0
		_crumbs.scale = Vector3.ONE * (0.9 + 0.12 * sin(age * 26.0))

## Rears up, then goes down head first.
func dive(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(toy, "position:y", 0.45, seconds * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position:y", LOW, seconds * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(toy, "rotation:x", 1.1, seconds * 0.5)
	tw.tween_callback(func():
		_digging = true
		_crumbs.visible = true)

func pop(stuck: bool) -> void:
	_digging = false
	toy.rotation = Vector3.ZERO
	var tw := _new_tween()
	tw.tween_property(toy, "position:y", 0.9, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "scale", Vector3(0.85, 1.25, 0.85), 0.12)
	tw.tween_property(toy, "position:y", -0.55 if stuck else 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(toy, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_crumbs.visible = stuck       # they lie around the hole it sits in
	_crumbs.scale = Vector3.ONE

func rest() -> void:
	super()
	_digging = false
	_crumbs.visible = false

func fall() -> void:
	super()
	_digging = false
	_crumbs.visible = false

static func _ring_shape(look: int) -> Mesh:
	var kit := HauntedKit.new().ball(0.36, SKIN if look else SKIN.lightened(0.14), Vector3.ZERO, Vector3(1, 0.86, 0.86))
	kit.ball(0.31, BELLY, Vector3(0, -0.05, 0.09), Vector3(0.8, 0.85, 0.86))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.09, SKIN.darkened(0.16), Vector3(side * 0.3, -0.18, 0.12), Vector3(1, 0.8, 1))
	return kit.mesh()

static func _head_shape() -> Mesh:
	var kit := HauntedKit.new().ball(0.45, SKIN, Vector3.ZERO, Vector3(1, 0.95, 0.95)).ball(0.3, BELLY, Vector3(0, -0.16, 0.2), Vector3(1.1, 0.7, 0.8))
	# Round glasses, eyes that are a little too close to them, and two teeth for the bindings.
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.185, 0.07, 0.37)
		kit.ball(0.145, Color.WHITE, at, Vector3(1, 1, 0.55)).ball(0.075, HauntedKit.INK, at + Vector3(-side * 0.02, -0.01, 0.075), Vector3(1, 1.1, 0.5))
		kit.ring(0.165, 0.026, LibraryKit.BRASS, at + Vector3(0, 0, 0.05), Vector3(PI / 2.0, 0, 0))
		kit.box(Vector3(0.24, 0.06, 0.06), HauntedKit.INK, at + Vector3(0, 0.215, 0.03), Vector3(0, 0, side * 0.36))
		kit.box(Vector3(0.075, 0.12, 0.04), Color.WHITE, Vector3(side * 0.045, -0.29, 0.4))
	kit.box(Vector3(0.07, 0.025, 0.03), LibraryKit.BRASS, Vector3(0, 0.08, 0.44))
	kit.ball(0.13, HauntedKit.INK, Vector3(0, -0.22, 0.38), Vector3(1.3, 0.4, 0.4))
	# The hat: a cap, a board on top, a tassel.
	kit.tube(0.31, 0.29, 0.2, LibraryKit.NAVY, Vector3(0, 0.4, -0.05), Vector3(-0.1, 0, 0)).box(Vector3(0.82, 0.05, 0.82), LibraryKit.NAVY.lightened(0.1), Vector3(0, 0.52, -0.06), Vector3(-0.1, PI / 4.0, 0))
	kit.ball(0.045, LibraryKit.BRASS, Vector3(0, 0.56, -0.06)).box(Vector3(0.4, 0.02, 0.03), LibraryKit.BRASS, Vector3(0.2, 0.555, -0.03))
	return kit.tube(0.05, 0.025, 0.24, LibraryKit.BRASS, Vector3(0.42, 0.42, -0.02)).mesh()

## Bits of the page it is eating through.
static func crumbs() -> Mesh:
	var kit := HauntedKit.new()
	for i in 15:
		var a := i * 2.4
		var far := 0.2 + 0.045 * i
		kit.box(Vector3(0.26, 0.05, 0.2), [LibraryKit.PAPER, LibraryKit.PAPER.darkened(0.12), LibraryKit.EDGE][i % 3], Vector3(sin(a) * far, 0.3 - 0.018 * i, cos(a) * far), Vector3(i * 1.3, a, i * 0.8))
	return kit.mesh()
