class_name PetLook
extends Node3D
## How the small wind-up companions are built and how they move their legs, wings or wheels. A few meshes
## each, made once and shared, because six of them may run around together. Feet at 0, nose towards +Z.

const CREAM := Color("fff4e0")
const INKY := Color("3b2140")
const BRASS := Color("ffc53d")
const LINE := 0.022
## How each one gets around: walk (legs), fly (wings), roll (wheels), slide (on its belly), or hop.
const KINDS := {"beetle": "walk", "pincushion": "walk", "bobbin": "fly", "radio": "roll", "seal": "slide", "teapot": "walk",
	"checker": "hop", "bookend": "walk", "hatter": "hop"}
const KEYS := {"beetle": Vector3(0, 0.50, -0.06), "pincushion": Vector3(0, 0.30, -0.36), "bobbin": Vector3(0, 0.30, -0.24), "radio": Vector3(0, 0.62, -0.08),
	"seal": Vector3(0, 0.36, -0.14), "teapot": Vector3(0, 0.36, -0.40), "checker": Vector3(0, 0.26, -0.37), "bookend": Vector3(0, 0.80, -0.12), "hatter": Vector3(0, 0.24, -0.33)}
const UPRIGHT := ["beetle", "radio", "seal", "bookend"]      ## the key stands on top instead of sticking out behind

var kind := ""
var moves := ""
var pace := 0.0                 ## how fast it runs, in metres a second
var hop := 0.0                  ## how high it is in the air
var sleepy := 0.0               ## 1 = fast asleep
var lean := Vector3.ZERO        ## bow, turn of the head, tilt
var body := Node3D.new()
var _crafted := false           # the handmade look; its upright key stands by itself
var _parts := {}
var _lids: MeshInstance3D
var _key: MeshInstance3D
var _time := randf() * 9.0
var _blink := 2.0
var _squash := 0.0
var _squash_speed := 0.0

func _init(which: String) -> void:
	kind = which if KINDS.has(which) else "beetle"
	moves = KINDS[kind]
	add_child(body)
	_part("body", Vector3.ZERO, Callable(self, "_%s_body" % kind))
	_lids = _part("lids", Vector3.ZERO, Callable(self, "_%s_lids" % kind), false)
	_lids.visible = false
	_key = _part("key_up" if kind in UPRIGHT else "key", KEYS[kind], _make_key.bind(kind in UPRIGHT), false)
	if kind in UPRIGHT and not _crafted:
		_key.rotation.x = PI / 2.0
	match moves:
		"walk":
			for side in ["a", "b"]:
				_part("legs_" + side, Vector3(0, 0.14, 0), Callable(self, "_%s_legs" % kind).bind(1.0 if side == "a" else -1.0), false)
		"fly":
			for side: float in [-1.0, 1.0]:
				_part("wing_%d" % side, Vector3(side * 0.17, 0.34, -0.02), Callable(self, "_%s_wing" % kind).bind(side), false)
		"roll":
			for z: float in [-0.19, 0.17]:
				_part("wheels_%d" % signf(z), Vector3(0, 0.12, z), Callable(self, "_%s_wheels" % kind), false)
		"slide":
			for side: float in [-1.0, 1.0]:
				_part("flipper_%d" % side, Vector3(side * 0.24, 0.16, 0.06), Callable(self, "_%s_flipper" % kind).bind(side), false)
		"hop":
			for side: float in [-1.0, 1.0]:
				_part("spring_%d" % side, Vector3(side * 0.25, 0.13, -0.14), Callable(self, "_%s_spring" % kind).bind(side), false)

## `inked`: with a line around it. Small moving pieces do without, to save drawing.
func _part(name_: String, pos: Vector3, build: Callable, inked := true) -> MeshInstance3D:
	var piece := "pet_%s_%s" % [kind, "key" if name_.begins_with("key") else name_]
	if LookParts.crafted and CraftThings.has(piece):      # sculpted: made in place on the whole pet, so taken back to the point it turns around
		_crafted = true
		var made := CraftThings.prop_of(piece, body, pos)
		made.mesh = CraftThings.mesh_at(piece, Transform3D(Basis(), -pos))
		if not inked:
			made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_parts[name_] = made
		return made
	var node := Inked.put(body, "pet/%s/%s" % ["" if name_.begins_with("key") else kind, name_], build, pos, LINE)
	if not inked:
		node.get_child(0).free()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parts[name_] = node
	return node

func squash(amount: float) -> void: _squash_speed += amount * 14.0

