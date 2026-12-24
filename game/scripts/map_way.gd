class_name MapWay
extends Node3D
## One road of the map: a wooden toy railway, a dressmaker's tape or a ribbon. It lies there as many equal
## pieces, so rolling it out only means showing more of them, with the roll running ahead.

const STUB := 3.1              ## metres of a rolled-up road that can be seen: the roll lies beside the mat

const HIGH := 0.13             ## above the highest felt

var road: Dictionary
var _pieces := MultiMeshInstance3D.new()
var _roll: MeshInstance3D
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
		var turn := Basis(Vector3.UP, atan2(to.x, to.z)).scaled_local(Vector3(1, 1, to.length() / MapRoads.STEP * 1.04))
		many.set_instance_transform(i, Transform3D(turn, (points[i] + points[i + 1]) / 2.0 + Vector3.UP * HIGH))
	_pieces.multimesh = many
	_pieces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pieces)
	_roll = _coil(road.kind).node(self)
	unroll(1.0)

## A piece lies along Z, STEP long.
static func _piece(kind: String) -> ArrayMesh:
	var kit := LevelKit.new()
	var long := MapRoads.STEP
	match kind:
		"track":
			kit.box(Vector3(1.0, 0.07, long * 0.5), Vector3(0, 0.0, 0), Color("b9713f"), 0.02)
			for x: float in [-0.3, 0.3]:
				kit.box(Vector3(0.13, 0.08, long), Vector3(x, 0.07, 0), Color("f0c98a"), 0.0)
		"tape":
			kit.box(Vector3(0.86, 0.04, long), Vector3.ZERO, Color("ffd34d"), 0.0)
			kit.box(Vector3(0.3, 0.02, 0.05), Vector3(0.28, 0.025, 0), UiKit.INK, 0.0)
			kit.box(Vector3(0.05, 0.02, long), Vector3(-0.38, 0.025, 0), Color("e2574c"), 0.0)
		_:
			kit.box(Vector3(0.86, 0.04, long), Vector3.ZERO, Color("f06a8f"), 0.0)
			for x: float in [-0.34, 0.34]:
				kit.box(Vector3(0.07, 0.02, long * 0.55), Vector3(x, 0.025, 0), Color("ffe3ea"), 0.0)
	return kit.mesh()

## What isn't rolled out yet, lying on its side.
static func _coil(kind: String) -> LevelKit:
	var kit := LevelKit.new().at(Vector3.ZERO, Basis(Vector3.BACK, PI / 2.0))
	var color: Color = {"tape": Color("ffd34d"), "track": Color("b9713f")}.get(kind, Color("f06a8f"))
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
		var size := lerpf(1.0, 0.35, part)
		_roll.scale = Vector3(1.0, size, size)
		_roll.position = points[i].lerp(points[i + 1], shown - i) + Vector3.UP * (HIGH + 0.46 * size)
		_roll.rotation = Vector3(shown * 0.7, atan2(to.x, to.z), 0)

func part() -> float: return _part
