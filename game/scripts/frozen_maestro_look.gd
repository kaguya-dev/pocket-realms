class_name FrozenMaestroLook
## Maestro Tusk: a walrus in tails who conducts from the top of his own music box. Tusks and baton
## are cut from ice; the box under him turns as long as he is wound up.

const HIDE := Color("b98896")
const LIGHT := Color("f0cfc8")
const TAILS := Color("37458c")
const LINING := Color("e8505a")
const CREAM := Color("fff4e4")
const WOOD := Color("a5506a")
const SEAT := 0.47               ## height of the box he sits on

var toy := Node3D.new()
var upper := Node3D.new()        ## everything above the box: leans, bows, sags
var head := Node3D.new()
var baton: MeshInstance3D
var box: MeshInstance3D
var tempo := 1.0                 ## 0 = the box has stopped
var _visual: CharacterVisual
var _arms: Array[Node3D] = []    ## right (with the baton), left
var _pose := ""                  ## "" = keeps time; "up", "point", "wide", "limp", "bow"
var _eyes: ShaderMaterial
var _lids: MeshInstance3D
var _lines: Array[MeshInstance3D] = []

func _init(visual: CharacterVisual) -> void:
	_visual = visual
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	var mat := HauntedKit.paint(visual, 0.045, 0.06)
	var ice := FrozenKit.ice(visual, 0.3)
	box = HauntedKit.put(toy, _shape("box"), mat)
	toy.add_child(upper)
	upper.position.y = SEAT
	HauntedKit.put(upper, _shape("body"), mat)
	upper.add_child(head)
	head.position = _spot("head")
	HauntedKit.put(head, _shape("head"), mat)
	_eyes = HauntedKit.paint(visual, 0.0, 0.3)
	HauntedKit.put(head, _shape("eyes"), _eyes, Vector3.ZERO, false)
	_lids = HauntedKit.put(head, _shape("lids"), mat, Vector3.ZERO, false)
	_lids.visible = false
	_add_more(mat, ice)
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = _spot("arm") * Vector3(side, 1, 1)
		upper.add_child(arm)
		HauntedKit.put(arm, _shape("arm"), mat)
		_arms.append(arm)
	baton = _put_baton(_arms[0], mat, ice)
	HauntedKit.move_key(visual, upper, _spot("key"), Vector3.ZERO, 1.7)

## What the variants of this boss change: their parts, and where they sit.
func _shape(part: String) -> Mesh:
	return HauntedKit.once("maestro_" + part, {"box": _music_box, "body": _body, "head": _face, "eyes": _stare, "lids": _asleep, "arm": _arm}[part])

func _spot(part: String) -> Vector3:
	return {"head": Vector3(0, 1.28, 0.12), "arm": Vector3(0.68, 0.98, 0.1), "key": Vector3(0, 0.78, -0.98)}[part]

func _add_more(_mat: Material, ice: Material) -> void:
	_lines.append(FrozenKit.piece("maestro_tusks", head, _tusks, ice, Vector3.ZERO, 0.035).get_child(0))

func _put_baton(hand: Node3D, _mat: Material, ice: Material) -> MeshInstance3D:
	var stick := FrozenKit.piece("maestro_baton", hand, _stick, ice, Vector3(0, -0.72, 0.1), 0.03)
	_lines.append(stick.get_child(0))
	return stick

func rest() -> void:
	strike("")

## How he holds his flippers from now on.
func strike(pose: String) -> void:
	_pose = pose
	_lids.visible = pose == "limp" or pose == "bow"