## Every frame, by whoever leads it around.
func animate(delta: float) -> void:
	_time += delta * (1.0 + pace * 0.9)
	var gait := clampf(pace / 3.0, 0.0, 1.0) * (1.0 - sleepy)
	_squash_speed += (-_squash * 320.0 - _squash_speed * 14.0) * minf(delta, 0.03)
	_squash = clampf(_squash + _squash_speed * minf(delta, 0.03), -0.4, 0.4)
	var breath := sin(_time * (2.2 if sleepy < 0.5 else 1.2)) * lerpf(0.012, 0.03, sleepy)
	body.scale = Vector3(1.0 + _squash * 0.5, 1.0 - _squash + breath, 1.0 + _squash * 0.5)
	body.position.y = hop
	body.rotation = Vector3(lean.x, lean.y, lean.z)
	match moves:
		"walk":
			for side: float in [-1.0, 1.0]:      # three or two feet at a time reach out while the others push
				var legs: Node3D = _parts.legs_a if side > 0.0 else _parts.legs_b
				legs.position = Vector3(0, 0.14 + maxf(cos(_time * 11.0) * side, 0.0) * 0.055 * gait, sin(_time * 11.0) * side * 0.075 * gait)
			body.position.y += absf(sin(_time * 11.0)) * 0.045 * gait - 0.07 * sleepy
			body.rotation.z += sin(_time * 11.0) * 0.07 * gait
		"fly":
			var up := (1.0 - sleepy)
			var flap := sin(_time * (15.0 + 5.0 * gait)) * 0.75 * up
			_parts["wing_1"].rotation.z = flap - 1.1 * sleepy
			_parts["wing_-1"].rotation.z = -flap + 1.1 * sleepy
			body.position.y += (0.52 + sin(_time * 2.6) * 0.07) * up
			body.rotation.x += 0.30 * gait
		"roll":
			for wheels in ["wheels_1", "wheels_-1"]:
				_parts[wheels].rotation.x += delta * pace / 0.12
			body.rotation.x -= 0.10 * gait
			body.position.y += absf(sin(_time * 16.0)) * 0.012 * gait
		"slide":
			var push := sin(_time * 6.0)
			_parts["flipper_1"].rotation = Vector3(push * 0.7 * gait, 0, -0.25 - 0.2 * absf(push) * gait)
			_parts["flipper_-1"].rotation = Vector3(push * 0.7 * gait, 0, 0.25 + 0.2 * absf(push) * gait)
			body.rotation.y += sin(_time * 6.0) * 0.12 * gait
			body.rotation.x -= 0.10 * gait
		"hop":
			var leap := sin(_time * 5.2)                  # half the time in the air, half of it gathering itself
			var up := maxf(leap, 0.0) * gait
			var low := maxf(-leap, 0.0) * gait
			body.position.y += up * 0.26 - 0.05 * sleepy
			body.scale *= Vector3(1.0 + 0.10 * low - 0.05 * up, 1.0 - 0.16 * low + 0.10 * up, 1.0 + 0.10 * low)
			body.rotation.x -= cos(_time * 5.2) * 0.22 * gait
			for side in ["spring_1", "spring_-1"]:
				_parts[side].rotation.x = up * 1.5
				_parts[side].position.y = 0.13 - up * 0.04
	_key.rotate_object_local(Vector3.UP if _crafted and kind in UPRIGHT else Vector3.BACK, delta * lerpf(1.4 + 5.0 * gait, 0.25, sleepy))
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.8, 5.0)
	_lids.visible = sleepy > 0.5 or _blink < 0.0

# --- Shapes ---------------------------------------------------------------------------------

static func _make_key(kit: LevelKit, upright: bool) -> void:
	kit.at(Vector3(0, 0, 0.05), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.0, -0.12, BRASS], [0.028, -0.12, BRASS], [0.028, 0.06, BRASS], [0.0, 0.06, BRASS]], 7)
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 0.075, 0, -0.10 if upright else -0.08), Basis.IDENTITY if upright else Basis(Vector3.RIGHT, PI / 2)).lathe([[0.034, -0.016, BRASS], [0.082, -0.016, BRASS], [0.082, 0.016, BRASS.lightened(0.2)], [0.034, 0.016, BRASS], [0.034, -0.016, BRASS]], 12)
	kit.at(Vector3.ZERO)

## Two button eyes with a spark in them.
static func _eyes(kit: LevelKit, x: float, y: float, z: float, size: float, white := true) -> void:
	for side: float in [-1.0, 1.0]:
		if white:
			kit.ball(size, Vector3(side * x, y, z), CREAM, 14, Vector3(1, 1.12, 0.55))
		kit.ball(size * 0.62, Vector3(side * x * 0.95, y - size * 0.05, z + size * (0.42 if white else 0.2)), INKY, 12, Vector3(1, 1.15, 0.4))
		kit.ball(size * 0.2, Vector3(side * x * 0.95 + size * 0.22, y + size * 0.28, z + size * (0.68 if white else 0.45)), Color.WHITE, 7, Vector3(1, 1, 0.5))

