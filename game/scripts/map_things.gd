class_name MapThings
extends RefCounted
## Everything that can lie on the workbench of the map, from a pompom to a mug, put together from the kit.
## A thing is a line in data/map.json: [kind, x, z, size, colour, turn, height]. Each kind is a function here.

var night: LevelKit     ## and what shines mostly in the dark in here
var offset := Vector3.ZERO      ## where the mesh being made will stand
var glow: LevelKit      ## what shines by itself goes in here, if there is one

func _lit(kit: LevelKit) -> LevelKit:
	if glow == null:
		return kit
	glow._at = kit._at.translated(offset)
	return glow

func _dark(kit: LevelKit) -> LevelKit:
	if night == null:
		return kit
	night._at = kit._at.translated(offset)
	return night

static func knows(kind: String) -> bool: return kind != "" and MapThings.new().has_method("_" + kind)

# --- Things from the drawer ------------------------------------------------------------------------

func put(kit: LevelKit, prop: Array, from: Vector3, rng: RandomNumberGenerator) -> void:
	var turn: float = prop[5] if prop.size() > 5 else rng.randf_range(-0.6, 0.6)
	kit.at(from + Vector3(prop[1], 0.03 + (float(prop[6]) if prop.size() > 6 else 0.0), prop[2]), Basis(Vector3.UP, turn).scaled(Vector3.ONE * float(prop[3])))
	var tint := Color(prop[4])
	if _sculpted(kit, prop[0], tint): return
	if has_method("_" + prop[0]):
		call("_" + prop[0], kit, tint)

## What a kind is in the worlds, where it has been sculpted: pieces to choose from, and how high the thing on the bench is.
const SAME := {"fir": [["scene_forest_tree_b", "scene_frozen_tree_b"], 2.35], "pom": [["scene_forest_tree_a"], 2.5],
	"stone": [["scene_forest_rock_c", "scene_forest_rock_d"], 0.6], "tuft": [["scene_forest_tuft"], 0.5], "flower": [["scene_forest_flower_a", "scene_forest_flower_b"], 0.55],
	"tomb": [["scene_haunted_grave_a", "scene_haunted_grave_c"], 1.1]}

## Puts the sculpted thing into the same mesh as the rest of the country, so it costs no draw of its own.
func _sculpted(kit: LevelKit, kind: String, tint: Color) -> bool:
	if not LookParts.crafted or not SAME.has(kind): return false
	var names: Array = SAME[kind][0].filter(CraftThings.has)
	if names.is_empty(): return false
	var name_: String = names[absi(roundi((kit._at.origin.x + kit._at.origin.z) * 7.0)) % names.size()]
	var piece: Dictionary = CraftThings.all().piece(name_)
	var box := CraftThings.mesh([name_]).get_aabb()
	var size: float = SAME[kind][1] / box.size.y
	for i: int in piece.i:
		if piece.k[i * 4 + 3] > 127: continue      # a second side, see CraftBacks; this paint shows both by itself
		var c: Color = piece.c[i]
		var leaf := c.a * 255.0 > 0.5
		if leaf: c *= tint
		c *= lerpf(0.55, 1.05, clampf(piece.s[i].x, 0.0, 1.0))
		c.a = 1.0
		kit._verts.append(kit._at * (piece.v[i] * size))
		kit._normals.append((kit._at.basis * piece.n[i]).normalized())
		kit._colors.append(c)
	return true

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
	_lit(kit).lathe([[0.0, 1.18, Color("ff8f2e")], [0.13, 1.34, Color("ffb13d")], [0.09, 1.52, Color("ffe07a")], [0.0, 1.74, Color("fff3c4")]], 8)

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

# --- Added for the big scene -----------------------------------------------------------------------

## A felt fir: three cones of cloth on a cotton reel's core.
func _fir(kit: LevelKit, tint: Color) -> void:
	kit.post(0.15, 0.5, Vector3.ZERO, Color("a8653a"), 7)
	for i in 3:
		var y := 0.34 + i * 0.56
		var r := 0.86 - i * 0.2
		kit.lathe([[0.0, y + 0.1, tint.darkened(0.3)], [r, y, tint.darkened(0.12)], [r * 0.97, y + 0.1, tint.lightened(0.05 * i)], [r * 0.3, y + 0.72, tint.lightened(0.05 * i + 0.05)], [0.0, y + 0.86, tint.lightened(0.12)]], 11)

func _stone(kit: LevelKit, tint: Color) -> void:
	kit.ball(0.5, Vector3(0, 0.2, 0), tint, 8, Vector3(1.2, 0.7, 1.0))
	kit.ball(0.3, Vector3(0.5, 0.12, 0.25), tint.darkened(0.08), 7, Vector3(1.1, 0.7, 1.0))