## Every frame. `beat` counts beats and runs on between them.
func move(delta: float, beat: float, lean: float) -> void:
	box.rotation.y += delta * 1.1 * tempo
	# One is down, two is out, three is up again, like every conductor in three-four time.
	var count := fposmod(beat, 3.0)
	var part := smoothstep(0.0, 0.7, fposmod(count, 1.0))
	var ways := [Vector2(-2.5, 0.35), Vector2(-0.75, 0.2), Vector2(-1.35, 1.0), Vector2(-2.5, 0.35)]
	var now: Vector2 = ways[int(count)].lerp(ways[int(count) + 1], part)
	var other := Vector2(now.x * 0.75, now.y * 0.8)
	var sag := 0.0
	var nod := sin(beat * TAU) * 0.03
	match _pose:
		"up":
			now = Vector2(-2.75 + sin(beat * 40.0) * 0.05, 0.45)
			other = now
			nod = -0.2
		"point":
			now = Vector2(-1.5, -0.1)
			other = Vector2(-0.4, 0.7)
			nod = 0.08
		"wide":
			now = Vector2(0.5, 1.1)
			other = now
			nod = -0.35
		"limp":
			now = Vector2(-0.1, 0.12)
			other = now
			sag = 0.3
			nod = 0.45 + sin(beat * 1.6) * 0.05
		"bow":
			now = Vector2(-0.9, -0.5)
			other = Vector2(0.4, 0.9)
			sag = 0.75
			nod = 0.35
	var ease := 1.0 - exp(-14.0 * delta)
	for i in 2:
		var want := now if i == 0 else other
		var side := -1.0 if i == 0 else 1.0
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, want.x, ease)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, side * want.y, ease)
	upper.rotation.x = lerpf(upper.rotation.x, sag + lean, 1.0 - exp(-7.0 * delta))
	head.rotation.x = lerpf(head.rotation.x, nod, 1.0 - exp(-9.0 * delta))

func glow(strength: float) -> void:
	_eyes.set_shader_parameter("glow", strength)

## While he stands between you and the camera he turns into a see-through toy.
func set_ghost(on: bool) -> void:
	for line in _lines:
		line.visible = not on
	for mat in _visual._materials:
		mat.set_shader_parameter("see_through", on)
		if on and mat.next_pass:
			mat.set_meta("line", mat.next_pass)
			mat.next_pass = null
		elif not on and mat.has_meta("line"):
			mat.next_pass = mat.get_meta("line")
			mat.remove_meta("line")

# --- Shapes ----------------------------------------------------------------------------------

## A round box like a cake: velvet red, brass rims, and rows of pins that pluck the tune.
func _music_box() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(1.02, 1.0, 0.36, WOOD, Vector3(0, 0.22, 0))
	kit.ring(1.02, 0.06, FrozenKit.GOLD, Vector3(0, 0.06, 0))
	kit.ring(1.0, 0.06, FrozenKit.GOLD, Vector3(0, 0.41, 0))
	kit.tube(0.98, 0.96, 0.06, CREAM, Vector3(0, 0.44, 0))
	for i in 24:
		var a := TAU * i / 24.0
		for row in 3:
			if (i * 7 + row * 5) % 4 < 2:
				kit.ball(0.034, FrozenKit.GOLD.lightened(0.2), Vector3(sin(a) * 1.03, 0.14 + row * 0.085, cos(a) * 1.03))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		kit.flake(0.13, CREAM, Vector3(sin(a) * 1.045, 0.23, cos(a) * 1.045), Vector3(0, a, 0), 0.03)
	return kit.mesh()