static func _shut(kit: LevelKit, x: float, y: float, z: float, size: float, skin: Color) -> void:
	for side: float in [-1.0, 1.0]:
		kit.ball(size * 1.08, Vector3(side * x, y, z), skin, 14, Vector3(1, 1.12, 0.85))
		for i in 5:
			var a := (i - 2) * 0.42
			kit.ball(size * 0.14, Vector3(side * x + sin(a) * size * 0.75, y - size * 0.18 - cos(a) * size * 0.28, z + size * (0.80 + 0.1 * cos(a))), INKY, 6, Vector3(1, 0.8, 0.6))

static func _feet(kit: LevelKit, spots: Array, color: Color, size: float) -> void:
	for at: Vector2 in spots:
		kit.lathe([[0.0, -0.14, color.darkened(0.15)], [size * 1.15, -0.14, color.darkened(0.15)], [size * 1.1, -0.09, color], [size * 0.7, 0.0, color], [size * 0.6, 0.06, color], [0.0, 0.06, color]], 9, Vector3(at.x, 0, at.y))

# A ladybird whose shell is a big coat button. The starter, everybody has one.
const SHELL := Color("f2553f")

func _beetle_body(kit: LevelKit) -> void:
	kit.ball(0.27, Vector3(0, 0.19, -0.04), Color("4b3a63"), 16, Vector3(1.05, 0.5, 1.15))
	kit.at(Vector3(0, 0.22, -0.06), Basis(Vector3.RIGHT, -0.10))
	kit.lathe([[0.30, -0.03, SHELL.darkened(0.25)], [0.355, 0.0, SHELL], [0.36, 0.05, SHELL], [0.325, 0.12, SHELL.lightened(0.10)], [0.265, 0.155, SHELL.lightened(0.10)], [0.235, 0.135, SHELL.darkened(0.12)], [0.15, 0.165, SHELL], [0.0, 0.18, SHELL]], 24)
	for i in 4:          # the holes, with thread through them
		var a := PI / 4.0 + i * PI / 2.0
		kit.ball(0.044, Vector3(sin(a) * 0.115, 0.17, cos(a) * 0.115), INKY, 10, Vector3(1, 0.4, 1))
	kit.box(Vector3(0.036, 0.03, 0.2), Vector3(0.08, 0.19, 0), CREAM, 0.01).box(Vector3(0.036, 0.03, 0.2), Vector3(-0.08, 0.19, 0), CREAM, 0.01)
	kit.at(Vector3.ZERO)
	kit.ball(0.19, Vector3(0, 0.25, 0.33), Color("4b3a63"), 16, Vector3(1.1, 0.95, 0.85))
	_eyes(kit, 0.09, 0.29, 0.44, 0.082)
	kit.ball(0.03, Vector3(0, 0.205, 0.495), Color("ff9ea8"), 8, Vector3(1.4, 0.8, 0.6))
	for side: float in [-1.0, 1.0]:      # feelers with a bead
		for i in 4:
			kit.ball(0.017, Vector3(side * (0.07 + i * 0.025), 0.41 + i * 0.04, 0.33 + i * 0.022), INKY, 6)
		kit.ball(0.042, Vector3(side * 0.17, 0.57, 0.42), BRASS, 10)

func _beetle_lids(kit: LevelKit) -> void: _shut(kit, 0.09, 0.29, 0.44, 0.082, Color("4b3a63"))

func _beetle_legs(kit: LevelKit, side: float) -> void: _feet(kit, [Vector2(side * 0.23, 0.17), Vector2(-side * 0.27, -0.05), Vector2(side * 0.23, -0.26)], INKY.lightened(0.12), 0.05)

# Forest: a hedgehog that is a pincushion.
const CUSHION := Color("e0506a")

func _pincushion_body(kit: LevelKit) -> void:
	kit.at(Vector3(0, 0.31, -0.07), Basis(Vector3.RIGHT, PI / 2.0))
	var rows := []
	for i in 9:
		var a := PI * i / 8.0 - PI / 2.0
		var slices := []
		for s in 20:
			slices.append(CUSHION.darkened(0.16) if s % 5 == 0 else CUSHION)
		rows.append([cos(a) * 0.31, sin(a) * 0.33, slices])
	kit.lathe(rows, 20)
	kit.at(Vector3.ZERO)
	var heads := [Color("ffd23f"), Color("6fc3ff"), Color("fff4e0"), Color("8fe07a"), Color("ff9fd0")]
	var back := Basis(Vector3.RIGHT, -0.62)
	for i in 22:         # pins, all over the back
		var up := 1.0 - (i + 0.5) / 22.0 * 0.78
		var turn := i * 2.399
		var way := back * Vector3(sin(turn) * sqrt(1.0 - up * up), up, cos(turn) * sqrt(1.0 - up * up))
		if way.z < -0.85 and way.y < 0.3:
			continue             # the key is there
		var at := Vector3(0, 0.31, -0.07) + way * 0.30
		kit.at(at, Basis(Quaternion(Vector3.UP, way))).lathe([[0.010, 0.0, Color("d9e2ea")], [0.010, 0.13, Color("d9e2ea")]], 5)
		kit.ball(0.038, Vector3(0, 0.14, 0), heads[i % 5], 8)
	kit.at(Vector3.ZERO)
	var felt := Color("f3cfa0")
	kit.ball(0.225, Vector3(0, 0.27, 0.20), felt, 16, Vector3(1.05, 0.95, 0.8))
	kit.at(Vector3(0, 0.24, 0.36), Basis(Vector3.RIGHT, PI / 2.0 - 0.1)).lathe([[0.12, -0.05, felt], [0.085, 0.05, felt], [0.04, 0.11, felt], [0.0, 0.12, felt]], 12).at(Vector3.ZERO)
	kit.ball(0.045, Vector3(0, 0.26, 0.48), INKY, 10)
	_eyes(kit, 0.105, 0.335, 0.345, 0.058, false)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.065, Vector3(side * 0.17, 0.45, 0.17), felt.darkened(0.12), 10, Vector3(1, 1, 0.55))
		kit.ball(0.038, Vector3(side * 0.165, 0.25, 0.34), Color("ff9ea8"), 8, Vector3(1, 0.7, 0.5))

