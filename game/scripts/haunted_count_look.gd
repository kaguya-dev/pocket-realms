class_name HauntedCountLook
## Count Cobweb: a vampire marionette. Wooden limbs with ball joints, a cape with a tall collar,
## and four strings that go up to a wooden cross.

const SKIN := Color("e9dcff")
const SUIT := Color("5a46a0")
const CAPE := Color("7448d8")
const LINING := Color("f0384f")
const GOLD := Color("ffc53d")
const WOOD := Color("c98a4e")
const CREAM := Color("fff0d2")
const BAR_HEIGHT := 6.9

var cape: MeshInstance3D
var bow: MeshInstance3D
var bar: MeshInstance3D
var knot: MeshInstance3D          ## his own strings around his belly, while he is tangled
var _visual: CharacterVisual
var _eyes: ShaderMaterial
var _strings: Array = []          ## [mesh, place on the bar, what it holds]
var _slack := 0.0                 ## 0 = tight, 1 = hanging loose

func _init(visual: CharacterVisual) -> void:
	_visual = visual
	HauntedKit.bare(visual)
	var mat := HauntedKit.paint(visual, 0.045, 0.14)
	var chest := FoeLook.on_bone(visual, "chest")
	var head := FoeLook.on_bone(visual, "head")
	HauntedKit.put(chest, _shape("body"), mat)
	cape = HauntedKit.put(chest, _shape("cape"), mat, Vector3(0, 0.26, 0))
	bow = _put_bow(chest, head, mat)
	knot = HauntedKit.put(chest, HauntedKit.once("count_knot", _loops), mat)
	knot.visible = false
	HauntedKit.put(head, _shape("head"), mat)
	_eyes = HauntedKit.paint(visual, 0.0, 0.5)
	HauntedKit.put(head, _shape("eyes"), _eyes, Vector3.ZERO, false)
	for side in ["l", "r"]:
		HauntedKit.put(FoeLook.on_bone(visual, "upperarm." + side), _shape("arm"), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "lowerarm." + side), _shape("hand"), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "upperleg." + side), _shape("thigh"), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "lowerleg." + side), _shape("shoe"), mat)
	_add_more(chest, mat)
	visual.key.scale = Vector3.ONE * 1.3
	visual.key.position = Vector3(0, 0.0, -0.95)
	if LookParts.crafted: visual.find_child("Skeleton3D", true, false).add_child(BossLook.Gaze.new())

## A part of the marionette. Its relatives bring other shapes, see haunted_*_look.gd.
func _shape(part: String) -> Mesh:
	return HauntedKit.once("count_" + part, {"body": body_mesh, "cape": cape_mesh, "head": head_mesh, "eyes": eyes_mesh, "arm": _arm, "hand": _hand, "thigh": _thigh, "shoe": _shoe}[part])

## What flies off when he falls apart.
func _put_bow(chest: Node3D, _head: Node3D, mat: Material) -> MeshInstance3D:
	return HauntedKit.put(chest, HauntedKit.once("count_bow", _bow_tie), mat, Vector3(0, 0.13, 0.42))

func _add_more(_chest: Node3D, _mat: Material) -> void: pass

## The cross and its strings hang on the boss itself, not on his turning body.
func hang(boss: Node3D) -> void:
	bar = HauntedKit.put(boss, HauntedKit.once("count_bar", _cross), HauntedKit.paint(_visual, 0.05), Vector3.UP * BAR_HEIGHT)
	var thread := FoeFx.ink_ball(CREAM, 0.022)
	var line := HauntedKit.once("count_string", func(): return HauntedKit.new().tube(0.028, 0.028, 1.0, Color.WHITE, Vector3(0, 0.5, 0)).mesh())
	for hold in [["hand.l", Vector3(1.5, 0, 0)], ["hand.r", Vector3(-1.5, 0, 0)], ["head", Vector3(0, 0, 1.1)], ["chest", Vector3(0, 0, -1.1)]]:
		_strings.append([HauntedKit.put(boss, line, thread, Vector3.ZERO, false), hold[1], FoeLook.on_bone(_visual, hold[0])])

## Every frame: strings follow his hands. When they go slack they swing off to the side.
func pull(sway: Vector3, tilt: float, slack: float) -> void:
	_slack = slack
	bar.position = Vector3(sway.x, BAR_HEIGHT - slack * 0.4, sway.z)
	bar.rotation = Vector3(tilt * 0.6, _visual.rotation.y, tilt)
	for s in _strings:
		var from: Vector3 = bar.global_transform * (s[1] as Vector3)
		var to: Vector3 = (s[2] as Node3D).global_position + (Vector3.UP * 1.75 if s[1].z > 0.5 else Vector3.ZERO)
		to = to.lerp(from + Vector3.DOWN * 2.6 + sway, slack)
		var way := to - from
		var y := way.normalized()
		var x := y.cross(Vector3(0.3, 0.1, 1)).normalized()
		s[0].global_transform = Transform3D(Basis(x, way, x.cross(y)), from)

