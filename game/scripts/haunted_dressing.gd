class_name HauntedDressing
extends LevelDressing
## Haunted Hollow: crooked trees, pumpkin lanterns, wrought iron, candles and little gravestones.
## Things glow with painted light and soft halos, never with real lamps, so the night stays cheap.

const IRON := Color("5d5288")
const PLUM := Color("6f4f86")
const BARK := Color("7a5a80")
const BONE := Color("f3e6d8")
const SLATE := Color("a49cc8")
const PUMPKIN := Color("ff8a2e")
const FLAME := Color("ffd45a")
const GHOST := Color("8dffc0")
const LILAC := Color("a583e0")
const NIGHT := Color("3b2d66")

static var _hazes := {}

func dress(island: Dictionary) -> void:
	# Things with a face look toward the camera.
	for thing in island.trees + island.bushes:
		thing.yaw = GameCamera.YAW + rng.randf_range(-0.6, 0.6)
	# Little gravestones stand where the forest has rocks.
	var rocks: Array = island.rocks
	island.rocks = []
	super(island)
	island.rocks = rocks
	for rock in rocks:
		_batch(_stone_mesh(rock.look), _stand(rock.pos, GameCamera.YAW + rng.randf_range(-0.5, 0.5), rock.size * 0.24))
	match island.kind:
		"home": _home(island)
		"side": _sweets(island)
	_candles_about(island, {"rest": 12, "home": 7, "arena": 8}.get(island.kind, 4))
	_flush(island, true)
	_light_haze(island)

# --- Soft light -----------------------------------------------------------------------------

## A round glow, 2 m across at scale 1: lying flat, or `facing` the camera as a halo.
static func haze(color: Color, strength: float, facing := false, drift := 0.0, flicker := 0.0) -> Mesh:
	var key := [color, strength, facing, drift, flicker]
	if not _hazes.has(key):
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * 2.0
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/haze.gdshader")
		mat.set_shader_parameter("tint", color)
		mat.set_shader_parameter("strength", strength)
		mat.set_shader_parameter("facing", facing)
		mat.set_shader_parameter("drift", drift)
		mat.set_shader_parameter("flicker", flicker)
		plane.material = mat
		_hazes[key] = plane
	return _hazes[key]

