class_name MapRoom
extends Node3D
## The workshop around the map: a wall with a window whose light follows the lobby's time of day, a lamp with a
## pool of warm light, things close to the eye, and small life: a toy train on its loop, a wind-up mouse, a moth
## at a candle, dust and snow. What moves is moved in one place, and only while it can be seen.

const WINDOW := Vector3(2.8, 7.4, MapLand.WALL)      ## its middle
const PANE := Vector2(11.6, 7.8)
const LAMP := Vector3(-18.4, 0, -9.0)
const POOL := Vector3(-10.4, 0.03, 1.4)               ## where the lamp points
const LOOP := Vector3(-6.4, 0, 9.9)                  ## the middle of the toy railway
const LOOP_SIZE := Vector2(2.6, 1.7)
const CANDLE := Vector3(-3.5, 3.75, 1.8)              ## the moth's candle, in the haunted country
const CAT := Vector3(-11.0, 5.78, MapLand.WALL + 1.1)      ## asleep on the shelf
const QUIET := Vector3(21.0, 0, 7.2)                 ## a cleared place at the end of the bench

var day: LobbyDay
var things: Array = []         ## what can be pressed: [node, height of its middle, radius, act]
var _hour := -9.0
var _look := 0.0
var _sky: ShaderMaterial
var _high: ShaderMaterial
var _hills: Array[ShaderMaterial] = []
var _stars: ShaderMaterial
var _disc: MeshInstance3D
var _beam: ShaderMaterial
var _pool: ShaderMaterial
var _bulbs: ShaderMaterial
var _spot: SpotLight3D
var _lamp_on := true
var _head: Node3D
var _train: Array[Node3D] = []
var _train_at := 0.0
var _train_speed := 1.0
var _mouse: Node3D
var _mouse_time := 0.0
var _moth: Node3D
var _wings: Array[Node3D] = []
var _near: MeshInstance3D
var _snow: CPUParticles3D
var _dust: CPUParticles3D
var _time := 0.0

func _init(the_day: LobbyDay) -> void: day = the_day

func parts() -> Array[Callable]: return [_wall, _outside, _lamp, _railway, _small_life, _close_by, _air]

# --- Wall and window -------------------------------------------------------------------------------------

