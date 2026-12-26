class_name FutureBlock
extends Node3D
## A piece from a falling-blocks game. Its tiles light up on the floor, then it drops onto them.
## The host's copy hurts whoever is under it.

const CELL := 2.5
const FALL := 0.42
const TALL := 1.5
## Tiles of every piece, as [right, forward].
const SHAPES := [
	[[-1, 0], [0, 0], [1, 0], [2, 0]],
	[[0, 0], [1, 0], [0, 1], [1, 1]],
	[[-1, 0], [0, 0], [1, 0], [0, 1]],
	[[-1, 0], [0, 0], [1, 0], [1, 1]],
	[[-1, 0], [0, 0], [1, 0], [-1, 1]],
	[[-1, 0], [0, 0], [0, 1], [1, 1]],
	[[-1, 1], [0, 1], [0, 0], [1, 0]],
]
const COLORS := [Color("3fd8ee"), Color("ffd23f"), Color("b06cf5"), Color("ff9a3d"), Color("4f8dff"), Color("62d96b"), Color("ff5f7a")]

static var _made := {}

var _shape := 0
var _wait := 1.3
var _damage := 0.0
var _loud := false
var _age := 0.0
var _fill := MeshInstance3D.new()
var _hot := FoeMark.filling(Color(FoeMark.DANGER, 0.8))
var _frame := MeshInstance3D.new()
var _body := MeshInstance3D.new()
var _landed := false

func _init(shape: int, seconds: float, damage: float, loud: bool) -> void:
	_shape = shape
	_wait = seconds
	_damage = damage
	_loud = loud

## Builds all pieces while the level loads, so the fight doesn't have to wait for them.
static func prepare() -> void:
	for i in SHAPES.size():
		if not _made.has(i):
			_made[i] = _build(SHAPES[i], COLORS[i])
		if LookParts.crafted and CraftThings.has("toy_future_block"): _sculpted(i)

static func _sculpted(i: int) -> Mesh:
	return CraftThings.thrown(SHAPES[i].map(func(_c): return "toy_future_block"), SHAPES[i].map(func(c): return Transform3D(Basis(), Vector3(c[0], 0, c[1]) * CELL)), COLORS[i])

func _ready() -> void:
	prepare()
	_frame.mesh = _made[_shape][0]
	_frame.material_override = FoeMark.paint()
	_fill.mesh = _made[_shape][1]
	_fill.material_override = _hot
	var sculpted: Mesh = _sculpted(_shape) if LookParts.crafted and CraftThings.has("toy_future_block") else null
	_body.mesh = sculpted if sculpted else _made[_shape][2]
	var line := MeshInstance3D.new()
	line.mesh = _made[_shape][3]
	line.material_override = FutureToy._ink(0.06)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if sculpted: line.free()
	else: _body.add_child(line)
	_body.visible = false
	for node: MeshInstance3D in [_frame, _fill, _body]:
		node.extra_cull_margin = 3.0
		add_child(node)
	_frame.position.y = 0.07
	_fill.position.y = 0.09
	_fill.scale = Vector3(0.02, 1, 0.02)

func _physics_process(delta: float) -> void:
	if _landed:
		return
	_age += delta
	var t := clampf(_age / _wait, 0.0, 1.0)
	_fill.scale = Vector3(maxf(t, 0.02), 1, maxf(t, 0.02))
	_hot.set_shader_parameter("tint", Color(FoeMark.DANGER.lerp(FoeMark.HOT, smoothstep(0.78, 0.95, t)), 0.85))
	var left := _wait - _age
	_body.visible = left < FALL
	_body.position.y = 17.0 * maxf(left, 0.0) / FALL
	if left <= 0.0:
		_land()

func _land() -> void:
	_landed = true
	if Net.is_host():
		for t in Net.world.host_targets():
			if covers(t.pos):
				Net.world.host_hurt_player(t.id, _damage, global_position, 8.0)
	_frame.visible = false
	_fill.visible = false
	for cell in SHAPES[_shape]:
		Fx.dust(Net.world, to_global(Vector3(cell[0], 0, cell[1]) * CELL), Color("fff0d2"), 4, 0.4)
	if _loud:
		Sound.play("explode", global_position, 0.6)
		Net.world.camera.shake(0.12)
	# Flattens, then blinks away like a finished row.
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector3(1.06, 0.6, 1.06), 0.06)
	tw.tween_property(_body, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.16)
	tw.tween_property(_body, "scale", Vector3(1.0, 0.02, 1.0), 0.13)
	tw.tween_callback(queue_free)

func covers(pos: Vector3) -> bool:
	var at := to_local(pos)
	return SHAPES[_shape].any(func(c): return absf(at.x - c[0] * CELL) < CELL / 2.0 + 0.05 and absf(at.z - c[1] * CELL) < CELL / 2.0 + 0.05)

func clear() -> void:
	if not _landed:
		queue_free()

## Floor frame, floor filling, the piece itself and its ink line.
static func _build(cells: Array, color: Color) -> Array:
	var frame := SurfaceTool.new()
	var fill := SurfaceTool.new()
	frame.begin(Mesh.PRIMITIVE_TRIANGLES)
	fill.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kit := LevelKit.new()
	var h := CELL / 2.0
	for c in cells:
		var mid := Vector3(c[0], 0, c[1]) * CELL
		_tile(frame, mid, h, Color("ff4460", 0.62))
		_tile(fill, mid, h, Color.WHITE)
		for side in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var out := Vector3(side[0], 0, side[1])
			var along := out.cross(Vector3.UP)
			var inner: bool = [c[0] + side[0], c[1] + side[1]] in cells
			for line in ([[h - 0.05, 0.05, Color("fff0d2", 0.7)]] if inner else [[h - 0.22, 0.22, Color("fff0d2")], [h - 0.02, 0.13, Fx.INK]]):
				var a: Vector3 = mid + out * line[0] + Vector3.UP * 0.01
				var b: Vector3 = a + out * line[1]
				FoeMark.quad(frame, a - along * h, a + along * h, b - along * h, b + along * h, line[2])
		kit.box(Vector3(CELL - 0.06, TALL, CELL - 0.06), mid + Vector3.UP * TALL / 2.0, color, 0.2)
		kit.box(Vector3(CELL * 0.55, 0.16, CELL * 0.55), mid + Vector3.UP * (TALL + 0.04), color.lightened(0.3), 0.07)
	var joined := FutureToy._join(kit, LevelKit.new())
	joined[0].surface_set_material(0, LevelKit.tinted(false, 0.0, 0.18, 0.9))
	return [frame.commit(), fill.commit(), joined[0], joined[1]]

static func _tile(st: SurfaceTool, mid: Vector3, h: float, color: Color) -> void:
	for x: float in [-h, 0.0]:
		for z: float in [-h, 0.0]:
			var a := mid + Vector3(x, 0, z)
			FoeMark.quad(st, a, a + Vector3(h, 0, 0), a + Vector3(0, 0, h), a + Vector3(h, 0, h), color)
