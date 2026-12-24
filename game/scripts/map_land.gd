class_name MapLand
extends Node3D
## The landscape of the map: a sheet of packing paper on the workbench, a patch of felt for every world,
## and things from the drawer that look a little like the place. What lies where is in data/map.json.
## Each patch is one mesh, so the whole table costs about one draw per world.

const PAPER := Color("d9b483")

var roads: MapRoads

func _init(the_roads: MapRoads) -> void: roads = the_roads

## The parts that build() makes, one after the other, so a caller can spread them over frames.
func parts() -> Array[Callable]:
	var out: Array[Callable] = [_table]
	for id: String in roads.stops:
		out.append(_patch.bind(id))
	out.append(_between)
	return out

func _span() -> Rect2:
	var box := Rect2(Vector2.ZERO, Vector2.ZERO)
	for id in roads.stops:
		box = box.expand(Vector2(roads.stops[id].at.x, roads.stops[id].at.z))
	return box

func _table() -> void:
	var box := _span()
	var kit := LevelKit.new()
	var tones := [Color("a9683a"), Color("9f6034"), Color("b27041"), Color("a4643a")]
	for i in 24:
		kit.box(Vector3(box.size.x + 90.0, 0.6, 2.36), Vector3(box.get_center().x, -0.42 - 0.02 * (i % 3), -38.0 + i * 2.4), tones[i % 4], 0.04)
	var sheet := box.grow_individual(8.5, 10.5, 8.5, 7.5)
	var middle := Vector3(sheet.get_center().x, 0, sheet.get_center().y)
	kit.box(Vector3(sheet.size.x, 0.1, sheet.size.y), middle + Vector3.DOWN * 0.07, PAPER, 0.02)
	# Folded once and opened again: the creases stay.
	for i in range(1, 5):
		kit.box(Vector3(0.05, 0.02, sheet.size.y), Vector3(sheet.position.x + sheet.size.x * i / 5.0, -0.015, middle.z), PAPER.darkened(0.12), 0.0)
	kit.box(Vector3(sheet.size.x, 0.02, 0.05), Vector3(middle.x, -0.015, middle.z - 0.6), PAPER.darkened(0.12), 0.0)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:      # strips of sticky tape
		var at := sheet.position + sheet.size * corner
		kit.at(Vector3(at.x, 0, at.y), Basis(Vector3.UP, PI / 4.0 * (1.0 if corner.x == corner.y else -1.0)))
		kit.box(Vector3(0.9, 0.03, 2.6), Vector3.ZERO, Color("f6ecc9"), 0.0)
	kit.node(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _patch(id: String) -> void:
	var stop: Dictionary = roads.stops[id]
	var kit := LevelKit.new()
	var felt: Color = stop.felt
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	# Cut by hand: the edge wobbles a little, with stitches along it.
	var edge := []
	var steps := 44
	var a := rng.randf() * TAU
	for i in steps:
		var t := TAU * i / steps
		edge.append(Vector3(sin(t) * 5.6, 0, cos(t) * 4.7 - 0.7) * (1.0 + 0.045 * sin(t * 3.0 + a) + 0.03 * sin(t * 5.0 - a)))
	for i in steps:
		var one: Vector3 = edge[i]
		var two: Vector3 = edge[(i + 1) % steps]
		kit.tri(Vector3(0, 0.03, -0.7), one + Vector3.UP * 0.03, two + Vector3.UP * 0.03, felt, Vector3.UP)
		kit.quad(one + Vector3.UP * 0.03, two + Vector3.UP * 0.03, two * 1.012 - Vector3.UP * 0.03, one * 1.012 - Vector3.UP * 0.03, felt.darkened(0.25), one)
		var stitch := (one.lerp(two, 0.5) - Vector3(0, 0, -0.7)) * 0.94 + Vector3(0, 0.045, -0.7)
		kit.at(stitch, Basis(Vector3.UP, atan2(two.x - one.x, two.z - one.z)))
		kit.box(Vector3(0.07, 0.02, 0.36), Vector3.ZERO, felt.lightened(0.45), 0.0)
		kit.at(Vector3.ZERO)
	# The mat in front of the globe, where the party stands.
	kit.box(Vector3(4.7, 0.05, 2.0), Vector3(0, 0.05, 0.05), felt.darkened(0.32), 0.02)
	kit.box(Vector3(4.4, 0.05, 1.7), Vector3(0, 0.065, 0.05), Color("f3e2bd"), 0.02)
	for x: float in [-2.35, 2.35]:
		for i in 8:
			kit.box(Vector3(0.22, 0.03, 0.09), Vector3(x + 0.08 * signf(x), 0.04, -0.77 + i * 0.235), Color("f3e2bd"), 0.0)
	for prop in stop.props:
		_put(kit, prop, Vector3.ZERO, rng)
	kit.at(Vector3.ZERO)
	# Neighbours overlap, so every second or third felt lies a little higher.
	kit.node(self, stop.at + Vector3.UP * 0.022 * (roads.stops.keys().find(id) % 3))

func _between() -> void:
	var kit := LevelKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for prop in GameData.map().between:
		if prop[1] < _span().end.x + 8.0:
			_put(kit, prop, Vector3.ZERO, rng)
	kit.at(Vector3.ZERO)
	kit.node(self)

# --- Things from the drawer ------------------------------------------------------------------------

## prop: [kind, x, z, size, colour, turn]
func _put(kit: LevelKit, prop: Array, from: Vector3, rng: RandomNumberGenerator) -> void:
	var turn: float = prop[5] if prop.size() > 5 else rng.randf_range(-0.6, 0.6)
	kit.at(from + Vector3(prop[1], 0.03, prop[2]), Basis(Vector3.UP, turn).scaled(Vector3.ONE * float(prop[3])))
	var tint := Color(prop[4])
	if has_method("_" + prop[0]):
		call("_" + prop[0], kit, tint)

func _pom(kit: LevelKit, tint: Color) -> void:      # a pompom on the end of a pencil
	kit.post(0.13, 1.1, Vector3.ZERO, Color("c98243"), 6)
	kit.ball(0.78, Vector3(0, 1.55, 0), tint, 12)
	for i in 7:
		var a := i * 2.4
		kit.ball(0.34, Vector3(sin(a) * 0.55, 1.5 + 0.36 * sin(i * 1.7), cos(a) * 0.55), tint.lightened(0.05 + 0.03 * (i % 4)), 7)

func _mushroom(kit: LevelKit, tint: Color) -> void: kit.mushroom(0.95, 1.0, Vector3.ZERO, tint)

func _button(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.0, 0.0, tint], [0.6, 0.0, tint.darkened(0.15)], [0.6, 0.12, tint], [0.5, 0.17, tint.lightened(0.12)], [0.42, 0.12, tint.darkened(0.08)], [0.0, 0.12, tint]], 20)
	for i in 4:
		var a := PI / 4.0 + i * PI / 2.0
		kit.lathe([[0.075, 0.125, tint.darkened(0.6)], [0.0, 0.13, tint.darkened(0.6)]], 8, Vector3(sin(a) * 0.17, 0, cos(a) * 0.17))

