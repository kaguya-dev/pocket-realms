class_name ShopKit
## Round, smooth shapes with an ink line, for everything that stands in Tic's stall.

static var _paints := {}

static func felt(color: Color, line := 0.022) -> ShaderMaterial:
	return _paint(["felt", color, line], func():
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/shop_felt.gdshader")
		m.set_shader_parameter("tint", color)
		return m, line)

static func hard(color: Color, line := 0.022, glow := 0.0) -> ShaderMaterial:
	return _paint(["hard", color, line, glow], func():
		var m := ShaderMaterial.new()
		m.shader = Toy.TOY
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("rim", 0.7)
		m.set_shader_parameter("glow", glow)
		return m, line)

static func _paint(key: Array, make: Callable, line: float) -> ShaderMaterial:
	if not _paints.has(key):
		var m: ShaderMaterial = make.call()
		if line > 0.0:
			var ink := ShaderMaterial.new()
			ink.shader = Toy.OUTLINE
			ink.set_shader_parameter("width", line)
			m.next_pass = ink
		_paints[key] = m
	return _paints[key]

static func put(parent: Node3D, mesh: Mesh, paint: Material, pos := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.position = pos
	node.rotation = turn
	node.scale = size
	parent.add_child(node)
	return node

static func ball(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 32
	m.rings = 16
	return m

static func ring(radius: float, thick: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = radius - thick
	m.outer_radius = radius + thick
	m.rings = 28
	m.ring_segments = 10
	return m

static func rod(top: float, bottom: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 28
	m.rings = 1
	return m

static func pill(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = maxf(height, radius * 2.0)
	m.radial_segments = 14
	m.rings = 4
	return m

static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m

## Short dark threads along a line, like hand sewing.
static func stitches(parent: Node3D, points: Array, color := UiKit.INK, long := 0.07) -> void:
	for i in points.size() - 1:
		var from: Vector3 = points[i]
		var to: Vector3 = points[i + 1]
		var many := maxi(roundi(from.distance_to(to) / (long * 1.9)), 1)
		for k in many:
			var at := from.lerp(to, (k + 0.5) / many)
			var node := put(parent, pill(0.011, long), hard(color, 0.0), at)
			node.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
