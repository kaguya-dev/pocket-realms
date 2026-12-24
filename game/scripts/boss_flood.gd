class_name BossFlood
extends Node3D
## The opposite of a FoeMark: the whole floor is in danger, except for a few round holes. Only a
## picture; whoever paints it does the hurting. With `lamps`, every hole has a street lamp in it.

const CELL := 0.5

static var _lamp_mesh: Mesh

var _radius := 14.0
var _holes: Array = []       ## their middles, seen from here
var _hole := 3.0
var _time := 1.0
var _lamps := false
var _age := 0.0
var _done := false
var _hot := Toy.flat(Color(FoeMark.DANGER, 0.0))
var _lights: Array[Node3D] = []

func _init(radius: float, holes: Array, hole: float, seconds: float, lamps := false) -> void:
	_radius = radius
	_holes = holes
	_hole = hole
	_time = maxf(seconds, 0.1)
	_lamps = lamps

func _ready() -> void:
	var frame := SurfaceTool.new()
	var fill := SurfaceTool.new()
	frame.begin(Mesh.PRIMITIVE_TRIANGLES)
	fill.begin(Mesh.PRIMITIVE_TRIANGLES)
	var many := ceili(_radius / CELL)
	for x in range(-many, many):
		for z in range(-many, many):
			_tile(frame, fill, Vector3(x, 0, z) * CELL)
	_ring(frame, Vector3.ZERO, _radius, -1.0)
	for spot: Vector3 in _holes:
		_ring(frame, spot, _hole, 1.0)
		if _lamps:
			_safe_floor(frame, spot)
	_show(frame.commit(), Toy.shared_flat(Color.WHITE), 0.06)
	_show(fill.commit(), _hot, 0.08)
	if _lamps:
		for spot: Vector3 in _holes:
			_light(spot)

func _show(mesh: Mesh, mat: Material, height: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = height
	node.extra_cull_margin = 3.0
	add_child(node)

func _tile(frame: SurfaceTool, fill: SurfaceTool, at: Vector3) -> void:
	var p := []
	var inside := 0
	var out := 0
	for corner in [Vector3.ZERO, Vector3(CELL, 0, 0), Vector3(0, 0, CELL), Vector3(CELL, 0, CELL)]:
		var spot: Vector3 = at + corner
		out += int(spot.length() >= _radius)
		for hole: Vector3 in _holes:
			if spot.distance_to(hole) < _hole:
				inside += 1
				# Corners inside a hole move to its rim, so the edge is round.
				var away := spot - hole
				spot = hole + (away.normalized() if away.length() > 0.01 else Vector3.RIGHT) * _hole
				break
		p.append(spot.limit_length(_radius))
	if inside < 4 and out < 4:
		FoeMark.quad(frame, p[0], p[1], p[2], p[3], Color("ff4460", 0.5))
		FoeMark.quad(fill, p[0], p[1], p[2], p[3], Color.WHITE)

## A cream line on the dangerous side of an edge and an ink one on it. `side` 1 = danger is outside.
func _ring(st: SurfaceTool, middle: Vector3, radius: float, side: float) -> void:
	for line in [[0.0, 0.2 * side, Color("fff0d2")], [-0.13 * side, 0.0, Fx.INK]]:
		for i in 48:
			var a := BossBits.toward(TAU * i / 48)
			var b := BossBits.toward(TAU * (i + 1) / 48)
			var lift := Vector3.UP * 0.03
			FoeMark.quad(st, middle + a * (radius + line[0]) + lift, middle + b * (radius + line[0]) + lift, middle + a * (radius + line[1]) + lift, middle + b * (radius + line[1]) + lift, line[2])

func _safe_floor(st: SurfaceTool, middle: Vector3) -> void:
	for i in 24:
		var a := BossBits.toward(TAU * i / 24) * (_hole - 0.12)
		var b := BossBits.toward(TAU * (i + 1) / 24) * (_hole - 0.12)
		FoeMark.quad(st, middle, middle + a, middle + b, middle + b, Color("fff2a0", 0.5))

func _light(spot: Vector3) -> void:
	if _lamp_mesh == null:
		var kit := HauntedKit.new()
		var iron := Color("5a4a86")
		kit.tube(0.32, 0.22, 0.24, iron, Vector3(0, 0.12, 0)).tube(0.075, 0.075, 2.3, iron, Vector3(0, 1.3, 0)).tube(0.3, 0.24, 0.1, iron, Vector3(0, 2.4, 0))
		kit.ball(0.34, Color("ffe88a"), Vector3(0, 2.72, 0)).tube(0.36, 0.04, 0.26, iron, Vector3(0, 3.1, 0)).ball(0.08, Color("ffc53d"), Vector3(0, 3.26, 0))
		_lamp_mesh = kit.mesh()
	var lamp := HauntedKit.put(self, _lamp_mesh, BossBits.clay(), spot)
	lamp.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(lamp, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_lights.append(lamp)

func _process(delta: float) -> void:
	if _done:
		return
	_age += delta
	var t := clampf(_age / _time, 0.0, 1.0)
	_hot.set_shader_parameter("tint", Color(FoeMark.DANGER.lerp(FoeMark.HOT, smoothstep(0.78, 0.95, t)), 0.72 * t))
	if _age >= _time:
		_hot.set_shader_parameter("tint", Color(1, 1, 0.92, 0.85))
		_leave(0.09)

func _leave(wait: float) -> void:
	_done = true
	var tw := create_tween()
	tw.tween_interval(wait)
	tw.tween_callback(func():
		for part in get_children():
			if not part in _lights:
				part.visible = false)
	for lamp in _lights:
		tw.parallel().tween_property(lamp, "scale", Vector3(0.6, 0.04, 0.6), 0.25).set_delay(0.3)
	tw.tween_callback(queue_free)

func clear() -> void:
	if not _done:
		_leave(0.0)

func covers(pos: Vector3) -> bool:
	var at := to_local(pos) * Vector3(1, 0, 1)
	return not _done and at.length() < _radius and _holes.all(func(h): return at.distance_to(h) > _hole - 0.4)
