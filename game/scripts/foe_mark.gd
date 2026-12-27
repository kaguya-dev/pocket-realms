class_name FoeMark
extends Node3D
## A fat sticker on the floor that warns where a blow will land. It fills up while you
## have time to leave, and the blow comes when it is full.
##   "circle"  a = radius
##   "fan"     a = radius, b = angle in degrees, opens toward +Z
##   "lane"    a = length, b = width, starts here and runs toward +Z

const DANGER := Color("ff4b4b")
const HOT := Color("ffd23f")

static var _made := {}
static var _paint: ShaderMaterial       ## of every frame; see paint()
static var _striped := false            ## the setting "patterns": stripes and a "!", for whoever can't tell red from green

var _shape := ""
var _a := 1.0
var _b := 1.0
var _time := 1.0
var _age := 0.0
var _fill := MeshInstance3D.new()
var _fill_mat := filling(Color(DANGER, 0.8))
var _done := false

func _init(shape: String, a: float, b: float, seconds: float) -> void:
	_shape = shape
	_a = a
	_b = b
	_time = maxf(seconds, 0.1)

func _ready() -> void:
	add_to_group("foe_marks")
	position.y += 0.07
	var frame := MeshInstance3D.new()
	# Circles and fans come in a few sizes, so they are kept. Lanes have their own length, but squares repeat.
	var key := [_shape, _a, _b]
	var made: Array = _made.get(key, [])
	if made.is_empty():
		made = _build()
		if _shape != "lane" or _a == _b:
			_made[key] = made
	frame.mesh = made[0]
	frame.material_override = paint()
	add_child(frame)
	_fill.mesh = made[1]
	_fill.material_override = _fill_mat
	add_child(_fill)
	if _striped:
		add_child(_call_out())
	_grow(0.0)
	scale = Vector3(0.7, 1, 0.7)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## What every warning on the floor is painted with: the colours of its mesh, striped if the player wants.
static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = filling(Color.WHITE)
		_paint.set_shader_parameter("stripe", Color(1.0, 0.94, 0.82, 0.85))
		_paint.next_pass = FoeFx.seen_through()      # behind a boss, too
	return _paint

## The same for the part that fills up. Its colour may be changed: it belongs to one mark.
static func filling(color: Color) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = preload("res://shaders/warning.gdshader")
	out.set_shader_parameter("tint", color)
	out.set_shader_parameter("stripe", Color(Fx.INK, 0.85))
	out.set_shader_parameter("stripes", float(_striped))
	return out

static func show_patterns(on: bool) -> void:
	_striped = on
	HeadBar.show_patterns(on)
	if _paint:
		_paint.set_shader_parameter("stripes", float(on))

static func patterns() -> bool: return _striped

func _call_out() -> Label3D:
	var sign := Label3D.new()
	sign.text = "!"
	sign.font = UiKit.title_font()
	sign.font_size = 96
	sign.outline_size = 30
	sign.outline_modulate = Fx.INK
	sign.pixel_size = 0.011
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.no_depth_test = true
	sign.position = Vector3(0, 0.7, {"lane": _a * 0.5, "fan": _a * 0.6}.get(_shape, 0.0))
	return sign

## The frame and the part that fills up.
func _build() -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_patch(st, 0.0, 1.0, 0.0, 1.0, Color("ff4460", 0.62))
	if _shape == "lane":
		_teeth(st)
	_border(st, 0.0, 0.2, Color("fff0d2"))
	_border(st, -0.13, 0.13, Fx.INK)
	var frame := st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_patch(st, 0.0, 1.0, 0.0, 1.0, Color.WHITE)
	return [frame, st.commit()]

func _process(delta: float) -> void:
	if _done:
		return
	_age += delta
	var t := clampf(_age / _time, 0.0, 1.0)
	_grow(t)
	# The last moment glows: that is when to be gone.
	_fill_mat.set_shader_parameter("tint", Color(DANGER.lerp(HOT, smoothstep(0.78, 0.95, t)), 0.85))
	if _age >= _time:
		_done = true
		_fill_mat.set_shader_parameter("tint", Color(1, 1, 0.92, 0.9))
		var tw := create_tween()
		tw.tween_interval(0.07)
		tw.tween_property(self, "scale", Vector3(1.05, 1, 1.05), 0.05)
		tw.tween_callback(queue_free)