func _pincushion_lids(kit: LevelKit) -> void: _shut(kit, 0.105, 0.335, 0.335, 0.06, Color("f3cfa0"))

func _pincushion_legs(kit: LevelKit, side: float) -> void: _feet(kit, [Vector2(side * 0.15, 0.16), Vector2(-side * 0.16, -0.20)], Color("d9a878"), 0.062)

# Haunted: a bat around a bobbin of thread.
const THREAD := Color("8a5fd0")

func _bobbin_body(kit: LevelKit) -> void:
	var wood := Color("e0a45c")
	for y: float in [0.10, 0.50]:
		kit.lathe([[0.0, 0.0, wood], [0.21, 0.0, wood], [0.225, 0.02, wood.lightened(0.12)], [0.225, 0.05, wood.lightened(0.12)], [0.21, 0.07, wood], [0.0, 0.07, wood]], 18, Vector3(0, y, 0))
	var rows := []
	for i in 9:
		var y := 0.17 + i * 0.0412
		rows.append([0.185 + 0.012 * sin(i * 0.4), y, THREAD.darkened(0.14) if i % 2 else THREAD])
	kit.lathe(rows, 18)
	_eyes(kit, 0.085, 0.37, 0.165, 0.075)
	for side: float in [-1.0, 1.0]:
		# Ears of felt, and one small tooth on each side.
		var tip := Vector3(side * 0.19, 0.80, 0.0)
		for face: float in [1.0, -1.0]:
			kit.tri(Vector3(side * 0.04, 0.56, face * 0.035), Vector3(side * 0.20, 0.55, face * 0.035), tip, Color("5a3f8f") if face < 0.0 else Color("c9a6ff"), Vector3(0, 0, face))
		kit.quad(Vector3(side * 0.04, 0.56, 0.035), Vector3(side * 0.04, 0.56, -0.035), tip, tip, Color("5a3f8f"), Vector3(-side, 0.3, 0))
		kit.quad(Vector3(side * 0.20, 0.55, 0.035), Vector3(side * 0.20, 0.55, -0.035), tip, tip, Color("5a3f8f"), Vector3(side, 0.3, 0))
		kit.lathe([[0.0, -0.045, CREAM], [0.018, 0.0, CREAM], [0.0, 0.004, CREAM]], 6, Vector3(side * 0.035, 0.265, 0.195))
		kit.ball(0.035, Vector3(side * 0.13, 0.285, 0.145), Color("ff9ed0"), 8, Vector3(1, 0.7, 0.5))
	kit.box(Vector3(0.11, 0.016, 0.02), Vector3(0, 0.268, 0.19), INKY, 0.005)
	# The loose end of the thread.
	for i in 5:
		kit.ball(0.016, Vector3(0.12 + 0.03 * sin(i * 1.3), 0.09 - i * 0.035, -0.06), THREAD.lightened(0.15), 6)

func _bobbin_lids(kit: LevelKit) -> void: _shut(kit, 0.085, 0.37, 0.165, 0.075, THREAD)

func _bobbin_wing(kit: LevelKit, side: float) -> void:
	var cloth := Color("5a3f8f")
	var top := [Vector2(0, 0.06), Vector2(0.18, 0.17), Vector2(0.40, 0.13)]
	var low := [Vector2(0.0, -0.09), Vector2(0.14, -0.05), Vector2(0.27, -0.13), Vector2(0.40, 0.13)]
	for face: float in [1.0, -1.0]:
		for tri: Array in [[top[0], top[1], low[1]], [top[0], low[1], low[0]], [top[1], low[2], low[1]], [top[1], top[2], low[2]]]:
			kit.tri(_flat(tri[0], side, face), _flat(tri[1], side, face), _flat(tri[2], side, face), cloth if face < 0.0 else cloth.lightened(0.14), Vector3(0, 0, face))
	var round_ := [top[0], top[1], top[2], low[2], low[1], low[0]]
	for i in 6:
		var a: Vector2 = round_[i]
		var b: Vector2 = round_[(i + 1) % 6]
		var out := Vector3((b.y - a.y) * -side, b.x - a.x, 0)
		kit.quad(_flat(a, side, 1.0), _flat(b, side, 1.0), _flat(b, side, -1.0), _flat(a, side, -1.0), Color("7d5cc0"), out)

