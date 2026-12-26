class_name FrozenDressing
extends LevelDressing
## Frozen Music Box: snowy firs and trees of cut ice, brass and white marble, warm lanterns, bridges
## like piano keys. Cold light comes from the ice, warm light only from what somebody lit.

const SNOW := Color("f4f9ff")
const SHADE := Color("cfe0f6")
const ICE := Color("9adcf8")
const PALE := Color("cdeffd")
const DEEP := Color("6cb6ec")
const BRASS := Color("ffc861")
const DARK := Color("d08a3a")
const MARBLE := Color("eef0fb")
const NAVY := Color("3f5296")
const VELVET := Color("c8425e")
const PINE := Color("3f8f92")
const BARK := Color("8a6a78")
const LAMP := Color("ffdf94")
const WARM := Color("ffb35c")

var _clock := {}

func _init(the_realm: Realm, the_seed: int) -> void:
	super(the_realm, the_seed)
	if realm.plan.islands.size() > 1:
		_clock = FrozenClock.place(realm.plan, the_seed)

func dress(island: Dictionary) -> void:
	super(island)
	match island.kind:
		"home": _home(island)
		"side": _gifts(island)
	_icicles(island)
	_light(island)
	if _clock and _clock.island == island.index and _clock.pos != Vector3.INF:
		FrozenClock.build(realm, island.center + _clock.pos)

# --- Light ------------------------------------------------------------------------------------

func _light(island: Dictionary) -> void:
	var before := realm.get_child_count()
	for lamp: Vector3 in island.lamps:
		_batch(HauntedDressing.haze(WARM, 0.34), _stand(lamp + Vector3.UP * 0.05, 0.0, 3.4))
		_batch(HauntedDressing.haze(WARM, 0.5, true, 0.0, 0.05), _stand(lamp + Vector3.UP * 2.1, 0.0, 1.0))
	# Snow blows off the rim.
	var count := int(island.radius)
	for i in count:
		var pos := LevelPlan.rim(island, TAU * i / count + rng.randf_range(-0.2, 0.2), rng.randf_range(0.98, 1.14)) + Vector3.UP * rng.randf_range(-0.9, 0.2)
		_batch(HauntedDressing.haze(Color("a8d8ff"), 0.16, false, 0.8), _stand(pos, 0.0, rng.randf_range(2.0, 3.4)))
	_flush(island, true)
	for i in range(before, realm.get_child_count()):
		(realm.get_child(i) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _halo(parent: Node3D, pos: Vector3, size: float, color: Color, strength := 0.4, facing := true) -> void:
	var node := LevelKit.place(parent, HauntedDressing.haze(color, strength, facing, 0.0, 0.05 if facing else 0.0), pos)
	node.scale = Vector3.ONE * size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## One mesh of painted parts, parts of ice and parts that glow. Empty kits are left out.
static func _join(plain: LevelKit, ice: LevelKit = null, lit: LevelKit = null, sway := 0.0) -> ArrayMesh:
	var out := plain.mesh(LevelKit.tinted(true, sway, 0.0, 0.5))
	for more in [[ice, FrozenKit.scenery_ice()], [lit, LevelKit.tinted(true, 0.0, 1.2)]]:
		if more[0] and not more[0]._verts.is_empty():
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, more[0].mesh().surface_get_arrays(0))
			out.surface_set_material(out.get_surface_count() - 1, more[1])
	return out

# --- Shapes -------------------------------------------------------------------------------------

## A pointed crystal. `lean` tips it over, toward `yaw`.
static func _crystal(kit: LevelKit, pos: Vector3, radius: float, height: float, color := ICE, yaw := 0.0, lean := 0.0) -> void:
	var before := kit._at
	kit._at = before * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), pos)
	var tones := [color, color.lightened(0.18)]
	kit.lathe([[radius * 0.75, -0.06, tones], [radius, height * 0.2, tones], [radius * 0.78, height * 0.74, tones], [0.0, height, tones]], 6)
	kit._at = before

## One storey of a fir: a skirt with drooping points, and snow on its shoulders.
static func _storey(kit: LevelKit, y: float, radius: float, tall: float, color: Color, turn: float, points := 8, snowy := true) -> void:
	var top := Vector3(0, y + tall, 0)
	for i in points * 2:
		var ends := []
		for k: int in [i, i + 1]:
			var way := LevelPlan.toward(TAU * k / (points * 2) + turn)
			var tip := k % 2 == 0
			ends.append([way * radius * (1.0 if tip else 0.76) + Vector3.UP * (y - (0.05 if tip else 0.0) * tall * 3.0), way * radius * (0.62 if tip else 0.5) + Vector3.UP * (y + tall * (0.3 if tip else 0.42))])
		var out: Vector3 = ends[0][0] + ends[1][0] - Vector3.UP * (y * 2.0 - 0.1)
		var shade := color.lightened(0.08) if i % 2 else color
		kit.quad(ends[0][0], ends[1][0], ends[1][1], ends[0][1], shade, out)
		kit.tri(ends[0][1], ends[1][1], top, SNOW if snowy else shade, out)
		kit.tri(ends[0][0], ends[1][0], Vector3(0, y + 0.03, 0), color.darkened(0.25), Vector3.DOWN)

static func _star(kit: LevelKit, pos: Vector3, radius: float, color := BRASS) -> void:
	for i in 10:
		var ring := []
		for k: int in [i, i + 1]:
			var a := TAU * k / 10.0
			ring.append(pos + Vector3(sin(a), cos(a), 0) * radius * (1.0 if k % 2 == 0 else 0.46))
		for side: float in [-1.0, 1.0]:
			kit.tri(pos + Vector3(0, 0, side * radius * 0.3), ring[0], ring[1], color.lightened(0.12 * (i % 2)), Vector3(0, 0, side))

## A six-armed flake in the X-Y plane.
static func _flake(kit: LevelKit, pos: Vector3, radius: float, color: Color, thick := 0.08) -> void:
	var before := kit._at
	for i in 6:
		var spin := Basis(Vector3.BACK, TAU * i / 6.0)
		kit._at = before * Transform3D(spin, pos)
		kit.box(Vector3(radius * 0.13, radius, thick), Vector3(0, radius * 0.5, 0), color, 0.02)
		for side: float in [-1.0, 1.0]:
			kit._at = before * Transform3D(spin * Basis(Vector3.BACK, side * 0.95), pos + spin * Vector3(0, radius * 0.58, 0))
			kit.box(Vector3(radius * 0.1, radius * 0.36, thick * 0.9), Vector3(0, radius * 0.18, 0), color, 0.02)
	kit._at = before
	kit.ball(radius * 0.17, pos, color.lightened(0.2), 7, Vector3(1, 1, 0.7))

## A cogwheel around the Y axis.
static func _cog(kit: LevelKit, radius: float, thick: float, teeth: int, color: Color, hole := 0.3) -> void:
	var h := thick / 2.0
	kit.lathe([[radius * hole, -h, color.darkened(0.3)], [radius * 0.86, -h, color.darkened(0.12)], [radius * 0.86, h, color], [radius * 0.7, h, color.lightened(0.15)], [radius * 0.66, h * 0.6, color], [radius * hole * 1.4, h * 0.6, color.lightened(0.15)], [radius * hole, h, color.darkened(0.2)], [radius * hole, -h, color.darkened(0.3)]], teeth * 2)
	var before := kit._at
	for i in teeth:
		kit._at = before * Transform3D(Basis(Vector3.UP, TAU * i / teeth), Vector3.ZERO)
		kit.box(Vector3(radius * 2.4 / teeth, thick * 0.96, radius * 0.26), Vector3(0, 0, radius * 0.93), color, 0.03)
	kit._at = before