func _pencil(kit: LevelKit, tint: Color) -> void:      # lying down, along X
	for i in 3:
		kit.box(Vector3(3.0, 0.16, 0.3), Vector3(0, 0.17, 0), tint if i == 0 else tint.lightened(0.08), 0.05)
	var wood := Color("ffe2b0")
	for step in 4:
		kit.box(Vector3(0.12, 0.27 - 0.06 * step, 0.27 - 0.06 * step), Vector3(1.55 + 0.11 * step, 0.17, 0), wood if step < 3 else UiKit.INK, 0.0)
	kit.box(Vector3(0.22, 0.32, 0.32), Vector3(-1.58, 0.17, 0), Color("c9d3e6"), 0.02)
	kit.box(Vector3(0.24, 0.29, 0.29), Vector3(-1.8, 0.17, 0), Color("ff9ecb"), 0.06)

func _ruler(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(6.0, 0.1, 0.8), Vector3(0, 0.06, 0), tint, 0.03)
	for i in 29:
		var long := 0.34 if i % 5 == 0 else 0.18
		kit.box(Vector3(0.035, 0.02, long), Vector3(-2.8 + i * 0.2, 0.115, -0.38 + long / 2.0), UiKit.INK, 0.0)

func _spool(kit: LevelKit, tint: Color) -> void:
	var wood := Color("e8b06c")
	kit.lathe([[0.0, 0.0, wood], [0.72, 0.0, wood], [0.72, 0.18, wood.lightened(0.1)], [0.55, 0.24, tint.darkened(0.2)], [0.6, 0.4, tint], [0.57, 0.6, tint.darkened(0.12)], [0.61, 0.8, tint],
		[0.57, 1.0, tint.darkened(0.12)], [0.6, 1.2, tint], [0.55, 1.34, wood], [0.72, 1.4, wood.lightened(0.1)], [0.72, 1.58, wood.lightened(0.14)], [0.18, 1.58, wood.darkened(0.45)], [0.0, 1.56, wood.darkened(0.45)]], 18)