static func _flat(p: Vector2, side: float, face: float) -> Vector3: return Vector3(p.x * side, p.y, face * 0.014)

# Neon: a pup that is a pocket radio on wheels.
const RADIO := Color("2fb8c6")

func _radio_body(kit: LevelKit) -> void:
	kit.box(Vector3(0.40, 0.27, 0.52), Vector3(0, 0.30, -0.05), RADIO, 0.07)
	kit.box(Vector3(0.42, 0.05, 0.46), Vector3(0, 0.24, -0.05), CREAM, 0.02)
	for side: float in [-1.0, 1.0]:      # a speaker on one side, a dial on the other
		kit.at(Vector3(side * 0.195, 0.335, -0.13), Basis(Vector3.BACK, -side * PI / 2.0))
		kit.lathe([[0.0, 0.0, CREAM], [0.085, 0.0, CREAM], [0.085, 0.025, CREAM], [0.066, 0.03, INKY], [0.0, 0.02, INKY.lightened(0.2)]], 16)
		kit.ball(0.026, Vector3(0, 0.03, 0), Color("ff4f9a"), 8)
	kit.at(Vector3.ZERO)
	kit.box(Vector3(0.36, 0.30, 0.25), Vector3(0, 0.52, 0.27), RADIO.lightened(0.10), 0.075)
	kit.box(Vector3(0.29, 0.19, 0.04), Vector3(0, 0.545, 0.395), INKY, 0.03)
	for side: float in [-1.0, 1.0]:      # its face is a little screen
		kit.box(Vector3(0.05, 0.085, 0.03), Vector3(side * 0.07, 0.555, 0.412), Color("7dfbff"), 0.012)
		kit.box(Vector3(0.075, 0.20, 0.12), Vector3(side * 0.215, 0.55, 0.23), Color("ff4f9a"), 0.03)
	kit.ball(0.045, Vector3(0, 0.425, 0.41), INKY, 10, Vector3(1.2, 0.85, 0.7))
	# The aerial is its tail.
	kit.at(Vector3(0, 0.40, -0.29), Basis(Vector3.RIGHT, -0.6)).lathe([[0.02, 0.0, Color("d9e2ea")], [0.015, 0.17, Color("d9e2ea")], [0.010, 0.17, Color("d9e2ea")], [0.010, 0.33, Color("d9e2ea")]], 7).ball(0.042, Vector3(0, 0.35, 0), Color("ffd23f"), 10).at(Vector3.ZERO)

func _radio_lids(kit: LevelKit) -> void:
	kit.box(Vector3(0.22, 0.12, 0.03), Vector3(0, 0.555, 0.416), INKY, 0.01)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.075, 0.02, 0.02), Vector3(side * 0.07, 0.54, 0.432), Color("7dfbff"), 0.005)

func _radio_wheels(kit: LevelKit) -> void:
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 0.2, 0, 0), Basis(Vector3.BACK, PI / 2.0))
		kit.lathe([[0.0, -0.045, CREAM], [0.07, -0.045, CREAM], [0.08, -0.04, INKY.lightened(0.12)], [0.12, -0.03, INKY.lightened(0.12)], [0.12, 0.03, INKY.lightened(0.12)], [0.08, 0.04, INKY.lightened(0.12)], [0.07, 0.045, CREAM], [0.0, 0.045, CREAM]], 16)
	kit.at(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.015, 0.10, 0.025), Vector3(side * 0.248, 0, 0), Color("ff4f9a"), 0.004)

# Frozen: a seal cut from an old slipper, with its own scarf and a bobble.
const FELT := Color("8fb4d9")