## A round tower of ice blocks with a snowy onion roof in brass and blue. Lit windows look along +Z.
static func _turret(plain: LevelKit, ice: LevelKit, lit: LevelKit, pos: Vector3, radius: float, tall: float, roof: Color) -> void:
	var rows := []
	var courses := maxi(int(tall / 0.62), 2)
	for i in courses:
		var y := tall * i / courses
		var tone := ICE.lightened(0.05 * (i % 3)) if i % 2 else DEEP.lightened(0.2)
		rows.append([radius * (1.06 if i == 0 else 1.0), y, tone])
		rows.append([radius * 1.0, y + tall / courses - 0.05, PALE])
	rows.append([radius, tall, PALE])
	ice.lathe(rows, 10, pos)
	plain.lathe([[radius * 1.02, tall - 0.06, BRASS], [radius * 1.24, tall + 0.04, BRASS], [radius * 1.24, tall + 0.18, MARBLE], [radius * 1.02, tall + 0.24, MARBLE]], 10, pos)
	# The onion, its shoulders under snow.
	var y := tall + 0.22
	plain.lathe([[radius * 0.98, y, roof], [radius * 1.16, y + radius * 0.4, roof.lightened(0.08)], [radius * 1.0, y + radius * 0.85, SNOW], [radius * 0.55, y + radius * 1.35, SNOW], [radius * 0.2, y + radius * 1.75, BRASS], [radius * 0.07, y + radius * 2.1, BRASS], [0.0, y + radius * 2.6, BRASS]], 10, pos)
	plain.ball(radius * 0.17, pos + Vector3.UP * (y + radius * 2.1), BRASS, 7)
	for side: float in [-0.5, 0.5]:
		for h: float in ([0.68] if tall < 2.4 else [0.4, 0.74]):
			var at := pos + Vector3(sin(side) * radius * 0.98, tall * h, cos(side) * radius * 0.98)
			_window(plain, lit, at, Basis(Vector3.UP, side), radius * 0.36, radius * 0.72)

static func _window(plain: LevelKit, lit: LevelKit, pos: Vector3, turn: Basis, wide: float, tall: float) -> void:
	plain.at(pos, turn).box(Vector3(wide + 0.14, tall + 0.12, 0.1), Vector3.ZERO, BRASS, 0.03).at(Vector3.ZERO)
	lit.at(pos, turn).box(Vector3(wide, tall, 0.08), Vector3(0, 0, 0.04), LAMP, 0.03)
	lit.lathe([[wide * 0.5, 0.0, LAMP], [0.0, wide * 0.5, LAMP]], 6, Vector3(0, tall * 0.5, 0.03), Vector3(1, 1, 0.2)).at(Vector3.ZERO)
	plain.at(pos, turn).box(Vector3(wide + 0.24, 0.09, 0.2), Vector3(0, -tall * 0.5 - 0.08, 0.06), SNOW, 0.03).at(Vector3.ZERO)

static func _gift(kit: LevelKit, pos: Vector3, size: Vector3, paper: Color, ribbon: Color, yaw := 0.0) -> void:
	var before := kit._at
	kit._at = before * Transform3D(Basis(Vector3.UP, yaw), pos)
	kit.box(size, Vector3(0, size.y / 2.0, 0), paper, 0.05)
	kit.box(Vector3(size.x * 1.06, size.y * 0.24, size.z * 1.06), Vector3(0, size.y * 0.9, 0), paper.lightened(0.12), 0.04)
	kit.box(Vector3(size.x * 0.18, size.y * 1.05, size.z * 1.09), Vector3(0, size.y * 0.5, 0), ribbon, 0.02)
	kit.box(Vector3(size.x * 1.09, size.y * 1.05, size.z * 0.18), Vector3(0, size.y * 0.5, 0), ribbon, 0.02)
	for side: float in [-1.0, 1.0]:
		kit.ball(size.x * 0.17, Vector3(side * size.x * 0.17, size.y * 1.1, 0), ribbon, 7, Vector3(1.2, 0.75, 0.65))
	kit.ball(size.x * 0.08, Vector3(0, size.y * 1.1, 0.02), ribbon.lightened(0.2), 6)
	kit._at = before

# --- Plants ---------------------------------------------------------------------------------------

func _tree_mesh(look: int, leaves: Color) -> Mesh:
	return _once(["tree", look, leaves], func():
		var kit := LevelKit.new()
		var ice := LevelKit.new()
		var lit := LevelKit.new()
		if look != 2:
			kit.lathe([[0.17, -0.02, SHADE], [0.13, 0.045, SNOW], [0.0, 0.07, SNOW]], 8)
		match look:
			0:      # a broad fir, heavy with snow
				kit.lathe([[0.06, -0.04, BARK], [0.045, 0.3, BARK]], 6)
				for row in [[0.17, 0.33, 0.34], [0.37, 0.27, 0.31], [0.56, 0.2, 0.27], [0.73, 0.13, 0.25]]:
					_storey(kit, row[0], row[1], row[2], leaves, row[0] * 9.0)
			1:      # a slim one, dressed up with brass balls and a star
				kit.lathe([[0.05, -0.04, BARK], [0.04, 0.3, BARK]], 6)
				for row in [[0.16, 0.25, 0.4], [0.4, 0.2, 0.36], [0.62, 0.14, 0.34]]:
					_storey(kit, row[0], row[1], row[2], leaves.darkened(0.06), row[0] * 7.0, 7)
					for i in 4:
						kit.ball(0.028, LevelPlan.toward(TAU * i / 4.0 + row[0] * 5.0) * row[1] * 0.92 + Vector3.UP * (row[0] - 0.02), [BRASS, VELVET][i % 2], 6)
				_star(lit, Vector3(0, 1.0, 0), 0.075, LAMP)
			2:      # a tree of cut ice
				kit.lathe([[0.26, -0.02, SHADE], [0.18, 0.06, SNOW], [0.0, 0.1, SNOW]], 8)
				_crystal(ice, Vector3.ZERO, 0.115, 0.98, leaves.lerp(PALE, 0.35))
				for i in 6:
					var up := 0.12 + 0.13 * (i % 4)
					_crystal(ice, Vector3(0, up, 0), 0.062 - 0.005 * (i % 3), 0.42 - 0.04 * (i % 4), leaves.lerp(ICE, 0.3), i * 2.1, 0.75 - up * 0.5)
			_:      # a round crown under a snow cap
				kit.lathe([[0.055, -0.04, BARK], [0.04, 0.45, BARK]], 6)
				for ball in [[Vector3(0, 0.62, 0), 0.26], [Vector3(0.16, 0.5, 0.08), 0.18], [Vector3(-0.16, 0.54, 0.02), 0.17], [Vector3(0.02, 0.8, -0.02), 0.17]]:
					kit.ball(ball[1], ball[0], leaves, 9)
					kit.ball(ball[1] * 0.93, ball[0] + Vector3.UP * ball[1] * 0.26, SNOW, 9, Vector3(1, 0.86, 1))
				for i in 5:
					kit.ball(0.026, Vector3(0, 0.55, 0) + LevelPlan.toward(i * 1.3) * 0.285 + Vector3.DOWN * 0.03 * (i % 2), VELVET, 5)
		return _join(kit, ice, lit, 0.04 if look != 2 else 0.0))