func show_strings(on: bool) -> void:
	bar.visible = on
	for s in _strings:
		s[0].visible = on

## The strings snap, one after the other.
func cut(i: int) -> void:
	_strings[i][0].visible = false

func glow(strength: float) -> void:
	CraftThings.shine(_eyes, strength)

## While he stands between you and the camera he turns into a see-through toy.
func set_ghost(on: bool) -> void:
	for mat in _visual._materials:
		mat.set_shader_parameter("see_through", on)
		if on and mat.next_pass:
			mat.set_meta("line", mat.next_pass)
			mat.next_pass = null
		elif not on and mat.has_meta("line"):
			mat.next_pass = mat.get_meta("line")
			mat.remove_meta("line")

# --- Shapes ----------------------------------------------------------------------------------

static func body_mesh() -> Mesh:
	var kit := HauntedKit.new()
	kit.tube(0.27, 0.38, 0.62, SUIT, Vector3(0, -0.14, 0))
	kit.ball(0.38, SUIT, Vector3(0, 0.16, 0), Vector3(1, 0.45, 1))
	kit.ball(0.29, SUIT.darkened(0.15), Vector3(0, -0.44, 0), Vector3(1, 0.7, 1))
	# Shirt front, waistcoat and buttons.
	kit.ball(0.24, CREAM, Vector3(0, 0.0, 0.2), Vector3(0.85, 1.35, 0.8))
	kit.tube(0.3, 0.35, 0.2, LINING, Vector3(0, -0.3, 0.02))
	for i in 3:
		kit.ball(0.045, GOLD, Vector3(0, 0.04 - i * 0.15, 0.405 - i * 0.025))
	# A medal, because he is a count after all.
	kit.tube(0.1, 0.1, 0.05, GOLD, Vector3(0.24, 0.0, 0.34), Vector3(PI / 2, 0.5, 0))
	return kit.mesh()

func _loops() -> Mesh:
	var kit := HauntedKit.new()
	for loop in [[0.0, 0.25, 0.2], [-0.14, -0.3, -0.25], [-0.3, 0.2, -0.35], [-0.2, -0.1, 0.45]]:
		kit.ring(0.62, 0.04, CREAM, Vector3(0, loop[0], 0.04), Vector3(loop[1], 0, loop[2]))
	return kit.mesh()

func _bow_tie() -> Mesh:
	var kit := HauntedKit.new().ball(0.08, LINING.lightened(0.1))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.15, 0.04, 0.22, LINING.lightened(0.1), Vector3(side * 0.13, 0, 0), Vector3(0, 0, side * PI / 2), Vector3(1, 1, 0.5))
	return kit.mesh()

## A cape open at the front, violet outside and red inside, with a tall pointed collar.
static func cape_mesh() -> Mesh:
	var kit := HauntedKit.new()
	for layer in [[0.0, CAPE], [-0.05, LINING]]:
		var shift: float = layer[0]
		var color: Color = layer[1]
		var flip := shift < 0.0
		kit.sheet(func(u: float, v: float) -> Vector3:
			var t := (1.0 - u if flip else u) - 0.5
			var a := PI + t * lerpf(4.2, 3.7, v)
			var wide := lerpf(0.42, 0.98, pow(v, 0.8)) + shift + sin(t * 34.0) * 0.05 * v
			# The hem is cut in scallops, like a bat's wing.
			var hem := absf(sin(t * PI * 5.0)) * 0.16 * smoothstep(0.7, 1.0, v)
			return Vector3(-sin(a) * wide, -v * 1.12 + hem, cos(a) * wide * 0.92),
			func(_u: float, v: float) -> Color: return color.darkened(0.25 * v), 48, 8)
		kit.sheet(func(u: float, v: float) -> Vector3:
			var t := (1.0 - u if flip else u) - 0.5
			var a := PI + t * 4.3
			var tall := 0.3 + 0.5 * pow(absf(t) * 2.0, 1.6)
			var up := 1.0 - v
			var wide := 0.42 + shift + up * 0.3
			return Vector3(-sin(a) * wide, up * tall, cos(a) * wide),
			func(_u: float, _v: float) -> Color: return color, 28, 4)
	kit.ball(0.09, GOLD, Vector3(0.36, -0.02, 0.24))
	kit.ball(0.09, GOLD, Vector3(-0.36, -0.02, 0.24))
	return kit.mesh()