func _body() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.84, HIDE, Vector3(0, 0.62, 0), Vector3(1.04, 0.86, 0.96))
	kit.ball(0.62, HIDE, Vector3(0, 1.0, 0.02), Vector3(1.08, 0.72, 0.95))
	# Shirt front, red sash, brass buttons.
	kit.ball(0.7, CREAM, Vector3(0, 0.66, 0.26), Vector3(0.78, 0.98, 0.85))
	kit.ring(0.8, 0.1, LINING, Vector3(0, 0.42, 0.03), Vector3(0.05, 0, 0), Vector3(1.03, 1.3, 0.97))
	for y: float in [0.94, 0.76, 0.58]:
		kit.ball(0.05, FrozenKit.GOLD, Vector3(0, y, 0.86 + (0.03 if y < 0.9 else -0.05)))
	# The tailcoat: two broad halves, lapels, and tails that lie over the box behind him.
	for side: float in [-1.0, 1.0]:
		kit.ball(0.86, TAILS, Vector3(side * 0.1, 0.66, -0.07), Vector3(1.0, 0.9, 0.94), Vector3(0, side * 0.12, 0))
		kit.box(Vector3(0.17, 0.6, 0.1), LINING, Vector3(side * 0.36, 0.93, 0.72), Vector3(-0.28, side * 0.35, side * 0.32))
		kit.ball(0.36, TAILS, Vector3(side * 0.62, 1.0, 0.06), Vector3(0.95, 0.85, 0.95))
		kit.ball(0.3, TAILS, Vector3(side * 0.27, 0.12, -0.92), Vector3(0.75, 0.5, 1.5), Vector3(-0.35, side * 0.12, 0))
		kit.ball(0.12, FrozenKit.GOLD, Vector3(side * 0.27, 0.02, -1.33), Vector3(1.2, 0.5, 0.8))
		# Hind flippers peep out in front.
		kit.ball(0.24, HIDE.darkened(0.1), Vector3(side * 0.34, 0.07, 0.78), Vector3(0.95, 0.42, 1.3), Vector3(0, side * 0.35, 0))
		for i in 3:
			kit.ball(0.075, HIDE.darkened(0.18), Vector3(side * (0.36 + (i - 1) * 0.13), 0.06, 1.05 - absf(i - 1) * 0.05), Vector3(0.9, 0.6, 1.2))
	for side: float in [-1.0, 1.0]:
		kit.tube(0.17, 0.05, 0.26, LINING.lightened(0.08), Vector3(side * 0.15, 1.2, 0.62), Vector3(0, 0, side * PI / 2), Vector3(1, 1, 0.55))
	kit.ball(0.08, FrozenKit.GOLD, Vector3(0, 1.2, 0.66))
	return kit.mesh()

func _face() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.54, HIDE, Vector3(0, 0.36, 0), Vector3(1.05, 0.95, 0.98))
	# The muzzle: two big whiskered cushions, a nose, a dark mouth below.
	kit.ball(0.2, Color("6b3a4c"), Vector3(0, 0.05, 0.44), Vector3(1.0, 0.55, 0.6))
	kit.ball(0.12, LIGHT, Vector3(0, -0.06, 0.4), Vector3(1.5, 0.7, 0.8))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.29, LIGHT, Vector3(side * 0.21, 0.2, 0.47), Vector3(1.05, 0.82, 0.78))
		for i in 6:
			kit.ball(0.022, HIDE.darkened(0.35), Vector3(side * (0.18 + 0.11 * (i % 3)), 0.27 - 0.12 * (i / 3), 0.685 - 0.05 * (i % 3)))
		for i in 3:
			kit.tube(0.016, 0.008, 0.36, CREAM, Vector3(side * 0.58, 0.24 - i * 0.075, 0.5), Vector3(0, side * -0.3, side * (-1.45 - i * 0.16)))
		# Cheeks, and eyebrows like two snowdrifts.
		kit.ball(0.11, Color("ff9aa6"), Vector3(side * 0.42, 0.33, 0.33), Vector3(0.9, 0.7, 0.5), Vector3(0, side * 0.8, 0))
		kit.ball(0.16, FrozenKit.SNOW, Vector3(side * 0.23, 0.69, 0.4), Vector3(1.35, 0.5, 0.6), Vector3(0.1, side * 0.35, side * 0.32))
		# Wild white hair, brushed back at both sides.
		for tuft in [[0.45, 0.52, -0.12, 0.24], [0.58, 0.36, -0.2, 0.2], [0.44, 0.22, -0.26, 0.2], [0.68, 0.55, -0.24, 0.13], [0.3, 0.74, -0.22, 0.22]]:
			kit.ball(tuft[3], FrozenKit.SNOW, Vector3(side * tuft[0], tuft[1], tuft[2]), Vector3(1.15, 0.85, 1.0), Vector3(0, 0, side * 0.5))
	kit.ball(0.1, Color("6b3a4c"), Vector3(0, 0.38, 0.62), Vector3(1.25, 0.8, 0.7))
	kit.ball(0.34, FrozenKit.SNOW, Vector3(0, 0.62, -0.3), Vector3(1.2, 0.8, 0.8))
	# A monocle on a cord.
	kit.ring(0.135, 0.022, FrozenKit.GOLD, Vector3(0.21, 0.51, 0.49), Vector3(PI / 2 - 0.12, 0.35, 0))
	for i in 5:
		kit.ball(0.017, FrozenKit.GOLD, Vector3(0.36 + 0.035 * i, 0.42 - 0.075 * i, 0.42 - 0.045 * i))
	return kit.mesh()