func _bush_mesh(leaves: Color) -> Mesh:
	return _once(["bush", leaves], func():
		var kit := LevelKit.new()
		var ice := LevelKit.new()
		if leaves.b > 0.85:
			# A cluster of crystals in a drift.
			kit.lathe([[0.75, 0.0, SHADE], [0.55, 0.12, SNOW], [0.0, 0.2, SNOW]], 9, Vector3.ZERO, Vector3(1.1, 1, 0.8))
			for info in [[0.0, 0.0, 0.22, 1.0], [1.1, 0.5, 0.15, 0.72], [3.4, 0.45, 0.16, 0.8], [5.0, 0.6, 0.11, 0.55]]:
				_crystal(ice, LevelPlan.toward(info[0]) * info[1] * 0.4, info[2], info[3], leaves.lerp(PALE, 0.4), info[0], info[1] * 0.8)
		else:
			# Holly under snow.
			for ball in [[Vector3(0, 0.3, 0), 0.5], [Vector3(0.44, 0.2, 0.1), 0.34], [Vector3(-0.38, 0.22, 0.14), 0.34]]:
				kit.ball(ball[1], ball[0], leaves, 8, Vector3(1, 0.85, 1))
				kit.ball(ball[1] * 0.9, ball[0] + Vector3.UP * ball[1] * 0.3, SNOW, 8, Vector3(1, 0.7, 1))
			for i in 7:
				kit.ball(0.06, LevelPlan.toward(i * 0.9 - 0.3) * (0.53 if i % 2 else 0.58) + Vector3.UP * (0.24 + 0.06 * (i % 3)), VELVET, 5)
		return _join(kit, ice, null))

## Blocks of ice stand where the forest has rocks.
func _rock_mesh(look: int) -> Mesh:
	return _once(["rock", look], func():
		var kit := LevelKit.new()
		var ice := LevelKit.new()
		kit.lathe([[0.2, 0.0, SHADE], [0.15, 0.03, SNOW], [0.0, 0.05, SNOW]], 8)
		for i in 3 + look % 2:
			_crystal(ice, LevelPlan.toward(i * 2.3 + look) * 0.075, 0.075 - 0.011 * i, 0.26 - 0.045 * i + 0.02 * look, [ICE, PALE, DEEP.lightened(0.15)][(i + look) % 3], i * 2.3 + look, 0.12 + 0.16 * i)
		return _join(kit, ice))

## Snowdrops: they hang their heads.
func _flower_mesh(color: Color) -> Mesh:
	return _once(["flower", color], func():
		var kit := LevelKit.new()
		var green := Color("6fb8a4")
		kit.tri(Vector3(-0.025, 0, 0), Vector3(0.025, 0, 0), Vector3(0.02, 0.34, 0), green, Vector3.BACK)
		kit.tri(Vector3(0.02, 0.34, 0), Vector3(0.0, 0.32, 0), Vector3(0.12, 0.31, 0), green, Vector3.UP)
		kit.tri(Vector3(-0.03, 0, 0.02), Vector3(0.03, 0, 0.02), Vector3(-0.11, 0.24, 0.05), green.lightened(0.1), Vector3.BACK)
		kit.lathe([[0.1, 0.15, color], [0.085, 0.24, color.lightened(0.2)], [0.0, 0.32, color.lightened(0.2)]], 5, Vector3(0.12, 0, 0))
		return kit.mesh(LevelKit.tinted(false, 1.0, 0.08)))

func _grass(island: Dictionary, colors: Dictionary) -> void:
	# The mushrooms of the forest become jingle bells and snowballs; the first mesh made under a name is kept.
	_once(["shroom", true], func():
		var kit := LevelKit.new().ball(0.19, Vector3(0, 0.15, 0), BRASS, 9).lathe([[0.2, 0.13, DARK], [0.215, 0.16, BRASS], [0.2, 0.19, DARK]], 9)
		return kit.ball(0.05, Vector3(0, 0.36, 0), DARK, 5).box(Vector3(0.2, 0.04, 0.4), Vector3(0, 0.05, 0), NAVY, 0.01).mesh())
	_once(["shroom", false], func():
		return LevelKit.new().ball(0.17, Vector3(0, 0.13, 0), SNOW, 8).ball(0.13, Vector3(0.24, 0.1, 0.06), SHADE, 8).ball(0.1, Vector3(0.1, 0.09, 0.22), SNOW, 7).mesh())
	super(island, colors)

func _stepping_stones(island: Dictionary) -> void:
	_once("stone", func():
		return LevelKit.new().lathe([[0.46, -0.05, DEEP], [0.46, 0.02, ICE], [0.38, 0.05, PALE], [0.0, 0.05, PALE]], 6).mesh())
	super(island)

## Icicles under the rim, in groups.
func _icicles(island: Dictionary) -> void:
	var mesh := _once("icicles", func():
		var kit := LevelKit.new()
		for i in 5:
			var long: float = [0.9, 1.5, 1.1, 1.9, 0.7][i]
			kit.lathe([[0.0, -long, PALE], [0.09, -long * 0.45, [ICE, PALE]], [0.17, 0.0, [ICE, PALE]]], 6, Vector3((i - 2) * 0.36, 0, 0.05 * (i % 2)))
		return kit.mesh(FrozenKit.scenery_ice()))
	var count := int(island.radius * 1.7)
	for i in count:
		var angle := TAU * i / count + rng.randf_range(-0.08, 0.08)
		if island.exits.all(func(e): return absf(angle_difference(e.angle, angle)) > 0.16):
			_batch(mesh, _stand(LevelPlan.rim(island, angle, 1.02) + Vector3.DOWN * 0.42, angle, rng.randf_range(0.7, 1.2)))
	_flush(island, false)

# --- Things people made -----------------------------------------------------------------------------

## A street lamp from an old winter town.
func _lamp_mesh() -> Mesh:
	return _once("lamp", func():
		var kit := LevelKit.new()
		kit.lathe([[0.4, 0.0, SHADE], [0.32, 0.1, SNOW], [0.18, 0.14, NAVY], [0.16, 0.34, NAVY], [0.08, 0.42, BRASS], [0.07, 1.6, NAVY], [0.12, 1.66, BRASS], [0.12, 1.74, BRASS], [0.24, 1.84, BRASS], [0.24, 1.9, BRASS], [0.0, 1.9, BRASS]], 8)
		for i in 4:
			var way := LevelPlan.toward(TAU * i / 4.0 + PI / 4.0)
			kit.post(0.025, 0.46, way * 0.25 + Vector3.UP * 1.86, BRASS, 4)
		kit.lathe([[0.4, 2.3, NAVY], [0.36, 2.37, SNOW], [0.27, 2.52, SNOW], [0.08, 2.62, SNOW], [0.05, 2.64, BRASS], [0.0, 2.8, BRASS]], 8)
		return kit.mesh())

func _bulb_mesh() -> Mesh:
	return _once("bulb", func():
		return LevelKit.new().lathe([[0.15, 1.9, WARM], [0.21, 2.02, LAMP], [0.21, 2.2, LAMP], [0.15, 2.3, WARM]], 8).mesh(LevelKit.tinted(false, 0.0, 1.4)))