func _seal_body(kit: LevelKit) -> void:
	kit.at(Vector3(0, 0.17, -0.10), Basis(Vector3.RIGHT, PI / 2.0 + 0.12))
	kit.lathe([[0.0, -0.44, FELT], [0.07, -0.42, FELT], [0.13, -0.28, FELT], [0.21, -0.08, FELT], [0.235, 0.10, FELT], [0.20, 0.26, FELT], [0.10, 0.36, FELT], [0.0, 0.38, FELT]], 18, Vector3.ZERO, Vector3(1, 1, 0.85))
	kit.at(Vector3.ZERO)
	kit.ball(0.185, Vector3(0, 0.13, 0.07), CREAM, 14, Vector3(0.95, 0.62, 1.2))
	kit.ball(0.205, Vector3(0, 0.40, 0.23), FELT, 18, Vector3(1.0, 0.95, 0.95))
	kit.ball(0.10, Vector3(0, 0.355, 0.385), CREAM, 14, Vector3(1.25, 0.8, 0.75))
	kit.ball(0.042, Vector3(0, 0.405, 0.455), INKY, 10, Vector3(1.2, 0.85, 0.8))
	_eyes(kit, 0.105, 0.455, 0.375, 0.056, false)
	for side: float in [-1.0, 1.0]:
		for i in 3:      # whiskers are stitches
			kit.at(Vector3(side * 0.125, 0.365 - i * 0.026, 0.40), Basis(Vector3.UP, -side * 0.5) * Basis(Vector3.BACK, side * (0.25 - i * 0.25))).box(Vector3(0.085, 0.009, 0.009), Vector3(side * 0.03, 0, 0), INKY, 0.002)
		kit.at(Vector3(side * 0.09, 0.13, -0.53), Basis(Vector3.UP, side * 0.55)).ball(0.10, Vector3.ZERO, FELT.darkened(0.1), 10, Vector3(0.65, 0.28, 1.15))
	kit.at(Vector3(0, 0.275, 0.13), Basis(Vector3.RIGHT, 0.45))
	var knit := []
	for s in 16:
		knit.append(Color("e8505a") if s % 4 < 2 else Color("fff4e0"))
	kit.lathe([[0.17, -0.045, knit], [0.215, -0.03, knit], [0.225, 0.0, knit], [0.215, 0.03, knit], [0.17, 0.045, knit]], 16)
	kit.at(Vector3(0.11, 0.18, 0.27), Basis(Vector3.BACK, 0.2)).box(Vector3(0.085, 0.19, 0.035), Vector3(0, -0.02, 0), Color("e8505a"), 0.015).box(Vector3(0.088, 0.04, 0.037), Vector3(0, -0.07, 0), CREAM, 0.008)
	kit.at(Vector3.ZERO).ball(0.062, Vector3(0, 0.62, 0.20), Color("ffd98a"), 12)

func _seal_lids(kit: LevelKit) -> void: _shut(kit, 0.105, 0.455, 0.365, 0.058, FELT)

func _seal_flipper(kit: LevelKit, side: float) -> void: kit.ball(0.12, Vector3(side * 0.075, -0.09, 0.0), FELT.darkened(0.1), 12, Vector3(1.05, 0.28, 0.65))

# Desert: a tortoise that carries a teapot.
const CHINA := Color("f7efe0")
const GLAZE := Color("3f7fc4")

func _teapot_body(kit: LevelKit) -> void:
	var skin := Color("8fbf6a")
	var band := []
	for s in 20:
		band.append(GLAZE if s % 2 == 0 else CHINA)
	kit.lathe([[0.0, 0.13, skin.darkened(0.2)], [0.27, 0.13, skin.darkened(0.2)], [0.33, 0.17, GLAZE], [0.35, 0.22, band], [0.345, 0.28, CHINA], [0.30, 0.38, GLAZE], [0.285, 0.40, CHINA], [0.20, 0.47, CHINA], [0.19, 0.48, GLAZE], [0.20, 0.50, GLAZE], [0.10, 0.545, CHINA], [0.0, 0.56, CHINA]], 20, Vector3(0, 0, -0.07))
	kit.ball(0.05, Vector3(0, 0.59, -0.07), GLAZE, 12)
	for i in 6:          # painted flowers on the china
		var a := i * TAU / 6.0 + 0.5
		kit.ball(0.034, Vector3(sin(a) * 0.325, 0.33, cos(a) * 0.325 - 0.07), Color("e8805a"), 8, Vector3(1, 1, 1))
	# The spout on one side, the handle on the other.
	for i in 13:
		var t := i / 12.0
		kit.ball(lerpf(0.078, 0.046, t), Vector3(0.30 + t * 0.18, 0.27 + t * t * 0.23, -0.07), CHINA if i < 11 else GLAZE, 12)
	for i in 17:
		var a := -1.35 + i * 2.7 / 16.0
		kit.ball(0.032, Vector3(-0.32 - cos(a) * 0.12, 0.32 + sin(a) * 0.12, -0.07), GLAZE, 8)
	kit.ball(0.085, Vector3(0, 0.22, 0.27), skin, 12, Vector3(1, 1, 1.3))
	kit.ball(0.155, Vector3(0, 0.31, 0.38), skin, 16, Vector3(1.05, 0.95, 0.98))
	_eyes(kit, 0.082, 0.355, 0.48, 0.062)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.03, Vector3(side * 0.105, 0.275, 0.50), Color("ff9ea8"), 8, Vector3(1, 0.7, 0.5))
	for i in 5:
		var a := (i - 2) * 0.33
		kit.ball(0.010, Vector3(sin(a) * 0.085, 0.265 - cos(a) * 0.02, 0.515 + cos(a) * 0.015), INKY, 5)