func _stare() -> Mesh:
	var kit := FrozenKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.1, Color("fffbe0"), Vector3(side * 0.2, 0.51, 0.45), Vector3(1.0, 1.1, 0.5), Vector3(0, side * 0.35, 0))
		kit.ball(0.05, HauntedKit.INK, Vector3(side * 0.19, 0.5, 0.5), Vector3(0.9, 1.35, 0.5))
		kit.ball(0.017, Color.WHITE, Vector3(side * 0.19 + 0.02, 0.535, 0.525))
	return kit.mesh()

## Closed eyelids, laid over the eyes while he sleeps.
func _asleep() -> Mesh:
	var kit := FrozenKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.115, HIDE.lightened(0.06), Vector3(side * 0.2, 0.51, 0.455), Vector3(1.0, 1.1, 0.55), Vector3(0, side * 0.35, 0))
		kit.box(Vector3(0.17, 0.025, 0.03), HauntedKit.INK, Vector3(side * 0.2, 0.47, 0.515), Vector3(0, side * 0.35, side * -0.12))
	return kit.mesh()

func _tusks(kit: FrozenKit) -> void:
	for side: float in [-1.0, 1.0]:
		kit.gem([[0.085, 0.0], [0.1, -0.1], [0.07, -0.45], [0.0, -0.8]], 6, Color("d8f4ff"), Vector3(side * 0.2, 0.1, 0.52), Vector3(-0.1, 0, side * 0.1))

func _arm() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.23, TAILS, Vector3.ZERO)
	kit.tube(0.2, 0.23, 0.42, TAILS, Vector3(0, -0.22, 0))
	kit.tube(0.225, 0.225, 0.1, CREAM, Vector3(0, -0.46, 0))
	kit.ball(0.05, FrozenKit.GOLD, Vector3(0, -0.46, 0.22))
	kit.ball(0.2, HIDE, Vector3(0, -0.66, 0), Vector3(1.05, 1.15, 0.62))
	for i in 3:
		kit.ball(0.08, HIDE.darkened(0.08), Vector3((i - 1) * 0.12, -0.84, 0), Vector3(0.85, 1.3, 0.8))
	return kit.mesh()

func _stick(kit: FrozenKit) -> void:
	kit.gem([[0.0, -0.16], [0.09, -0.08], [0.06, 0.04], [0.045, 0.1], [0.03, 1.1], [0.0, 1.25]], 6, Color("cdf2ff"), Vector3.ZERO, Vector3(PI / 2 + 0.35, 0, 0))

## What keeps him safe while he changes his tune: a block of ice.
static func shell() -> Mesh:
	var kit := FrozenKit.new()
	kit.gem([[2.7, -0.2], [3.0, 1.2], [2.9, 4.4], [1.9, 5.6], [0.0, 5.9]], 7, Color.WHITE)
	return kit.mesh()