func _light_haze(island: Dictionary) -> void:
	var before := realm.get_child_count()
	for lamp: Vector3 in island.lamps:
		_batch(haze(Color("ff9a3d"), 0.6), _stand(lamp + Vector3.UP * 0.05, 0.0, 3.6))
		_batch(haze(Color("ff9a3d"), 0.5, true, 0.0, 0.08), _stand(lamp + _lantern_spot(), 0.0, 1.0))
	# Mist creeps along the rim and stays out of the middle, where the fighting is.
	var count := int(island.radius * 1.5)
	for i in count:
		var angle := TAU * i / count + rng.randf_range(-0.2, 0.2)
		var pos := LevelPlan.rim(island, angle, rng.randf_range(0.93, 1.12)) + Vector3.UP * rng.randf_range(-0.7, 0.5)
		_batch(haze(Color("9fb4ff"), 0.2, false, 0.8), _stand(pos, 0.0, rng.randf_range(2.2, 3.8)))
	_flush(island, true)
	for i in range(before, realm.get_child_count()):
		(realm.get_child(i) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _halo(parent: Node3D, pos: Vector3, size: float, color: Color, strength := 0.45, facing := true) -> void:
	var node := LevelKit.place(parent, haze(color, strength, facing, 0.0, 0.08 if facing else 0.0), pos)
	node.scale = Vector3.ONE * size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## One mesh from two kits: the painted part and the part that glows.
func _lit(plain: LevelKit, glowing: LevelKit, material: Material = null, glow := 1.1) -> ArrayMesh:
	var out := plain.mesh(material)
	var arrays := glowing.mesh().surface_get_arrays(0)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(1, LevelKit.tinted(material != null and material.get_shader_parameter("see_through"), 0.0, glow))
	return out

# --- Shapes -------------------------------------------------------------------------------------

## A bent tube through these points, thinner toward the end.
func _limb(kit: LevelKit, points: Array, thick: float, thin: float, color: Color, sides := 5) -> void:
	var rings := []
	for i in points.size():
		var way: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := way.cross(Vector3.BACK if absf(way.z) < 0.8 else Vector3.UP).normalized()
		var other := side.cross(way)
		var r := lerpf(thick, thin, float(i) / (points.size() - 1))
		var ring := []
		for s in sides:
			ring.append(points[i] + (side * cos(TAU * s / sides) + other * sin(TAU * s / sides)) * r)
		rings.append(ring)
	for i in points.size() - 1:
		for s in sides:
			var n := (s + 1) % sides
			var out: Vector3 = rings[i][s] + rings[i][n] - points[i] * 2.0
			kit.quad(rings[i][s], rings[i][n], rings[i + 1][n], rings[i + 1][s], color.lightened(0.1 * i / points.size()), out)

## A twig that leaves in one direction and curls up on itself.
func _curl(from: Vector3, around: float, length: float, lift: float, curl: float, steps := 5) -> Array:
	var out := [from]
	var way := LevelPlan.toward(around)
	for i in steps:
		var a := lift + curl * i / steps
		from += (way * cos(a) + Vector3.UP * sin(a)) * length / steps
		out.append(from)
	return out

func _pumpkin_skin(a: float, v: float, r: float, ribs: int) -> Vector3:
	var out := cos(v) * r * (0.88 + 0.12 * absf(cos(a * ribs / 2.0)))
	return Vector3(sin(a) * out, sin(v) * r * 0.8, cos(a) * out)

## `pos` is the middle. Its face, if it gets one, looks along +Z.
func _pumpkin(kit: LevelKit, r: float, pos: Vector3, color := PUMPKIN, ribs := 8, rows := 5) -> void:
	var sides := ribs * 2
	for s in sides:
		for i in rows:
			var a0 := TAU * s / sides
			var a1 := TAU * (s + 1) / sides
			var v0 := PI * i / rows - PI / 2.0
			var v1 := PI * (i + 1) / rows - PI / 2.0
			var p := [_pumpkin_skin(a0, v0, r, ribs), _pumpkin_skin(a1, v0, r, ribs), _pumpkin_skin(a1, v1, r, ribs), _pumpkin_skin(a0, v1, r, ribs)]
			var shade := color.darkened(0.16 * (1.0 - float(i) / rows))
			kit.quad(pos + p[0], pos + p[1], pos + p[2], pos + p[3], shade, p[0] + p[2])
	var top := pos + Vector3.UP * r * 0.72
	_limb(kit, [top, top + Vector3(0.02, 0.2, 0) * r, top + Vector3(0.12, 0.38, 0.03) * r, top + Vector3(0.3, 0.46, 0.05) * r], r * 0.14, r * 0.08, Color("6fae62"))

## A carved grin, laid over the pumpkin's skin. `fine` cuts it up so it follows the ribs.
func _face(kit: LevelKit, r: float, pos: Vector3, color := FLAME, ribs := 8, fine := 1) -> void:
	var tris := [[-0.72, 0.12, -0.16, 0.08, -0.5, 0.68], [0.72, 0.12, 0.16, 0.08, 0.5, 0.68], [-0.11, -0.1, 0.11, -0.1, 0.0, 0.12]]
	for i in 8:
		var x0 := -0.84 + 0.21 * i
		var x1 := x0 + 0.21
		var top := [-0.12 - 0.22 * (1.0 - x0 * x0), -0.12 - 0.22 * (1.0 - x1 * x1)]
		var low := [-0.12 - 0.62 * (1.0 - x0 * x0 * 1.4), -0.12 - 0.62 * (1.0 - x1 * x1 * 1.4)]
		if i in [2, 5]:       # two teeth above, one below
			top = [top[0] - 0.17, top[1] - 0.17]
		elif i == 3:
			low = [low[0] + 0.17, low[1] + 0.17]
		tris.append([x0, low[0], x1, low[1], x1, top[1]])
		tris.append([x0, low[0], x1, top[1], x0, top[0]])
	for t: Array in tris:
		var a := Vector2(t[0], t[1])
		var b := Vector2(t[2], t[3])
		var c := Vector2(t[4], t[5])
		for i in fine:
			for j in fine - i:
				_skin_tri(kit, a, b, c, i, j, 0, fine, r, pos, color, ribs)
				if j < fine - i - 1:
					_skin_tri(kit, a, b, c, i, j, 1, fine, r, pos, color, ribs)

func _skin_tri(kit: LevelKit, a: Vector2, b: Vector2, c: Vector2, i: int, j: int, flip: int, fine: int, r: float, pos: Vector3, color: Color, ribs: int) -> void:
	var out := []
	for corner: Vector2 in ([Vector2(i + 1, j), Vector2(i, j + 1), Vector2(i + 1, j + 1)] if flip else [Vector2(i, j), Vector2(i + 1, j), Vector2(i, j + 1)]):
		var p := a + (b - a) * corner.x / fine + (c - a) * corner.y / fine
		out.append(pos + _pumpkin_skin(p.x * 0.8, p.y * 0.75, r * 1.03, ribs))
	kit.tri(out[0], out[1], out[2], color, out[0] - pos)

func _candle(plain: LevelKit, glowing: LevelKit, pos: Vector3, height: float, wax := BONE) -> void:
	plain.lathe([[0.13, 0.0, wax.darkened(0.12)], [0.1, 0.05, wax], [0.09, height, wax], [0.0, height - 0.02, wax]], 6, pos)
	glowing.lathe([[0.0, 0.0, PUMPKIN], [0.055, 0.07, FLAME], [0.035, 0.14, FLAME], [0.0, 0.25, Color("fff3c4")]], 5, pos + Vector3.UP * (height + 0.01))

## A pointed hat of a roof that flops over to one side.
func _hat(kit: LevelKit, pos: Vector3, radius: float, height: float, flop: Vector3, color: Color, sides := 4, turn := PI / 4.0) -> void:
	var rows := [[1.0, 0.0], [0.62, 0.3], [0.33, 0.62], [0.13, 0.88], [0.0, 1.0]]
	for i in rows.size() - 1:
		for s in sides:
			var ring := []
			for c: Array in [[i, s], [i, s + 1], [i + 1, s + 1], [i + 1, s]]:
				var row: Array = rows[c[0]]
				ring.append(pos + LevelPlan.toward(TAU * c[1] / sides + turn) * radius * row[0] + Vector3.UP * height * row[1] + flop * row[1] * row[1])
			kit.quad(ring[0], ring[1], ring[2], ring[3], color.lightened(0.07 * (i % 2) + 0.04 * (s % 2)), LevelPlan.toward(TAU * (s + 0.5) / sides + turn) + Vector3.UP * 0.4)
	for low: Array in [[1.04, -0.14, 1.04, 0.0], [1.04, -0.14, 0.0, -0.1]]:      # the brim, and its underside
		for s in sides:
			var one := LevelPlan.toward(TAU * s / sides + turn) * radius
			var two := LevelPlan.toward(TAU * (s + 1) / sides + turn) * radius
			kit.quad(pos + one * low[0] + Vector3.UP * low[1], pos + two * low[0] + Vector3.UP * low[1], pos + two * low[2] + Vector3.UP * low[3], pos + one * low[2] + Vector3.UP * low[3],
				color.lightened(0.25), one + two if low[2] > 0.0 else Vector3.DOWN)

# --- Plants ---------------------------------------------------------------------------------------

func _tree_mesh(look: int, leaves: Color) -> Mesh:
	return _once(["tree", look, leaves], func():
		var kit := LevelKit.new()
		match look:
			0, 1:
				# Bare and crooked, with a few last leaves on curled twigs.
				var bend := 0.09 if look == 0 else -0.08
				_limb(kit, [Vector3(0, -0.03, 0), Vector3(bend * 0.4, 0.1, 0), Vector3(bend * 1.5, 0.28, 0.02), Vector3(bend * 0.6, 0.46, 0), Vector3(-bend * 0.4, 0.62, -0.02), Vector3(bend * 0.3, 0.8, 0)], 0.085, 0.03, BARK, 6)
				for i in 3:
					_limb(kit, [Vector3(0, 0.05, 0), LevelPlan.toward(i * 2.1 + 0.4) * 0.17 + Vector3.DOWN * 0.03], 0.05, 0.015, BARK, 4)
				var twigs := [[0.3, 1.2, 0.42, 0.7, 2.2], [0.44, -1.5, 0.46, 0.5, 2.6], [0.58, 2.4, 0.4, 0.6, 2.4], [0.62, 0.2, 0.36, 0.8, -2.0], [0.78, -1.0, 0.36, 1.0, 2.8], [0.78, 1.9, 0.34, 1.1, 2.6]]
				for i in twigs.size():
					var t: Array = twigs[i]
					var x := lerpf(bend * 1.4, -bend * 0.2, clampf((t[0] - 0.28) * 2.6, 0.0, 1.0))
					var points := _curl(Vector3(x, t[0], 0), t[1] * signf(bend), t[2] * 1.25, t[3], t[4], 6)
					_limb(kit, points, 0.036, 0.012, BARK, 4)
					for j in [3, 5]:
						kit.ball(0.05, points[j] + Vector3.DOWN * 0.05, leaves.lightened(0.05 * (i % 3)), 5, Vector3(0.8, 1.3, 0.8))
				return kit.mesh(LevelKit.tinted(true, 0.04))
			2:
				# A heavy drooping crown with a hollow, and somebody small who lives in it.
				_limb(kit, [Vector3(0, -0.04, 0), Vector3(0.03, 0.15, 0), Vector3(-0.02, 0.4, 0)], 0.075, 0.05, BARK, 6)
				kit.lathe([[0.0, 0.26, leaves.darkened(0.2)], [0.27, 0.24, leaves.darkened(0.16)], [0.31, 0.36, leaves.darkened(0.08)], [0.27, 0.58, leaves], [0.19, 0.78, leaves.lightened(0.06)], [0.1, 0.92, leaves.lightened(0.12)], [0.0, 0.98, leaves.lightened(0.14)]], 9)
				for i in 9:
					kit.ball(0.085, LevelPlan.toward(TAU * i / 9.0) * 0.25 + Vector3.UP * 0.25, leaves.darkened(0.12), 5)
				kit.ball(0.085, Vector3(0.03, 0.5, 0.25), NIGHT, 8, Vector3(1.0, 1.15, 0.5))
				for side: float in [-1.0, 1.0]:
					kit.ball(0.02, Vector3(0.03 + side * 0.032, 0.51, 0.295), FLAME, 5)
				return kit.mesh(LevelKit.tinted(true, 0.05))
		# A stack of witch hats.
		kit.lathe([[0.08, -0.05, BARK], [0.055, 0.32, BARK]], 6)
		for row in [[0.33, 0.2, 0.42, 0.05], [0.26, 0.44, 0.38, -0.05], [0.18, 0.67, 0.38, 0.12]]:
			_hat(kit, Vector3(0, row[1], 0), row[0], row[2], Vector3(row[3], 0, 0.02), leaves.lightened(row[1] * 0.2), 8, 0.0)
		return kit.mesh(LevelKit.tinted(true, 0.05)))

func _bush_mesh(leaves: Color) -> Mesh:
	return _once(["bush", leaves], func():
		var kit := LevelKit.new()
		var glowing := LevelKit.new()
		if leaves.r > 0.9 and leaves.b < 0.5:
			# Pumpkins, one of them awake.
			_pumpkin(kit, 0.42, Vector3(0, 0.31, 0), leaves)
			_face(glowing, 0.42, Vector3(0, 0.31, 0))
			_pumpkin(kit, 0.27, Vector3(0.6, 0.2, 0.12), leaves.lightened(0.12), 6, 4)
			_pumpkin(kit, 0.21, Vector3(-0.52, 0.15, 0.22), leaves.darkened(0.08), 6, 4)
			_limb(kit, [Vector3(-0.5, 0.05, -0.1), Vector3(-0.1, 0.12, -0.4), Vector3(0.3, 0.05, -0.36), Vector3(0.6, 0.1, -0.15)], 0.035, 0.02, Color("6fae62"), 4)
		else:
			# A round bush with somebody shy inside.
			kit.ball(0.5, Vector3(0, 0.3, 0), leaves, 8, Vector3(1, 0.85, 1))
			kit.ball(0.36, Vector3(0.42, 0.2, 0.0), leaves.darkened(0.07), 8)
			kit.ball(0.33, Vector3(-0.36, 0.2, 0.1), leaves.lightened(0.09), 8)
			for side: float in [-1.0, 1.0]:
				kit.ball(0.12, Vector3(side * 0.14, 0.42, 0.43), NIGHT, 7, Vector3(1, 1, 0.5))
				glowing.ball(0.075, Vector3(side * 0.14, 0.42, 0.49), FLAME, 6, Vector3(0.9, 1.1, 0.4))
		return _lit(kit, glowing, LevelKit.tinted(true)))

func _flower_mesh(color: Color) -> Mesh:
	return _once(["flower", color], func():
		# Little night bells that hold their own light.
		var kit := LevelKit.new()
		kit.tri(Vector3(-0.025, 0, 0), Vector3(0.025, 0, 0), Vector3(0, 0.32, 0), Color("5fb0a0"), Vector3.BACK)
		for i in 5:
			var way := Vector3(sin(TAU * i / 5.0), 0, cos(TAU * i / 5.0))
			var across := way.cross(Vector3.UP) * 0.085
			var up := Vector3.UP * 0.3
			kit.quad(up, up + way * 0.12 - across + Vector3.UP * 0.05, up + way * 0.19 + Vector3.UP * 0.13, up + way * 0.12 + across + Vector3.UP * 0.05, color, Vector3.UP)
		kit.ball(0.05, Vector3(0, 0.34, 0), FLAME, 5)
		return kit.mesh(LevelKit.tinted(false, 1.0, 0.35)))

func _grass(island: Dictionary, colors: Dictionary) -> void:
	# The meadow mushrooms of the forest become glowing ones; the first mesh made under a name is kept.
	for red: bool in [true, false]:
		_once(["shroom", red], func():
			return LevelKit.new().mushroom(0.5, 0.42, Vector3.ZERO, Color("4fd8c0") if red else Color("c08cff")).mesh(LevelKit.tinted(false, 0.0, 0.4)))
	super(island, colors)

func _stepping_stones(island: Dictionary) -> void:
	_once("stone", func():
		return LevelKit.new().lathe([[0.44, -0.05, Color("8a80b4")], [0.44, 0.02, Color("a9a0d0")], [0.36, 0.05, Color("c3bce4")], [0.0, 0.05, Color("c3bce4")]], 6).mesh())
	super(island)

# --- Things people made -----------------------------------------------------------------------------

## Four little headstones: round, cross-topped, leaning and broken.
func _stone_mesh(look: int) -> Mesh:
	return _once(["grave", look], func():
		var kit := LevelKit.new()
		kit.lathe([[0.62, 0.0, PLUM], [0.5, 0.09, PLUM.lightened(0.1)], [0.0, 0.14, PLUM.lightened(0.1)]], 9, Vector3.ZERO, Vector3(1.1, 1, 0.7))
		kit.at(Vector3.ZERO, Basis(Vector3.BACK, [0.05, -0.1, 0.2, -0.04][look]) * Basis(Vector3.RIGHT, -0.08))
		if look == 1:
			kit.box(Vector3(0.24, 1.1, 0.2), Vector3(0, 0.56, 0), SLATE, 0.05).box(Vector3(0.74, 0.24, 0.2), Vector3(0, 0.76, 0), SLATE, 0.05)
		else:
			_headstone(kit, 0.72, 0.62 if look == 3 else 0.86, 0.2, SLATE.lightened(0.05 * look), look != 3)
		kit.at(Vector3.ZERO)
		for i in 3:
			kit.ball(0.09, Vector3(-0.42 + i * 0.4, 0.09, 0.24 + 0.05 * (i % 2)), Color("5fb0a0"), 5, Vector3(1.4, 0.7, 1))
		return kit.mesh(LevelKit.tinted(true)))

func _headstone(kit: LevelKit, wide: float, tall: float, deep: float, color: Color, round_top := true) -> void:
	kit.box(Vector3(wide, tall, deep), Vector3(0, tall / 2.0, 0), color, 0.05)
	if not round_top:
		return
	for i in 7:
		var a0 := PI * i / 7.0
		var a1 := PI * (i + 1) / 7.0
		var r := wide / 2.0
		var p0 := Vector3(cos(a0) * r, tall - 0.06 + sin(a0) * r * 0.75, 0)
		var p1 := Vector3(cos(a1) * r, tall - 0.06 + sin(a1) * r * 0.75, 0)
		var half := Vector3(0, 0, deep / 2.0)
		var heart := Vector3(0, tall - 0.06, 0)
		kit.quad(p0 - half, p1 - half, p1 + half, p0 + half, color.lightened(0.14), p0 + p1 - heart * 2.0)
		kit.tri(heart + half, p0 + half, p1 + half, color, Vector3.BACK)
		kit.tri(heart - half, p0 - half, p1 - half, color, Vector3.FORWARD)

## Where the pumpkin hangs on a lamp post.
func _lantern_spot() -> Vector3: return Basis(Vector3.UP, GameCamera.YAW) * Vector3(0.42, 1.72, 0.0)

## A shepherd's crook with a pumpkin lantern. Lamps never turn, so it is built facing the camera.
func _lamp_mesh() -> Mesh:
	return _once("lamp", func():
		var kit := LevelKit.new()
		kit.at(Vector3.ZERO, Basis(Vector3.UP, GameCamera.YAW))
		kit.lathe([[0.3, 0.0, IRON], [0.3, 0.12, IRON], [0.12, 0.24, IRON]], 8)
		_limb(kit, [Vector3(0, 0.1, 0), Vector3(-0.07, 0.8, 0), Vector3(0.03, 1.5, 0), Vector3(-0.03, 2.2, 0), Vector3(0.08, 2.5, 0), Vector3(0.27, 2.6, 0), Vector3(0.42, 2.48, 0), Vector3(0.42, 2.3, 0)], 0.09, 0.045, IRON.lightened(0.1), 6)
		kit.ball(0.12, Vector3(0.02, 1.35, 0), LILAC, 6)
		return kit.mesh())

func _bulb_mesh() -> Mesh:
	return _once("bulb", func():
		var skin := LevelKit.new()
		var glowing := LevelKit.new()
		var turn := Basis(Vector3.UP, GameCamera.YAW)
		skin.at(_lantern_spot(), turn)
		glowing.at(_lantern_spot(), turn)
		_pumpkin(skin, 0.38, Vector3.ZERO, PUMPKIN, 8, 4)
		_face(glowing, 0.38, Vector3.ZERO, Color("ffe88a"))
		return _lit(skin, glowing, LevelKit.tinted(false, 0.0, 0.35), 1.6))

## Wrought iron with spear tips, a little out of true.
func _fence(a: Vector3, b: Vector3) -> void:
	var post := _once("fence_post", func():
		var kit := LevelKit.new().lathe([[0.13, 0.0, IRON], [0.1, 0.1, IRON], [0.1, 1.0, IRON], [0.17, 1.05, LILAC], [0.17, 1.12, LILAC], [0.0, 1.14, LILAC]], 6)
		return kit.ball(0.14, Vector3(0, 1.24, 0), LILAC, 6).mesh())
	var rail := _once("fence_rail", func():
		var kit := LevelKit.new().box(Vector3(0.07, 0.08, 1.0), Vector3(0, 0.74, 0), IRON, 0.02).box(Vector3(0.07, 0.08, 1.0), Vector3(0, 0.24, 0), IRON, 0.02)
		for i in 5:
			var z := (i - 2) * 0.185
			var top := 0.9 + 0.08 * (i % 2)
			kit.box(Vector3(0.06, top, 0.028), Vector3(0, top / 2.0, z), IRON.lightened(0.08), 0.01)
			kit.lathe([[0.075, top, LILAC], [0.0, top + 0.2, LILAC]], 4, Vector3(0, 0, z), Vector3(1, 1, 0.5))
		return kit.mesh())
	_batch(post, _stand(a, 0.0, 1.0))
	_batch(post, _stand(b, 0.0, 1.0))
	var along := b - a
	var lean := Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12))
	_batch(rail, Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)) * lean * Basis.from_scale(Vector3(1, 1, along.length())), (a + b) / 2.0))