## White balusters with a snowy rail.
func _fence(a: Vector3, b: Vector3) -> void:
	var post := _once("fence_post", func():
		return LevelKit.new().lathe([[0.18, 0.0, MARBLE], [0.18, 0.12, MARBLE], [0.13, 0.16, MARBLE], [0.13, 0.86, MARBLE], [0.2, 0.9, BRASS], [0.2, 0.98, SNOW], [0.0, 1.06, SNOW]], 8).ball(0.12, Vector3(0, 1.14, 0), BRASS, 8).mesh())
	var rail := _once("fence_rail", func():
		var kit := LevelKit.new().box(Vector3(0.16, 0.1, 1.0), Vector3(0, 0.72, 0), MARBLE, 0.03).box(Vector3(0.2, 0.08, 0.98), Vector3(0, 0.8, 0), SNOW, 0.035)
		for i in 5:
			kit.lathe([[0.07, 0.0, MARBLE], [0.035, 0.14, MARBLE], [0.075, 0.36, MARBLE], [0.035, 0.6, MARBLE], [0.06, 0.68, MARBLE]], 6, Vector3(0, 0, (i - 2) * 0.19), Vector3(1, 1, 0.5))
		return kit.mesh())
	_batch(post, _stand(a, 0.0, 1.0))
	_batch(post, _stand(b, 0.0, 1.0))
	var along := b - a
	_batch(rail, Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)) * Basis.from_scale(Vector3(1, 1, along.length())), (a + b) / 2.0))

## Every bridge is a keyboard; its railings are lines of music with a few notes on them.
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
	var keys := maxi(int(length / 0.72), 7)
	var step := length / keys
	for i in keys:
		var z := -length / 2.0 + (i + 0.5) * step
		kit.box(Vector3(3.1, 0.2, step - 0.05), Vector3(0, -0.07 - 0.02 * (i % 2), z), MARBLE.darkened(0.03 * (i % 2)), 0.035)
		# Black keys in twos and threes, on one side, flat enough to walk over.
		if not i % 7 in [2, 6] and i < keys - 1:
			kit.box(Vector3(1.75, 0.1, step * 0.52), Vector3(-0.66, 0.045, z + step / 2.0), NAVY.darkened(0.25), 0.03)
	for side: float in [-1.6, 1.6]:
		_block(body, Vector3(0.2, 3.0, length - 1.6), Vector3(side, 1.5, 0))
		kit.box(Vector3(0.16, 0.3, length), Vector3(side, -0.1, 0), VELVET, 0.04)
		var posts := maxi(int(length / 3.0), 2)
		for i in posts + 1:
			var z := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i) / posts)
			kit.lathe([[0.12, -0.5, NAVY], [0.1, 1.12, NAVY], [0.17, 1.16, BRASS], [0.17, 1.24, SNOW], [0.0, 1.34, SNOW]], 7, Vector3(side, 0, z))
			if i == posts:
				continue
			var next := lerpf(-length / 2.0 + 0.9, length / 2.0 - 0.9, float(i + 1) / posts)
			for line in 4:
				_rope(kit, Vector3(side, 0.4 + line * 0.2, z), Vector3(side, 0.4 + line * 0.2, next), 0.05, BRASS, 0.022)
			for n in 2:
				var at := Vector3(side, 0.4 + 0.2 * rng.randi_range(0, 2), lerpf(z, next, 0.3 + 0.4 * n))
				kit.ball(0.11, at, VELVET, 7, Vector3(0.6, 0.8, 1.15))
				kit.box(Vector3(0.035, 0.46, 0.035), at + Vector3(0, 0.23, 0.1), VELVET, 0.01)
	kit.node(root)

## A snowflake that turns in the wind.
func _pinwheel(pos: Vector3) -> void:
	var pole := _once("flake_pole", func():
		return LevelKit.new().lathe([[0.22, 0.0, SNOW], [0.12, 0.1, SNOW], [0.05, 0.14, BRASS], [0.04, 1.4, BRASS], [0.0, 1.44, BRASS]], 6).mesh())
	var wheel := _once("flake", func():
		var kit := LevelKit.new()
		_flake(kit, Vector3.ZERO, 0.62, PALE)
		kit.ball(0.09, Vector3(0, 0, 0.06), BRASS, 7)
		return kit.mesh(LevelKit.tinted(false, 0.0, 0.15)))
	LevelKit.place(realm, pole, pos)
	var node := LevelKit.place(realm, wheel, pos + Vector3(0.05, 1.42, 0.09))
	node.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.spin(node, Vector3.BACK, rng.randf_range(0.6, 1.4))

## Glass balls, notes and little flags of ice on a string around the ballroom.
func _garlands(island: Dictionary) -> void:
	var kit := LevelKit.new()
	var lit := LevelKit.new()
	var rim: Array = island.lamps.filter(func(p): return LevelPlan.depth(island, p) < 1.5)
	for i in rim.size():
		var a: Vector3 = rim[i] + Vector3.UP * 2.3
		var b: Vector3 = rim[(i + 1) % rim.size()] + Vector3.UP * 2.3
		var middle := (a + b) / 2.0
		if absf(angle_difference(atan2(middle.x, middle.z), island.exits[0].angle)) < 0.35:
			continue      # leave the way in open
		_rope(kit, a, b, 0.7, BRASS, 0.03)
		var along := (b - a).normalized()
		for j in range(1, 8):
			var t := j / 8.0
			var p := a.lerp(b, t) + Vector3.DOWN * (0.7 * 4.0 * t * (1.0 - t))
			match j % 3:
				0: lit.ball(0.12, p + Vector3.DOWN * 0.14, LAMP, 7)
				1: kit.ball(0.17, p + Vector3.DOWN * 0.2, [VELVET, DEEP, BRASS][(i + j) % 3], 8)
				2: kit.tri(p - along * 0.2, p + along * 0.2, p + Vector3.DOWN * 0.62, [PALE, ICE][i % 2], along.cross(Vector3.UP))
	LevelKit.place(realm, _join(kit, null, lit), island.center)

## What stands in heaps to be smashed: presents, round hat boxes and big glass balls.
static func crate_mesh(look: int) -> Mesh:
	var kit := LevelKit.new()
	match look:
		0: _gift(kit, Vector3.ZERO, Vector3(0.86, 0.8, 0.86), Color("5fa8e8"), Color("fff0d8"))
		1:
			kit.lathe([[0.44, 0.0, VELVET], [0.44, 0.62, VELVET], [0.5, 0.62, BRASS], [0.5, 0.8, BRASS], [0.0, 0.84, SNOW]], 12)
			for i in 4:
				kit.box(Vector3(0.12, 0.62, 0.05), LevelPlan.toward(TAU * i / 4.0) * 0.43 + Vector3.UP * 0.31, MARBLE, 0.02)
			for side: float in [-1.0, 1.0]:
				kit.ball(0.16, Vector3(side * 0.15, 0.92, 0), MARBLE, 7, Vector3(1.2, 0.7, 0.7))
		_:
			kit.ball(0.46, Vector3(0, 0.46, 0), Color("8f7fe0"), 12)
			kit.lathe([[0.462, 0.4, MARBLE], [0.475, 0.47, MARBLE], [0.462, 0.54, MARBLE]], 12)
			kit.lathe([[0.13, 0.88, BRASS], [0.13, 1.02, BRASS], [0.0, 1.04, BRASS]], 8)
	return kit.mesh()

