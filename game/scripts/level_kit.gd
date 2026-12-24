class_name LevelKit
extends RefCounted
## Builds chunky toy shapes in code and joins them into one mesh, so a whole prop costs one draw.
## Colors live in the vertices; the shared toy material reads them.

static var _materials := {}
static var _models := {}

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _at := Transform3D.IDENTITY

## Everything added after this is placed here.
func at(pos: Vector3, turn := Basis.IDENTITY) -> LevelKit:
	_at = Transform3D(turn, pos)
	return self

func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, out: Vector3) -> void:
	var normal := Plane(a, b, c).normal
	if normal == Vector3.ZERO:
		return
	if normal.dot(out) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	normal = _at.basis * normal
	for v: Vector3 in [a, b, c]:
		_verts.append(_at * v)
		_normals.append(normal)
		_colors.append(color)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, out: Vector3) -> void:
	tri(a, b, c, color, out)
	tri(a, c, d, color, out)

## A box with soft cut edges, like a wooden toy block. `pos` is its middle.
func box(size: Vector3, pos: Vector3, color: Color, bevel := 0.05) -> LevelKit:
	var h := size / 2.0
	bevel = minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.8)
	var i := h - Vector3.ONE * bevel
	var bright := color.lightened(0.14)
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for n in 3:
		var a: Vector3 = axes[n]
		var u: Vector3 = axes[(n + 1) % 3]
		var v: Vector3 = axes[(n + 2) % 3]
		for s: float in [-1.0, 1.0]:
			var face := pos + a * h * s
			quad(face - u * i - v * i, face + u * i - v * i, face + u * i + v * i, face - u * i + v * i, color, a * s)
			# The strip between this face and the next one round.
			for t: float in [-1.0, 1.0]:
				var one := pos + a * h * s + u * i * t
				var two := pos + a * i * s + u * h * t
				quad(one - v * i, one + v * i, two + v * i, two - v * i, bright, a * s + u * t)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var s := Vector3(x, y, z)
				tri(pos + s * Vector3(h.x, i.y, i.z), pos + s * Vector3(i.x, h.y, i.z), pos + s * Vector3(i.x, i.y, h.z), bright, s)
	return self

## Turns a profile around the Y axis: balls, posts, mushrooms, tops. Each row is
## [radius, height, color of the band above it].
func lathe(profile: Array, sides := 10, pos := Vector3.ZERO, squash := Vector3.ONE) -> LevelKit:
	for i in profile.size() - 1:
		var low: Array = profile[i]
		var high: Array = profile[i + 1]
		var slope := Vector2(high[1] - low[1], low[0] - high[0])   # outward normal of the band
		for s in sides:
			var a0 := TAU * s / sides
			var a1 := TAU * (s + 1) / sides
			var d0 := Vector3(sin(a0), 0, cos(a0))
			var d1 := Vector3(sin(a1), 0, cos(a1))
			var out := (d0 + d1) * slope.x + Vector3.UP * slope.y * 2.0
			var p := [d0 * low[0] + Vector3.UP * low[1], d1 * low[0] + Vector3.UP * low[1], d1 * high[0] + Vector3.UP * high[1], d0 * high[0] + Vector3.UP * high[1]]
			for k in 4:
				p[k] = pos + p[k] * squash
			var color: Color = low[2] if low[2] is Color else low[2][s % low[2].size()]
			tri(p[0], p[1], p[2], color, out)
			tri(p[0], p[2], p[3], color, out)
	return self

func ball(radius: float, pos: Vector3, color: Color, sides := 10, squash := Vector3.ONE) -> LevelKit:
	var rows := []
	var rings := maxi(sides / 2, 3)
	for i in rings + 1:
		var a := PI * i / rings - PI / 2.0
		rows.append([cos(a) * radius, sin(a) * radius, color.darkened(0.12 * (1.0 - float(i) / rings))])
	return lathe(rows, sides, pos, squash)

func post(radius: float, height: float, pos: Vector3, color: Color, sides := 8) -> LevelKit:
	return lathe([[0.0, 0.0, color], [radius, 0.0, color], [radius, height - 0.06, color.lightened(0.14)], [radius * 0.8, height, color.lightened(0.14)], [0.0, height, color]], sides, pos)

## A toadstool with a spotted cap.
func mushroom(height: float, width: float, pos: Vector3, cap: Color) -> LevelKit:
	var stem := Color("fff0d8")
	lathe([[width * 0.24, 0.0, stem.darkened(0.12)], [width * 0.17, height * 0.3, stem], [width * 0.15, height * 0.72, stem]], 9, pos)
	var y := height * 0.66
	lathe([[width * 0.14, y, Color("f3c9a8")], [width * 0.5, y - height * 0.03, cap.darkened(0.12)], [width * 0.52, y + height * 0.08, cap],
		[width * 0.4, y + height * 0.24, cap], [width * 0.2, y + height * 0.34, cap.lightened(0.08)], [0.0, y + height * 0.37, cap]], 12, pos)
	for i in 6:
		var a := i * 2.4
		var out := 0.18 if i % 2 == 0 else 0.4
		var lift := 0.33 if i % 2 == 0 else 0.23
		ball(width * 0.075, pos + Vector3(sin(a) * width * out, y + height * lift, cos(a) * width * out), stem, 7, Vector3(1, 0.6, 1))
	return self

func mesh(material: Material = null) -> ArrayMesh:
	if _verts.is_empty():
		return ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material if material else tinted())
	return out

func node(parent: Node3D, pos := Vector3.ZERO, material: Material = null) -> MeshInstance3D:
	return place(parent, mesh(material), pos)

static func place(parent: Node3D, what: Mesh, pos := Vector3.ZERO) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = what
	out.position = pos
	parent.add_child(out)
	return out

## The toy material that takes its color from the vertices.
static func tinted(see_through := false, sway := 0.0, glow := 0.0, rim := 0.4) -> ShaderMaterial:
	var key := "%s/%s/%s/%s" % [see_through, sway, glow, rim]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = Toy.TOY
		m.set_shader_parameter("vertex_tint", true)
		m.set_shader_parameter("see_through", see_through)
		m.set_shader_parameter("sway", sway)
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("rim", rim)
		_materials[key] = m
	return _materials[key]

## An imported model as one mesh with a toy material, kept for next time.
static func model(path: String, leaves := Color(0, 0, 0, 0), tint := Color.WHITE, sway := 0.0, see_through := false) -> Mesh:
	var key := "%s/%s/%s/%s" % [path, leaves, tint, see_through]
	if not _models.has(key):
		var root: Node3D = load("res://assets/%s.gltf" % path).instantiate()
		var materials := Toy.paint(root, 0.0, 1.0, sway, tint)
		var source: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
		var out: Mesh = source.mesh.duplicate()
		for i in out.get_surface_count():
			out.surface_set_material(i, source.get_surface_override_material(i))
		for m in materials:
			m.set_shader_parameter("leaves", leaves)
			m.set_shader_parameter("see_through", see_through)
		root.free()
		_models[key] = out
	return _models[key]