func bridge(info: Dictionary) -> void:
	var from: Vector3 = info.from
	var to: Vector3 = info.to
	var length := from.distance_to(to)
	var root := Node3D.new()
	root.position = (from + to) / 2.0
	root.rotation.y = info.angle
	realm.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	_block(body, Vector3(LevelPlan.BRIDGE_HALF * 2.0, 0.4, length), Vector3(0, -0.17, 0))
	var kit := LevelKit.new()
	var glowing := LevelKit.new()
	var planks := int(length / 0.62)
	var wood := Color("a887a8")
	for i in planks:
		var z := -length / 2.0 + (i + 0.5) * length / planks
		kit.at(Vector3(0, -0.05, z), Basis(Vector3.UP, rng.randf_range(-0.07, 0.07)))
		var color := wood.lightened(rng.randf_range(0.0, 0.16)) if rng.randf() < 0.6 else wood.darkened(rng.randf_range(0.0, 0.12))
		kit.box(Vector3(3.2 + rng.randf_range(-0.3, 0.3), 0.16, 0.5), Vector3.ZERO, color, 0.03)
	kit.at(Vector3.ZERO)
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		# Iron posts with a candle on every other one, and sagging chains between them.
		var posts := maxi(int(length / 2.4), 3)
		for i in posts + 1:
			var z := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i) / posts)
			kit.lathe([[0.12, -0.5, IRON], [0.1, 0.98, IRON], [0.2, 1.03, LILAC], [0.2, 1.12, LILAC], [0.0, 1.12, LILAC]], 7, Vector3(side, 0, z))
			if i % 2 == 0:
				_candle(kit, glowing, Vector3(side, 1.1, z), 0.26)
				_halo(root, Vector3(side, 1.55, z), 0.62, PUMPKIN)
			else:
				kit.ball(0.16, Vector3(side, 1.26, z), LILAC.lightened(0.15), 7)
			if i == posts:
				continue
			var next := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i + 1) / posts)
			for height: float in [0.85, 0.45]:
				_rope(kit, Vector3(side, height, z), Vector3(side, height, next), 0.2, SLATE)
	LevelKit.place(root, _lit(kit, glowing))