static func head_mesh() -> Mesh:
	var kit := HauntedKit.new()
	var hair := Color("43306a")
	kit.ball(0.46, SKIN, Vector3(0, 0.42, 0), Vector3(1.0, 1.05, 0.95))
	kit.ball(0.3, SKIN, Vector3(0, 0.14, 0.1), Vector3(1.0, 0.75, 0.95))
	# Hair combed back into a widow's peak.
	kit.ball(0.48, hair, Vector3(0, 0.52, -0.07), Vector3(1.03, 0.95, 0.97))
	kit.tube(0.0, 0.16, 0.32, hair, Vector3(0, 0.68, 0.33), Vector3(0.42, 0, 0), Vector3(1, 1, 0.6))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.2, hair, Vector3(side * 0.24, 0.8, 0.2), Vector3(1.0, 0.7, 0.8))
		kit.tube(0.13, 0.0, 0.36, SKIN, Vector3(side * 0.54, 0.5, -0.02), Vector3(0, 0, -side * 0.95), Vector3(1, 1, 0.5))
		# Eyebrows that mean trouble, rosy cheeks, fangs, and the grooves of a puppet's jaw.
		kit.ball(0.1, hair, Vector3(side * 0.2, 0.62, 0.4), Vector3(1.4, 0.36, 0.5), Vector3(0, side * 0.3, side * 0.4))
		kit.ball(0.09, Color("ff8fb0"), Vector3(side * 0.31, 0.27, 0.32), Vector3(1.0, 0.7, 0.4), Vector3(0, side * 0.7, 0))
		kit.box(Vector3(0.028, 0.24, 0.03), HauntedKit.INK, Vector3(side * 0.17, 0.05, 0.35), Vector3(0.25, side * 0.3, 0))
		kit.tube(0.0, 0.042, 0.12, Color.WHITE, Vector3(side * 0.095, 0.115, 0.415))
	kit.ball(0.075, Color("c9a8ee"), Vector3(0, 0.33, 0.47), Vector3(0.9, 1.0, 1.3))
	kit.ball(0.15, HauntedKit.INK, Vector3(0, 0.17, 0.385), Vector3(1.05, 0.3, 0.3))
	return kit.mesh()

static func eyes_mesh() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.105, Color("ffe14d"), Vector3(side * 0.18, 0.47, 0.41), Vector3(1.0, 1.15, 0.5), Vector3(0, side * 0.35, 0))
		kit.ball(0.045, HauntedKit.INK, Vector3(side * 0.17, 0.46, 0.46), Vector3(0.7, 1.4, 0.5))
	return kit.mesh()

func _arm() -> Mesh:
	return HauntedKit.new().ball(0.14, WOOD).tube(0.115, 0.13, 0.22, SUIT, Vector3(0, 0.13, 0)).mesh()

func _hand() -> Mesh:
	var kit := HauntedKit.new().ball(0.1, WOOD).tube(0.12, 0.15, 0.2, SUIT, Vector3(0, 0.14, 0))
	kit.tube(0.15, 0.17, 0.07, CREAM, Vector3(0, 0.25, 0)).ball(0.15, Color.WHITE, Vector3(0, 0.37, 0), Vector3(1, 1.15, 0.85))
	for i in 3:
		kit.ball(0.055, Color.WHITE, Vector3((i - 1) * 0.09, 0.5, 0), Vector3(1, 1.6, 1))
	return kit.mesh()

func _thigh() -> Mesh:
	return HauntedKit.new().tube(0.13, 0.11, 0.2, SUIT.darkened(0.1), Vector3(0, 0.09, 0)).mesh()

func _shoe() -> Mesh:
	var kit := HauntedKit.new().ball(0.1, WOOD).tube(0.1, 0.09, 0.14, SUIT.darkened(0.1), Vector3(0, 0.09, 0))
	kit.ball(0.14, HauntedKit.INK, Vector3(0, 0.22, -0.08), Vector3(0.95, 0.75, 1.5)).ball(0.05, GOLD, Vector3(0, 0.14, -0.15))
	return kit.mesh()

func _cross() -> Mesh:
	var kit := HauntedKit.new()
	kit.box(Vector3(3.3, 0.2, 0.32), WOOD).box(Vector3(0.32, 0.2, 2.6), WOOD.lightened(0.1), Vector3(0, 0.12, 0))
	for spot: Vector3 in [Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(0, 0.1, 1.1), Vector3(0, 0.1, -1.1)]:
		kit.ball(0.17, GOLD, spot)
	return kit.mesh()