func _teapot_lids(kit: LevelKit) -> void: _shut(kit, 0.082, 0.355, 0.48, 0.062, Color("8fbf6a"))

func _teapot_legs(kit: LevelKit, side: float) -> void: _feet(kit, [Vector2(side * 0.21, 0.15), Vector2(-side * 0.21, -0.27)], Color("7fae5c"), 0.075)

# Table: a frog made of two counters. Its mouth is the gap between them.
const COUNTER := Color("4fae6a")

func _checker_body(kit: LevelKit) -> void:
	var rim := []
	for i in 28:
		rim.append(COUNTER.darkened(0.12) if i % 2 else COUNTER)      # milled edges, as on a real one
	var belly := rim.duplicate()
	for i: int in [-4, -3, -2, -1, 0, 1, 2, 3]:
		belly[i] = CREAM
	kit.lathe([[0.0, 0.05, COUNTER.darkened(0.2)], [0.27, 0.05, COUNTER.darkened(0.2)], [0.32, 0.075, belly], [0.32, 0.155, COUNTER], [0.29, 0.18, Color("d8546a")], [0.0, 0.18, Color("d8546a")]], 28)
	# The upper one is tilted back a little: it is always about to say something.
	kit.at(Vector3(0, 0.215, -0.02), Basis(Vector3.RIGHT, -0.13))
	kit.lathe([[0.0, 0.0, Color("8f2f48")], [0.29, 0.0, COUNTER], [0.32, 0.025, rim], [0.32, 0.105, COUNTER.lightened(0.12)], [0.29, 0.13, COUNTER.lightened(0.12)], [0.235, 0.13, COUNTER.darkened(0.1)], [0.225, 0.112, COUNTER], [0.135, 0.112, COUNTER.darkened(0.1)], [0.125, 0.130, COUNTER.lightened(0.12)], [0.0, 0.132, COUNTER]], 28)
	kit.at(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.105, Vector3(side * 0.155, 0.405, 0.125), COUNTER, 14, Vector3(1.0, 1.0, 0.95))
		kit.at(Vector3(sin(side * 0.72) * 0.312, 0.302, cos(0.72) * 0.312 - 0.02), Basis(Vector3.UP, side * 0.72)).ball(0.036, Vector3.ZERO, Color("ff9ea8"), 10, Vector3(1.2, 0.8, 0.35)).at(Vector3.ZERO)
		kit.lathe([[0.0, 0.0, COUNTER], [0.085, 0.0, COUNTER], [0.075, 0.035, COUNTER], [0.05, 0.10, COUNTER], [0.0, 0.11, COUNTER]], 10, Vector3(side * 0.19, 0, 0.23))
	_eyes(kit, 0.155, 0.42, 0.195, 0.082)

func _checker_lids(kit: LevelKit) -> void: _shut(kit, 0.155, 0.42, 0.195, 0.082, COUNTER)

## A folded hind leg; it turns around the hip.
func _checker_spring(kit: LevelKit, side: float) -> void:
	kit.ball(0.125, Vector3(side * 0.045, 0.02, 0.02), COUNTER, 12, Vector3(0.7, 0.95, 1.25))
	kit.ball(0.075, Vector3(side * 0.07, -0.095, 0.10), COUNTER.darkened(0.1), 10, Vector3(1.0, 0.45, 1.8))

# Library: half of a pair of bookends. It holds up whatever stands beside it, and looks for the other half.
const GLAZED := Color("7f9fd0")
const PALE := Color("a9c1e6")

func _bookend_body(kit: LevelKit) -> void:
	kit.at(Vector3(0, 0.33, -0.10), Basis(Vector3.RIGHT, PI / 2.0))
	kit.lathe([[0.0, -0.30, GLAZED], [0.13, -0.28, GLAZED], [0.23, -0.17, GLAZED], [0.255, 0.0, GLAZED], [0.23, 0.17, GLAZED], [0.12, 0.27, GLAZED]], 18)
	kit.at(Vector3.ZERO)
	kit.ball(0.205, Vector3(0, 0.44, 0.23), GLAZED, 18, Vector3(1.0, 1.0, 0.95))
	for side: float in [-1.0, 1.0]:      # ears like two plates, turned a little to the front
		kit.at(Vector3(side * 0.27, 0.47, 0.16), Basis(Vector3.UP, side * 0.42) * Basis(Vector3.BACK, side * 0.12))
		kit.ball(0.165, Vector3.ZERO, GLAZED, 16, Vector3(1.0, 1.12, 0.26)).ball(0.115, Vector3(0, -0.005, 0.030), Color("f3b8c6"), 14, Vector3(1.0, 1.12, 0.22))
		kit.at(Vector3.ZERO).ball(0.032, Vector3(side * 0.135, 0.375, 0.375), Color("ff9ea8"), 8, Vector3(1, 0.7, 0.5))
	for i in 12:         # the trunk hangs down and curls up at the end
		var t := i / 11.0
		kit.ball(lerpf(0.075, 0.045, t), Vector3(0, 0.40 - 0.24 * sin(t * 2.3) + 0.03 * t, 0.40 + 0.20 * t), GLAZED if i < 11 else PALE, 12)
	_eyes(kit, 0.098, 0.485, 0.395, 0.050, false)
	# What it carries: two books and a ribbon that hangs out like a tail.
	for i in 2:
		var color: Color = [Color("2f8f78"), Color("e0a93f")][i]
		kit.at(Vector3(0, 0.605 + i * 0.105, -0.12), Basis(Vector3.UP, [0.10, -0.16][i]))
		for y: float in [-0.038, 0.038]:
			kit.box(Vector3(0.34 - i * 0.05, 0.020, 0.27 - i * 0.03), Vector3(0, y, 0), color, 0.007)
		kit.box(Vector3(0.31 - i * 0.05, 0.060, 0.245 - i * 0.03), Vector3(0.008, 0, 0), CREAM, 0.004).box(Vector3(0.022, 0.092, 0.27 - i * 0.03), Vector3(-0.165 + i * 0.025, 0, 0), color.darkened(0.1), 0.007)
	kit.at(Vector3(0.02, 0.475, -0.335), Basis(Vector3.RIGHT, 0.28)).box(Vector3(0.055, 0.28, 0.014), Vector3.ZERO, Color("d9506a"), 0.004).at(Vector3.ZERO)

