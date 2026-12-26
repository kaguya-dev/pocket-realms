class_name HauntedKit
extends RefCounted
## Builds the toys of Haunted Hollow. Simple round shapes get joined into one mesh with the
## colours in its corners, so a whole toy costs only a few draws. Every mesh is built once.

const INK := Color("3b2140")

static var _made := {}

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _index := PackedInt32Array()

static func once(key: String, build: Callable) -> Mesh:
	var made := CraftThings.toy(key)
	if made: return made
	if not _made.has(key):
		_made[key] = build.call()
	return _made[key]

static var _paints := {}

## The same for a material that never changes.
static func once_mat(key: String, build: Callable) -> ShaderMaterial:
	if not _paints.has(key):
		_paints[key] = build.call()
	return _paints[key]

# --- Shapes ----------------------------------------------------------------------------------

func add(mesh: PrimitiveMesh, color: Color, pos := Vector3.ZERO, turn := Vector3.ZERO, stretch := Vector3.ONE) -> HauntedKit:
	var place := Transform3D(Basis.from_euler(turn) * Basis.from_scale(stretch), pos)
	var tilt := place.basis.inverse().transposed()
	var parts := mesh.get_mesh_arrays()
	var first := _verts.size()
	for v: Vector3 in parts[Mesh.ARRAY_VERTEX]:
		_verts.append(place * v)
		_colors.append(color)
	for n: Vector3 in parts[Mesh.ARRAY_NORMAL]:
		_normals.append((tilt * n).normalized())
	for i: int in parts[Mesh.ARRAY_INDEX]:
		_index.append(first + i)
	return self

func ball(radius: float, color: Color, pos := Vector3.ZERO, stretch := Vector3.ONE, turn := Vector3.ZERO) -> HauntedKit:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 20 if radius > 0.3 else 12
	m.rings = 10 if radius > 0.3 else 6
	return add(m, color, pos, turn, stretch)

func tube(bottom: float, top: float, height: float, color: Color, pos := Vector3.ZERO, turn := Vector3.ZERO, stretch := Vector3.ONE) -> HauntedKit:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = 20 if maxf(bottom, top) > 0.25 else 10
	m.rings = 1
	return add(m, color, pos, turn, stretch)

func box(size: Vector3, color: Color, pos := Vector3.ZERO, turn := Vector3.ZERO) -> HauntedKit:
	var m := BoxMesh.new()
	m.size = size
	return add(m, color, pos, turn)

func ring(radius: float, thick: float, color: Color, pos := Vector3.ZERO, turn := Vector3.ZERO, stretch := Vector3.ONE) -> HauntedKit:
	var m := TorusMesh.new()
	m.inner_radius = radius - thick
	m.outer_radius = radius + thick
	m.rings = 20
	m.ring_segments = 6
	return add(m, color, pos, turn, stretch)

## A smooth sheet: `point` turns (u, v), both 0..1, into a place;
## seen from outside, u runs to the left and v down. `paint` does the same for colours.
func sheet(point: Callable, paint: Callable, across: int, down: int) -> HauntedKit:
	var first := _verts.size()
	for i in across + 1:
		for k in down + 1:
			var u := float(i) / across
			var v := float(k) / down
			var side: Vector3 = point.call(minf(u + 0.01, 1.0), v) - point.call(maxf(u - 0.01, 0.0), v)
			var along: Vector3 = point.call(u, minf(v + 0.01, 1.0)) - point.call(u, maxf(v - 0.01, 0.0))
			var normal := side.cross(along)
			_verts.append(point.call(u, v))
			_normals.append(normal.normalized() if normal.length() > 0.00001 else Vector3.UP)
			_colors.append(paint.call(u, v))
	for i in across:
		for k in down:
			var a := first + i * (down + 1) + k
			var b := a + down + 1
			_index.append_array([a, a + 1, b, b, a + 1, b + 1])
	return self

func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

# --- Putting a toy together ------------------------------------------------------------------

## Hides the skeleton. Its bones still move, so new parts can ride on them.
static func bare(visual: CharacterVisual) -> void:
	for mesh: MeshInstance3D in visual.find_child("Skeleton3D", true, false).find_children("*", "MeshInstance3D", true, false):
		if not visual.key.is_ancestor_of(mesh):
			mesh.visible = false

## A clay material of its own for one toy, so it can flash without the others.
static func paint(visual: CharacterVisual, line := 0.026, glow := 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Toy.TOY
	mat.set_shader_parameter("vertex_tint", true)
	mat.set_shader_parameter("rim", 0.7)
	mat.set_shader_parameter("glow", glow)
	mat.set_shader_parameter("flash", Color(1, 1, 1, 0))
	if line > 0.0:
		var edge := ShaderMaterial.new()
		edge.shader = Toy.OUTLINE
		edge.set_shader_parameter("width", line)
		mat.next_pass = edge
	visual._materials.append(mat)
	if LookParts.crafted: visual._materials.append(CraftThings.twin(mat, line > 0.0, glow))
	return mat

static func put(parent: Node3D, what: Mesh, mat: Material, pos := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if CraftThings.is_plain(mat): what = CraftThings.dressed(what)
	node.mesh = what
	node.material_override = CraftThings.paint_for(what, mat)
	node.position = pos
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

## Moves the wind-up key from the skeleton's back to another part.
static func move_key(visual: CharacterVisual, to: Node3D, pos: Vector3, turn := Vector3.ZERO, size := 1.0) -> void:
	visual.key.get_parent().remove_child(visual.key)
	to.add_child(visual.key)
	visual.key.position = pos
	visual.key.rotation = turn
	visual.key.scale = Vector3.ONE * size

# --- Getting around ---------------------------------------------------------------------------

## How far a foe can go this way without leaving the island or bumping into something.
static func free_way(foe: Enemy, to: Vector3, reach: float) -> Vector3:
	var dir := (to * Vector3(1, 0, 1)).normalized()
	var length := 0.0
	var want := minf(to.length(), reach)
	while length < want and foe._ground_at(foe.global_position + dir * (length + 0.7)):
		length = minf(length + 0.4, want)
	var from := foe.global_position + Vector3.UP * 0.8
	var wall := foe._ray(from, from + dir * (length + foe.body_radius))
	return dir * (length if wall.is_empty() else maxf(from.distance_to(wall.position) - foe.body_radius - 0.1, 0.0))
