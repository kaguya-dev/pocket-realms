class_name MapWay
extends Node3D
## One road of the map: a ribbon, alone or carried by a ruler, a dressmaker's tape or a trestle of matches. It lies there as many equal
## pieces, so rolling it out only means showing more of them, with the roll running ahead. Where it hangs in
## the air something from the bench holds it up.

const STUB := 0.9              ## metres of a rolled-up road that can be seen
const HIGH := 0.11             ## above the ground of the places it joins
const WIDE := 1.6
const PINK := Color("a34c5c")
const THREAD := Color("f7dcd2")

var road: Dictionary
var _pieces := MultiMeshInstance3D.new()
var _roll: MeshInstance3D
var _legs: MeshInstance3D
var _part := 1.0

func _init(the_road: Dictionary) -> void:
	road = the_road
	var points: PackedVector3Array = road.points
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _piece(road.kind)
	many.instance_count = points.size() - 1
	for i in points.size() - 1:
		var to := points[i + 1] - points[i]
		var turn := Basis.looking_at(-to.normalized(), Vector3.UP).scaled_local(Vector3(1, 1, to.length() / MapRoads.STEP * 1.05))
		many.set_instance_transform(i, Transform3D(turn, (points[i] + points[i + 1]) / 2.0 + Vector3.UP * (HIGH - 0.03)))
	_pieces.multimesh = many
	add_child(_pieces)
	_roll = _coil().node(self)
	_legs = _props().node(self)
	unroll(1.0)

## A piece lies along Z, STEP long: the ribbon, and what carries it.
static func _piece(kind: String) -> ArrayMesh:
	var kit := LevelKit.new()
	var long := MapRoads.STEP
	match kind:
		"track":
			kit.box(Vector3(WIDE + 0.62, 0.09, long * 0.5), Vector3(0, -0.07, 0), Color("c9935a"), 0.02)
		"tape":
			kit.box(Vector3(WIDE + 0.56, 0.05, long), Vector3(0, -0.055, 0), Color("ffd34d"), 0.0)
			for x: float in [-1.03, 1.03]:
				kit.box(Vector3(0.18, 0.02, 0.06), Vector3(x, -0.025, 0), UiKit.INK, 0.0)
		"ruler":
			kit.box(Vector3(WIDE + 0.84, 0.13, long), Vector3(0, -0.09, 0), Color("e2a457"), 0.0)
			for x: float in [-1.13, 1.13]:
				kit.box(Vector3(0.26, 0.02, 0.05), Vector3(x, -0.018, 0), UiKit.INK, 0.0)
	kit.box(Vector3(WIDE, 0.06, long), Vector3.ZERO, PINK, 0.0)
	kit.box(Vector3(0.6, 0.01, long), Vector3(0, 0.03, 0), PINK.lightened(0.09), 0.0)
	for x: float in [-WIDE / 2.0 + 0.1, WIDE / 2.0 - 0.1]:
		kit.box(Vector3(0.06, 0.02, long * 0.6), Vector3(x, 0.035, 0), THREAD, 0.0)
	return kit.mesh()

## Matches, reels and blocks under the parts that hang in the air.
func _props() -> LevelKit:
	var kit := LevelKit.new()
	var points: PackedVector3Array = road.points
	var every := 4 if road.kind == "track" else 6
	for i in range(2, points.size() - 2, every):
		var at := points[i]
		var tall := at.y + HIGH - 0.1
		if tall < 0.35:
			continue
		var turn := Basis(Vector3.UP, atan2(points[i + 1].x - points[i - 1].x, points[i + 1].z - points[i - 1].z))
		kit.at(at * Vector3(1, 0, 1), turn)
		if road.kind == "track":      # matches
			for x: float in [-0.8, 0.8]:
				kit.box(Vector3(0.13, tall, 0.13), Vector3(x, tall / 2.0, 0), Color("f0d6a0"), 0.02)
				kit.ball(0.12, Vector3(x, 0.1, 0), Color("e2574c"), 7)
			kit.box(Vector3(1.8, 0.1, 0.1), Vector3(0, tall * 0.55, 0), Color("f0d6a0"), 0.0)
		elif (i / every) % 2 == 0:      # a tower of cotton reels
			var each := tall / maxf(roundf(tall / 0.75), 1.0)
			var y := 0.0
			var k := i
			while y < tall - 0.05:
				var tint: Color = [Color("22b5ad"), Color("ffc53d"), Color("ff7eb0"), Color("6fc3ff"), Color("b98cf0")][k % 5]
				kit.lathe([[0.0, y, Color("e8b06c")], [0.62, y, Color("e8b06c")], [0.62, y + each * 0.16, Color("f4c78c")], [0.47, y + each * 0.2, tint], [0.5, y + each * 0.5, tint], [0.47, y + each * 0.8, tint.darkened(0.1)], [0.62, y + each * 0.84, Color("e8b06c")], [0.62, y + each, Color("f4c78c")], [0.0, y + each, Color("f4c78c")]], 14)
				y += each
				k += 1
		else:      # toy blocks
			var each := tall / maxf(roundf(tall / 0.7), 1.0)
			for k in roundi(tall / each):
				var tint: Color = [Color("e2574c"), Color("fff2d8"), Color("3f8fe0"), Color("6cc24a")][(i + k) % 4]
				kit.at(at * Vector3(1, 0, 1), turn.rotated(Vector3.UP, 0.12 * sin(k * 2.0 + i)))
				kit.box(Vector3(0.95, each * 0.97, 0.8), Vector3(0, each * (k + 0.5), 0), tint, 0.06)
	return kit.at(Vector3.ZERO)

## What isn't rolled out yet, lying on its side.
static func _coil() -> LevelKit:
	var kit := LevelKit.new().at(Vector3.ZERO, Basis(Vector3.BACK, PI / 2.0))
	var color := PINK
	kit.lathe([[0.0, -0.43, color.darkened(0.2)], [0.42, -0.43, color.darkened(0.06)], [0.46, -0.4, color], [0.46, 0.4, color.darkened(0.06)], [0.42, 0.43, color.darkened(0.2)], [0.0, 0.43, color]], 18)
	for side: float in [-0.44, 0.44]:
		for r: float in [0.34, 0.2]:
			kit.lathe([[r - 0.03, side, color.darkened(0.45)], [r, side + 0.012 * signf(side), color.darkened(0.45)], [r + 0.03, side, color.darkened(0.45)]], 18)
	return kit

## 0 is rolled up, 1 lies all the way.
func unroll(part: float) -> void:
	_part = part
	var points: PackedVector3Array = road.points
	var least := minf(STUB / MapRoads.STEP / (points.size() - 1), 0.5)
	var shown := lerpf(least, 1.0, part) * (points.size() - 1)
	_pieces.multimesh.visible_instance_count = -1 if part >= 1.0 else int(shown)
	_roll.visible = part < 1.0
	if part < 1.0:
		var i := mini(int(shown), points.size() - 2)
		var to := points[i + 1] - points[i]
		var size := lerpf(0.8, 0.35, part)
		_roll.scale = Vector3(1.95, size, size)
		_roll.position = points[i].lerp(points[i + 1], shown - i) + Vector3.UP * (HIGH + 0.46 * size)
		_roll.rotation = Vector3(shown * 0.7, atan2(to.x, to.z), 0)

func part() -> float: return _part