## The treasure island is where the presents were left.
func _gifts(island: Dictionary) -> void:
	var boxes := []
	var papers := [[VELVET, BRASS], [Color("5fa8e8"), MARBLE], [Color("4fb09c"), BRASS], [Color("8f7fe0"), Color("ffd6ea")]]
	for i in papers.size():
		boxes.append(_once(["gift", i], func():
			var kit := LevelKit.new()
			_gift(kit, Vector3.ZERO, Vector3(0.62, 0.5, 0.62), papers[i][0], papers[i][1])
			return kit.mesh()))
	var cane := _once("cane", func():
		var kit := LevelKit.new()
		var points := [Vector3(0, -0.05, 0), Vector3(0, 0.75, 0), Vector3(0.05, 0.95, 0), Vector3(0.2, 1.05, 0), Vector3(0.35, 0.95, 0), Vector3(0.38, 0.8, 0)]
		for k in points.size() - 1:
			var cuts := 5 if k == 0 else 1
			for c in cuts:
				var a: Vector3 = points[k].lerp(points[k + 1], float(c) / cuts)
				var b: Vector3 = points[k].lerp(points[k + 1], float(c + 1) / cuts)
				kit.at(a, Basis(Quaternion(Vector3.UP, (b - a).normalized()))).lathe([[0.075, 0.0, VELVET if (k + c) % 2 else SNOW], [0.075, a.distance_to(b) + 0.02, SNOW]], 7)
		return kit.at(Vector3.ZERO).mesh())
	for i in 34:
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.5, 0.92))
		if not LevelPlan.is_clear(island, p, 0.45, true):
			continue
		if i % 3 == 0:
			_batch(cane, Transform3D(Basis(Vector3.UP, GameCamera.YAW + rng.randf_range(-0.7, 0.7)) * Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)), p))
		else:
			_batch(boxes[i % 4], _stand(p, rng.randf() * TAU, rng.randf_range(0.7, 1.25)))
	_flush(island, true)

# --- Landmarks ------------------------------------------------------------------------------------------