func _wall() -> void:
	var kit := LevelKit.new()
	var tint := Color("3f8583")
	var low := WINDOW.y - PANE.y / 2.0
	var high := WINDOW.y + PANE.y / 2.0
	for i in 34:
		var x := -30.0 + i * 2.1
		var tone := tint.lightened(0.05) if i % 2 else tint.darkened(0.05)
		if absf(x - WINDOW.x) < PANE.x / 2.0 + 1.0:
			kit.box(Vector3(2.06, low + 2.0, 0.3), Vector3(x, low / 2.0 - 1.0, WINDOW.z), tone)
			kit.box(Vector3(2.06, 8.0, 0.3), Vector3(x, high + 4.0, WINDOW.z), tone)
		else:
			kit.box(Vector3(2.06, 22.0, 0.3), Vector3(x, 9.0, WINDOW.z), tone)
	var frame := Color("f3e2bd")
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(PANE.x + 1.2, 0.55, 0.7), WINDOW + Vector3(0, side * PANE.y / 2.0, 0.25), frame)
		kit.box(Vector3(0.55, PANE.y + 0.6, 0.7), WINDOW + Vector3(side * PANE.x / 2.0, 0, 0.25), frame)
		kit.box(Vector3(0.26, PANE.y, 0.32), WINDOW + Vector3(side * PANE.x / 6.0, 0, 0.2), frame)
	kit.box(Vector3(PANE.x, 0.26, 0.32), WINDOW + Vector3(0, 0.4, 0.2), frame)
	# Curtains of felt, tied to the sides.
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var x := side * (PANE.x / 2.0 + 0.9 - i * 0.34)
			kit.lathe([[0.36, -PANE.y / 2.0 - 0.2, Color("d9a441").darkened(0.1 * (i % 2))], [0.22, -1.0, Color("d9a441").darkened(0.1 * (i % 2))], [0.38, PANE.y / 2.0 + 0.6, Color("d9a441")]], 7, WINDOW + Vector3(x + side * 0.1, 0, 0.75))
	# A shelf with things that wait, on the left; pegs on the right.
	kit.box(Vector3(10.5, 0.35, 1.9), Vector3(-13.6, 5.6, WINDOW.z + 1.0), Color("b9713f"))
	for x: float in [-17.6, -13.6, -9.6]:
		kit.box(Vector3(0.3, 0.9, 1.3), Vector3(x, 5.0, WINDOW.z + 0.8), Color("8f5230"))
	var stock := MapThings.new()
	var rng := RandomNumberGenerator.new()
	for prop in [["paint", -17.4, 0, 1.0, "22b5ad", 0], ["paint", -15.9, 0, 0.9, "b98cf0", 0], ["row", -13.4, 0, 0.95, "3f6f9e", 0]]:
		stock.put(kit, prop, Vector3(0, 5.75, WINDOW.z + 1.1), rng)
	kit.at(Vector3.ZERO)
	# A cat, curled up. The tail that hangs down is in MapLife.
	var fur := Color("f0933c")
	kit.ball(1.0, CAT + Vector3(0, 0.55, 0), fur, 14, Vector3(1.35, 0.72, 0.85))
	kit.ball(0.52, CAT + Vector3(-1.05, 0.48, 0.45), fur.lightened(0.08), 12)
	kit.ball(0.3, CAT + Vector3(-1.12, 0.32, 0.8), Color("fff2d8"), 9, Vector3(1.1, 0.7, 0.7))
	for x: float in [-0.28, 0.28]:
		kit.lathe([[0.2, 0.0, fur], [0.0, 0.36, fur.darkened(0.15)]], 4, CAT + Vector3(-1.05 + x, 0.84, 0.4))
		stock._stick(kit, CAT + Vector3(-1.05 + x - 0.09, 0.54, 0.95), CAT + Vector3(-1.05 + x + 0.09, 0.54, 0.95), 0.03, UiKit.INK)
	for i in 4:
		stock._stick(kit, CAT + Vector3(-0.3 + 0.36 * i, 1.22 - 0.03 * i, -0.3), CAT + Vector3(-0.24 + 0.36 * i, 1.1 - 0.04 * i, 0.5), 0.07, Color("c96a22"))
	# Plans and pictures on the wall, joined by a red thread, and tools on their pegs.
	var pins: Array[Vector3] = []
	for plan in [[-7.6, 7.6, 1.0, 0.06, "3f5296"], [-5.6, 9.4, 0.8, -0.08, "b04f78"], [11.6, 9.0, 1.05, -0.05, "3f5296"], [14.4, 7.4, 0.85, 0.09, "2f7f5a"], [17.0, 9.4, 0.8, -0.04, "b04f78"]]:
		var at := Vector3(plan[0], plan[1], WINDOW.z + 0.2)
		kit.at(at, Basis(Vector3.BACK, plan[3]).scaled(Vector3.ONE * float(plan[2])))
		stock._pinned(kit, Color(plan[4]))
		pins.append(at + Vector3(0.7, 0.62, 0.12) * float(plan[2]))
	kit.at(Vector3.ZERO)
	for pair in [[0, 1], [2, 3], [3, 4]]:
		stock._stick(kit, pins[pair[0]], pins[pair[1]], 0.03, Color("e2574c"))
	for tool in [["hammer", 20.4, 9.0, 0.7, "c98243"], ["pliers", 22.4, 8.8, 0.8, "e2574c"], ["screwdriver", 24.2, 8.9, 0.75, "ffc53d"]]:
		kit.at(Vector3(tool[1], tool[2], WINDOW.z + 0.2), (Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0)).scaled(Vector3.ONE * float(tool[3])))
		stock.call("_" + tool[0], kit, Color(tool[4]))
	kit.at(Vector3.ZERO)
	kit.node(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Fairy lights over the window.
	var wire := LevelKit.new()
	var bulbs := LevelKit.new()
	var last := Vector3.INF
	for i in 31:
		var t := i / 30.0
		var at := WINDOW + Vector3(lerpf(-PANE.x / 2.0, PANE.x / 2.0, t), PANE.y / 2.0 - 0.3 - 0.55 * absf(sin(t * PI * 4.0)), 1.2)
		if last != Vector3.INF:
			stock._stick(wire, last, at, 0.03, Color("3b5a52"))
		if i % 2 == 0:
			bulbs.ball(0.16, at + Vector3(0, -0.16, 0), [Color("ffd98a"), Color("ff9e8a"), Color("9fe0d0"), Color("ffc7e0")][(i / 2) % 4], 8, Vector3(1, 1.25, 1))
		last = at
	wire.node(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bulbs = LevelKit.tinted(false, 0.0, 0.1).duplicate()
	bulbs.node(self, Vector3.ZERO, _bulbs).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Sky, hills, sun and moon behind the glass, and the light that falls in.
func _outside() -> void:
	_sky = Toy.flat(Color.WHITE)
	_high = Toy.flat(Color.WHITE)
	_stars = Toy.flat(Color.WHITE)
	var w := PANE.x / 2.0 + 5.0
	var back := WINDOW + Vector3(0, 0, -5.0)
	var plain := LevelKit.new()
	plain.quad(back + Vector3(-w, -9, 0), back + Vector3(w, -9, 0), back + Vector3(w, 9, 0), back + Vector3(-w, 9, 0), Color.WHITE, Vector3.BACK)
	_plain(plain.mesh(), _sky, 0)
	var fade := LevelKit.new()
	_fade(fade, back + Vector3(0, 0, 0.05), w, -3.0, 7.0)
	_plain(fade.mesh(), _high, 1)
	var many := LevelKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 40:
		var s := rng.randf_range(0.04, 0.1)
		var at := back + Vector3(rng.randf_range(-w, w), rng.randf_range(-2.0, 7.0), 0.1)
		many.quad(at + Vector3(0, s, 0), at + Vector3(s, 0, 0), at + Vector3(0, -s, 0), at + Vector3(-s, 0, 0), Color.WHITE, Vector3.BACK)
	_plain(many.mesh(), _stars, 2)
	_disc = _plain(LobbyDay._round(0.95), Toy.flat(Color("fff3c4")), 3)
	for i in 2:
		var hill := LevelKit.new()
		var last := Vector2.ZERO
		for k in 31:
			var x := -w + k * w / 15.0
			var y := 0.7 * sin(x * (0.45 + 0.2 * i) + i * 2.0 + 1.0) + 0.3 * sin(x * 1.4 + i) - 0.9 * i - 2.5
			if k > 0:
				hill.quad(Vector3(last.x, last.y, 0), Vector3(x, y, 0), Vector3(x, -9, 0), Vector3(last.x, -9, 0), Color.WHITE, Vector3.BACK)
			last = Vector2(x, y)
		_hills.append(Toy.flat(Color.WHITE))
		_plain(hill.mesh(), _hills[i], 4 + i).position = WINDOW + Vector3(0, 0, -4.4 + i * 0.5)
	# Three slanting bands of light, and the bright windows they paint on the bench.
	var beams := LevelKit.new()
	for i in 3:
		var x := WINDOW.x + (i - 1) * PANE.x / 3.0
		var a := Vector3(x - 1.6, 11.0, WINDOW.z + 0.9)
		var b := Vector3(x + 1.6, 11.0, WINDOW.z + 0.9)
		var way := Vector3(-3.4, -11.0, 13.6)
		_soft(beams, a, b, a + way, b + way, 0.055)
	_beam = _light_paint()
	_plain(beams.mesh(), _beam, 10)

## A quad whose colour thins out from its first edge to its second.
static func _fade(kit: LevelKit, middle: Vector3, w: float, from: float, to: float) -> void:
	for p in [[-w, from], [w, from], [w, to], [-w, from], [w, to], [-w, to]]:
		kit._verts.append(middle + Vector3(p[0], p[1], 0))
		kit._normals.append(Vector3.BACK)
		kit._colors.append(Color(1, 1, 1, 0.0 if p[1] == from else 1.0))

static func _soft(kit: LevelKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, strong: float) -> void:
	var m := (a + b) / 2.0
	var n := (c + d) / 2.0
	for p in [[a, 0.0], [m, strong], [n, 0.0], [a, 0.0], [n, 0.0], [c, 0.0], [m, strong], [b, 0.0], [d, 0.0], [m, strong], [d, 0.0], [n, 0.0]]:
		kit._verts.append(p[0])
		kit._normals.append(Vector3.UP)
		kit._colors.append(Color(1, 1, 1, p[1]))

static func _light_paint() -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = preload("res://shaders/map_light.gdshader")
	return out

func _plain(mesh: Mesh, paint: Material, order := 0) -> MeshInstance3D:
	var node := LevelKit.place(self, mesh)
	node.material_override = paint
	node.sorting_offset = order - 40.0 if order < 10 else 0.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

# --- The lamp ---------------------------------------------------------------------------------------------

func _lamp() -> void:
	var things_kit := MapThings.new()
	var kit := LevelKit.new()
	var tin := Color("22a99c")
	kit.lathe([[0.0, 0.0, tin], [1.5, 0.0, tin.darkened(0.1)], [1.55, 0.25, tin], [1.1, 0.5, tin.lightened(0.1)], [0.0, 0.55, tin.lightened(0.1)]], 24, LAMP)
	var knee := LAMP + Vector3(-1.0, 5.6, 0.4)
	var top := LAMP + Vector3(3.4, 9.0, 2.0)
	things_kit._stick(kit, LAMP + Vector3.UP * 0.4, knee, 0.2, Color("ffc53d"))
	things_kit._stick(kit, knee, top, 0.2, Color("ffc53d"))
	kit.ball(0.42, knee, tin, 10)
	kit.node(self)
	_head = Node3D.new()
	add_child(_head)
	var way := (POOL - top).normalized()
	_head.transform = Transform3D(Basis(Quaternion(Vector3.DOWN, way)), top)
	var shade := LevelKit.new()
	shade.lathe([[1.55, -1.7, tin.lightened(0.1)], [1.5, -1.6, tin], [0.75, -0.2, tin], [0.42, 0.25, tin.darkened(0.1)], [0.0, 0.35, tin]], 22)
	shade.lathe([[0.72, -0.25, Color("fff2d8")], [1.48, -1.62, Color("fff2d8")]], 22)
	shade.node(_head)
	var bulb := LevelKit.new().ball(0.55, Vector3(0, -1.1, 0), Color("ffe9b0"), 12).node(_head, Vector3.ZERO, _bulbs)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	things.append([_head, -0.7, 1.5, func(_n): _lamp_on = not _lamp_on; _shine()])
	_spot = SpotLight3D.new()
	_spot.position = top + way * 0.4
	add_child(_spot)
	_spot.look_at_from_position(_spot.position, POOL)
	_spot.light_color = Color("ffc98a")
	_spot.spot_range = 26.0
	_spot.spot_angle = 44.0
	_spot.spot_angle_attenuation = 1.4
	_spot.spot_attenuation = 0.5
	_spot.shadow_enabled = false
	# The cone in the air, very faint.
	var cone := LevelKit.new()
	for i in 20:
		var a0 := TAU * i / 20.0
		var a1 := TAU * (i + 1) / 20.0
		var p0 := Vector3(sin(a0), 0, cos(a0))
		var p1 := Vector3(sin(a1), 0, cos(a1))
		for p in [[p0 * 1.4 + Vector3(0, -1.7, 0), 0.16], [p1 * 1.4 + Vector3(0, -1.7, 0), 0.16], [p1 * 5.0 + Vector3(0, -9.5, 0), 0.0], [p0 * 1.4 + Vector3(0, -1.7, 0), 0.16], [p1 * 5.0 + Vector3(0, -9.5, 0), 0.0], [p0 * 5.0 + Vector3(0, -9.5, 0), 0.0]]:
			cone._verts.append(p[0])
			cone._normals.append(p0)
			cone._colors.append(Color(1, 1, 1, p[1]))
	_pool = _light_paint()
	_pool.set_shader_parameter("tint", Color("ffc26a"))
	var air := cone.node(_head, Vector3.ZERO, _pool)
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# --- Things that move ---------------------------------------------------------------------------------------

func _loop_at(t: float) -> Vector3: return LOOP + Vector3(cos(t) * LOOP_SIZE.x, 0.17, sin(t) * LOOP_SIZE.y)

func _railway() -> void:
	var kit := LevelKit.new()
	for i in 40:
		var a := _loop_at(TAU * i / 40.0)
		var b := _loop_at(TAU * (i + 1) / 40.0)
		var to := b - a
		kit.at((a + b) / 2.0 + Vector3.DOWN * 0.17, Basis(Vector3.UP, atan2(to.x, to.z)))
		if i % 2 == 0:
			kit.box(Vector3(0.8, 0.06, 0.2), Vector3(0, 0.04, 0), Color("b9713f"), 0.0)
		for x: float in [-0.22, 0.22]:
			kit.box(Vector3(0.09, 0.07, to.length() + 0.02), Vector3(x, 0.1, 0), Color("f0c98a"), 0.0)
	kit.at(Vector3.ZERO)
	var rng := RandomNumberGenerator.new()
	MapThings.new().put(kit, ["pom", LOOP.x - 0.5, LOOP.z - 0.1, 0.6, "6cc24a"], Vector3.ZERO, rng)
	MapThings.new().put(kit, ["mushroom", LOOP.x + 0.7, LOOP.z + 0.2, 0.55, "ff6b52"], Vector3.ZERO, rng)
	kit.at(Vector3.ZERO)
	kit.node(self)
	for i in 3:
		var car := LevelKit.new()
		var tint: Color = [Color("e2574c"), Color("3f8fe0"), Color("ffc53d")][i]
		car.box(Vector3(0.5, 0.12, 0.8), Vector3(0, 0.12, 0), Color("7a4229"), 0.03)
		if i == 0:
			car.box(Vector3(0.44, 0.52, 0.34), Vector3(0, 0.44, -0.2), tint, 0.05)
			car.box(Vector3(0.52, 0.08, 0.42), Vector3(0, 0.74, -0.2), Color("fff2d8"), 0.02)
			car.box(Vector3(0.34, 0.3, 0.44), Vector3(0, 0.33, 0.16), tint, 0.08)
			car.post(0.07, 0.3, Vector3(0, 0.46, 0.26), Color("ffc53d"), 8)
		else:
			car.box(Vector3(0.46, 0.26, 0.7), Vector3(0, 0.3, 0), tint, 0.05)
			car.ball(0.17, Vector3(0, 0.5, 0.1), [Color("ff9ecb"), Color("8fc653")][i - 1], 8)
		for x: float in [-0.23, 0.23]:
			for z: float in [-0.24, 0.24]:
				car.ball(0.11, Vector3(x, 0.08, z), Color("ffd97a"), 8, Vector3(0.4, 1, 1))
		_train.append(car.node(self))
	things.append([_train[0], 0.4, 0.9, func(_n): _train_speed = 4.5])

func _small_life() -> void:
	# A wind-up mouse that crosses the bench now and then.
	var body := LevelKit.new()
	var grey := Color("b9a8c9")
	body.ball(0.34, Vector3(0, 0.28, 0), grey, 11, Vector3(0.85, 0.8, 1.35))
	for x: float in [-0.17, 0.17]:
		body.ball(0.16, Vector3(x, 0.56, 0.16), Color("ff9ecb"), 8, Vector3(1, 1, 0.35))
		body.ball(0.04, Vector3(x * 0.75, 0.36, 0.42), UiKit.INK, 6)
	body.ball(0.06, Vector3(0, 0.27, 0.48), Color("ff6b8a"), 6)
	body.box(Vector3(0.04, 0.3, 0.26), Vector3(0, 0.66, -0.2), Color("ffc53d"), 0.02)
	MapThings.new()._stick(body, Vector3(0, 0.2, -0.4), Vector3(0.22, 0.34, -1.0), 0.04, Color("ff9ecb"))
	_mouse = body.node(self)
	things.append([_mouse, 0.35, 0.8, func(n): _mouse_time -= 0.6; _jump(n)])
	# A paper moth around the candle.
	_moth = Node3D.new()
	add_child(_moth)
	LevelKit.new().ball(0.07, Vector3.ZERO, Color("6b4a3a"), 6, Vector3(1, 1, 2.4)).node(_moth)
	for side: float in [-1.0, 1.0]:
		var wing := LevelKit.new()
		wing.tri(Vector3(0, 0, 0.12), Vector3(side * 0.36, 0, 0.2), Vector3(side * 0.3, 0, -0.12), Color("fff2d8"), Vector3.UP)
		wing.tri(Vector3(0, 0, 0.0), Vector3(side * 0.3, 0, -0.12), Vector3(side * 0.16, 0, -0.28), Color("ffd97a"), Vector3.UP)
		_wings.append(wing.node(_moth))
	for wing: MeshInstance3D in _wings:
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The quiet place: swept clean, with a lace mat and a ring of brass that holds nothing yet.
	var quiet := LevelKit.new()
	quiet.lathe([[2.3, 0.0, Color("dccbb0")], [2.3, 0.05, Color("dccbb0")], [1.75, 0.055, Color("bfa888")], [1.7, 0.056, Color("dccbb0")], [0.0, 0.056, Color("dccbb0")]], 40)
	for i in 20:
		var a := TAU * i / 20.0
		quiet.ball(0.3, Vector3(sin(a) * 2.35, 0.02, cos(a) * 2.35), Color("dccbb0"), 8, Vector3(1, 0.15, 1))
		if i % 2 == 0:
			quiet.lathe([[0.16, 0.058, Color("a98f6e")], [0.0, 0.059, Color("a98f6e")]], 8, Vector3(sin(a) * 1.25, 0, cos(a) * 1.25))
	quiet.lathe([[0.72, 0.06, Color("d99a1f")], [0.95, 0.06, Color("ffc53d")], [0.95, 0.24, Color("ffd97a")], [0.72, 0.3, Color("ffd97a")], [0.7, 0.1, Color("d99a1f")]], 26)
	quiet.node(self, QUIET)

func _jump(node: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3(1.1, 0.8, 1.1), 0.08)
	tw.tween_property(node, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Big things right in front of the eye, for depth. They step aside when you go closer.
func _close_by() -> void:
	var kit := LevelKit.new()
	var rng := RandomNumberGenerator.new()
	for prop in [["tin", 4.2, 22.4, 0.9, "22b5ad", 0.2, 7.0], ["yarn", 12.6, 21.8, 1.0, "8a6fd0", 0.0, 9.4]]:
		MapThings.new().put(kit, prop, Vector3.ZERO, rng)
	kit.at(Vector3.ZERO)
	_near = kit.node(self)
	_near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _air() -> void:
	_dust = _specks(26, 10.0, Vector3(6.0, 3.0, 4.5), Vector3(0.4, 4.6, -3.0), Vector3.ZERO, 0.045, Color("fff0cc"))
	_snow = _specks(26, 7.0, Vector3(5.0, 0.3, 3.0), Vector3(2.9, 8.6, -10.0), Vector3(0, -0.08, 0), 0.055, Color.WHITE)
	_snow.direction = Vector3.DOWN
	_snow.initial_velocity_min = 0.5
	_snow.initial_velocity_max = 0.8
	_snow.spread = 14.0

func _specks(amount: int, seconds: float, box: Vector3, at: Vector3, pull: Vector3, size: float, tint: Color) -> CPUParticles3D:
	var out := CPUParticles3D.new()
	out.amount = amount
	out.lifetime = seconds
	out.preprocess = seconds
	out.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	out.emission_box_extents = box
	out.position = at
	out.gravity = pull
	out.initial_velocity_min = 0.05
	out.initial_velocity_max = 0.18
	out.spread = 180.0
	out.mesh = Fx.ball(size, Toy.shared_flat(tint))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)
	return out

# --- Light and time ---------------------------------------------------------------------------------------------

func _shine() -> void:
	var lamps: float = day.lamps if _lamp_on else 0.0
	_spot.light_energy = 3.4 * lamps
	_pool.set_shader_parameter("strong", (0.12 if _lamp_on else 0.0) + 0.9 * lamps)
	_bulbs.set_shader_parameter("glow", 0.15 + 1.1 * day.lamps)

func _light(at: float) -> void:
	_hour = at
	var now := LobbyDay.mix(at)
	var night: float = now[9]
	_sky.set_shader_parameter("tint", (now[2] as Color).lerp(now[1], 0.35))
	_high.set_shader_parameter("tint", now[1])
	_stars.set_shader_parameter("tint", Color(1, 0.97, 0.86, night))
	_hills[0].set_shader_parameter("tint", (now[2] as Color).lerp(Color("6fae8c"), 0.55 - 0.3 * night).darkened(0.1 + 0.35 * night))
	_hills[1].set_shader_parameter("tint", (now[2] as Color).lerp(Color("4d8f78"), 0.75 - 0.3 * night).darkened(0.2 + 0.4 * night))
	_beam.set_shader_parameter("tint", (now[2] as Color).lerp(now[3], 0.5))
	_beam.set_shader_parameter("strong", 1.0 - 0.55 * night)
	var up := at > 6.0 and at < 19.5
	var t := clampf((at - 6.0) / 13.5, 0.0, 1.0) if up else clampf(fposmod(at - 19.5, 24.0) / 10.5, 0.0, 1.0)
	_disc.position = WINDOW + Vector3(lerpf(-4.6, 4.6, t), -0.6 + sin(t * PI) * 3.2, -4.8)
	_disc.scale = Vector3.ONE * (1.0 if up else 0.75)
	var fireflies := night >= 0.5      # the same specks: dust in the sun by day, fireflies over the forest by night
	_dust.position = Vector3(-15.0, 1.8, 6.5) if fireflies else Vector3(0.4, 4.6, -3.0)
	_dust.emission_box_extents = Vector3(5.5, 1.2, 4.5) if fireflies else Vector3(6.0, 3.0, 4.5)
	_dust.mesh.material = Toy.shared_flat(Color("d9ff8a") if fireflies else Color("fff0cc"))

## `near`: how close the eye is, 0 = at one globe, 1 = the whole bench.
func live(delta: float, wide: float) -> void:
	_time += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		if absf(LobbyDay.hour() - _hour) > 0.02:
			_light(LobbyDay.hour())
		_shine()
	_near.visible = wide > 0.93 and Settings.get_value("blur")      # out of focus or not at all
	_train_speed = move_toward(_train_speed, 1.0, delta * 1.2)
	_train_at += delta * 0.42 * _train_speed
	for i in _train.size():
		var a := _train_at - i * 0.4
		var way := _loop_at(a + 0.05) - _loop_at(a - 0.05)
		_train[i].transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), _loop_at(a) + Vector3.UP * 0.02 * sin(_time * 17.0 + i))
	_mouse_time += delta
	var m := fposmod(_mouse_time, 26.0)
	_mouse.visible = m < 7.0
	if _mouse.visible:      # out from behind the paint pots, a stop to sniff, and away
		var x := lerpf(-18.5, -4.4, clampf(m / 2.6, 0.0, 1.0) * 0.55 + clampf((m - 4.2) / 2.6, 0.0, 1.0) * 0.45)
		var runs := m < 2.6 or m > 4.2
		_mouse.position = Vector3(x, 0.03 * absf(sin(_time * 22.0)) if runs else 0.0, -7.6 + 0.5 * sin(x))
		_mouse.rotation = Vector3(0, PI / 2.0 - 0.45 * cos(x) + (0.0 if runs else 0.5 * sin(_time * 5.0)), 0)
	var swing := _time * 1.7
	var last := _moth.position
	_moth.position = CANDLE + Vector3(sin(swing) * 0.75, 0.5 + 0.28 * sin(swing * 2.3), cos(swing * 1.27) * 0.6)
	var to := _moth.position - last
	_moth.rotation.y = atan2(to.x, to.z)
	for i in 2:
		_wings[i].rotation.z = (0.75 * sin(_time * 24.0)) * (1.0 if i else -1.0)