func _tuft(kit: LevelKit, tint: Color) -> void:
	for i in 5:
		var a := i * 2.4
		kit.lathe([[0.09, 0.0, tint.darkened(0.15)], [0.06, 0.24, tint], [0.0, 0.46, tint.lightened(0.15)]], 5, Vector3(sin(a) * 0.17, 0, cos(a) * 0.14))

func _flower(kit: LevelKit, tint: Color) -> void:
	kit.post(0.035, 0.5, Vector3.ZERO, Color("4f9a45"), 5)
	for i in 5:
		var a := TAU * i / 5.0
		kit.ball(0.14, Vector3(sin(a) * 0.17, 0.52, cos(a) * 0.17), tint, 6, Vector3(1, 0.5, 1))
	kit.ball(0.1, Vector3(0, 0.56, 0), Color("ffd34d"), 6)

## Little headstone cut from an old eraser.
func _tomb(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(0.7, 0.8, 0.22), Vector3(0, 0.38, 0), tint, 0.05)
	kit.ball(0.35, Vector3(0, 0.78, 0), tint.lightened(0.05), 10, Vector3(1, 0.9, 0.34))
	kit.box(Vector3(0.36, 0.06, 0.03), Vector3(0, 0.62, 0.12), tint.darkened(0.3), 0.0)
	kit.box(Vector3(0.26, 0.06, 0.03), Vector3(0, 0.48, 0.12), tint.darkened(0.3), 0.0)

## A bare tree bent from wire.
func _twig(kit: LevelKit, tint: Color) -> void:
	_stick(kit, Vector3.ZERO, Vector3(0.1, 1.2, 0), 0.1, tint)
	for way in [[Vector3(0.1, 1.1, 0), Vector3(-0.55, 1.9, 0.1)], [Vector3(0.1, 1.15, 0), Vector3(0.65, 1.8, -0.1)], [Vector3(0.38, 1.48, -0.05), Vector3(0.45, 2.1, 0.1)], [Vector3(-0.25, 1.52, 0.05), Vector3(-0.85, 1.6, 0.2)]]:
		_stick(kit, way[0], way[1], 0.06, tint)

func _stick(kit: LevelKit, a: Vector3, b: Vector3, r: float, tint: Color) -> void:
	var up := (b - a).normalized()
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var fore := side.cross(up)
	for i in 5:
		var d0 := side * cos(TAU * i / 5.0) + fore * sin(TAU * i / 5.0)
		var d1 := side * cos(TAU * (i + 1) / 5.0) + fore * sin(TAU * (i + 1) / 5.0)
		kit.quad(a + d0 * r, a + d1 * r, b + d1 * r * 0.7, b + d0 * r * 0.7, tint, d0 + d1)

## An arch of bent neon wire between two plugs.
func _wire(kit: LevelKit, tint: Color) -> void:
	var last := Vector3.INF
	for i in 9:
		var t := i / 8.0
		var at := Vector3(lerpf(-1.1, 1.1, t), 0.12 + sin(t * PI) * 1.35, 0.1 * sin(t * TAU))
		if last != Vector3.INF:
			_stick(_lit(kit), last, at, 0.075, tint)
		last = at
	for x: float in [-1.1, 1.1]:
		kit.post(0.2, 0.24, Vector3(x, 0, 0), Color("2a3150"), 8)

## A circuit block with lit windows.
func _tower(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(0.8, 2.0, 0.8), Vector3(0, 1.0, 0), Color("35406e"), 0.05)
	for y in 4:
		for x: float in [-0.2, 0.2]:
			_lit(kit).box(Vector3(0.22, 0.2, 0.03), Vector3(x, 0.4 + y * 0.44, 0.41), tint if (y + int(x > 0.0)) % 3 else tint.lightened(0.5), 0.0)
	kit.post(0.05, 0.7, Vector3(0, 2.0, 0), Color("c9d3e6"), 5)
	_lit(kit).ball(0.13, Vector3(0, 2.75, 0), tint, 7)

func _crystal(kit: LevelKit, tint: Color) -> void:
	for c in [[0.0, 0.0, 1.5, 0.28], [0.36, 0.12, 0.95, 0.2], [-0.34, 0.1, 1.1, 0.22], [0.05, 0.36, 0.6, 0.18]]:
		kit.lathe([[c[3] * 0.8, 0.0, tint.darkened(0.15)], [c[3], c[2] * 0.65, tint], [0.0, c[2], tint.lightened(0.3)]], 6, Vector3(c[0], 0, c[1]))

func _shell(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.4, 0.0, tint], [0.5, 0.16, tint.lightened(0.15)], [0.36, 0.34, tint], [0.4, 0.42, tint.lightened(0.15)], [0.24, 0.56, tint], [0.26, 0.62, tint.lightened(0.15)], [0.0, 0.86, tint]], 10)