## A root that looks at the camera; +Z is its front.
func _front(pos: Vector3, turn := 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + turn
	realm.add_child(root)
	return root

static func _drift(kit: LevelKit, radius: float, squash := Vector3.ONE) -> void:
	kit.lathe([[radius, 0.0, SHADE], [radius * 0.93, 0.14, SNOW], [radius * 0.7, 0.24, SNOW], [0.0, 0.26, SNOW]], 14, Vector3.ZERO, squash)

## The ice palace: a hall with a great door between towers. About 7 m high.
static func _palace(kit: LevelKit, ice: LevelKit, lit: LevelKit) -> void:
	_drift(kit, 2.9)
	ice.at(Vector3(0, 0.2, 0)).box(Vector3(3.0, 2.3, 2.0), Vector3(0, 1.15, 0), ICE, 0.1)
	for y: float in [0.78, 1.55]:
		ice.box(Vector3(3.06, 0.07, 2.06), Vector3(0, y, 0), PALE, 0.02)
	ice.at(Vector3.ZERO)
	kit.box(Vector3(3.3, 0.2, 2.3), Vector3(0, 2.55, 0), BRASS, 0.05).box(Vector3(3.2, 0.22, 2.2), Vector3(0, 2.72, 0), SNOW, 0.09)
	for i in 5:      # battlements with snow on them
		ice.box(Vector3(0.36, 0.4, 0.3), Vector3((i - 2) * 0.62, 2.98, 0.92), PALE, 0.05)
		kit.box(Vector3(0.38, 0.12, 0.32), Vector3((i - 2) * 0.62, 3.2, 0.92), SNOW, 0.05)
	_turret(kit, ice, lit, Vector3(0, 2.7, -0.3), 0.78, 2.0, NAVY)
	_turret(kit, ice, lit, Vector3(-1.75, 0.1, 0.55), 0.62, 3.1, VELVET)
	_turret(kit, ice, lit, Vector3(1.75, 0.1, 0.55), 0.62, 3.7, NAVY.lightened(0.12))
	# The door: a warm arch with a snowflake over it, and three steps.
	kit.box(Vector3(1.3, 1.7, 0.2), Vector3(0, 1.0, 1.02), BRASS, 0.06)
	lit.box(Vector3(0.98, 1.4, 0.12), Vector3(0, 0.92, 1.1), LAMP, 0.04)
	kit.box(Vector3(0.07, 1.4, 0.08), Vector3(0, 0.92, 1.17), DARK, 0.01).box(Vector3(0.98, 0.07, 0.08), Vector3(0, 1.1, 1.17), DARK, 0.01)
	_flake(kit, Vector3(0, 2.12, 1.14), 0.34, SNOW, 0.09)
	for i in 3:
		kit.box(Vector3(1.8 - i * 0.2, 0.12, 0.34), Vector3(0, 0.3 - i * 0.02 + i * 0.05, 1.95 - i * 0.3), MARBLE, 0.03)

func _mark_palace(pos: Vector3) -> void:
	var root := _front(pos, 0.12)
	var kit := LevelKit.new()
	var ice := LevelKit.new()
	var lit := LevelKit.new()
	_palace(kit, ice, lit)
	LevelKit.place(root, _join(kit, ice, lit))
	_halo(root, Vector3(0, 1.1, 1.6), 1.9, WARM, 0.34)
	_halo(root, Vector3(0, 0.3, 2.9), 2.8, WARM, 0.3, false)

## An organ that grew out of a glacier. Its pipes go up and down as somebody plays.
func _mark_organ(pos: Vector3) -> void:
	var root := _front(pos)
	var kit := LevelKit.new()
	var ice := LevelKit.new()
	var lit := LevelKit.new()
	_drift(kit, 2.8, Vector3(1, 1, 0.8))
	kit.box(Vector3(4.0, 1.5, 1.3), Vector3(0, 0.85, -0.2), NAVY, 0.1).box(Vector3(4.3, 0.18, 1.6), Vector3(0, 1.62, -0.2), BRASS, 0.05)
	for x: float in [-1.35, 1.35]:
		kit.box(Vector3(0.95, 0.9, 0.1), Vector3(x, 0.92, 0.47), NAVY.lightened(0.15), 0.04)
		_flake(kit, Vector3(x, 0.92, 0.56), 0.36, BRASS, 0.05)
	# Two keyboards, a music stand with a sheet, a stool.
	for row in 2:
		kit.box(Vector3(1.6, 0.12, 0.42), Vector3(0, 1.0 + row * 0.24, 0.72 - row * 0.22), MARBLE, 0.03)
		for i in 9:
			kit.box(Vector3(0.09, 0.05, 0.22), Vector3((i - 4) * 0.17, 1.08 + row * 0.24, 0.66 - row * 0.22), HauntedKit.INK, 0.01)
	kit.at(Vector3(0, 1.98, 0.28), Basis(Vector3.RIGHT, -0.25)).box(Vector3(1.0, 0.6, 0.05), Vector3.ZERO, MARBLE, 0.02)
	for i in 4:
		kit.box(Vector3(0.8, 0.02, 0.02), Vector3(0, 0.2 - i * 0.12, 0.035), NAVY, 0.0)
	kit.at(Vector3.ZERO).lathe([[0.36, 0.2, NAVY], [0.12, 0.3, BRASS], [0.12, 0.68, BRASS], [0.42, 0.72, VELVET], [0.4, 0.86, VELVET], [0.0, 0.88, SNOW]], 10, Vector3(0, 0, 1.75))
	for side: float in [-1.0, 1.0]:
		kit.lathe([[0.14, 1.7, BRASS], [0.05, 1.76, BRASS], [0.05, 2.0, BRASS], [0.13, 2.04, BRASS], [0.0, 2.05, BRASS]], 7, Vector3(side * 0.95, 0, 0.35))
		lit.lathe([[0.0, 2.06, WARM], [0.06, 2.14, LAMP], [0.0, 2.34, LAMP]], 6, Vector3(side * 0.95, 0, 0.35))
	for i in 5:
		_crystal(ice, Vector3((i - 2) * 1.05, 0.05, -1.0 - 0.15 * (i % 2)), 0.34, 2.4 + 0.7 * (i % 2), ICE, i * 1.3, 0.12)
	LevelKit.place(root, _join(kit, ice, lit))
	for i in 9:
		var k := absi(i - 4)
		var tall := 3.4 - 0.36 * k
		var pipe := LevelKit.new()
		pipe.lathe([[0.1, 0.0, BRASS], [0.2, 0.42, BRASS], [0.2, 0.5, PALE], [0.2, tall - 0.12, PALE], [0.23, tall - 0.1, BRASS], [0.23, tall, BRASS], [0.17, tall, NAVY], [0.0, tall - 0.1, NAVY]], 10)
		pipe.ball(0.13, Vector3(0, 0.66, 0.15), NAVY, 7, Vector3(0.9, 0.7, 0.5))
		var node := pipe.node(root, Vector3((i - 4) * 0.45, 1.62, -0.25 - 0.05 * (i % 2)), LevelKit.tinted(true, 0.0, 0.08, 0.8))
		var tw := node.create_tween().set_loops()
		tw.tween_interval(FrozenBeat.BEAT * ((i * 4) % 9))
		tw.tween_property(node, "scale:y", 1.12, 0.12).set_trans(Tween.TRANS_BACK)
		tw.tween_property(node, "scale:y", 1.0, 0.4)
		tw.tween_interval(FrozenBeat.BEAT * (9 - (i * 4) % 9) - 0.52)
	_halo(root, Vector3(0, 2.0, 0.8), 2.0, WARM, 0.25)
	_halo(root, Vector3(0, 0.3, 1.6), 2.6, WARM, 0.25, false)

## A snow globe inside the snow globe, as big as a house.
func _mark_globe(pos: Vector3) -> void:
	var root := _front(pos)
	var kit := LevelKit.new()
	_drift(kit, 2.7)
	kit.lathe([[1.75, 0.15, VELVET], [1.6, 0.9, VELVET], [1.72, 0.95, BRASS], [1.72, 1.12, BRASS], [1.5, 1.16, SNOW], [0.0, 1.3, SNOW]], 18)
	for i in 6:
		_flake(kit.at(Vector3.ZERO, Basis(Vector3.UP, TAU * i / 6.0 + 0.5)), Vector3(0, 0.55, 1.7), 0.24, MARBLE, 0.05)
	LevelKit.place(root, _join(kit.at(Vector3.ZERO)))
	# The village in it turns slowly.
	var town := LevelKit.new()
	var light := LevelKit.new()
	for info in [[0.3, 0.75, Color("e88a6a")], [2.3, 0.85, Color("6aa8d8")], [4.2, 0.8, Color("e8c06a")]]:
		var turn := Basis(Vector3.UP, info[0])
		var at: Vector3 = turn * Vector3(0, 0, info[1])
		town.at(at, turn).box(Vector3(0.6, 0.55, 0.5), Vector3(0, 0.27, 0), info[2], 0.03)
		town.lathe([[0.52, 0.5, SNOW], [0.0, 1.0, SNOW]], 4, Vector3.ZERO)
		town.box(Vector3(0.12, 0.3, 0.12), Vector3(0.2, 0.85, 0), BARK, 0.02)
		light.at(at, turn).box(Vector3(0.14, 0.24, 0.04), Vector3(-0.12, 0.25, 0.26), LAMP, 0.01).box(Vector3(0.14, 0.14, 0.04), Vector3(0.14, 0.32, 0.26), LAMP, 0.01)
	town.at(Vector3.ZERO)
	for row in [[0.2, 0.55, 0.7], [0.65, 0.42, 0.62], [1.05, 0.28, 0.6]]:
		_storey(town, row[0], row[1], row[2], PINE, row[0] * 5.0)
	_star(light.at(Vector3.ZERO), Vector3(0, 1.75, 0), 0.16, LAMP)
	var ride := LevelKit.place(root, _join(town, null, light), Vector3(0, 1.22, 0))
	realm.spin(ride, Vector3.UP, 0.35)
	var glass := MeshInstance3D.new()
	glass.mesh = _once("globe_glass", func(): return HauntedKit.new().ball(1.95, Color.WHITE).mesh())
	glass.material_override = Toy.shared_flat(Color("d8f4ff", 0.17))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.position = Vector3(0, 2.6, 0)
	root.add_child(glass)
	var shine := LevelKit.new()
	for i in 6:
		var ring := []
		for k: int in [i, i + 1]:
			var a := lerpf(0.5, 1.25, k / 6.0)
			for r: float in [1.72, 1.72 - 0.22 * sin(PI * k / 6.0) - 0.02]:
				ring.append(Vector3(-cos(a) * r, sin(a) * r, 0.7))
		shine.quad(ring[0], ring[2], ring[3], ring[1], Color.WHITE, Vector3.BACK)
	shine.node(root, Vector3(0, 2.6, 0.35), Toy.shared_flat(Color("ffffff", 0.6))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key := Toy.wind_up_key(BRASS)
	key.scale = Vector3.ONE * 2.2
	key.position = Vector3(1.85, 0.6, 0.0)
	key.rotation.y = PI / 2.0
	root.add_child(key)
	realm.spin(key, Vector3.BACK, 0.8)
	_halo(root, Vector3(0, 2.3, 0.8), 2.0, WARM, 0.22)

## A sleigh that got stuck, still full of presents.
func _mark_sleigh(pos: Vector3) -> void:
	var root := _front(pos, 0.5)
	root.rotation.z = 0.05
	var kit := LevelKit.new()
	var lit := LevelKit.new()
	_drift(kit, 2.7, Vector3(1.0, 1, 0.75))
	var side_line := [Vector2(-2.1, 1.0), Vector2(-1.9, 2.35), Vector2(-1.55, 2.5), Vector2(-1.25, 1.75), Vector2(-0.4, 1.5), Vector2(0.7, 1.45), Vector2(1.5, 1.7), Vector2(2.0, 2.2), Vector2(2.3, 2.1), Vector2(2.15, 1.3), Vector2(1.6, 0.75), Vector2(-1.7, 0.65)]
	var points := PackedVector2Array(side_line)
	var cut := Geometry2D.triangulate_polygon(points)
	for z: float in [-0.85, 0.85]:
		for i in range(0, cut.size(), 3):
			for face: float in [z - 0.07, z + 0.07]:
				kit.tri(Vector3(points[cut[i]].x, points[cut[i]].y, face), Vector3(points[cut[i + 1]].x, points[cut[i + 1]].y, face), Vector3(points[cut[i + 2]].x, points[cut[i + 2]].y, face), VELVET, Vector3(0, 0, face - z))
		for i in points.size():
			var a := points[i]
			var b := points[(i + 1) % points.size()]
			_tube(kit, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), 0.075, BRASS)
		# Runners that curl up in front.
		var run := [Vector2(-2.3, 0.32), Vector2(1.7, 0.32), Vector2(2.4, 0.5), Vector2(2.75, 0.95), Vector2(2.55, 1.35), Vector2(2.25, 1.2)]
		for i in run.size() - 1:
			_tube(kit, Vector3(run[i].x, run[i].y, z), Vector3(run[i + 1].x, run[i + 1].y, z), 0.09, BRASS)
		for x: float in [-1.4, 0.0, 1.3]:
			_tube(kit, Vector3(x, 0.32, z), Vector3(x, 0.8, z), 0.06, BRASS)
	kit.box(Vector3(3.5, 0.12, 1.6), Vector3(-0.1, 0.78, 0), NAVY, 0.03).box(Vector3(0.14, 1.5, 1.6), Vector3(-1.85, 1.6, 0), VELVET.darkened(0.12), 0.05)
	kit.box(Vector3(0.16, 0.16, 1.75), Vector3(-1.75, 2.5, 0), SNOW, 0.07)
	for info in [[Vector3(-1.1, 0.85, -0.3), 0.9, Color("5fa8e8"), MARBLE, 0.2], [Vector3(-0.9, 0.85, 0.42), 0.62, Color("4fb09c"), BRASS, -0.3], [Vector3(-0.05, 0.85, 0.05), 0.8, Color("8f7fe0"), Color("ffd6ea"), 0.5], [Vector3(-1.0, 1.7, -0.2), 0.62, Color("ffd07a"), VELVET, 0.8], [Vector3(0.8, 0.85, 0.2), 0.6, VELVET.lightened(0.2), BRASS, -0.5]]:
		_gift(kit, info[0], Vector3.ONE * info[1], info[2], info[3], info[4])
	kit.at(Vector3.ZERO)
	for z: float in [-0.85, 0.85]:
		kit.lathe([[0.1, 2.15, BRASS], [0.16, 2.2, BRASS]], 6, Vector3(2.15, 0, z))
		lit.ball(0.17, Vector3(2.15, 2.38, z), LAMP, 8)
		kit.lathe([[0.2, 2.5, NAVY], [0.0, 2.7, BRASS]], 6, Vector3(2.15, 0, z))
	LevelKit.place(root, _join(kit, null, lit))
	_halo(root, Vector3(2.15, 2.4, 0.9), 1.2, WARM, 0.4)
	_halo(root, Vector3(1.6, 0.3, 1.4), 2.2, WARM, 0.26, false)

static func _tube(kit: LevelKit, a: Vector3, b: Vector3, thick: float, color: Color) -> void:
	var before := kit._at
	kit._at = before * Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), a)
	kit.lathe([[thick, -thick * 0.4, color], [thick, a.distance_to(b) + thick * 0.4, color]], 6)
	kit._at = before