func _candle(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.0, 0.0, Color("ffc53d")], [0.55, 0.0, Color("ffc53d")], [0.6, 0.12, Color("ffd97a")], [0.3, 0.12, Color("d99a1f")], [0.3, 0.2, tint.darkened(0.08)], [0.28, 1.15, tint], [0.2, 1.22, tint.darkened(0.1)], [0.0, 1.16, tint]], 14)
	kit.ball(0.12, Vector3(0.27, 0.85, 0.1), tint, 6, Vector3(0.7, 1.8, 0.7))
	kit.lathe([[0.0, 1.18, Color("ff8f2e")], [0.13, 1.34, Color("ffb13d")], [0.09, 1.52, Color("ffe07a")], [0.0, 1.74, Color("fff3c4")]], 8)

func _pumpkin(kit: LevelKit, tint: Color) -> void:      # a pincushion sewn like a pumpkin
	for i in 8:
		var a := TAU * i / 8.0
		kit.ball(0.42, Vector3(sin(a) * 0.32, 0.4, cos(a) * 0.32), tint if i % 2 else tint.darkened(0.1), 8, Vector3(1, 0.95, 1))
	kit.post(0.09, 0.32, Vector3(0, 0.74, 0), Color("5c8a3a"), 6)

func _battery(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.0, 0.0, Color("c9d3e6")], [0.46, 0.0, Color("c9d3e6")], [0.46, 0.12, Color("2a3150")], [0.48, 0.14, Color("2a3150")], [0.48, 1.0, tint], [0.48, 1.4, Color("c9d3e6")], [0.18, 1.44, Color("e8eefc")], [0.18, 1.58, Color("e8eefc")], [0.0, 1.58, Color("e8eefc")]], 16)

func _nut(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.3, 0.0, tint.darkened(0.3)], [0.66, 0.0, tint.darkened(0.1)], [0.7, 0.08, tint], [0.7, 0.36, tint.lightened(0.1)], [0.62, 0.44, tint], [0.3, 0.44, tint.darkened(0.35)], [0.3, 0.0, tint]], 6)

func _bolt(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.0, 0.0, tint], [0.5, 0.0, tint.darkened(0.1)], [0.5, 0.3, tint.lightened(0.1)], [0.22, 0.32, tint.darkened(0.05)], [0.25, 0.44, tint.darkened(0.2)], [0.2, 0.54, tint], [0.25, 0.64, tint.darkened(0.2)],
		[0.2, 0.74, tint], [0.25, 0.84, tint.darkened(0.2)], [0.2, 0.94, tint], [0.25, 1.04, tint.darkened(0.2)], [0.16, 1.16, tint], [0.0, 1.18, tint.lightened(0.1)]], 6)

func _cotton(kit: LevelKit, tint: Color) -> void:
	for spot in [[0.0, 0.42, 0.0, 0.68], [0.6, 0.28, 0.12, 0.46], [-0.6, 0.3, 0.1, 0.5], [0.2, 0.25, 0.5, 0.42], [-0.25, 0.3, -0.42, 0.46], [0.35, 0.62, -0.1, 0.38]]:
		kit.ball(spot[3], Vector3(spot[0], spot[1], spot[2]), tint.darkened(0.04 * spot[0]) if spot[0] > 0.0 else tint, 10, Vector3(1, 0.8, 1))

func _sugar(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3.ONE * 0.62, Vector3(0, 0.31, 0), tint, 0.05)
	kit.box(Vector3.ONE * 0.56, Vector3(0.52, 0.28, 0.42), tint.darkened(0.05), 0.05)

func _note(kit: LevelKit, tint: Color) -> void:
	for x: float in [-0.42, 0.42]:
		kit.ball(0.25, Vector3(x, 0.2, 0), tint, 9, Vector3(1.2, 0.8, 0.7))
		kit.box(Vector3(0.09, 1.2, 0.1), Vector3(x + 0.22, 0.78, 0), tint, 0.02)
	kit.box(Vector3(0.93, 0.2, 0.1), Vector3(0.22, 1.32, 0), tint, 0.02)

func _sand(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[1.25, 0.0, tint.darkened(0.1)], [1.0, 0.16, tint.darkened(0.05)], [0.6, 0.5, tint], [0.25, 0.78, tint.lightened(0.1)], [0.0, 0.84, tint.lightened(0.12)]], 16, Vector3.ZERO, Vector3(1.15, 1, 0.9))
	kit.lathe([[0.6, 0.0, tint.darkened(0.08)], [0.3, 0.26, tint], [0.0, 0.34, tint.lightened(0.1)]], 12, Vector3(1.1, 0, 0.55))