## A stack of books, thick as steps.
func _stack(kit: LevelKit, tint: Color) -> void:
	for i in 3:
		var shade: Color = [tint, tint.lightened(0.18), tint.darkened(0.16)][i]
		kit.box(Vector3(1.5 - 0.1 * i, 0.4, 1.05), Vector3(0.06 * (i % 2), 0.2 + 0.42 * i, 0.03 * i), shade, 0.04)
		kit.box(Vector3(1.38 - 0.1 * i, 0.3, 0.06), Vector3(0.06 * (i % 2) + 0.03, 0.2 + 0.42 * i, 0.03 * i + 0.52), Color("fff2d8"), 0.0)

## Standing books that lean on each other.
func _row(kit: LevelKit, tint: Color) -> void:
	var x := -0.9
	for i in 5:
		var tall := 1.5 + 0.34 * sin(i * 2.7)
		var wide := 0.3 + 0.06 * (i % 3)
		var shade: Color = [tint, Color("e8b04a"), Color("2f8088"), Color("b04f78"), tint.lightened(0.2)][i]
		kit.box(Vector3(wide, tall, 1.0), Vector3(x + wide / 2.0, tall / 2.0, 0), shade, 0.04)
		kit.box(Vector3(wide * 0.7, 0.1, 0.02), Vector3(x + wide / 2.0, tall * 0.78, 0.51), Color("ffe9b8"), 0.0)
		x += wide + 0.03

func _domino(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(0.8, 1.6, 0.24), Vector3(0, 0.8, 0), tint, 0.06)
	kit.box(Vector3(0.7, 0.04, 0.02), Vector3(0, 0.8, 0.125), UiKit.INK, 0.0)
	for spot: Vector2 in [Vector2(-0.18, 1.0), Vector2(0.18, 1.38), Vector2(0, 0.4)]:
		kit.ball(0.085, Vector3(spot.x, spot.y, 0.12), UiKit.INK, 7, Vector3(1, 1, 0.3))

func _knight(kit: LevelKit, tint: Color) -> void:      # a chess horse, simplified by a jigsaw
	kit.lathe([[0.0, 0.0, tint], [0.5, 0.0, tint.darkened(0.12)], [0.52, 0.16, tint], [0.34, 0.3, tint.darkened(0.05)], [0.3, 0.44, tint]], 14)
	kit.box(Vector3(0.3, 0.8, 0.5), Vector3(0, 0.8, -0.03), tint, 0.08)
	kit.box(Vector3(0.3, 0.42, 0.86), Vector3(0, 1.34, 0.16), tint.lightened(0.06), 0.1)
	kit.box(Vector3(0.12, 0.9, 0.16), Vector3(0, 1.05, -0.3), tint.darkened(0.2), 0.03)
	for x: float in [-0.1, 0.1]:
		kit.box(Vector3(0.09, 0.26, 0.12), Vector3(x, 1.62, -0.12), tint, 0.02)
	for x: float in [-0.155, 0.155]:
		kit.ball(0.05, Vector3(x, 1.42, 0.2), UiKit.INK, 6)

## Big and warm, with a handle a train fits through. The handle reaches to +X.
func _mug(kit: LevelKit, tint: Color) -> void:
	var cocoa := Color("7a4a30")
	kit.lathe([[0.0, 0.0, tint.darkened(0.2)], [1.75, 0.0, tint.darkened(0.12)], [1.95, 0.25, tint], [2.0, 1.5, tint], [2.0, 2.1, Color("fff2d8")], [2.0, 2.7, tint], [2.0, 4.6, tint.lightened(0.12)], [1.92, 4.72, tint.lightened(0.12)], [1.8, 4.6, tint.darkened(0.1)], [1.8, 4.2, cocoa], [0.0, 4.2, cocoa]], 26)
	for i in 3:
		kit.box(Vector3(0.62, 0.42, 0.62), Vector3(sin(i * 2.2) * 0.85, 4.32, cos(i * 2.2) * 0.8), Color("fff4e6"), 0.12)
	var last := []
	for i in 15:      # the handle
		var a := lerpf(-PI / 2.0, PI / 2.0, i / 14.0)
		var middle := Vector3(1.75 + cos(a) * 3.1, 2.75 + sin(a) * 1.85, 0)
		var out := Vector3(cos(a) * 1.85, sin(a) * 3.1, 0).normalized()
		var ring := []
		for k in 8:
			var b := TAU * k / 8.0
			ring.append(middle + out * cos(b) * 0.27 + Vector3.BACK * sin(b) * 0.36)
		if last:
			for k in 8:
				var mid: Vector3 = (ring[k] + ring[(k + 1) % 8]) / 2.0
				kit.quad(last[k], last[(k + 1) % 8], ring[(k + 1) % 8], ring[k], tint.lightened(0.05), mid - middle)
		last = ring