## Where the forest has pinwheels: a moon weathervane that turns in the night wind.
func _pinwheel(pos: Vector3) -> void:
	var pole := _once("vane_pole", func():
		var kit := LevelKit.new().lathe([[0.2, 0.0, IRON], [0.05, 0.16, IRON], [0.04, 1.35, IRON], [0.0, 1.4, IRON]], 6)
		for way: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			kit.box(Vector3(0.05, 0.05, 0.05) + way * 0.55, Vector3(0, 0.95, 0), IRON.lightened(0.1), 0.02)
			for end: float in [-0.3, 0.3]:
				kit.ball(0.07, Vector3(0, 0.95, 0) + way * end, LILAC, 5)
		return kit.mesh())
	var vane := _once("vane", func():
		# A crescent with a star caught on its point.
		var kit := LevelKit.new()
		for i in 8:
			var ring := []
			for a: float in [PI * 0.3 + PI * 1.4 * i / 8.0, PI * 0.3 + PI * 1.4 * (i + 1) / 8.0]:
				ring.append(Vector3(cos(a), sin(a), 0) * 0.42)
				ring.append(Vector3(cos(a), sin(a), 0) * 0.42 * lerpf(0.98, 0.55, sin((a / PI - 0.3) / 1.4 * PI)) + Vector3(0.04, 0, 0))
			for z: float in [-0.05, 0.05]:
				var off := Vector3(0, 0.42, z)
				kit.quad(ring[0] + off, ring[2] + off, ring[3] + off, ring[1] + off, FLAME, Vector3(0, 0, z))
			kit.quad(ring[0] + Vector3(0, 0.42, -0.05), ring[2] + Vector3(0, 0.42, -0.05), ring[2] + Vector3(0, 0.42, 0.05), ring[0] + Vector3(0, 0.42, 0.05), PUMPKIN, ring[0])
		kit.ball(0.09, Vector3(0.3, 0.55, 0), GHOST, 5)
		return kit.mesh(LevelKit.tinted(false, 0.0, 0.4)))
	LevelKit.place(realm, pole, pos)
	var node := LevelKit.place(realm, vane, pos + Vector3.UP * 1.36)
	node.rotation.y = rng.randf() * TAU
	realm.spin(node, Vector3.UP, rng.randf_range(0.5, 1.1))

func _candles_about(island: Dictionary, count: int) -> void:
	var cluster := _once("candles", func():
		var kit := LevelKit.new()
		var glowing := LevelKit.new()
		for spot in [[0.0, 0.0, 0.5], [0.24, 0.08, 0.32], [-0.17, 0.17, 0.2]]:
			_candle(kit, glowing, Vector3(spot[0], 0, spot[1]), spot[2])
		return _lit(kit, glowing, null, 1.4))
	for i in count * 3:
		if count == 0:
			return
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.6, 0.92))
		if LevelPlan.is_clear(island, p, 0.35, true):
			count -= 1
			_batch(cluster, _stand(p, rng.randf() * TAU, rng.randf_range(0.9, 1.3)))
			_batch(haze(PUMPKIN, 0.4), _stand(p + Vector3.UP * 0.04, 0.0, 1.3))