func _bookend_lids(kit: LevelKit) -> void: _shut(kit, 0.098, 0.485, 0.385, 0.052, GLAZED)

func _bookend_legs(kit: LevelKit, side: float) -> void:
	for at: Vector2 in [Vector2(side * 0.13, 0.08), Vector2(-side * 0.13, -0.26)]:
		kit.lathe([[0.0, -0.14, PALE], [0.088, -0.14, PALE], [0.088, -0.105, GLAZED], [0.078, 0.0, GLAZED], [0.078, 0.10, GLAZED], [0.0, 0.10, GLAZED]], 11, Vector3(at.x, 0, at.y))

# Circus: a rabbit that likes the hat better than the show. It has cut two holes in it for its feet.
const HAT := Color("55406f")
const BUNNY := Color("fff8ee")

func _hatter_body(kit: LevelKit) -> void:
	kit.lathe([[0.0, 0.08, HAT.darkened(0.15)], [0.23, 0.08, HAT.lightened(0.1)], [0.235, 0.11, HAT], [0.225, 0.2, Color("dc4640")], [0.228, 0.28, HAT], [0.235, 0.4, HAT.lightened(0.14)], [0.375, 0.415, HAT.lightened(0.2)], [0.375, 0.445, HAT.lightened(0.14)], [0.21, 0.435, Color("8c2f4b")], [0.18, 0.33, Color("8c2f4b")], [0.0, 0.33, Color("8c2f4b")]], 24)
	CircusKit.star(kit, 0.065, Vector3(0, 0.245, 0.24), Basis.IDENTITY, BRASS)
	kit.ball(0.17, Vector3(0, 0.55, 0.03), BUNNY, 16, Vector3(1.06, 0.95, 0.98))
	for side: float in [-1.0, 1.0]:
		# One ear has given up.
		var turn := Basis(Vector3.BACK, -side * 0.2) if side < 0.0 else Basis(Vector3.BACK, -0.95)
		kit.at(Vector3(side * 0.075, 0.66, 0.0), turn).ball(0.055, Vector3(0, 0.12, 0), BUNNY, 10, Vector3(0.95, 2.5, 0.6)).ball(0.032, Vector3(0, 0.12, 0.022), Color("ff9eb8"), 8, Vector3(0.9, 2.9, 0.5)).at(Vector3.ZERO)
		kit.ball(0.05, Vector3(side * 0.13, 0.455, 0.2), BUNNY, 9, Vector3(1, 0.8, 1.2)).ball(0.027, Vector3(side * 0.115, 0.515, 0.165), Color("ff9ea8"), 8, Vector3(1.2, 0.8, 0.4))
	kit.ball(0.02, Vector3(0, 0.545, 0.2), Color("ff7a98"), 8, Vector3(1.3, 0.9, 0.7))
	_eyes(kit, 0.075, 0.585, 0.165, 0.036, false)

func _hatter_lids(kit: LevelKit) -> void: _shut(kit, 0.075, 0.585, 0.165, 0.036, BUNNY)

func _hatter_spring(kit: LevelKit, side: float) -> void:
	kit.ball(0.085, Vector3(side * 0.01, -0.02, 0.05), BUNNY, 11, Vector3(0.75, 1.0, 1.0)).ball(0.07, Vector3(side * 0.03, -0.095, 0.16), BUNNY, 10, Vector3(0.95, 0.5, 1.9)).ball(0.025, Vector3(side * 0.03, -0.09, 0.285), Color("ff9ea8"), 6, Vector3(1.4, 0.7, 0.5))