func _tin(kit: LevelKit, tint: Color) -> void:      # pencils in a tin
	kit.lathe([[0.0, 0.0, tint], [0.95, 0.0, tint.darkened(0.1)], [0.95, 0.4, tint], [0.95, 0.6, Color("fff2d8")], [0.95, 1.7, tint], [0.86, 1.72, tint.lightened(0.2)], [0.84, 1.3, tint.darkened(0.5)], [0.0, 1.3, tint.darkened(0.5)]], 18)
	for i in 6:
		var a := i * 1.1
		var foot := Vector3(sin(a) * 0.35, 1.2, cos(a) * 0.35)
		var top := foot + Vector3(sin(a) * 0.42, 1.5 + 0.3 * sin(i * 2.0), cos(a) * 0.3)
		var c: Color = [Color("ff6b52"), Color("ffc53d"), Color("22b5ad"), Color("6fc3ff"), Color("b98cf0"), Color("ff9ecb")][i]
		_stick(kit, foot, top, 0.14, c)
		_stick(kit, top, top + (top - foot).normalized() * 0.22, 0.1, Color("ffe2b0"))

func _scissors(kit: LevelKit, tint: Color) -> void:
	for side: float in [-1.0, 1.0]:
		_stick(kit, Vector3(0, 0.1, 0), Vector3(2.6, 0.1, side * 0.3), 0.12, Color("dfe6f2"))
		_stick(kit, Vector3(0, 0.12, 0), Vector3(-0.9, 0.12, side * 0.4), 0.13, tint)
		var last := Vector3.INF
		for i in 13:
			var a := TAU * i / 12.0
			var at := Vector3(-1.55 + cos(a) * 0.7, 0.14, side * 0.62 + sin(a) * 0.46)
			if last != Vector3.INF:
				_stick(kit, last, at, 0.14, tint)
			last = at
	kit.ball(0.16, Vector3(0, 0.22, 0), Color("ffc53d"), 8, Vector3(1, 0.6, 1))

func _yarn(kit: LevelKit, tint: Color) -> void:
	kit.ball(0.95, Vector3(0, 0.9, 0), tint, 14)
	for i in 5:
		var r := cos(0.36 * (i - 2))
		kit.lathe([[0.93 * r, 0.0, tint.lightened(0.16)], [0.99 * r, 0.05, tint.lightened(0.2)], [0.93 * r, 0.1, tint.lightened(0.16)]], 14, Vector3(0, 0.85 + 0.95 * sin(0.36 * (i - 2)), 0))

func _paint(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.0, 0.0, Color("e8eefc")], [0.62, 0.0, Color("e8eefc")], [0.62, 0.95, Color("fff2d8")], [0.68, 0.97, Color("c9d3e6")], [0.68, 1.08, Color("c9d3e6")], [0.58, 1.08, tint], [0.0, 1.05, tint]], 16)
	kit.ball(0.16, Vector3(0.6, 0.86, 0.12), tint, 6, Vector3(0.6, 1.9, 0.9))

# --- Small stories ------------------------------------------------------------------------------------

const TIN := Color("c9d3e6")
const PAPER := Color("e9d8b4")
const WOOD := Color("d9a566")

## A toy that is still being made: the body on its back, arms, a spring and a key beside it.
func _unfinished(kit: LevelKit, tint: Color) -> void:
	kit.ball(0.62, Vector3(0, 0.5, 0), WOOD, 12, Vector3(1.0, 0.75, 1.25))
	kit.ball(0.5, Vector3(0, 0.55, -1.15), WOOD.lightened(0.1), 12)
	for x: float in [-0.17, 0.17]:
		kit.ball(0.07, Vector3(x, 0.98, -1.05), UiKit.INK, 6)
	kit.lathe([[0.3, 1.0, tint], [0.24, 1.06, tint.lightened(0.2)], [0.0, 1.06, tint.darkened(0.5)]], 12, Vector3(0, -0.12, 0.1))      # an open chest
	_stick(kit, Vector3(-0.95, 0.16, -0.5), Vector3(-1.45, 0.16, 0.45), 0.16, WOOD)
	kit.ball(0.2, Vector3(-1.5, 0.18, 0.6), Color("fff2d8"), 8)
	_stick(kit, Vector3(1.0, 0.16, 0.5), Vector3(1.7, 0.16, 1.1), 0.18, WOOD)
	kit.ball(0.26, Vector3(1.8, 0.2, 1.3), Color("7a4229"), 8, Vector3(1, 0.7, 1.3))
	for i in 9:      # a spring, stretched
		var a := i * PI / 2.0
		_stick(kit, Vector3(0.9 + i * 0.13, 0.25 + 0.2 * sin(a), -0.9 + 0.2 * cos(a)), Vector3(0.9 + (i + 1) * 0.13, 0.25 + 0.2 * sin(a + PI / 2.0), -0.9 + 0.2 * cos(a + PI / 2.0)), 0.04, TIN)
	for part in [[1.35, -0.1, 0.36], [1.75, 0.25, 0.25]]:
		kit.lathe([[0.1, 0.0, Color("ffc53d")], [part[2], 0.0, Color("e2a02e")], [part[2], 0.12, Color("ffc53d")], [0.1, 0.12, Color("ffd97a")]], 9, Vector3(part[0], 0, part[1]))