## Bats, pumpkins and moons on a string, with cobwebs in the corners.
func _garlands(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 2.2
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 2.2
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		_rope(kit, a, b, 0.7, BONE, 0.03)
		var along := (b - a).normalized()
		var out := along.cross(Vector3.UP)
		for j in range(1, 8):
			var t := j / 8.0
			var p := a.lerp(b, t) + Vector3.DOWN * (0.7 * 4.0 * t * (1.0 - t) + 0.05)
			match (i + j) % 3:
				0:
					var bat := Color("8a6ad0")
					for side: float in [-1.0, 1.0]:
						kit.quad(p, p + along * side * 0.3 + Vector3.UP * 0.1, p + along * side * 0.42 + Vector3.DOWN * 0.3, p + along * side * 0.12 + Vector3.DOWN * 0.24, bat, out)
					kit.ball(0.1, p + Vector3.DOWN * 0.12, bat.lightened(0.1), 5, Vector3(1, 1.5, 1))
				1: _pumpkin(kit, 0.2, p + Vector3.DOWN * 0.22, PUMPKIN, 6, 4)
				2: kit.tri(p - along * 0.22, p + along * 0.22, p + Vector3.DOWN * 0.5, [GHOST, Color("ff9ecb"), FLAME][j % 3], out)
		for end in [[a, along], [b, -along]]:
			_web(kit, end[0], end[1], Vector3.DOWN, 0.95)
	kit.node(realm, island.center, LevelKit.tinted(true, 0.0, 0.12))

## A quarter of a spider's web between two directions.
func _web(kit: LevelKit, corner: Vector3, along: Vector3, down: Vector3, size: float) -> void:
	var out := along.cross(down).normalized()
	var ways := []
	for i in 4:
		var a := PI / 2.0 * i / 3.0
		ways.append(along * cos(a) + down * sin(a))
		_strand(kit, corner, corner + ways[i] * size, out)
	for ring: float in [0.4, 0.68, 0.95]:
		for i in 3:
			_strand(kit, corner + ways[i] * size * ring, corner + ways[i + 1] * size * ring, out)

func _strand(kit: LevelKit, a: Vector3, b: Vector3, out: Vector3) -> void:
	var side := (b - a).cross(out).normalized() * 0.016
	kit.quad(a - side, a + side, b + side, b - side, Color("e4defa"), out)

## Halloween sweets lie about on the treasure island.
func _sweets(island: Dictionary) -> void:
	var corn := _once("corn", func():
		var kit := LevelKit.new().lathe([[0.0, 0.0, FLAME], [0.24, 0.02, FLAME], [0.25, 0.16, PUMPKIN], [0.17, 0.4, BONE], [0.05, 0.56, BONE], [0.0, 0.58, BONE]], 6)
		return kit.mesh())
	var pop := _once("pop", func():
		var kit := LevelKit.new().post(0.04, 0.8, Vector3.ZERO, BONE, 5)
		var swirl := [Color("ff7eb0"), BONE]
		kit.at(Vector3(0, 0.95, 0), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, -0.07, swirl], [0.3, -0.05, swirl], [0.34, 0.0, swirl], [0.3, 0.05, swirl], [0.0, 0.07, swirl]], 12)
		return kit.mesh())
	for i in 42:
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.45, 0.93))
		if not LevelPlan.is_clear(island, p, 0.3, true):
			continue
		if i % 3 == 0:
			_batch(pop, Transform3D(Basis(Vector3.UP, GameCamera.YAW + rng.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, rng.randf_range(-0.25, 0.25)), p))
		else:
			_batch(corn, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 1.3)), p + Vector3.UP * 0.08))

# --- Landmarks ------------------------------------------------------------------------------------------