## The great fir: candles, balls, a garland of beads and a star that turns.
func _mark_fir(pos: Vector3) -> void:
	var root := _front(pos)
	var kit := LevelKit.new()
	var lit := LevelKit.new()
	_drift(kit, 2.6)
	kit.lathe([[0.95, 0.2, VELVET], [1.05, 0.85, VELVET], [1.12, 0.88, BRASS], [1.12, 1.0, BRASS], [0.0, 1.0, BARK]], 12).lathe([[0.34, 0.9, BARK], [0.28, 1.8, BARK]], 8)
	var rows := [[1.35, 2.15, 2.0], [2.55, 1.75, 1.8], [3.65, 1.3, 1.55], [4.6, 0.88, 1.4]]
	for r in rows.size():
		_storey(kit, rows[r][0], rows[r][1], rows[r][2], PINE.lightened(0.03 * r), r * 0.4, 10)
		for i in 10:
			var a := TAU * i / 10.0 + r * 0.4
			var tip: Vector3 = LevelPlan.toward(a) * rows[r][1] * 0.97 + Vector3.UP * (rows[r][0] - 0.2)
			if (i + r) % 2:
				kit.ball(0.17, tip + Vector3.DOWN * 0.12, [VELVET, BRASS, Color("5fa8e8"), Color("ffd6ea")][(i / 2 + r) % 4], 8)
			else:
				kit.lathe([[0.05, 0.0, SNOW], [0.05, 0.24, SNOW]], 5, tip + Vector3.UP * 0.05)
				lit.lathe([[0.0, 0.0, WARM], [0.07, 0.1, LAMP], [0.0, 0.28, LAMP]], 5, tip + Vector3.UP * 0.3)
	LevelKit.place(root, _join(kit, null, lit))
	var star := LevelKit.new()
	_star(star, Vector3.ZERO, 0.6, LAMP)
	realm.spin(star.node(root, Vector3(0, 6.25, 0), LevelKit.tinted(true, 0.0, 1.0)), Vector3.UP, 0.8)
	for info in [[Vector3(-1.75, 0.15, 1.2), 0.75, Color("5fa8e8"), MARBLE, 0.4], [Vector3(1.6, 0.15, 1.4), 0.6, Color("ffd07a"), VELVET, -0.3], [Vector3(0.75, 0.15, 1.95), 0.45, Color("8f7fe0"), Color("ffd6ea"), 0.9]]:
		var box := LevelKit.new()
		_gift(box, info[0], Vector3.ONE * info[1], info[2], info[3], info[4])
		box.node(root, Vector3.ZERO, LevelKit.tinted(true))
	_halo(root, Vector3(0, 6.2, 0.4), 1.5, LAMP, 0.45)
	_halo(root, Vector3(0, 2.8, 1.8), 3.0, WARM, 0.2)

## The works of a music box: a drum full of pins turns past a comb of steel teeth.
func _mark_works(pos: Vector3) -> void:
	var root := _front(pos)
	var kit := LevelKit.new()
	_drift(kit, 2.9, Vector3(1, 1, 0.8))
	kit.box(Vector3(4.6, 0.35, 2.6), Vector3(0, 0.36, 0), VELVET, 0.08).box(Vector3(4.75, 0.12, 2.75), Vector3(0, 0.55, 0), BRASS, 0.04)
	for x: float in [-1.9, 1.9]:
		kit.box(Vector3(0.28, 1.9, 0.7), Vector3(x, 1.5, -0.35), BRASS, 0.07).box(Vector3(0.36, 0.14, 0.8), Vector3(x, 2.5, -0.35), SNOW, 0.05)
	# The comb: long teeth for low notes, short ones for high notes.
	kit.box(Vector3(3.3, 0.24, 0.55), Vector3(0, 1.0, 1.1), BRASS.darkened(0.1), 0.05)
	for i in 15:
		var long := 0.95 - i * 0.03
		kit.box(Vector3(0.17, 0.07, long), Vector3((i - 7) * 0.215, 1.22, 1.15 - long / 2.0), PALE if i % 2 else ICE, 0.02)
	for x: float in [-1.2, 0.0, 1.2]:
		kit.ball(0.11, Vector3(x, 1.16, 1.2), DARK, 7, Vector3(1, 0.6, 1))
	LevelKit.place(root, _join(kit))
	var drum := LevelKit.new()
	drum.at(Vector3.ZERO, Basis(Vector3.BACK, PI / 2.0))
	drum.lathe([[0.0, -1.72, DARK], [0.86, -1.72, DARK], [0.95, -1.66, BRASS], [0.95, 1.66, BRASS], [0.86, 1.72, DARK], [0.0, 1.72, DARK]], 20)
	for i in 72:
		var a := TAU * ((i * 5) % 24) / 24.0
		drum.box(Vector3(0.09, 0.09, 0.09), LevelPlan.toward(a) * 0.98 + Vector3.UP * (((i * 7) % 15) - 7) * 0.215, SNOW, 0.02)
	realm.spin(drum.node(root, Vector3(0, 1.85, -0.35), LevelKit.tinted(true, 0.0, 0.06, 0.7)), Vector3.RIGHT, 0.7)
	for info in [[Vector3(2.25, 1.85, -0.35), 0.85, 14, -0.7], [Vector3(2.25, 0.95, 0.75), 0.5, 9, 1.1]]:
		var wheel := LevelKit.new()
		wheel.at(Vector3.ZERO, Basis(Vector3.BACK, PI / 2.0))
		_cog(wheel, info[1], 0.2, info[2], BRASS if info[1] > 0.6 else Color("ff9f8a"))
		realm.spin(wheel.node(root, info[0], LevelKit.tinted(true)), Vector3.RIGHT, -info[3])
	var key := Toy.wind_up_key(BRASS)
	key.scale = Vector3.ONE * 2.6
	key.position = Vector3(-2.2, 1.85, -0.35)
	key.rotation.y = -PI / 2.0
	root.add_child(key)
	realm.spin(key, Vector3.BACK, 0.7)
	_halo(root, Vector3(0, 0.35, 2.0), 2.8, WARM, 0.2, false)