## A plan on a curled sheet: a toy, a wheel and a few notes. Lies flat; `_pinned` hangs on a wall.
func _sketch(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(2.5, 0.03, 1.8), Vector3(0, 0.02, 0), PAPER, 0.0)
	for x: float in [-1.27, 1.27]:
		kit.ball(0.1, Vector3(x, 0.09, 0), PAPER.lightened(0.15), 6, Vector3(1, 1, 9.0))
	_drawing(kit, tint, Vector3(0, 0.045, 0), Vector3.RIGHT, Vector3.BACK, Vector3.UP)

func _drawing(kit: LevelKit, tint: Color, at: Vector3, right: Vector3, down: Vector3, out: Vector3) -> void:
	var line := func(a: Vector2, b: Vector2, wide := 0.035) -> void:
		var side := (b - a).orthogonal().normalized() * wide / 2.0
		var p := []
		for q: Vector2 in [a - side, a + side, b + side, b - side]:
			p.append(at + right * q.x + down * q.y)
		kit.quad(p[0], p[1], p[2], p[3], tint, out)
	var loop := func(middle: Vector2, r: float, many := 10) -> void:
		for i in many:
			line.call(middle + Vector2.from_angle(TAU * i / many) * r, middle + Vector2.from_angle(TAU * (i + 1) / many) * r)
	loop.call(Vector2(-0.6, -0.45), 0.22)
	line.call(Vector2(-0.6, -0.23), Vector2(-0.6, 0.3))
	line.call(Vector2(-0.95, -0.1), Vector2(-0.25, -0.1))
	line.call(Vector2(-0.6, 0.3), Vector2(-0.82, 0.7))
	line.call(Vector2(-0.6, 0.3), Vector2(-0.38, 0.7))
	loop.call(Vector2(0.45, 0.1), 0.36, 12)
	for i in 3:
		line.call(Vector2(0.45, 0.1) - Vector2.from_angle(i * PI / 3.0) * 0.36, Vector2(0.45, 0.1) + Vector2.from_angle(i * PI / 3.0) * 0.36)
	for i in 3:
		line.call(Vector2(0.1, -0.7 + i * 0.14), Vector2(0.95 - 0.2 * i, -0.7 + i * 0.14), 0.05)

func _pinned(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(2.3, 1.75, 0.03), Vector3.ZERO, PAPER.lightened(0.06), 0.0)
	_drawing(kit, tint, Vector3(0, 0, 0.022), Vector3.RIGHT, Vector3.DOWN, Vector3.BACK)
	for x: float in [-0.9, 0.9]:
		kit.ball(0.09, Vector3(x, 0.75, 0.07), [Color("e2574c"), Color("3f8fe0")][int(x > 0.0)], 7)

func _screwdriver(kit: LevelKit, tint: Color) -> void:
	_stick(kit, Vector3(-1.5, 0.2, 0), Vector3(-0.3, 0.2, 0), 0.24, tint)
	_stick(kit, Vector3(-0.3, 0.2, 0), Vector3(1.4, 0.16, 0), 0.08, TIN)
	kit.box(Vector3(0.3, 0.05, 0.2), Vector3(1.45, 0.16, 0), TIN, 0.0)

func _hammer(kit: LevelKit, tint: Color) -> void:
	_stick(kit, Vector3(-1.7, 0.2, 0), Vector3(1.0, 0.22, 0), 0.16, tint)
	kit.box(Vector3(0.44, 0.44, 1.1), Vector3(1.1, 0.24, 0.1), Color("8a93ad"), 0.08)
	kit.box(Vector3(0.52, 0.5, 0.26), Vector3(1.1, 0.24, 0.72), TIN, 0.06)

func _pliers(kit: LevelKit, tint: Color) -> void:
	for side: float in [-1.0, 1.0]:
		_stick(kit, Vector3(0, 0.14, 0), Vector3(-1.5, 0.14, side * 0.5), 0.14, tint)
		_stick(kit, Vector3(0, 0.14, 0), Vector3(0.8, 0.14, side * 0.14), 0.13, TIN)
	kit.ball(0.18, Vector3(0, 0.2, 0), Color("8a93ad"), 8, Vector3(1, 0.7, 1))

func _glue(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.0, 0.0, Color("fff2d8")], [0.5, 0.0, Color("fff2d8")], [0.52, 0.3, tint], [0.52, 0.9, Color("fff2d8")], [0.42, 1.2, Color("fff2d8")], [0.18, 1.35, Color("e2574c")], [0.06, 1.8, Color("e2574c")], [0.0, 1.8, Color("e2574c")]], 14)
	kit.ball(0.3, Vector3(0.75, 0.02, 0.3), Color("fff8ea"), 9, Vector3(1.3, 0.2, 0.9))