## Seconds until the blow; 0 once it came or was called off.
func left() -> float: return 0.0 if _done else maxf(_time - _age, 0.0)

## Whether it ran out, and so the blow came.
func is_full() -> bool: return _done and _age >= _time

func clear() -> void:
	if not _done:
		_done = true
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3(0.05, 1, 0.05), 0.12)
		tw.tween_callback(queue_free)

func _grow(t: float) -> void:
	var s := maxf(t, 0.02)
	_fill.scale = Vector3(1, 1, s) if _shape == "lane" else Vector3(s, 1, s)

## Where a point of the shape lies. u goes around or across, v goes outward or along.
func _point(u: float, v: float, grow := 0.0) -> Vector3:
	if _shape == "lane":
		return Vector3((u - 0.5) * (_b + grow * 2.0), 0, lerpf(-grow, _a + grow, v))
	var angle := (u - 0.5) * (TAU if _shape == "circle" else deg_to_rad(_b))
	return Vector3(sin(angle), 0, cos(angle)) * v * (_a + grow)

## Many small triangles, because the world curves under them.
func _patch(st: SurfaceTool, u0: float, u1: float, v0: float, v1: float, color: Color) -> void:
	var nu := clampi(int(_b), 2, 6) if _shape == "lane" else 40
	var nv := clampi(ceili(_a), 1, 30)
	for i in nu:
		for k in nv:
			var ua := lerpf(u0, u1, float(i) / nu)
			var ub := lerpf(u0, u1, float(i + 1) / nu)
			var va := lerpf(v0, v1, float(k) / nv)
			var vb := lerpf(v0, v1, float(k + 1) / nv)
			quad(st, _point(ua, va), _point(ub, va), _point(ua, vb), _point(ub, vb), color)

## A line along the whole outline, from `from` metres inside the edge, `width` wide.
func _border(st: SurfaceTool, from: float, width: float, color: Color) -> void:
	var line := PackedVector3Array()
	if _shape == "lane":
		for corner in [[0, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, 0], [1, 0, 0, 0]]:
			for i in 16:
				line.append(_point(lerpf(corner[0], corner[2], i / 16.0), lerpf(corner[1], corner[3], i / 16.0)))
	else:
		for i in 48:
			line.append(_point(i / 48.0, 1.0))
		if _shape == "fan":
			for i in 8:
				line.append(_point(1.0, 1.0 - i / 8.0))
			for i in 8:
				line.append(_point(0.0, i / 8.0))
	var n := line.size()
	var inward := PackedVector3Array()
	for i in n:
		var along := (line[(i + 1) % n] - line[(i - 1 + n) % n]).normalized()
		inward.append(Vector3.UP.cross(along))
	for i in n:
		var k := (i + 1) % n
		quad(st, line[i] + inward[i] * from, line[k] + inward[k] * from, line[i] + inward[i] * (from + width), line[k] + inward[k] * (from + width), color)

## Teeth that bite in from both sides. Arrows down the middle looked like something that speeds you up.
func _teeth(st: SurfaceTool) -> void:
	var many := maxi(roundi((_a - 0.4) / 0.95), 1)
	var step := (_a - 0.4) / many
	var deep := minf(_b * 0.24, 0.75)
	for i in many:
		var z := 0.2 + step * i
		for side: float in [-1.0, 1.0]:
			var edge := side * (_b * 0.5 - 0.2)
			var tip := Vector3(edge - side * deep, 0, z + step * 0.5)
			var from := Vector3(edge, 0, z + step * (0.06 if side > 0.0 else 0.94))
			var to := Vector3(edge, 0, z + step * (0.94 if side > 0.0 else 0.06))
			quad(st, from, tip, to, to, Color("fff0d2", 0.85))

static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	st.set_color(color.srgb_to_linear())
	for v: Vector3 in [a, b, c, b, d, c]:
		st.add_vertex(v)

static func disc_mesh(radius: float, color: Color) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var a := Vector3(sin(TAU * i / 14), 0, cos(TAU * i / 14)) * radius
		var b := Vector3(sin(TAU * (i + 1) / 14), 0, cos(TAU * (i + 1) / 14)) * radius
		quad(st, Vector3.ZERO, a, b, b, color)
	return st.commit()