# --- The island in the globe ---------------------------------------------------------------------------------

## The palace with a frozen pond in front, so the world is recognised even in a snow globe.
func _home(island: Dictionary) -> void:
	var root := _front(island.center)
	var kit := LevelKit.new()
	var ice := LevelKit.new()
	var lit := LevelKit.new()
	_palace(kit, ice, lit)
	var palace := LevelKit.place(root, _join(kit, ice, lit), Vector3(0, 0, -1.4))
	palace.scale = Vector3.ONE * 1.35
	LevelKit.place(root, pond_mesh(2.3), Vector3(2.9, 0.0, 4.7))
	# Two firs with stars, and the key that winds the whole box.
	for info in [[Vector3(-5.2, 0, 1.4), 4.4], [Vector3(5.8, 0, 0.6), 3.7], [Vector3(-3.6, 0, 4.4), 2.6]]:
		var fir := LevelKit.place(root, _tree_mesh(1, PINE), info[0])
		fir.scale = Vector3.ONE * info[1]
	var key := Toy.wind_up_key(BRASS)
	key.scale = Vector3.ONE * 4.2
	key.position = Vector3(-4.1, 2.0, -2.2)
	key.rotation.y = -PI / 2.0
	root.add_child(key)
	realm.spin(key, Vector3.BACK, 0.8)
	for i in 6:
		var spot := LevelPlan.toward(TAU * i / 6.0 + 0.4) * 8.0
		if LevelPlan.is_clear(island, spot, 0.3):
			island.lamps.append(spot)
			_batch(_lamp_mesh(), _stand(spot, 0.0, 1.25))
			_batch(_bulb_mesh(), _stand(spot, 0.0, 1.25))
	_flush(island, true)
	_halo(root, Vector3(0, 1.6, 1.2), 3.0, WARM, 0.32)
	_halo(root, Vector3(0, 0.3, 2.4), 3.6, WARM, 0.32, false)

## A frozen puddle with a rim of snow and scratches from somebody's skates. Used by the twist, too.
static func pond_mesh(radius: float) -> Mesh:
	return HauntedKit.once("frozen_pond %s" % radius, func():
		var snow := LevelKit.new()
		var ice := LevelKit.new()
		var sides := 26
		var rim := Color("d9e3f1") if LookParts.crafted else SNOW      # cotton, no glare
		var edge := func(k: int, r: float) -> Vector3:
			var a := TAU * k / sides
			return LevelPlan.toward(a) * r * (1.0 + 0.07 * sin(a * 3.0 + 1.0) + 0.04 * sin(a * 5.0))
		for k in sides:
			var a: Vector3 = edge.call(k, radius)
			var b: Vector3 = edge.call(k + 1, radius)
			var up := Vector3.UP * 0.03
			for ring in 4:
				var tone := DEEP.lerp(PALE, pow((ring + 0.5) / 4.0, 2.0))
				ice.quad(a * ring / 4.0 + up, b * ring / 4.0 + up, b * (ring + 1) / 4.0 + up, a * (ring + 1) / 4.0 + up, tone.lightened(0.05 * (k % 2)), Vector3.UP)
			var high := Vector3.UP * 0.055      # flat: the warnings on the floor lie at 0.07
			snow.quad(a + up, b + up, b * 1.06 + high, a * 1.06 + high, rim, Vector3.UP - a.normalized() * 0.3)
			snow.quad(a * 1.06 + high, b * 1.06 + high, b * 1.2, a * 1.2, rim.lerp(SHADE, 0.3), Vector3.UP + a.normalized())
		# The scratches.
		for loop in 3:
			var middle := LevelPlan.toward(loop * 2.2) * radius * 0.32
			for k in 9:
				var p := middle + LevelPlan.toward(k * 0.42 + loop) * radius * (0.34 + 0.06 * loop)
				var q := middle + LevelPlan.toward((k + 1) * 0.42 + loop) * radius * (0.34 + 0.06 * loop)
				var wide := (q - p).cross(Vector3.UP).normalized() * 0.022
				var lift := Vector3.UP * 0.038
				snow.quad(p - wide + lift, p + wide + lift, q + wide + lift, q - wide + lift, Color.WHITE, Vector3.UP)
		var out := snow.mesh()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ice.mesh().surface_get_arrays(0))
		out.surface_set_material(1, FrozenKit.scenery_ice())
		return out)

# --- Far away ---------------------------------------------------------------------------------------------------

func islet(pos: Vector3, colors: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
	realm.add_child(root)
	var size := rng.randf_range(2.0, 3.4)
	var rock: Array = realm.plan.world.ground.rock
	var kit := LevelKit.new()
	var ice := LevelKit.new()
	var lit := LevelKit.new()
	kit.lathe([[0.1, -size * 1.7, Color(rock[2])], [size * 0.45, -size * 1.1, Color(rock[1])], [size * 0.8, -size * 0.5, Color(colors.soil[0])],
		[size * 0.97, -0.3, Color(colors.lip)], [size, 0.0, Color(colors.grass)], [0.0, 0.05, Color(colors.grass)]], 11)
	if rng.randf() < 0.5:
		_turret(kit, ice, lit, Vector3(0, 0, -0.1) * size, size * 0.22, size * 0.8, [NAVY, VELVET][rng.randi() % 2])
		_halo(root, Vector3(0, size * 0.5, size * 0.35), size * 0.5, WARM, 0.35)
	else:
		for i in 4:
			_crystal(ice, LevelPlan.toward(i * 1.7) * size * 0.28 * minf(i, 1.0), size * (0.17 - 0.02 * i), size * (1.0 - 0.17 * i), [ICE, PALE][i % 2], i * 1.7, 0.18 * minf(i, 1.0))
	LevelKit.place(root, _join(kit, ice, lit))
	for i in rng.randi_range(2, 3):
		var a := PI * 0.75 + i * 0.8 + rng.randf() * 0.4      # behind, so the lights stay in view
		var node := LevelKit.place(root, _tree_mesh(rng.randi_range(0, 3), Color(colors.leaves[rng.randi() % colors.leaves.size()])), LevelPlan.toward(a) * size * 0.65)
		node.scale = Vector3.ONE * rng.randf_range(2.0, 3.2)
	for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	realm.bob(root, rng.randf_range(0.25, 0.6))