func _thimble(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.46, 0.0, tint.lightened(0.2)], [0.46, 0.1, tint.lightened(0.2)], [0.4, 0.12, tint], [0.34, 0.62, tint.darkened(0.08)], [0.2, 0.8, tint.lightened(0.1)], [0.0, 0.84, tint.lightened(0.1)]], 14)

func _shavings(kit: LevelKit, tint: Color) -> void:
	for i in 7:
		var a := i * 2.4
		var r := 0.25 + 0.16 * i
		kit.lathe([[0.12, 0.02, tint], [0.16, 0.14, tint.lightened(0.15)], [0.1, 0.2, tint]], 7, Vector3(sin(a) * r, 0, cos(a) * r))

## A jar of buttons that fell over.
func _jar(kit: LevelKit, tint: Color) -> void:
	var keep := kit._at
	kit._at = keep * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.9, 0.72, 0))
	kit.lathe([[0.0, 0.0, tint], [0.7, 0.0, tint], [0.72, 0.3, tint.lightened(0.2)], [0.72, 1.5, tint.lightened(0.3)], [0.55, 1.75, tint.lightened(0.2)], [0.55, 1.95, Color("fff2d8")], [0.44, 1.95, tint.darkened(0.45)], [0.0, 1.6, tint.darkened(0.45)]], 16)
	kit._at = keep
	var paints := [Color("ff6b52"), Color("ffc53d"), Color("6fc3ff"), Color("b98cf0"), Color("8fc653"), Color("ff9ecb")]
	for i in 15:
		var a := -PI / 2.0 + sin(i * 1.9) * 0.75
		var r := 1.3 + 0.17 * i
		var at := Vector3(sin(a) * r, 0.0, cos(a) * r)
		var c: Color = paints[i % 6]
		kit.lathe([[0.26, 0.0, c.darkened(0.15)], [0.26, 0.09, c], [0.18, 0.07, c.lightened(0.15)], [0.0, 0.07, c.darkened(0.3)]], 9, at)
	kit.lathe([[0.0, 0.0, Color("e2574c")], [0.62, 0.0, Color("e2574c")], [0.62, 0.2, Color("ff8f7a")], [0.0, 0.2, Color("ff8f7a")]], 14, Vector3(-1.6, 0, 1.5))

## A birdhouse without its roof, which lies beside it.
func _birdhouse(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(1.5, 1.5, 1.3), Vector3(0, 0.75, 0), tint, 0.05)
	kit.ball(0.32, Vector3(0, 0.95, 0.63), UiKit.INK, 12, Vector3(1, 1, 0.12))
	_stick(kit, Vector3(0, 0.45, 0.6), Vector3(0, 0.45, 1.0), 0.06, WOOD)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(1.15, 0.12, 1.6), Vector3(1.9 + side * 0.62, 0.08, 0.4), Color("e2574c"), 0.03)
	for i in 4:
		_stick(kit, Vector3(-1.2 + 0.2 * i, 0.05, 1.0 + 0.1 * i), Vector3(-1.0 + 0.2 * i, 0.05, 1.4), 0.04, TIN)

# --- Neighbours: who and what has wandered out of the globes ----------------------------------------

func _stump(kit: LevelKit, tint: Color) -> void:      # a house in a tree stump
	kit.lathe([[1.05, 0.0, tint.darkened(0.2)], [0.8, 0.25, tint], [0.72, 1.1, tint], [0.76, 1.2, tint.lightened(0.1)], [0.6, 1.22, Color("f0d6a0")], [0.0, 1.22, Color("f0d6a0")]], 11)
	kit.box(Vector3(0.4, 0.6, 0.08), Vector3(0, 0.36, 0.76), Color("e2574c"), 0.03)
	kit.ball(0.05, Vector3(0.12, 0.36, 0.84), Color("ffc53d"), 5)
	for x: float in [-0.48, 0.48]:
		_lit(kit).ball(0.13, Vector3(x, 0.72, 0.56), Color("ffd97a"), 8, Vector3(1, 1, 0.5))
	kit.mushroom(0.6, 0.7, Vector3(0.3, 1.2, -0.1), Color("ff8f7a"))

func _foxfire(kit: LevelKit, tint: Color) -> void:      # small caps that glow at night
	for spot in [[0.0, 0.0, 0.5], [0.34, 0.16, 0.36], [-0.28, 0.22, 0.3], [0.1, 0.42, 0.26]]:
		var h: float = spot[2]
		kit.post(0.05, h, Vector3(spot[0], 0, spot[1]), Color("d9e6c0"), 5)
		_dark(kit).lathe([[0.02, h * 0.8, tint.darkened(0.2)], [h * 0.46, h * 0.86, tint], [h * 0.3, h * 1.15, tint.lightened(0.2)], [0.0, h * 1.25, tint.lightened(0.3)]], 8, Vector3(spot[0], 0, spot[1]))

