class_name TableFlip
extends Node3D
## Squares of the board that are about to turn over: they get the frame and the filling of every other
## warning, rattle, and then flip. Only a picture; the host decides who gets hurt. All squares of one
## warning are drawn together, so a whole board of them costs a few draws.

const SIZE := LevelGround.SQUARE
const TURN := 0.42                ## seconds one flip takes
const HIGH := 1.1

var _spots: Array = []            ## where the middles are, seen from here
var _wait := 1.4
var _age := 0.0
var _tones := [Color.WHITE, Color.WHITE]
var _done := false
var _frames := MultiMeshInstance3D.new()
var _fills := MultiMeshInstance3D.new()
var _tiles := MultiMeshInstance3D.new()
var _heat := Toy.flat(Color(FoeMark.DANGER, 0.8))

## `spots` are places in the world, all of them middles of squares.
func _init(spots: Array, wait: float, tones := [TableKit.IVORY, TableKit.FELT]) -> void:
	_spots = spots
	_wait = maxf(wait, 0.05)
	_tones = tones

func _ready() -> void:
	for layer in [[_frames, "t_flip_frame", _frame, Toy.shared_flat(Color.WHITE)], [_fills, "t_flip_fill", _fill, _heat], [_tiles, "t_flip_tile", _tile, null]]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = layer[0] == _tiles
		many.mesh = HauntedKit.once(layer[1], layer[2])
		many.instance_count = _spots.size()
		layer[0].multimesh = many
		layer[0].material_override = layer[3] if layer[3] else Toy.craft() if many.mesh.has_meta("handmade") else TableFlip.paint()
		layer[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer[0].custom_aabb = AABB((_spots[0] if _spots else Vector3.ZERO) + Vector3(-30, -6, -30), Vector3(60, 14, 60))      # the layers stand at 0,0,0, the board does not
		layer[0].top_level = true
		add_child(layer[0])
	for i in _spots.size():
		_frames.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _spots[i] + Vector3.UP * 0.07))
		var here: Vector3 = _spots[i]
		_tiles.multimesh.set_instance_color(i, _tones[posmod(floori(here.x / SIZE) + floori(here.z / SIZE), 2)])
	_tiles.visible = false
	_show_fill(0.02)

## The tiles take their colour from the board they lie in.
static func paint() -> ShaderMaterial:
	return HauntedKit.once_mat("t_flip", func():
		var mat := DesertKit.clay(0.04)
		mat.set_shader_parameter("glow", 0.0)
		return mat)

func _show_fill(t: float) -> void:
	var size := Basis.from_scale(Vector3(maxf(t, 0.02), 1, maxf(t, 0.02)))
	for i in _spots.size():
		_fills.multimesh.set_instance_transform(i, Transform3D(size, _spots[i] + Vector3.UP * 0.09))

func _process(delta: float) -> void:
	_age += delta
	if _age < _wait:
		var t := _age / _wait
		_show_fill(t)
		_heat.set_shader_parameter("tint", Color(FoeMark.DANGER.lerp(FoeMark.HOT, smoothstep(0.78, 0.95, t)), 0.85))
		return
	if not _done:
		_done = true
		_frames.visible = false
		_fills.visible = false
		_tiles.visible = true
	var t := (_age - _wait) / TURN
	if t >= 1.15:
		queue_free()
		return
	var up := sin(clampf(t, 0.0, 1.0) * PI) * HIGH
	var turn := Basis(Vector3(1, 0, 0), smoothstep(0.0, 1.0, t) * PI)
	for i in _spots.size():
		_tiles.multimesh.set_instance_transform(i, Transform3D(turn, _spots[i] + Vector3.UP * (up + 0.02 - maxf(t - 1.0, 0.0))))

## Whoever interrupts the owner also saves the squares that have not turned yet.
func clear() -> void:
	if not _done:
		queue_free()

## For the checks: is this place still going to turn?
func covers(at: Vector3, more := 0.5) -> bool:
	return not _done and TableFlip.on_one(_spots, at, more)

static func on_one(spots: Array, at: Vector3, more := 0.1) -> bool:
	return spots.any(func(s): return absf(at.x - s.x) < SIZE * 0.5 + more and absf(at.z - s.z) < SIZE * 0.5 + more)

## The middle of the square that holds this place, on a board around `middle`.
static func square_at(middle: Vector3, at: Vector3) -> Vector3:
	var to := (at - middle) / SIZE
	return middle * Vector3(1, 0, 1) + Vector3(floorf(to.x) + 0.5, 0, floorf(to.z) + 0.5) * SIZE

static func _frame() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := SIZE * 0.5 - 0.08
	_square(st, h, Color("ff4460", 0.62))
	for side in 4:
		var out := Vector3(0, 0, 1).rotated(Vector3.UP, side * PI / 2.0)
		var along := out.cross(Vector3.UP)
		for line in [[h - 0.2, 0.2, Color("fff0d2")], [h, 0.1, Fx.INK]]:
			var a: Vector3 = out * line[0] + Vector3.UP * 0.01
			FoeMark.quad(st, a - along * h, a + along * h, a + out * line[1] - along * h, a + out * line[1] + along * h, line[2])
	return st.commit()

static func _fill() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_square(st, SIZE * 0.5 - 0.08, Color.WHITE)
	return st.commit()

## Cut in four, because the world curves under it.
static func _square(st: SurfaceTool, h: float, color: Color) -> void:
	for x: float in [-h, 0.0]:
		for z: float in [-h, 0.0]:
			var a := Vector3(x, 0, z)
			FoeMark.quad(st, a, a + Vector3(h, 0, 0), a + Vector3(0, 0, h), a + Vector3(h, 0, h), color)

static func _tile() -> Mesh:
	var kit := HauntedKit.new().box(Vector3(SIZE - 0.12, 0.2, SIZE - 0.12), Color.WHITE)
	return kit.box(Vector3(SIZE - 0.7, 0.21, SIZE - 0.7), Color(0.94, 0.94, 0.94)).mesh()
