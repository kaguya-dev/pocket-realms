class_name FrozenKit
extends HauntedKit
## Builds the toys of Frozen Music Box: the round shapes of HauntedKit, plus cut ice, snow caps,
## brass and snowflakes.

const ICE := Color("8fd8f8")
const DEEP := Color("5fb0ea")
const SNOW := Color("f6fbff")
const SHADE := Color("c4dcf4")
const GOLD := Color("ffc861")
const BRASS := Color("e0963c")
const RED := Color("e8505a")
const NAVY := Color("33488c")
const COAT := Color("3d4f96")

static var _ice: ShaderMaterial

# --- Shapes ----------------------------------------------------------------------------------

## Cut ice: like a turned shape, but every facet is flat. Rows are [radius, height] or
## [radius, height, colour of the band above].
func gem(rows: Array, sides: int, color: Color, pos := Vector3.ZERO, turn := Vector3.ZERO, stretch := Vector3.ONE) -> FrozenKit:
	var place := Transform3D(Basis.from_euler(turn) * Basis.from_scale(stretch), pos)
	for i in rows.size() - 1:
		for s in sides:
			var ring := []
			for c: Array in [[i, s], [i, s + 1], [i + 1, s + 1], [i + 1, s]]:
				var row: Array = rows[c[0]]
				var a: float = TAU * c[1] / sides
				ring.append(place * Vector3(sin(a) * row[0], row[1], cos(a) * row[0]))
			var tone: Color = rows[i][2] if rows[i].size() > 2 else color
			tone = tone.lightened(0.1) if (s + i) % 2 else tone
			var heart: Vector3 = place * Vector3(0, (rows[i][1] + rows[i + 1][1]) / 2.0, 0)
			_facet(ring[0], ring[1], ring[2], tone, heart)
			_facet(ring[0], ring[2], ring[3], tone, heart)
	return self

## One flat triangle that faces away from `heart`.
func _facet(a: Vector3, b: Vector3, c: Vector3, color: Color, heart: Vector3) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 1e-12:
		return
	normal = normal.normalized()
	if normal.dot((a + b + c) / 3.0 - heart) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	for v: Vector3 in [a, b, c]:
		_index.append(_verts.size())
		_verts.append(v)
		_normals.append(normal)
		_colors.append(color)

## A pointed crystal standing on `pos`.
func crystal(radius: float, height: float, color: Color, pos := Vector3.ZERO, turn := Vector3.ZERO, sides := 6) -> FrozenKit:
	return gem([[radius * 0.7, 0.0], [radius, height * 0.18], [radius * 0.8, height * 0.72], [0.0, height]], sides, color, pos, turn)

## A round, slightly lumpy cap of snow, flat underneath.
func snow(radius: float, pos: Vector3, tall := 0.4, turn := Vector3.ZERO) -> FrozenKit:
	ball(radius, SNOW, pos, Vector3(1, tall, 1), turn)
	return self

## A six-armed flake in the X-Y plane.
func flake(radius: float, color: Color, pos := Vector3.ZERO, turn := Vector3.ZERO, thick := 0.08) -> FrozenKit:
	var lie := Basis.from_euler(turn)
	for i in 6:
		var spin := lie * Basis(Vector3.BACK, i * TAU / 6.0)
		box(Vector3(radius * 0.14, radius, thick), color, pos + spin * Vector3(0, radius * 0.5, 0), spin.get_euler())
		for side: float in [-1.0, 1.0]:
			var twig := spin * Basis(Vector3.BACK, side * 0.95)
			box(Vector3(radius * 0.11, radius * 0.36, thick * 0.9), color, pos + spin * Vector3(0, radius * 0.6, 0) + twig * Vector3(0, radius * 0.18, 0), twig.get_euler())
	ball(radius * 0.16, color, pos, Vector3(1, 1, clampf(thick / radius * 4.0, 0.3, 1.0)), turn)
	return self

## A cogwheel lying flat; `turn` stands it up.
func cog(radius: float, thick: float, teeth: int, color: Color, pos := Vector3.ZERO, turn := Vector3.ZERO) -> FrozenKit:
	var lie := Basis.from_euler(turn)
	tube(radius * 0.86, radius * 0.86, thick, color, pos, turn)
	tube(radius * 0.3, radius * 0.3, thick * 1.5, color.lightened(0.25), pos, turn)
	for i in teeth:
		var way := lie * Basis(Vector3.UP, TAU * i / teeth)
		box(Vector3(radius * 2.2 / teeth, thick * 0.96, radius * 0.3), color, pos + way * Vector3(0, 0, radius * 0.9), way.get_euler())
	return self

## The same shape with shared, rounded normals: its ink line has no gaps at the edges.
func rounded() -> ArrayMesh:
	var sums := {}
	for i in _verts.size():
		var spot := _verts[i].snapped(Vector3.ONE * 0.002)
		sums[spot] = sums.get(spot, Vector3.ZERO) + _normals[i]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var normals := PackedVector3Array()
	for v in _verts:
		normals.append((sums[v.snapped(Vector3.ONE * 0.002)] + Vector3(0, 0.0001, 0)).normalized())
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = _index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

# --- Materials and putting together ------------------------------------------------------------

## Ice of its own for one toy, so it can flash without the others.
static func ice(visual: CharacterVisual, glow := 0.16) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ice.gdshader")
	mat.set_shader_parameter("glow", glow)
	mat.set_shader_parameter("glint", 0.0)
	mat.set_shader_parameter("flash", Color(1, 1, 1, 0))
	visual._materials.append(mat)
	if LookParts.crafted: visual._materials.append(CraftThings.twin(mat, true, glow * 0.5))
	return mat

## Ice for scenery. It dissolves in front of your own toy.
static func scenery_ice() -> ShaderMaterial:
	if _ice == null:
		_ice = ShaderMaterial.new()
		_ice.shader = preload("res://shaders/ice.gdshader")
		_ice.set_shader_parameter("see_through", true)
	return _ice

## A piece with sharp edges and a clean ink line. `build` fills the kit it gets. Returns the piece;
## its line is its first child.
static func piece(key: String, parent: Node3D, build: Callable, mat: Material, pos := Vector3.ZERO, line := 0.026) -> MeshInstance3D:
	var made := CraftThings.toy(key)
	if made:                        # sculpted: its ink line is part of the paint, so the child stays empty
		var crafted := put(parent, made, mat, pos)
		crafted.add_child(MeshInstance3D.new())
		return crafted
	if not _made.has(key):
		var kit := FrozenKit.new()
		build.call(kit)
		_made[key] = kit.mesh()
		_made[key + " line"] = kit.rounded()
	var node := put(parent, _made[key], mat, pos)
	put(node, _made[key + " line"], _ink(line), Vector3.ZERO, false)
	return node

static func _ink(width: float) -> ShaderMaterial:
	var key := "ink %s" % width
	if not _made.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = Toy.OUTLINE
		mat.set_shader_parameter("width", width)
		_made[key] = mat
	return _made[key]