func _fence(kit: LevelKit, tint: Color) -> void:
	for i in 5:
		var x := -1.2 + i * 0.6
		kit.box(Vector3(0.12, 0.8 + 0.1 * (i % 2), 0.08), Vector3(x, 0.42, 0), tint, 0.02)
		kit.lathe([[0.1, 0.0, tint], [0.0, 0.18, tint.lightened(0.15)]], 4, Vector3(x, 0.84 + 0.1 * (i % 2), 0))
	for y: float in [0.3, 0.62]:
		kit.box(Vector3(2.6, 0.07, 0.05), Vector3(0, y, 0), tint.lightened(0.08), 0.0)

func _cauldron(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.2, 0.0, Color("2e2140")], [0.55, 0.2, Color("3a2b4c")], [0.6, 0.5, Color("3a2b4c")], [0.45, 0.76, Color("2e2140")], [0.54, 0.84, Color("4a3b6b")], [0.42, 0.84, Color("2e2140")]], 13)
	_dark(kit).lathe([[0.42, 0.78, tint], [0.0, 0.82, tint.lightened(0.2)]], 13)
	for spot in [[0.1, 0.86, 0.1, 0.1], [-0.16, 0.84, 0.05, 0.07], [0.0, 1.02, -0.1, 0.05]]:
		_dark(kit).ball(spot[3], Vector3(spot[0], spot[1], spot[2]), tint.lightened(0.25), 6)

func _chip(kit: LevelKit, tint: Color) -> void:
	kit.box(Vector3(1.5, 0.3, 1.0), Vector3(0, 0.2, 0), Color("26304f"), 0.04)
	for i in 5:
		for z: float in [-0.6, 0.6]:
			kit.box(Vector3(0.14, 0.08, 0.3), Vector3(-0.56 + i * 0.28, 0.06, z), TIN, 0.0)
	_lit(kit).box(Vector3(0.5, 0.03, 0.12), Vector3(-0.3, 0.36, 0), tint, 0.0)
	_lit(kit).ball(0.07, Vector3(0.48, 0.36, 0.22), tint.lightened(0.3), 6)

## Snow on an old mirror: a pond to skate on.
func _pond(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[1.5, 0.0, Color("cfe2ee")], [1.5, 0.08, Color("cfe2ee")], [1.28, 0.07, tint], [0.0, 0.07, tint.lightened(0.12)]], 24, Vector3.ZERO, Vector3(1.0, 1, 0.72))
	for i in 3:
		_stick(kit, Vector3(-0.7 + i * 0.5, 0.075, -0.3 + 0.1 * i), Vector3(-0.1 + i * 0.5, 0.075, 0.3 - 0.2 * i), 0.012, Color("e9f6ff"))

func _snowman(kit: LevelKit, tint: Color) -> void:
	kit.ball(0.5, Vector3(0, 0.42, 0), Color("dfeaf2"), 11)
	kit.ball(0.36, Vector3(0, 1.0, 0), Color("dfeaf2"), 10)
	kit.lathe([[0.4, 0.68, tint], [0.44, 0.76, tint], [0.38, 0.84, tint]], 10)
	kit.box(Vector3(0.14, 0.4, 0.08), Vector3(0.2, 0.56, 0.42), tint, 0.02)
	_stick(kit, Vector3(0, 1.0, 0.32), Vector3(0, 0.98, 0.62), 0.06, Color("ff8f2e"))
	for x: float in [-0.12, 0.12]:
		kit.ball(0.045, Vector3(x, 1.1, 0.33), UiKit.INK, 5)
	kit.lathe([[0.3, 1.28, Color("35406e")], [0.3, 1.32, Color("35406e")], [0.2, 1.34, Color("35406e")], [0.18, 1.62, Color("35406e")], [0.0, 1.62, Color("35406e")]], 10)

func _castle(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[1.3, 0.0, tint.darkened(0.1)], [1.0, 0.18, tint]], 14)
	kit.box(Vector3(1.3, 0.75, 0.9), Vector3(0, 0.45, 0), tint, 0.05)
	for x: float in [-0.68, 0.68]:
		kit.lathe([[0.4, 0.0, tint.darkened(0.06)], [0.34, 1.1, tint], [0.42, 1.14, tint.lightened(0.1)], [0.42, 1.34, tint.lightened(0.1)], [0.0, 1.3, tint]], 10, Vector3(x, 0.05, 0))
	kit.lathe([[0.36, 0.7, tint], [0.3, 1.6, tint], [0.38, 1.64, tint.lightened(0.1)], [0.38, 1.84, tint.lightened(0.1)], [0.0, 1.8, tint]], 10, Vector3(0, 0, -0.15))
	kit.ball(0.22, Vector3(0, 0.36, 0.46), tint.darkened(0.45), 9, Vector3(1, 1.4, 0.2))
	_stick(kit, Vector3(0, 1.8, -0.15), Vector3(0, 2.6, -0.15), 0.035, Color("fff2d8"))