## A root that looks at the camera; +Z is its front.
func _front(pos: Vector3, turn := 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + turn
	realm.add_child(root)
	return root

## A tall, crooked house with lit windows. About 7 m high and 4 m wide; the front is +Z.
func _house(kit: LevelKit, glowing: LevelKit) -> void:
	var wall := Color("a98ade")
	var trim := BONE
	var roof := Color("4f8f9e")
	kit.at(Vector3.ZERO).box(Vector3(4.3, 0.3, 3.5), Vector3(0, 0.15, 0), PLUM, 0.08)
	var low := Basis(Vector3.BACK, 0.05)
	var high := Basis(Vector3.BACK, -0.07) * Basis(Vector3.UP, 0.09)
	kit.at(Vector3(0, 0.3, 0), low).box(Vector3(3.3, 2.3, 2.6), Vector3(0, 1.15, 0), wall, 0.08)
	for y: float in [0.55, 1.05, 1.55]:
		kit.box(Vector3(3.36, 0.05, 2.66), Vector3(0, y, 0), wall.darkened(0.14), 0.02)
	kit.box(Vector3(3.8, 0.24, 3.1), Vector3(0, 2.38, 0), trim, 0.06)
	kit.at(Vector3(-0.35, 2.75, 0), high).box(Vector3(2.4, 1.75, 2.1), Vector3(0, 0.85, 0), wall.lightened(0.12), 0.08)
	kit.box(Vector3(2.8, 0.2, 2.5), Vector3(0, 1.75, 0), trim, 0.05)
	_hat(kit, Vector3(0, 1.84, 0), 2.0, 2.7, Vector3(-0.75, 0, 0), roof)
	kit.box(Vector3(0.42, 1.3, 0.42), Vector3(0.85, 2.7, -0.4), PLUM, 0.05).box(Vector3(0.56, 0.18, 0.56), Vector3(0.85, 3.35, -0.4), trim, 0.04)
	# A round tower leans on the side.
	kit.at(Vector3(1.55, 0.3, 0.5), Basis(Vector3.BACK, -0.06)).lathe([[0.85, 0.0, wall.darkened(0.08)], [0.78, 3.1, wall.darkened(0.08)], [1.0, 3.2, trim], [1.0, 3.4, trim], [0.0, 3.4, trim]], 8)
	_hat(kit, Vector3(0, 3.4, 0), 1.12, 2.1, Vector3(0.5, 0, 0), roof.lightened(0.05), 8, 0.0)
	# Porch, door, steps.
	kit.at(Vector3(-0.35, 0.3, 1.3), low).box(Vector3(1.0, 1.55, 0.14), Vector3(0, 0.78, 0.02), trim, 0.05).box(Vector3(0.78, 1.36, 0.16), Vector3(0, 0.7, 0.05), Color("7d4fb8"), 0.04)
	kit.ball(0.07, Vector3(0.26, 0.7, 0.16), GOLD, 6)
	kit.box(Vector3(1.5, 0.14, 0.8), Vector3(0, 1.72, 0.3), roof, 0.05).box(Vector3(1.3, 0.24, 0.6), Vector3(0, -0.12, 0.35), SLATE, 0.05).box(Vector3(1.6, 0.14, 0.9), Vector3(0, -0.22, 0.5), SLATE.darkened(0.1), 0.05)
	for info in [[Vector3(-1.32, 1.4, 1.37), low, 0.52, 0.8], [Vector3(0.55, 1.5, 1.37), low, 0.52, 0.8], [Vector3(-0.9, 3.7, 1.14), high, 0.5, 0.85], [Vector3(0.1, 3.75, 1.06), high, 0.5, 0.85], [Vector3(1.68, 2.6, 1.32), low, 0.46, 0.8]]:
		_window(kit, glowing, info[0], info[1], info[2], info[3])
	kit.at(Vector3.ZERO)
	glowing.at(Vector3.ZERO)

func _window(kit: LevelKit, glowing: LevelKit, pos: Vector3, turn: Basis, wide: float, tall: float) -> void:
	kit.at(pos, turn).box(Vector3(wide + 0.18, tall + 0.18, 0.12), Vector3.ZERO, BONE, 0.03)
	glowing.at(pos, turn).box(Vector3(wide, tall, 0.08), Vector3(0, 0, 0.05), FLAME, 0.02)
	kit.box(Vector3(0.06, tall, 0.06), Vector3(0, 0, 0.09), PLUM, 0.01).box(Vector3(wide, 0.06, 0.06), Vector3(0, 0.06, 0.09), PLUM, 0.01)
	for side: float in [-1.0, 1.0]:
		kit.at(pos + turn * Vector3(side * (wide / 2.0 + 0.2), 0, 0.02), turn * Basis(Vector3.BACK, side * 0.1)).box(Vector3(0.2, tall + 0.1, 0.08), Vector3.ZERO, Color("4f8f9e"), 0.02)

func _mark_dollhouse(pos: Vector3) -> void:
	var root := _front(pos, 0.12)
	var kit := LevelKit.new()
	var glowing := LevelKit.new()
	_house(kit, glowing)
	for spot in [[-1.75, 1.55, 0.36], [0.9, 1.9, 0.3]]:
		_pumpkin(kit, spot[2], Vector3(spot[0], 0.3 + spot[2] * 0.7, spot[1]))
		_face(glowing, spot[2], Vector3(spot[0], 0.3 + spot[2] * 0.7, spot[1]))
	LevelKit.place(root, _lit(kit, glowing, LevelKit.tinted(true)))
	# It is a toy, after all: a big key keeps it haunted.
	var key := Toy.wind_up_key(GOLD)
	key.scale = Vector3.ONE * 2.8
	key.position = Vector3(-1.7, 1.6, 0.1)
	key.rotation.y = -PI / 2.0
	root.add_child(key)
	realm.spin(key, Vector3.BACK, 0.8)
	_halo(root, Vector3(-0.4, 1.9, 1.5), 2.6, PUMPKIN, 0.3)
	_halo(root, Vector3(0, 0.06, 2.6), 3.2, PUMPKIN, 0.3, false)

func _mark_jack(pos: Vector3) -> void:
	var root := _front(pos)
	var kit := LevelKit.new()
	var glowing := LevelKit.new()
	_pumpkin(kit, 2.5, Vector3(0, 1.9, 0), PUMPKIN, 12, 9)
	_face(glowing, 2.5, Vector3(0, 1.9, 0), FLAME, 12, 5)
	# A little top hat, worn at an angle.
	kit.at(Vector3(0.75, 3.75, 0.2), Basis(Vector3.BACK, -0.3)).lathe([[0.95, 0.0, IRON], [0.95, 0.1, IRON], [0.58, 0.12, Color("b06fe0")], [0.56, 0.4, IRON], [0.64, 1.15, IRON.lightened(0.12)], [0.0, 1.15, IRON.lightened(0.12)]], 12)
	kit.at(Vector3.ZERO)
	for spot in [[-2.1, 1.6, 0.5], [2.2, 1.4, 0.42], [1.5, 2.1, 0.28]]:
		_pumpkin(kit, spot[2], Vector3(spot[0], spot[2] * 0.75, spot[1]), PUMPKIN.lightened(0.1), 8, 5)
	_limb(kit, [Vector3(-2.4, 0.1, 0.4), Vector3(-1.7, 0.3, 2.0), Vector3(-0.6, 0.1, 2.5), Vector3(0.5, 0.25, 2.4), Vector3(1.3, 0.1, 2.6)], 0.12, 0.05, Color("6fae62"), 5)
	LevelKit.place(root, _lit(kit, glowing, LevelKit.tinted(true), 1.25))
	_halo(root, Vector3(0, 1.8, 2.4), 3.4, PUMPKIN, 0.4)
	_halo(root, Vector3(0, 0.06, 3.0), 4.0, PUMPKIN, 0.42, false)

func _mark_graveyard(pos: Vector3) -> void:
	var root := _front(pos)
	var kit := LevelKit.new()
	var glowing := LevelKit.new()
	# The little crypt at the back, somebody still up inside.
	kit.at(Vector3(0.2, 0, -1.5)).box(Vector3(2.3, 0.25, 1.9), Vector3(0, 0.12, 0), PLUM, 0.05).box(Vector3(1.8, 1.7, 1.5), Vector3(0, 1.05, 0), SLATE.darkened(0.06), 0.06)
	for side: float in [-0.78, 0.78]:
		kit.lathe([[0.2, 0.2, BONE], [0.15, 0.35, BONE], [0.15, 1.7, BONE], [0.22, 1.85, BONE], [0.0, 1.85, BONE]], 7, Vector3(side, 0, 0.85))
	kit.box(Vector3(2.3, 0.2, 2.1), Vector3(0, 1.98, 0.1), BONE, 0.05)
	_hat(kit, Vector3(0, 2.06, 0.1), 1.62, 1.3, Vector3(0.15, 0, 0), Color("4f8f9e"))
	kit.box(Vector3(0.86, 1.36, 0.1), Vector3(0, 0.92, 0.76), PLUM, 0.03)
	glowing.box(Vector3(0.62, 1.1, 0.1), Vector3(0.2, 0.88, -0.71), GHOST, 0.02)
	for x: float in [-0.16, 0.0, 0.16]:
		kit.box(Vector3(0.05, 1.1, 0.05), Vector3(x, 0.88, 0.86), IRON, 0.01)
	# Headstones in two crooked rows, each with its mound.
	var stones := [["Just\nnapping", -1.85, -0.2, 0.12], ["Out of\nbatteries", -1.2, 1.35, -0.07], ["Be right\nback", 0.9, 1.5, 0.08], ["Boo!", 2.05, 0.3, -0.13]]
	for info in stones:
		var turn := Basis(Vector3.BACK, info[3]) * Basis(Vector3.RIGHT, -0.12)
		var at := Vector3(info[1], 0, info[2])
		kit.at(at + Vector3(0, 0, 0.5)).lathe([[0.75, 0.0, PLUM], [0.6, 0.14, PLUM.lightened(0.1)], [0.0, 0.22, PLUM.lightened(0.1)]], 9, Vector3.ZERO, Vector3(0.95, 1, 0.75))
		kit.at(at, turn)
		_headstone(kit, 1.3, 1.05, 0.26, SLATE.lightened(0.18))
		_letters(root, tr(info[0]), 0.32, at + turn * Vector3(0, 0.88, 0.14), NIGHT, turn)
	kit.at(Vector3.ZERO)
	for spot in [[-2.35, 1.3], [2.2, 1.5], [-0.15, 1.0]]:
		_candle(kit, glowing, Vector3(spot[0], 0, spot[1]), 0.35)
	LevelKit.place(root, _lit(kit, glowing, LevelKit.tinted(true)))
	# Whoever naps here is wound up again now and then.
	var key := Toy.wind_up_key(GOLD)
	key.scale = Vector3.ONE * 1.5
	key.position = Vector3(-1.85, 0.35, 0.45)
	key.rotation.x = -PI / 2.0
	root.add_child(key)
	realm.spin(key, Vector3.BACK, 1.2)
	_halo(root, Vector3(0.2, 1.0, -0.4), 1.7, GHOST, 0.4)
	_halo(root, Vector3(0.2, 0.3, 0.4), 2.2, GHOST, 0.28, false)

func _mark_cauldron(pos: Vector3) -> void:
	var root := _front(pos)
	var kit := LevelKit.new()
	var glowing := LevelKit.new()
	var pot := IRON.lightened(0.06)
	for i in 3:
		var foot := LevelPlan.toward(TAU * i / 3.0 + 0.5)
		_limb(kit, [foot * 1.0 + Vector3.UP * 0.9, foot * 1.3 + Vector3.UP * 0.35, foot * 1.2], 0.2, 0.13, IRON)
	kit.lathe([[0.0, 0.45, pot.darkened(0.1)], [0.9, 0.55, pot.darkened(0.1)], [1.45, 1.05, pot], [1.55, 1.6, pot], [1.3, 2.15, pot.lightened(0.08)], [1.6, 2.3, LILAC], [1.6, 2.48, LILAC], [1.35, 2.48, LILAC], [1.3, 2.25, PLUM]], 14)
	glowing.lathe([[1.36, 2.3, Color("2fae6e")], [0.7, 2.36, Color("3fc47e")], [0.0, 2.38, Color("3fc47e")]], 14)
	for i in 5:      # drips down the belly
		var a := i * 0.62 - 1.2
		glowing.ball(0.14, LevelPlan.toward(a) * 1.52 + Vector3.UP * (2.15 - 0.16 * (i % 3)), Color("3fc47e"), 6, Vector3(1, 1.9 + 0.5 * (i % 2), 0.7))
	for i in 5:
		kit.at(Vector3(0, 0.14, 0), Basis(Vector3.UP, i * 0.63)).box(Vector3(0.24, 0.24, 1.9), Vector3.ZERO, BARK, 0.05)
	kit.at(Vector3.ZERO)
	for i in 7:
		glowing.lathe([[0.0, 0.1, PUMPKIN], [0.17, 0.24, PUMPKIN], [0.0, 0.7 + 0.15 * (i % 2), FLAME]], 5, LevelPlan.toward(TAU * i / 7.0) * 0.72)
	# Spell books, potions, and a broom leaning on the lot.
	for book in [[0.0, Color("d9577f"), 0.2], [0.22, Color("2bb8ae"), -0.3], [0.44, LILAC, 0.1]]:
		kit.at(Vector3(-1.95, 0.12 + book[0], 1.0), Basis(Vector3.UP, book[2])).box(Vector3(0.8, 0.2, 0.62), Vector3.ZERO, book[1], 0.03).box(Vector3(0.76, 0.13, 0.62), Vector3(0.04, 0, 0.03), BONE, 0.01)
	kit.at(Vector3.ZERO)
	for flask in [[Vector3(-1.95, 0.55, 1.0), Color("ff7eb0")], [Vector3(1.75, 0, 1.4), Color("7fd0ff")], [Vector3(2.15, 0, 1.0), PUMPKIN]]:
		glowing.lathe([[0.0, 0.0, flask[1]], [0.2, 0.03, flask[1]], [0.24, 0.2, flask[1]], [0.09, 0.4, flask[1]], [0.07, 0.42, flask[1]]], 8, flask[0])
		kit.lathe([[0.07, 0.4, BONE], [0.07, 0.55, BONE], [0.11, 0.57, BARK], [0.09, 0.66, BARK], [0.0, 0.66, BARK]], 7, flask[0])
	_limb(kit, [Vector3(2.1, 0.7, -0.5), Vector3(1.75, 1.8, -0.5), Vector3(1.5, 3.2, -0.6)], 0.075, 0.06, Color("c98a4e"))
	kit.at(Vector3(2.1, 0.75, -0.5), Basis(Vector3.BACK, 0.25)).lathe([[0.42, -0.75, GOLD], [0.38, -0.3, GOLD], [0.14, 0.0, Color("d9577f")], [0.1, 0.1, GOLD]], 9)
	LevelKit.place(root, _lit(kit, glowing, LevelKit.tinted(true)))
	# The ladle stirs itself.
	var ladle := LevelKit.new()
	_limb(ladle, [Vector3(0.75, 2.2, 0), Vector3(0.55, 3.0, 0), Vector3(0.1, 3.9, 0)], 0.1, 0.07, Color("c98a4e"))
	ladle.ball(0.14, Vector3(0.08, 3.95, 0), Color("c98a4e"), 7)
	realm.spin(ladle.node(root, Vector3.ZERO, LevelKit.tinted(true)), Vector3.UP, 0.9)
	for i in 4:
		var bubble := LevelKit.new().ball(0.16 + 0.06 * (i % 3), Vector3.ZERO, GHOST, 7).node(root, LevelPlan.toward(i * 1.7) * 0.6 + Vector3.UP * (2.6 + 0.35 * i), LevelKit.tinted(true, 0.0, 0.8))
		realm.bob(bubble, 0.22)
	_halo(root, Vector3(0, 2.7, 0.4), 2.6, GHOST, 0.2)
	_halo(root, Vector3(0, 0.06, 0.8), 3.4, PUMPKIN, 0.36, false)

func _mark_clock(pos: Vector3) -> void:
	var root := _front(pos)
	root.rotation.z = 0.07
	var wood := Color("9a5f8e")
	var kit := LevelKit.new()
	var glowing := LevelKit.new()
	kit.box(Vector3(2.5, 0.5, 1.7), Vector3(0, 0.25, 0), wood.darkened(0.15), 0.08).box(Vector3(2.2, 0.8, 1.5), Vector3(0, 0.85, 0), wood, 0.08)
	kit.box(Vector3(1.6, 2.5, 1.15), Vector3(0, 2.4, 0), wood, 0.07).box(Vector3(2.3, 0.2, 1.6), Vector3(0, 3.65, 0), GOLD, 0.05)
	kit.box(Vector3(2.15, 2.0, 1.4), Vector3(0, 4.7, 0), wood.lightened(0.06), 0.1).box(Vector3(2.45, 0.2, 1.7), Vector3(0, 5.75, 0), GOLD, 0.05)
	_hat(kit, Vector3(0, 5.84, 0), 1.7, 1.5, Vector3(0.45, 0, 0), Color("4f8f9e"))
	# A window in the belly, for the pendulum.
	kit.box(Vector3(1.2, 2.1, 0.1), Vector3(0, 2.4, 0.56), GOLD, 0.03).box(Vector3(1.0, 1.9, 0.1), Vector3(0, 2.4, 0.59), NIGHT, 0.02)
	var face := Basis(Vector3.RIGHT, PI / 2.0)
	kit.at(Vector3(0, 4.7, 0.7), face).lathe([[0.98, 0.0, GOLD], [0.98, 0.1, GOLD], [0.84, 0.13, GOLD], [0.84, 0.08, GOLD]], 16)
	glowing.at(Vector3(0, 4.7, 0.7), face).lathe([[0.86, 0.09, Color("fff0b8")], [0.0, 0.09, Color("fff0b8")]], 16)
	for i in 13:      # thirteen hours, of course
		var a := TAU * i / 13.0
		kit.at(Vector3(sin(a) * 0.68, 4.7 + cos(a) * 0.68, 0.8), Basis(Vector3.BACK, -a)).box(Vector3(0.07, 0.17, 0.04), Vector3.ZERO, NIGHT, 0.01)
	kit.at(Vector3.ZERO)
	glowing.at(Vector3.ZERO)
	# Two moons on the shoulders and loose cogs at the foot.
	for side: float in [-1.0, 1.0]:
		glowing.ball(0.2, Vector3(side * 1.0, 6.05, 0.6), FLAME, 7)
	for cog in [[Vector3(-1.55, 0.12, 1.0), 0.6, GOLD], [Vector3(1.6, 0.12, 0.8), 0.45, LILAC], [Vector3(1.2, 0.3, 1.25), 0.3, PUMPKIN]]:
		_cog(kit, cog[0], cog[1], cog[2])
	LevelKit.place(root, _lit(kit, glowing, LevelKit.tinted(true), 0.8))
	for hand in [[0.6, 0.09, -1.3], [0.42, 0.12, -0.12]]:
		var pointer := LevelKit.new().box(Vector3(hand[1], hand[0], 0.05), Vector3(0, hand[0] / 2.0 - 0.06, 0), Color("d9577f"), 0.02).node(root, Vector3(0, 4.7, 0.86 + hand[1]), LevelKit.tinted(true))
		realm.spin(pointer, Vector3.BACK, hand[2])
	var pendulum := LevelKit.new().box(Vector3(0.07, 1.2, 0.05), Vector3(0, -0.6, 0), GOLD, 0.01)
	pendulum.at(Vector3(0, -1.3, 0), face).lathe([[0.0, -0.05, GOLD], [0.27, -0.04, GOLD], [0.27, 0.04, GOLD], [0.0, 0.07, FLAME]], 10)
	var swing := pendulum.node(root, Vector3(0, 3.25, 0.7), LevelKit.tinted(true, 0.0, 0.3))
	swing.rotation.z = -0.24
	var tw := swing.create_tween().set_loops()
	tw.tween_property(swing, "rotation:z", 0.24, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(swing, "rotation:z", -0.24, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_halo(root, Vector3(0, 4.7, 1.0), 1.8, FLAME, 0.35)
	_halo(root, Vector3(0, 0.06, 1.6), 2.8, PUMPKIN, 0.3, false)

func _cog(kit: LevelKit, pos: Vector3, r: float, color: Color) -> void:
	kit.at(pos).lathe([[r, -0.1, color], [r, 0.1, color.lightened(0.1)], [r * 0.35, 0.1, color], [r * 0.35, -0.1, NIGHT], [0.0, -0.1, NIGHT]], 10)
	for i in 8:
		kit.at(pos + LevelPlan.toward(TAU * i / 8.0) * r, Basis(Vector3.UP, TAU * i / 8.0)).box(Vector3(r * 0.36, 0.18, r * 0.4), Vector3.ZERO, color, 0.03)
	kit.at(Vector3.ZERO)

func _mark_carousel(pos: Vector3) -> void:
	var root := _front(pos)
	LevelKit.new().lathe([[2.9, 0.0, PLUM], [2.9, 0.22, PLUM], [2.75, 0.3, GOLD], [2.75, 0.4, GOLD], [0.0, 0.4, GOLD]], 18).node(root, Vector3.ZERO, LevelKit.tinted(true))
	var ride := Node3D.new()
	root.add_child(ride)
	realm.spin(ride, Vector3.UP, 0.32)
	var stripes := [Color("8a62d0"), BONE]
	var kit := LevelKit.new()
	var glowing := LevelKit.new()
	kit.lathe([[2.6, 0.4, Color("7fb8d8")], [2.6, 0.52, Color("9fd0e8")], [0.7, 0.54, Color("9fd0e8")], [0.6, 0.7, GOLD], [0.45, 0.9, stripes], [0.45, 3.6, stripes], [0.8, 3.8, GOLD]], 16)
	kit.lathe([[2.35, 3.75, PUMPKIN], [2.35, 3.98, stripes], [1.35, 4.6, stripes], [0.5, 5.1, GOLD], [0.36, 5.25, GOLD], [0.0, 5.75, GOLD]], 16)
	kit.lathe([[0.0, 3.76, PLUM], [2.35, 3.75, PLUM]], 16)
	for i in 16:
		var way := LevelPlan.toward(TAU * (i + 0.5) / 16.0)
		var across := way.cross(Vector3.UP) * 0.44
		kit.tri(way * 2.31 - across + Vector3.UP * 3.78, way * 2.31 + across + Vector3.UP * 3.78, way * 2.35 + Vector3.UP * 3.42, stripes[i % 2], way)
		if i % 2 == 0:
			glowing.ball(0.1, way * 2.37 + Vector3.UP * 3.88, FLAME, 5)
	LevelKit.place(ride, _lit(kit, glowing, LevelKit.tinted(true), 1.4))
	var horse := _once("horse", _horse)
	for i in 5:
		var spoke := LevelKit.place(ride, horse, LevelPlan.toward(TAU * i / 5.0) * 1.8 + Vector3.UP * 1.2)
		spoke.rotation.y = TAU * i / 5.0 + PI / 2.0
		realm.bob(spoke, 0.22)
	_halo(root, Vector3(0, 0.6, 0), 4.0, Color("8fd0ff"), 0.3, false)
	_halo(root, Vector3(0, 2.0, 1.6), 3.0, Color("8fd0ff"), 0.2)

## A pale, see-through sort of horse, friendly, on its brass pole.
func _horse() -> Mesh:
	var kit := LevelKit.new()
	var coat := Color("cfeeff")
	kit.ball(0.36, Vector3.ZERO, coat, 9, Vector3(0.8, 0.85, 1.45))
	_limb(kit, [Vector3(0, 0.1, 0.35), Vector3(0, 0.42, 0.55), Vector3(0, 0.62, 0.62)], 0.2, 0.15, coat, 6)
	kit.at(Vector3(0, 0.66, 0.74), Basis(Vector3.RIGHT, 0.5)).ball(0.17, Vector3.ZERO, coat.lightened(0.2), 7, Vector3(0.85, 0.9, 1.6)).at(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		kit.lathe([[0.06, 0.0, coat], [0.0, 0.17, coat]], 4, Vector3(side * 0.09, 0.78, 0.6))
		kit.ball(0.035, Vector3(side * 0.14, 0.7, 0.8), NIGHT, 5)
		_limb(kit, [Vector3(side * 0.17, -0.15, 0.32), Vector3(side * 0.18, -0.38, 0.5), Vector3(side * 0.18, -0.55, 0.36)], 0.085, 0.07, coat, 5)
		_limb(kit, [Vector3(side * 0.17, -0.15, -0.34), Vector3(side * 0.18, -0.4, -0.3), Vector3(side * 0.18, -0.6, -0.48)], 0.09, 0.07, coat, 5)
	for i in 4:
		kit.ball(0.11, Vector3(0, 0.78 - i * 0.16, 0.5 - i * 0.07), LILAC, 5)
	_limb(kit, [Vector3(0, 0.12, -0.46), Vector3(0, 0.2, -0.72), Vector3(0, -0.1, -0.86), Vector3(0, -0.36, -0.78)], 0.11, 0.03, LILAC, 5)
	kit.box(Vector3(0.62, 0.1, 0.42), Vector3(0, 0.29, -0.03), Color("ff7eb0"), 0.03)
	kit.lathe([[0.045, -0.75, GOLD], [0.045, 2.6, GOLD]], 5)
	return kit.mesh(LevelKit.tinted(true, 0.0, 0.25))

# --- The island in the globe ---------------------------------------------------------------------------------

## A whole small village, so the world is recognised even at the size of a snow globe.
func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	var kit := LevelKit.new()
	var glowing := LevelKit.new()
	_house(kit, glowing)
	_pumpkin(kit, 1.25, Vector3(-3.7, 0.95, 2.2), PUMPKIN, 10, 7)
	_face(glowing, 1.25, Vector3(-3.7, 0.95, 2.2), FLAME, 10, 3)
	_pumpkin(kit, 0.7, Vector3(3.7, 0.52, 2.6), PUMPKIN, 8, 5)
	_face(glowing, 0.7, Vector3(3.7, 0.52, 2.6))
	for spot in [[4.6, -1.6, 0.12], [-4.6, -1.2, -0.14], [2.4, -4.4, 0.1], [-2.6, -4.5, -0.08]]:
		kit.at(Vector3(spot[0], 0, spot[1]), Basis(Vector3.UP, atan2(spot[0], spot[1])) * Basis(Vector3.BACK, spot[2]))
		_headstone(kit, 1.2, 1.0, 0.3, SLATE)
	LevelKit.place(root, _lit(kit, glowing))
	# Lanterns stand round the yard; dress() lights them like any other lamp.
	for i in 6:
		var spot := LevelPlan.toward(TAU * i / 6.0 + 0.4) * 7.0
		if LevelPlan.is_clear(island, spot, 0.3):
			island.lamps.append(spot)
			_batch(_lamp_mesh(), _stand(spot, 0.0, 1.25))
			_batch(_bulb_mesh(), _stand(spot, 0.0, 1.25))
	_halo(root, Vector3(0, 0.08, 1.5), 5.0, PUMPKIN, 0.4, false)
	_halo(root, Vector3(-0.4, 2.2, 1.5), 3.0, PUMPKIN, 0.3)

# --- Far away ---------------------------------------------------------------------------------------------------

func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.4)
	var grass := Color(colors.grass)
	var rock: Array = realm.plan.world.ground.rock
	var kit := LevelKit.new()
	var glowing := LevelKit.new()
	kit.lathe([[0.1, -size * 1.7, Color(rock[2])], [size * 0.45, -size * 1.1, Color(rock[1])], [size * 0.8, -size * 0.5, Color(colors.soil[0])],
		[size * 0.97, -0.3, Color(colors.lip)], [size, 0.0, grass], [0.0, 0.0, grass]], 11)
	if rng.randf() < 0.5:
		# The house is built at full size and shrunk with its node.
		var wood := LevelKit.new()
		var lights := LevelKit.new()
		_house(wood, lights)
		var home := LevelKit.place(root, _once("far_house", func(): return _lit(wood, lights)), Vector3(0, 0, -0.2))
		home.scale = Vector3.ONE * size * 0.24
		_halo(root, Vector3(0, size * 0.4, 0.6), size * 0.7, PUMPKIN, 0.4)
	else:
		_pumpkin(kit, size * 0.36, Vector3(0, size * 0.27, size * 0.2))
		_face(glowing, size * 0.36, Vector3(0, size * 0.27, size * 0.2))
		_halo(root, Vector3(0, size * 0.3, size * 0.6), size * 0.7, PUMPKIN, 0.4)
	kit.at(Vector3(size * 0.6, 0, size * 0.25), Basis(Vector3.BACK, 0.12))
	_headstone(kit, 0.5, 0.45, 0.14, SLATE)
	_candle(kit, glowing, Vector3(-0.5, 0, 0.1), 0.3)
	LevelKit.place(root, _lit(kit, glowing))
	for i in rng.randi_range(2, 3):
		var a := PI * 0.75 + i * 0.8 + rng.randf() * 0.4      # behind, so the lights stay in view
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), Vector3(sin(a), 0, cos(a)) * size * 0.65)
		node.scale = Vector3.ONE * rng.randf_range(2.0, 3.2)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
