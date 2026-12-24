class_name DesertSnakeLook
## A pull-along snake of painted wooden beads, with a baby's rattle for a tail.

const LINKS := 6
const PAINT := [DesertKit.TEAL, DesertKit.SUN, DesertKit.TEAL, DesertKit.CORAL, DesertKit.TEAL, DesertKit.SUN]

var toy := Node3D.new()
var _head: Node3D
var _links: Array[MeshInstance3D] = []
var _heap: MeshInstance3D
var _reach := 0.0                ## 0 = at rest, 1 = shot out to bite, below 0 = coiled up
var _length := 4.0
var _depth := 0.0
var _under := false
var _tween: Tween

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	var mat := HauntedKit.paint(visual)
	_head = HauntedKit.put(toy, HauntedKit.once("d_snake", _face), mat)
	for i in LINKS:
		_links.append(HauntedKit.put(toy, HauntedKit.once("d_link%d" % i, _bead.bind(i)), mat))
	_heap = HauntedKit.put(visual._body, DesertKit.mound(), DesertKit.clay())
	_heap.visible = false
	HauntedKit.move_key(visual, _links[1], Vector3(0, 0.26, -0.3), Vector3(-0.5, 0, 0), 0.85)

## The front half stands up like a question mark; the rest wriggles on the ground behind.
func move(age: float, speed: float, _delta: float, dizzy: bool) -> void:
	var wild := 0.1 + clampf(speed * 0.04, 0.0, 0.2)
	var out := maxf(_reach, 0.0)
	var coil := maxf(-_reach, 0.0)
	var points := []
	for i in LINKS + 1:
		var t := float(i) / LINKS
		var wave := sin(age * 7.0 - i * 1.05) * wild * (0.4 + t * 1.6)
		var at := Vector3(wave, 0.24 + pow(1.0 - t, 2.2) * 1.12, 0.24 - t * 1.75 + sin(t * PI) * 0.12)
		if coil > 0.0:
			at = at.lerp(Vector3(sin(t * 7.5) * 0.42 * t, 0.24 + (1.0 - t) * 0.95, -0.35 + cos(t * 7.5) * 0.42 * t), coil)
		if out > 0.0:
			at = at.lerp(Vector3(0, 0.55 - t * 0.3, _length * 0.86 * (1.0 - t) - t * 0.9), out)
		points.append(at)
	_head.position = points[0] + Vector3.UP * 0.12
	_head.rotation = Vector3(0.1 - coil * 0.25, sin(age * 3.0) * 0.1, sin(age * 14.0) * 0.25 if dizzy else sin(age * 2.2) * 0.08)
	for i in LINKS:
		var way: Vector3 = points[i] - points[i + 1]
		_links[i].position = points[i + 1]
		_links[i].rotation = Vector3(-atan2(way.y, Vector2(way.x, way.z).length()), atan2(way.x, way.z), 0.0)
	_links[LINKS - 1].rotation.x += sin(age * 42.0) * 0.3 * coil      # the rattle warns too

func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = toy.create_tween()
	return _tween

func dive(seconds: float) -> void:
	_under = true
	_reach = 0.0
	_heap.visible = true
	_heap.scale = Vector3.ONE * 0.1
	_heap.position.y = 0.0
	var tw := _new_tween()
	tw.tween_property(toy, "position:y", 0.5, seconds * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(toy, "rotation:x", 0.7, seconds * 0.4)
	tw.tween_property(toy, "position:y", -2.3, seconds * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_heap, "scale", Vector3(0.8, 0.95, 0.8), seconds * 0.6).set_trans(Tween.TRANS_BACK)

func surface() -> void:
	if not _under:
		return
	_under = false
	toy.rotation.x = 0.0
	var tw := _new_tween()
	tw.tween_property(toy, "position:y", 0.45, 0.12).from(-1.4)
	tw.parallel().tween_property(_heap, "position:y", -0.6, 0.2)
	tw.tween_callback(_heap.hide)
	tw.tween_property(toy, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## Whatever interrupted it, it never stays under the sand or coiled up.
func rest() -> void:
	surface()
	if _reach != 0.0:
		_new_tween().tween_property(self, "_reach", 0.0, 0.2)

func coil(seconds: float) -> void:
	_new_tween().tween_property(self, "_reach", -1.0, seconds * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_heap.visible = false
	toy.position.y = 0.0

func bite(length: float) -> void:
	_length = length
	var tw := _new_tween()
	tw.tween_property(self, "_reach", 1.0, 0.09)
	tw.tween_interval(0.1)
	tw.tween_property(self, "_reach", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Its string breaks and the beads roll apart.
func fall() -> void:
	_heap.visible = false
	_under = false
	toy.rotation.x = 0.0
	toy.position.y = 0.0
	var tw := _new_tween().set_parallel()
	for i in LINKS + 1:
		var part: Node3D = _head if i == LINKS else _links[i]
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (0.7 + 0.12 * i)
		tw.tween_property(part, "position", Vector3(way.x, 0.24, way.z), 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(part, "rotation", Vector3(i, i * 1.7, 0.5), 0.5)

func _face() -> Mesh:
	var kit := HauntedKit.new()
	var green := DesertKit.TEAL
	kit.ball(0.4, green, Vector3(0, 0.05, 0.08), Vector3(1.05, 0.82, 1.15))
	kit.ball(0.34, DesertKit.CREAM, Vector3(0, -0.07, 0.18), Vector3(1.0, 0.6, 1.1))
	DesertKit.eyes(kit, 0.2, 0.15, Vector3(0, 0.27, 0.3), green.darkened(0.12))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.028, DesertKit.INK, Vector3(side * 0.07, 0.06, 0.54))
		kit.tube(0.035, 0.0, 0.11, Color.WHITE, Vector3(side * 0.15, -0.19, 0.47), Vector3(PI, 0, 0))
		kit.ball(0.07, Color("ff9e8a"), Vector3(side * 0.32, 0.02, 0.36), Vector3(0.5, 0.7, 1))
	# A felt tongue with two tips, and a diamond on the forehead.
	kit.box(Vector3(0.07, 0.02, 0.26), DesertKit.CORAL, Vector3(0, -0.1, 0.66), Vector3(0.2, 0, 0))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.05, 0.02, 0.14), DesertKit.CORAL, Vector3(side * 0.04, -0.13, 0.82), Vector3(0.2, side * 0.5, 0))
	kit.ball(0.11, DesertKit.SUN, Vector3(0, 0.37, 0.0), Vector3(0.9, 0.35, 1.3))
	return kit.mesh()

func _bead(i: int) -> Mesh:
	var kit := HauntedKit.new()
	var size := 0.29 - i * 0.022
	var color: Color = PAINT[i]
	kit.ball(size, color, Vector3.ZERO, Vector3(1.05, 1.0, 0.92))
	kit.tube(size * 0.99, size * 0.99, size * 0.34, DesertKit.CREAM, Vector3.ZERO, Vector3(PI / 2, 0, 0), Vector3(1.07, 1, 1.02))
	kit.ball(size * 0.42, DesertKit.WOOD, Vector3(0, 0, size * 0.98))
	if i == LINKS - 1:
		kit.tube(0.05, 0.05, 0.2, DesertKit.CREAM, Vector3(0, 0.05, -0.24), Vector3(PI / 2 - 0.3, 0, 0))
		for k in 3:
			kit.ball(0.15 - k * 0.03, DesertKit.CORAL if k % 2 == 0 else DesertKit.CREAM, Vector3(0, 0.1 + k * 0.05, -0.4 - k * 0.15), Vector3(1, 1, 0.8))
	return kit.mesh()