func _palm(kit: LevelKit, tint: Color) -> void:
	for i in 4:
		_stick(kit, Vector3(0.05 * i * i, 0.4 * i, 0), Vector3(0.05 * (i + 1) * (i + 1), 0.4 * (i + 1), 0), 0.14 - 0.015 * i, WOOD.darkened(0.06 * (i % 2)))
	var top := Vector3(0.8, 1.62, 0)
	for i in 7:
		var a := TAU * i / 7.0
		var out := Vector3(sin(a), 0, cos(a))
		var side := out.cross(Vector3.UP) * 0.17
		var middle := top + out * 0.55 + Vector3.UP * 0.18
		kit.tri(top, middle + side, middle - side, tint, Vector3.UP)
		kit.tri(middle + side, middle - side, top + out * 1.1 - Vector3.UP * 0.25, tint.darkened(0.1), Vector3.UP)

func _cards(kit: LevelKit, tint: Color) -> void:      # a house of cards
	for row in 2:
		for i in 2 - row:
			var x := (i - (1 - row) / 2.0) * 0.95
			for side: float in [-1.0, 1.0]:
				var a := Vector3(x + side * 0.42, row * 1.12, 0)
				var b := Vector3(x + side * 0.04, 1.05 + row * 1.12, 0)
				var c: Color = [tint, Color("3f5f94")][(row + i) % 2]
				kit.quad(a - Vector3(0, 0, 0.42), a + Vector3(0, 0, 0.42), b + Vector3(0, 0, 0.42), b - Vector3(0, 0, 0.42), c if side > 0.0 else Color("fff2d8"), Vector3(side, 0.3, 0))
	kit.box(Vector3(1.1, 0.03, 0.84), Vector3(0, 1.08, 0), Color("fff2d8"), 0.0)

func _coins(kit: LevelKit, tint: Color) -> void:
	for spot in [[0.0, 0.0, 5], [0.7, 0.2, 3], [0.25, 0.65, 2]]:
		for i in int(spot[2]):
			kit.lathe([[0.3, i * 0.13, tint.darkened(0.15)], [0.3, i * 0.13 + 0.1, tint], [0.24, i * 0.13 + 0.11, tint.lightened(0.15)], [0.0, i * 0.13 + 0.11, tint]], 11, Vector3(spot[0] + 0.03 * sin(i * 3.0), 0, spot[1]))

func _readlamp(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.0, 0.0, Color("c78a3a")], [0.4, 0.0, Color("e2a457")], [0.36, 0.1, Color("e2a457")], [0.07, 0.16, Color("ffc53d")], [0.06, 1.3, Color("ffc53d")]], 12)
	kit.lathe([[0.62, 1.15, tint], [0.3, 1.7, tint.lightened(0.12)], [0.0, 1.72, tint.lightened(0.12)]], 14)
	_dark(kit).ball(0.24, Vector3(0, 1.2, 0), Color("ffe9b0"), 8, Vector3(1, 0.7, 1))

func _steps(kit: LevelKit, tint: Color) -> void:      # books like stairs
	for i in 4:
		var c: Color = [tint, Color("e8b04a"), Color("4a7a68"), Color("b04f78")][i]
		kit.box(Vector3(1.5, 0.26, 0.5), Vector3(0, 0.13 + 0.26 * i, 0.75 - 0.42 * i), c, 0.03)
		kit.box(Vector3(1.38, 0.17, 0.46), Vector3(0.09, 0.13 + 0.26 * i, 0.78 - 0.42 * i), Color("fff2d8"), 0.0)

## A lamp post for the roads. Its light: MapLife.
func _post(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.2, 0.0, tint], [0.14, 0.12, tint.lightened(0.1)], [0.05, 0.18, tint], [0.05, 1.05, tint], [0.15, 1.08, tint.lightened(0.15)], [0.15, 1.13, tint]], 8)
	kit.lathe([[0.2, 1.44, tint], [0.06, 1.6, tint.lightened(0.15)], [0.0, 1.66, tint]], 8)

## One of five little lanterns beside the round road.
func _lantern(kit: LevelKit, tint: Color) -> void:
	kit.lathe([[0.2, 0.0, tint], [0.2, 0.1, tint.lightened(0.12)], [0.06, 0.14, tint], [0.06, 0.4, tint], [0.19, 0.44, tint.lightened(0.12)], [0.19, 0.5, tint]], 8)
	kit.lathe([[0.22, 0.86, tint], [0.07, 1.0, tint.lightened(0.15)], [0.0, 1.05, tint]], 8)