func _cushion(kit: LevelKit, tint: Color) -> void:      # a pincushion that looks like a cactus
	kit.lathe([[0.0, 0.0, Color("e2574c")], [0.36, 0.0, Color("e2574c")], [0.46, 0.4, Color("f0776c")], [0.4, 0.42, Color("8a4b2f")], [0.0, 0.42, Color("8a4b2f")]], 14)
	kit.ball(0.42, Vector3(0, 0.98, 0), tint, 12, Vector3(1, 1.45, 1))
	kit.ball(0.2, Vector3(0.48, 1.05, 0), tint.lightened(0.08), 8, Vector3(1, 1.5, 1))
	for i in 7:
		var a := i * 2.4
		var y := 0.72 + 0.13 * i
		var out := Vector3(sin(a), 0.25, cos(a))
		var from := Vector3(0, y, 0) + out * 0.42 * sqrt(maxf(1.0 - pow((y - 0.98) / 0.61, 2.0), 0.1))
		kit.ball(0.06, from + out * 0.12, [Color("ff6b52"), Color("ffc53d"), Color("6fc3ff")][i % 3], 6)

func _bucket(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.0, 0.0, tint], [0.38, 0.0, tint.darkened(0.1)], [0.52, 0.72, tint], [0.58, 0.74, tint.lightened(0.15)], [0.58, 0.84, tint.lightened(0.15)], [0.48, 0.84, tint.darkened(0.3)], [0.46, 0.68, Color("f6d694")], [0.0, 0.82, Color("f6d694")]], 16)

func _die(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3.ONE * 0.9, Vector3(0, 0.45, 0), tint, 0.12)
	var ink := UiKit.INK if tint.get_luminance() > 0.5 else Color("fff2d8")
	for spot: Vector2 in [Vector2(-0.22, -0.22), Vector2(0.22, 0.22), Vector2(0, 0), Vector2(-0.22, 0.22), Vector2(0.22, -0.22)]:
		kit.ball(0.085, Vector3(spot.x, 0.89, spot.y), ink, 7, Vector3(1, 0.3, 1))
	for spot: Vector2 in [Vector2(-0.2, 0.2), Vector2(0.2, -0.2)]:
		kit.ball(0.085, Vector3(spot.x, 0.45 + spot.y, 0.44), ink, 7, Vector3(1, 1, 0.3))

func _pawn(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.0, 0.0, tint], [0.44, 0.0, tint.darkened(0.12)], [0.46, 0.14, tint], [0.3, 0.26, tint.darkened(0.05)], [0.17, 0.8, tint], [0.3, 0.9, tint.lightened(0.1)], [0.14, 0.96, tint]], 14)
	kit.ball(0.28, Vector3(0, 1.18, 0), tint.lightened(0.06), 12)

func _card(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(1.05, 0.04, 1.5), Vector3(0, 0.03, 0), Color("fff2d8"), 0.0)
	kit.box(Vector3(0.85, 0.03, 1.3), Vector3(0, 0.05, 0), tint, 0.0)
	kit.lathe([[0.26, 0.068, Color("fff2d8")], [0.0, 0.07, Color("fff2d8")]], 4)

func _book(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(1.5, 0.08, 1.1), Vector3(0, 0.04, 0), tint, 0.02)
	kit.box(Vector3(1.4, 0.3, 1.02), Vector3(0.03, 0.22, 0), Color("fff2d8"), 0.02)
	kit.box(Vector3(1.5, 0.08, 1.1), Vector3(0, 0.4, 0), tint, 0.02)
	kit.box(Vector3(0.1, 0.42, 1.1), Vector3(-0.74, 0.22, 0), tint.darkened(0.12), 0.02)
	kit.box(Vector3(0.7, 0.02, 0.3), Vector3(0.05, 0.45, 0), Color("ffd97a"), 0.0)

func _ink(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.0, 0.0, tint], [0.5, 0.0, tint], [0.54, 0.4, tint.lightened(0.1)], [0.26, 0.56, tint.lightened(0.16)], [0.26, 0.72, Color("c9d3e6")], [0.2, 0.74, tint.darkened(0.4)], [0.0, 0.7, tint.darkened(0.4)]], 14)
	kit.box(Vector3(0.06, 1.3, 0.2), Vector3(0.12, 1.2, 0), Color("fff2d8"), 0.02)      # the feather

func _eraser(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(1.5, 0.42, 0.75), Vector3(0, 0.22, 0), tint, 0.1)
	kit.box(Vector3(0.75, 0.46, 0.79), Vector3(0.3, 0.23, 0), Color("6fa8e8"), 0.02)
