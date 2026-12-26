class_name MapLand
extends Node3D
## The landscape of the map: a craftsman's bench on which every world has a small country of its own, each on
## something else (felt, books, a windowsill, a tray of sand...). What lies where is in data/map.json.
## Each country is one mesh, so the whole table costs about one draw per world. The room around it: MapRoom.

const PLACE := 4.0             ## radius of the flat place around a globe
const EDGE := 12.6             ## the front edge of the bench (z)
const WALL := -13.9            ## and the wall behind it

var roads: MapRoads
var _things := MapThings.new()
var _glow := LevelKit.new()
var _night := LevelKit.new()
var night_paint: ShaderMaterial      ## of everything that shines in the dark, see MapLife

func _init(the_roads: MapRoads) -> void:
	roads = the_roads
	_things.glow = _glow
	_things.night = _night
	night_paint = LevelKit.tinted(false, 0.0, 0.2).duplicate()

## The parts that build() makes, one after the other, so a caller can spread them over frames.
func parts() -> Array[Callable]:
	var out: Array[Callable] = [_bench]
	for id: String in roads.stops:
		out.append(_country.bind(id))
	out.append(_between)
	out.append(func(): _glow.at(Vector3.ZERO).node(self, Vector3.ZERO, LevelKit.tinted(false, 0.0, 0.9)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	out.append(func(): _night.at(Vector3.ZERO).node(self, Vector3.ZERO, night_paint).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	return out

static func span(roads: MapRoads) -> Rect2:
	var box := Rect2(Vector2(roads.stops.forest.at.x, roads.stops.forest.at.z), Vector2.ZERO)
	for id in roads.stops:
		box = box.expand(Vector2(roads.stops[id].at.x, roads.stops[id].at.z))
	return box

## The usual paint, but drawn after everything with a lower number. What lies under other things comes last, so a phone
## doesn't colour the same pixel three times. Nothing looks different.
static var _under := {}
static func under(order: int) -> ShaderMaterial:
	if not _under.has(order):
		_under[order] = LevelKit.tinted().duplicate()
		_under[order].render_priority = order
	return _under[order]

## The same mesh with its triangles in the other order: a country is built from the ground up, and drawn from the top down.
static func front_first(from: ArrayMesh) -> ArrayMesh:
	var arrays := from.surface_get_arrays(0)
	var count: int = arrays[Mesh.ARRAY_VERTEX].size()
	var order := PackedInt32Array()
	order.resize(count)
	for i in range(0, count, 3):
		order[i] = count - 3 - i
		order[i + 1] = count - 2 - i
		order[i + 2] = count - 1 - i
	arrays[Mesh.ARRAY_INDEX] = order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, from.surface_get_material(0))
	return out

func _bench() -> void:
	var kit := LevelKit.new()
	var tones := [Color("84573c"), Color("7a5038"), Color("8e6043"), Color("805339")]
	for i in 11:
		var z := WALL + 1.2 + i * 2.4
		kit.box(Vector3(90, 0.6, 2.37), Vector3(4, -0.31 - 0.012 * (i % 3), z), tones[i % 4], 0.05)
		for k in 4:      # where one board ends and the next begins, and a nail beside it
			var x := -30.0 + k * 19.0 + (i % 3) * 6.3
			kit.box(Vector3(0.05, 0.02, 2.3), Vector3(x, -0.01, z), tones[i % 4].darkened(0.4), 0.0)
	# The front edge doubles as a ruler.
	kit.box(Vector3(90, 1.0, 0.5), Vector3(4, -0.45, EDGE + 0.2), Color("f0c465"))
	for i in 150:
		var tall := 0.5 if i % 5 == 0 else 0.26
		kit.box(Vector3(0.06, tall, 0.03), Vector3(-26 + i * 0.4, 0.05 - tall / 2.0, EDGE + 0.46), UiKit.INK, 0.0)
	kit.box(Vector3(90, 9.0, 0.4), Vector3(4, -5.4, EDGE), Color("7a4229"))
	# Traces of work: paint rings and a cutting mat under the middle of the journey.
	for ring in [[-3.4, 9.2, 0.9, "ffc53d"], [16.6, 9.4, 0.7, "22b5ad"], [-18.2, 2.0, 0.8, "ff7eb0"]]:
		kit.lathe([[ring[2], 0.012, Color(ring[3])], [ring[2] - 0.13, 0.014, Color(ring[3])]], 26, Vector3(ring[0], 0, ring[1]))
	kit.node(self, Vector3.ZERO, under(2)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# --- The countries -------------------------------------------------------------------------------------

func _country(id: String) -> void:
	var stop: Dictionary = roads.stops[id]
	var kit := LevelKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	call("_base_" + stop.base if has_method("_base_" + stop.base) else "_base_felt", kit, stop, rng)
	_ring(kit, stop.felt)
	for prop in stop.props:
		_glow_at(stop.at)
		_things.put(kit, prop, Vector3.ZERO, rng)
	for i in GameData.DIFFICULTIES.size():
		var at := MapLife.lantern(i)
		_things.put(kit, ["lantern", at.x, at.z, 0.9, "b07a34", 0.0], Vector3.ZERO, rng)
	kit.at(Vector3.ZERO)
	LevelKit.place(self, front_first(kit.mesh(under(1))), stop.at)

## The glowing parts of all countries are one mesh, so theirs has to be moved to the right place itself.
func _glow_at(at: Vector3) -> void: _things.offset = at

## The round road: the same ribbon as between the places, laid in a ring. In it the cushion the globe stands on.
func _ring(kit: LevelKit, felt: Color) -> void:
	var r := MapRoads.RING
	var w := MapWay.WIDE / 2.0
	kit.lathe([[r - w - 0.09, 0.03, MapWay.PINK.darkened(0.45)], [r + w + 0.09, 0.03, MapWay.PINK.darkened(0.45)]], 44)
	kit.lathe([[r + w, 0.03, MapWay.PINK.darkened(0.2)], [r + w, 0.09, MapWay.PINK], [r - w, 0.09, MapWay.PINK.darkened(0.2)], [r - w, 0.03, MapWay.PINK]], 44)
	kit.lathe([[r + 0.3, 0.092, MapWay.PINK.lightened(0.09)], [r - 0.3, 0.092, MapWay.PINK.lightened(0.09)]], 44)
	for side: float in [-w + 0.1, w - 0.1]:
		for i in 34:
			kit.at(Vector3(sin(TAU * i / 34.0), 0, cos(TAU * i / 34.0)) * (r + side) + Vector3.UP * 0.1, Basis(Vector3.UP, TAU * i / 34.0 + PI / 2.0))
			kit.box(Vector3(0.06, 0.02, 0.24), Vector3.ZERO, MapWay.THREAD, 0.0)
	kit.at(Vector3.ZERO)
	kit.lathe([[1.6, 0.0, felt.darkened(0.12)], [1.62, 0.16, felt.darkened(0.04)], [1.52, MapStop.FOOT, felt.lightened(0.12)], [0.0, MapStop.FOOT, felt]], 30)

## A patch cut by hand: the edge wobbles a little, with stitches along it.
func _patch(kit: LevelKit, felt: Color, wide: float, deep: float, y: float, rng: RandomNumberGenerator, middle := Vector3.ZERO, thick := 0.07) -> void:
	var edge := []
	var steps := 48
	var a := rng.randf() * TAU
	for i in steps:
		var t := TAU * i / steps
		edge.append(Vector3(sin(t) * wide, 0, cos(t) * deep) * (1.0 + 0.05 * sin(t * 3.0 + a) + 0.03 * sin(t * 5.0 - a)))
	for i in steps:
		var one: Vector3 = middle + edge[i] + Vector3.UP * y
		var two: Vector3 = middle + edge[(i + 1) % steps] + Vector3.UP * y
		kit.tri(middle + Vector3.UP * y, one, two, felt, Vector3.UP)
		kit.quad(one, two, two - Vector3.UP * thick + edge[(i + 1) % steps] * 0.012, one - Vector3.UP * thick + edge[i] * 0.012, felt.darkened(0.22), edge[i])
		if i % 2 == 0:
			kit.at(middle + Vector3.UP * (y + 0.012) + (one.lerp(two, 0.5) - middle - Vector3.UP * y) * 0.95, Basis(Vector3.UP, atan2(two.x - one.x, two.z - one.z)))
			kit.box(Vector3(0.07, 0.02, 0.4), Vector3.ZERO, felt.lightened(0.45), 0.0)
			kit.at(Vector3.ZERO)

## A meadow of felt on the boards, with a second, lighter piece on top.
func _base_felt(kit: LevelKit, stop: Dictionary, rng: RandomNumberGenerator) -> void:
	var low: float = -stop.at.y
	_patch(kit, stop.felt.darkened(0.12), 6.7, 6.0, low + 0.06, rng)
	_patch(kit, stop.felt, 4.8, 4.6, 0.0, rng, Vector3.ZERO, 0.1)
	for spot in [[-5.0, -3.4, 0.9], [5.0, 0.7, 0.6], [-5.3, 2.6, 0.7]]:      # stuffed hills
		kit.ball(spot[2], Vector3(spot[0], low, spot[1]), stop.felt.lightened(0.06), 12, Vector3(1.5, 0.62, 1.2))

## Old books under a dark cloth that hangs over the edge.
func _base_books(kit: LevelKit, stop: Dictionary, rng: RandomNumberGenerator) -> void:
	var tall: float = stop.at.y
	var each := (tall - 0.05) / 3.0
	for i in 3:
		var tint: Color = [Color("3f4f86"), Color("8a4b5e"), Color("4a7a68")][i]
		kit.at(Vector3(0.1 * i, -tall + each * i, 0), Basis(Vector3.UP, [0.1, -0.12, 0.05][i]))
		var wide := 10.0 - 0.5 * i
		kit.box(Vector3(wide, each * 0.2, 8.8 - 0.3 * i), Vector3(0, each * 0.1, 0), tint, 0.04)
		kit.box(Vector3(wide - 0.4, each * 0.62, 8.4 - 0.3 * i), Vector3(0.12, each * 0.5, 0), Color("f3e2bd"), 0.02)
		kit.box(Vector3(wide, each * 0.2, 8.8 - 0.3 * i), Vector3(0, each * 0.9, 0), tint, 0.04)
		kit.box(Vector3(0.3, each, 8.8 - 0.3 * i), Vector3(-wide / 2.0, each * 0.5, 0), tint.darkened(0.1), 0.06)
		kit.at(Vector3.ZERO)
	_cloth(kit, stop.felt, 4.25, 0.95, 11.0)
	_patch(kit, stop.felt.lightened(0.05), 3.9, 3.9, 0.012, rng, Vector3.ZERO, 0.01)

## A round tablecloth whose rim falls in folds.
func _cloth(kit: LevelKit, tint: Color, r: float, drop: float, folds: float) -> void:
	var sides := 66
	var spot := func(side: int, row: int) -> Vector3:
		var a := TAU * side / sides
		var out: float = r + [0.0, 0.14, 0.2][row] + 0.13 * row * sin(a * folds)
		return Vector3(sin(a) * out, [0.0, -0.16, -drop - 0.08 * sin(a * folds)][row], cos(a) * out)
	for side in sides:
		var out := Vector3(sin(TAU * side / sides), 0.3, cos(TAU * side / sides))
		kit.tri(Vector3.ZERO, spot.call(side, 0), spot.call(side + 1, 0), tint, Vector3.UP)
		kit.quad(spot.call(side, 0), spot.call(side + 1, 0), spot.call(side + 1, 1), spot.call(side, 1), tint, out)
		kit.quad(spot.call(side, 1), spot.call(side + 1, 1), spot.call(side + 1, 2), spot.call(side, 2), Color("ffc53d") if side % 6 == 0 else tint.darkened(0.1), out)

## A circuit board on four rubber feet.
func _base_plate(kit: LevelKit, stop: Dictionary, _rng: RandomNumberGenerator) -> void:
	var tint: Color = stop.felt
	var low: float = -stop.at.y
	kit.box(Vector3(9.8, 0.2, 8.8), Vector3(0, -0.1, 0), tint, 0.08)
	kit.box(Vector3(9.4, 0.02, 8.4), Vector3(0, 0.005, 0), tint.lightened(0.06), 0.0)
	for x: float in [-4.5, 4.5]:
		for z: float in [-4.0, 4.0]:
			kit.post(0.3, 0.3, Vector3(x, low, z), Color("2a3150"), 10)
			kit.lathe([[0.2, 0.02, Color("e8eefc")], [0.0, 0.05, Color("c9d3e6")]], 8, Vector3(x, 0, z))
	_glow_at(stop.at)
	var lit := _glow.at(stop.at)
	for trace in [[-4.6, 2.9, -3.0, 2.9], [-3.0, 2.9, -2.5, 4.0], [4.6, -2.9, 3.0, -2.9], [3.0, -2.9, 2.5, -4.0], [4.6, 3.7, 3.2, 3.7], [-4.6, -0.2, -3.95, -0.2], [3.95, 0.6, 4.6, 0.6]]:
		var a := Vector3(trace[0], 0.03, trace[1])
		var b := Vector3(trace[2], 0.03, trace[3])
		lit.at(stop.at + (a + b) / 2.0, Basis(Vector3.UP, atan2(b.x - a.x, b.z - a.z)))
		lit.box(Vector3(0.09, 0.03, a.distance_to(b)), Vector3.ZERO, Color("7dfff0") if trace[0] < 0.0 else Color("ff5fa8"), 0.0)
	lit.at(Vector3.ZERO)
	# Two cables run off over the bench.
	var tone := [Color("ff5fa8"), Color("ffc53d")]
	for k in 2:
		var last := Vector3.INF
		for i in 13:
			var t := i / 12.0
			var at := Vector3(-4.8 - t * 1.6, maxf(-0.12 - t * 0.8, low + 0.08), 1.0 + k * 0.5 + sin(t * 5.0 + k) * 0.9 + t * 1.6)
			if last != Vector3.INF:
				_things._stick(kit, last, at, 0.08, tone[k])
			last = at

## The deep white windowsill, under snow of cotton that hangs over its edge.
func _base_sill(kit: LevelKit, stop: Dictionary, rng: RandomNumberGenerator) -> void:
	var tall: float = stop.at.y
	var wood := Color("b7a688")
	kit.box(Vector3(13.0, 0.4, 9.2), Vector3(-1.4, -0.26, 0.1), wood, 0.08)
	kit.box(Vector3(12.4, tall - 0.4, 8.6), Vector3(-1.4, -0.4 - (tall - 0.4) / 2.0, -0.1), wood.darkened(0.12), 0.04)
	for x: float in [-5.2, -1.4, 2.4]:
		kit.box(Vector3(3.3, tall - 1.3, 0.08), Vector3(x, -0.4 - (tall - 0.4) / 2.0, 4.24), wood.darkened(0.02), 0.05)
	_patch(kit, stop.felt, 4.9, 4.25, 0.02, rng, Vector3(0, 0, 0.2), 0.1)
	for i in 15:      # icicles
		var x := -6.6 + i * 0.75
		var long := 0.5 + 0.4 * absf(sin(i * 2.3))
		kit.lathe([[0.0, -long, Color("c5dfee")], [0.12, 0.0, Color("a5cde2")], [0.0, 0.02, Color("a5cde2")]], 6, Vector3(x, -0.42, 4.66))
	for lump in [[-4.0, 4.0, 0.5], [3.6, 4.1, 0.42], [-5.6, 2.6, 0.7], [-6.4, 0.4, 0.6]]:
		kit.ball(lump[2], Vector3(lump[0], -0.02, lump[1]), Color("bcd3e2"), 11, Vector3(1.7, 0.42, 1.0))

## A wooden tray full of sand; some of it was spilled.
func _base_tray(kit: LevelKit, stop: Dictionary, rng: RandomNumberGenerator) -> void:
	var low: float = -stop.at.y
	var wood := Color("c07a3d")
	kit.box(Vector3(10.0, 0.18, 9.0), Vector3(0, low + 0.09, 0), wood, 0.03)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(10.2, -low + 0.1, 0.24), Vector3(0, low / 2.0 + 0.05, side * 4.5), wood.lightened(0.1), 0.05)
		kit.box(Vector3(0.24, -low + 0.1, 9.2), Vector3(side * 5.05, low / 2.0 + 0.05, 0), wood.lightened(0.04), 0.05)
	kit.box(Vector3(9.9, 0.1, 8.8), Vector3(0, -0.05, 0), stop.felt, 0.0)
	for i in 9:      # ripples
		var a := i * 0.7
		kit.ball(0.5, Vector3(sin(a * 2.3) * 4.2, -0.05, -3.6 + i * 0.86), stop.felt.lightened(0.12), 8, Vector3(1.4, 0.22, 0.34))
	_patch(kit, stop.felt.darkened(0.04), 1.7, 0.9, low + 0.05, rng, Vector3(5.9, 0, 2.6), 0.04)

## Two game boxes, the upper one with its board out.
func _base_boxes(kit: LevelKit, stop: Dictionary, _rng: RandomNumberGenerator) -> void:
	var tall: float = stop.at.y
	for i in 2:
		var tint: Color = [Color("c8503f"), Color("3f5f94")][i]
		var each := (tall - 0.12) / 2.0
		kit.at(Vector3(0, -tall + each * i, 0), Basis(Vector3.UP, [0.09, -0.05][i]))
		kit.box(Vector3(9.8 - 0.3 * i, each, 9.2 - 0.3 * i), Vector3(0, each / 2.0, 0), tint, 0.05)
		kit.box(Vector3(9.9 - 0.3 * i, 0.12, 9.3 - 0.3 * i), Vector3(0, each * 0.52, 0), Color("fff2d8"), 0.02)
		for k in 5:      # a row of diamonds along the lid
			kit.box(Vector3(0.3, 0.3, 0.03), Vector3(-3.0 + k * 1.5, each * 0.78, 4.62 - 0.15 * i), Color("ffd34d"), 0.0)
	kit.at(Vector3.ZERO)
	kit.box(Vector3(9.0, 0.12, 8.7), Vector3(0, -0.06, 0), Color("7a4632"), 0.04)
	for x in 8:
		for z in 8:
			kit.box(Vector3(1.04, 0.02, 1.0), Vector3((x - 3.5) * 1.06, 0.005, (z - 3.5) * 1.02), stop.felt if (x + z) % 2 else Color("cfe6c0"), 0.0)

## A chest of small drawers, one of them open and full of ribbons.
func _base_drawers(kit: LevelKit, stop: Dictionary, _rng: RandomNumberGenerator) -> void:
	var tall: float = stop.at.y
	var wood := Color("96522f")
	kit.box(Vector3(9.8, 0.25, 9.3), Vector3(0, -0.125, 0), wood.lightened(0.12), 0.06)
	kit.box(Vector3(9.3, tall - 0.25, 8.8), Vector3(0, -0.25 - (tall - 0.25) / 2.0, 0), wood, 0.05)
	for row in 2:
		for i in 3:
			var out := 1.7 if row == 0 and i == 2 else 0.0
			var at := Vector3(-2.9 + i * 2.9, -0.95 - row * 1.4, 4.42 + out)
			var tint: Color = [Color("e2a457"), Color("d88f4a")][(row + i) % 2]
			kit.box(Vector3(2.65, 1.2, 0.14), at, tint, 0.05)
			kit.ball(0.17, at + Vector3(0, 0, 0.16), Color("ffc53d"), 9)
			kit.box(Vector3(0.9, 0.3, 0.03), at + Vector3(0, 0.34, 0.08), Color("fff2d8"), 0.0)
			if out > 0.0:
				kit.box(Vector3(2.5, 0.9, out), at + Vector3(0, -0.12, -out / 2.0), wood.lightened(0.1), 0.02)
				for k in 4:
					kit.ball(0.42, at + Vector3(-0.9 + k * 0.6, 0.42, -0.55 - 0.3 * (k % 2)), [Color("ff7eb0"), Color("22b5ad"), Color("ffc53d"), Color("8a6fd0")][k], 9, Vector3(1, 0.8, 1))
	# The reading rug.
	kit.lathe([[4.35, 0.0, Color("e8c68c")], [4.35, 0.02, Color("e8c68c")], [4.15, 0.022, Color("e8c68c")], [4.13, 0.024, stop.felt], [0.0, 0.024, stop.felt]], 44)

## Small things that lie about. Seen from afar on a phone they are only unrest, so there they lie down.
const LITTER := ["button", "note", "sketch", "shavings", "nut", "bolt", "eraser", "thimble", "pencil", "glue", "scissors", "screwdriver", "pliers", "hammer"]
var _litter: MeshInstance3D

func live(delta: float, wide: float) -> void:
	var there := 0.0 if wide > 0.78 and LobbyKit.touch() else 1.0
	_litter.scale.y = move_toward(_litter.scale.y, maxf(there, 0.01), delta * 5.0)
	_litter.visible = _litter.scale.y > 0.02

func _between() -> void:
	var kit := LevelKit.new()
	var small := LevelKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_glow_at(Vector3.ZERO)
	for prop in GameData.map().between:
		_things.put(small if prop[0] in LITTER else kit, prop, Vector3.ZERO, rng)
	for post in MapLife.posts(roads):
		_things.put(kit, ["post", post.x, post.z, 1.0, "4a3140", 0.0, post.y], Vector3.ZERO, rng)
		if post.y > 0.3:      # where the road hangs in the air its lamp stands on a long leg
			kit.at(Vector3.ZERO)
			_things._stick(kit, post * Vector3(1, 0, 1), post, 0.09, Color("4a3140"))
	kit.at(Vector3.ZERO)
	kit.node(self)
	_litter = small.at(Vector3.ZERO).node(self)
	_litter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
