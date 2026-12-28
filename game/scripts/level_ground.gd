class_name LevelGround
extends RefCounted
## One island's ground: a faceted mesh and a texture with its light, paths and colors painted in.
## compute() is plain number work, so several islands can be done at once on worker threads.

const SPAN := 2.5          ## the painted texture covers this many radii

var island: Dictionary
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _solid := PackedVector3Array()
var _image: Image
var _mat: ShaderMaterial
var _shadows: Array = []   ## what casts them, noted before anything else is put on the island
var _edges := PackedFloat32Array()
var _panels := false       ## ground.style "panels": smooth plates with seams and lit circuit lines
var _ripples := false      ## ground.style "sand": the wind has drawn waves in it
var _board := false        ## ground.style "board": squares in two tones inside a painted frame
var _tent := false         ## ground.style "tent": canvas in wedges that run together in the middle, with a ring around it
var _books := false        ## ground.style "books": the cover of the topmost of a stack of giant books

func _init(the_island: Dictionary, the_seed: int) -> void:
	island = the_island
	_rng.seed = hash([the_seed, island.index])
	_noise.seed = the_seed + island.index
	_noise.frequency = 0.09
	_panels = island.ground.get("style", "") == "panels"
	_ripples = island.ground.get("style", "") == "sand"
	_board = island.ground.get("style", "") == "board"
	_books = island.ground.get("style", "") == "books"
	_tent = island.ground.get("style", "") == "tent"

static var painted := true  ## off only in tests without a screen: painting takes seconds and nobody would see it

## Without `with_paint` it stays plain until paint() and then show_paint() are called.
func compute(with_paint := true) -> void:
	for i in 361:
		_edges.append(LevelPlan.edge(island, TAU * i / 360.0))
	_build_mesh()
	_shadows = _shadow_spots()
	_image = Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	_image.fill(Color(0.5, 0.5, 0.5, 0.0))
	if with_paint: paint()

func paint() -> void:
	if painted: _paint()

## Main thread only.
func show_paint() -> void:
	_mat.set_shader_parameter("baked", ImageTexture.create_from_image(_image))

## Puts the finished ground in the scene. Main thread only.
func add_to(parent: Node3D) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	_mat = mat
	mat.shader = Toy.TOY
	mat.set_shader_parameter("vertex_tint", true)
	mat.set_shader_parameter("rim", 0.15)
	mat.set_shader_parameter("has_baked", true)
	mat.set_shader_parameter("path_color", Color(island.colors.path))
	mat.set_shader_parameter("baked", ImageTexture.create_from_image(_image))
	mesh.surface_set_material(0, mat)
	var ground_node := LevelKit.place(parent, mesh, island.center)
	ground_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	LevelKit.place(ground_node, _shade(mat)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

	var body := StaticBody3D.new()
	body.position = island.center
	var ground := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(_solid)
	ground.shape = shape
	body.add_child(ground)
	for s: Vector3 in island.solids:
		if island.loose.has(s):
			continue
		var post := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = s.z
		cylinder.height = 4.0
		post.shape = cylinder
		post.position = Vector3(s.x, 2.0, s.y)
		body.add_child(post)
	parent.add_child(body)

## What throws its shadow: the sides as they are, and the flat top in as few pieces as its edge has.
func _shade(mat: Material) -> Mesh:
	var verts := PackedVector3Array()
	for i in range(0, _verts.size(), 3):
		if _uvs[i].x == -1.0: verts.append_array(_verts.slice(i, i + 3))
	for i in range(0, _solid.size(), 9):
		var up := Plane(_solid[i], _solid[i + 1], _solid[i + 2]).normal.y > 0.0
		verts.append_array([_solid[i], _solid[i + 1], _solid[i + 2]] if up else [_solid[i], _solid[i + 2], _solid[i + 1]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh

# --- Mesh ------------------------------------------------------------------------------

func _build_mesh() -> void:
	var colors: Dictionary = island.colors
	var seg := 48 if island.radius < 10.0 else 64
	var rings := 8 if island.radius < 10.0 else 11
	var grass := Color(colors.grass)
	for r in rings:
		for s in seg:
			var a0 := TAU * s / seg
			var a1 := TAU * (s + 1) / seg
			_quad(_rim(a0, float(r) / rings), _rim(a1, float(r) / rings), _rim(a0, float(r + 1) / rings), _rim(a1, float(r + 1) / rings),
				Vector3.UP, grass, 0.0 if _panels else 0.03, true)
	if _books:
		_build_stack(seg)
	else:
		_build_sides(seg)
	# Walking only needs the flat top and a short wall below it.
	for s in seg:
		var a := _rim(TAU * s / seg, 1.0)
		var b := _rim(TAU * (s + 1) / seg, 1.0)
		var down := Vector3.DOWN * 3.0
		_solid.append_array([Vector3.ZERO, b, a, a, b, a * 0.94 + down, b, b * 0.94 + down, a * 0.94 + down])

func _build_sides(seg: int) -> void:
	var colors: Dictionary = island.colors
	# Sides: a grass lip that drips like icing, soil, then rock narrowing to a point.
	var lip := Color(colors.lip)
	var layers := [[0.0, 1.0, lip], [-0.28, 1.03, lip], [-0.6, 1.035, lip.darkened(0.16)], [-0.7, 0.975, Color(colors.soil[0])],
		[-1.9, 0.94, Color(colors.soil[1])], [-3.3, 0.8, Color(island.ground.rock[0])], [-5.5, 0.58, Color(island.ground.rock[1])], [-8.0, 0.32, Color(island.ground.rock[2])], [-11.0, 0.04, Color(island.ground.rock[3])]]
	var deep := clampf(island.radius / 13.0, 0.75, 1.15)
	var points := []
	for l in layers.size():
		var row := []
		for s in seg:
			var jitter := 1.0 if l < 3 or _panels else _rng.randf_range(0.94, 1.06)
			var p := _rim(TAU * s / seg, layers[l][1] * jitter)
			p.y = layers[l][0] * (deep if l > 3 else 1.0) + (_rng.randf_range(-0.35, 0.35) if l > 4 and not _panels else 0.0)
			if l == 2 and not _panels:
				p.y -= [0.0, 0.45, 0.1, 0.7][s % 4] * _rng.randf_range(0.5, 1.0)
			row.append(p)
		points.append(row)
	for l in layers.size() - 1:
		for s in seg:
			var n := (s + 1) % seg
			var out: Vector3 = points[l][s] + points[l][n]
			out.y = 0
			_quad(points[l][s], points[l][n], points[l + 1][s], points[l + 1][n], out, layers[l + 1][2], 0.04, false)

## Four books on top of each other, every one a little smaller and turned a little more. Between its two
## covers each shows its pages, except where the spine is.
func _build_stack(seg: int) -> void:
	var paper := Color("f0e2c0")
	var covers := [Color(island.colors.lip), Color(island.colors.soil[0]), Color(island.colors.soil[1]), Color(island.ground.rock[2])]
	var y := 0.0
	for b in 4:
		var wide: float = [1.0, 0.9, 0.74, 0.55][b]
		var thick: float = [2.3, 2.8, 2.4, 2.0][b]
		var turn: float = [0.0, 0.16, -0.12, 0.3][b]
		var spine := _rng.randf() * TAU
		var cover: Color = covers[b]
		var rows := [[0.0, 1.0 if b == 0 else 0.0, cover], [0.0, 1.0, cover], [-0.32, 1.012, cover], [-0.4, 1.0, cover.darkened(0.1)], [-0.42, 0.955, cover.darkened(0.3)]]
		var lines := 6
		for i in lines:
			var at := -0.42 - (thick - 0.84) * (i + 1.0) / lines
			rows.append([at, 0.955, paper.darkened([0.02, 0.13, 0.05][i % 3])])
		rows.append_array([[0.42 - thick, 1.0, cover.darkened(0.2)], [0.34 - thick, 1.012, cover.darkened(0.08)], [0.04 - thick, 1.0, cover.darkened(0.08)], [-thick, 0.985, cover.darkened(0.15)], [-thick, 0.02, cover.darkened(0.4)]])
		for l in range(1 if b == 0 else 0, rows.size() - 1):
			for s in seg:
				var a0 := TAU * s / seg
				var a1 := TAU * (s + 1) / seg
				var back := absf(angle_difference((a0 + a1) * 0.5, spine)) < 0.5
				var color: Color = rows[l + 1][2]
				var over: float = rows[l][1]
				var under: float = rows[l + 1][1]
				if back and l > 1 and l < rows.size() - 2:
					over = 1.012
					under = 1.012
					color = cover.darkened(0.06) if l % 4 else Color("c9973f")
				_quad(_lower(a0, over * wide, y + rows[l][0], turn), _lower(a1, over * wide, y + rows[l][0], turn), _lower(a0, under * wide, y + rows[l + 1][0], turn), _lower(a1, under * wide, y + rows[l + 1][0], turn),
					Vector3.UP if rows[l + 1][0] == rows[l][0] and l == 0 else Vector3.DOWN if l == rows.size() - 2 else LevelPlan.toward((a0 + a1) * 0.5), color, 0.0, false)
		y -= thick

func _lower(angle: float, scale_by: float, y: float, turn: float) -> Vector3:
	return _rim(angle, scale_by).rotated(Vector3.UP, turn) + Vector3.UP * y

func _rim(angle: float, scale_by: float) -> Vector3:
	return LevelPlan.rim(island, angle, scale_by)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, color: Color, vary: float, top: bool) -> void:
	_tri(a, b, c, out, color, vary, top)
	_tri(b, d, c, out, color, vary, top)

func _tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, color: Color, vary: float, top: bool) -> void:
	var normal := Plane(a, b, c).normal
	if normal == Vector3.ZERO:
		return
	if normal.dot(out) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	var shade := _rng.randf_range(-vary, vary)
	var tinted := color.lightened(shade) if shade > 0 else color.darkened(-shade)
	for v: Vector3 in [a, b, c]:
		_verts.append(v)
		_normals.append(normal)
		_colors.append(tinted)
		# Only the top reads the painted texture; -1 tells the shader to skip it.
		_uvs.append(Vector2(v.x, v.z) / (island.radius * SPAN) + Vector2.ONE * 0.5 if top else Vector2(-1, -1))

# --- Paint -----------------------------------------------------------------------------

## Paints soft light into the ground once, while the level loads: cool contact shade under
## trees and rocks, warm pools around lamps, a bright rim, color patches and worn paths.
## Levels come from a seed, so this replaces lightmap files made in the editor.
func _paint() -> void:
	var r: float = island.radius
	var size := int(clampf(r * 20.0, 160.0, 336.0))
	var texel := r * SPAN / size
	var colors: Dictionary = island.colors
	# The texture multiplies the grass, so a patch is stored as "how to get there from grass".
	var grass := Color(colors.grass).srgb_to_linear()
	var other := Color(colors.patch).srgb_to_linear()
	var patch := Color(other.r / grass.r, other.g / grass.g, other.b / grass.b)
	var tones := ["cool", "warm", "rim", "shade", "glow"].map(func(k): return Color(island.ground[k][0], island.ground[k][1], island.ground[k][2]))
	var cool: Color = tones[0]
	var sunny: Color = tones[1]
	var bright: Color = tones[2]
	var dark: Color = tones[3]
	var lamplight: Color = tones[4]
	var shade := _stamp(size, texel, _shadows, 1.0)
	var glow := _stamp(size, texel, island.lights, 1.0)
	var path := _stamp_paths(size, texel)
	_stamp_motif(path, size, texel)
	var data := PackedByteArray()
	data.resize(size * size * 4)
	data.fill(128)
	var neon := Color(colors.get("neon", "ffffff")).srgb_to_linear()
	var trail := Color(colors.path).srgb_to_linear()
	var rough := 0.0 if _panels else 0.1 if _board or _books or _tent else 0.12 if island.kind == "arena" else 0.55      # the stage was painted with care
	for y in size:
		for x in size:
			var i := y * size + x
			var px := (x + 0.5 - size * 0.5) * texel
			var pz := (y + 0.5 - size * 0.5) * texel
			var from_center := sqrt(px * px + pz * pz)
			if from_center > r * 1.24:
				continue
			var out := from_center / _edges[int(fposmod(rad_to_deg(atan2(px, pz)), 360.0))]
			if out > 1.08:
				continue
			var wobble := _noise.get_noise_2d(px * 3.0, pz * 3.0)
			var warm := smoothstep(-0.15, 0.35, _noise.get_noise_2d(px * 0.8 + 40.0, pz * 0.8))
			var worn := smoothstep(0.35, 0.65, path[i] + wobble * rough) if not _panels else smoothstep(0.25, 0.75, path[i])
			var light := cool.lerp(sunny, warm)
			# Two-tone patches with a clear edge, as if dabbed on with a wide brush.
			var dab := smoothstep(0.10, 0.15, _noise.get_noise_2d(px * 1.5 - 90.0, pz * 1.5) + wobble * 0.12) * 0.55 * (1.0 - worn)
			if _panels:
				dab = _plate_tone(px, pz) * (1.0 - worn)
				light = light * (1.0 - 0.17 * _seam(px, pz) * (1.0 - worn * 0.45))
			if _board:
				dab = dab * 0.2 + _square_tone(px, pz, r - (1.0 - out) * r) * (1.0 - worn)
			if _tent:
				dab = dab * 0.18 + _canvas_tone(px, pz, out) * (1.0 - worn)
			if _books:
				dab = _land(px, pz) if colors.has("map") else dab * 0.5
				dab *= 1.0 - worn
			light = light * Color.WHITE.lerp(patch, dab)
			if _books:
				var line := _tooling(px, pz, out, r) * (1.0 - worn)
				light = light * (1.0 + 0.55 * line)
				if colors.has("map"):
					light = light * (1.0 + 0.35 * _chart(px, pz) * (1.0 - worn))
			if _ripples:
				light = light * (1.0 + _ripple(px, pz, wobble) * (1.0 - worn))
			light = light.lerp(bright, smoothstep(0.9, 1.0, out) * 0.7)
			# A darker line where the path meets the grass.
			light = light * (1.0 - 0.22 * smoothstep(0.05, 0.4, worn) * smoothstep(0.95, 0.6, worn))
			if _panels:
				# Neon runs along the path's edge and, away from the middle, along some seams.
				var line := smoothstep(0.1, 0.4, worn) * smoothstep(0.9, 0.6, worn)
				line = maxf(line, _circuit(px, pz) * smoothstep(0.45, 0.6, out) * (1.0 - worn) * 0.8)
				var base := Color.WHITE.lerp(patch, dab) * grass
				base = base.lerp(trail, worn)
				light = light.lerp(Color(neon.r / base.r, neon.g / base.g, neon.b / base.b), line * 0.85)
			light = light.lerp(dark, shade[i] * 0.9)
			light = light.lerp(lamplight, glow[i] * 0.55)
			data[i * 4] = clampi(int(light.r * 127.5), 0, 255)
			data[i * 4 + 1] = clampi(int(light.g * 127.5), 0, 255)
			data[i * 4 + 2] = clampi(int(light.b * 127.5), 0, 255)
			data[i * 4 + 3] = clampi(int(worn * 235.0), 0, 255)
	_image = Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)

## Waves in the sand, in patches: a soft shadow on one side of every crest and light on the other.
func _ripple(x: float, z: float, wobble: float) -> float:
	var here := smoothstep(-0.1, 0.25, _noise.get_noise_2d(x * 0.7 + 200.0, z * 0.7 - 70.0))
	var wave := sin((x * 0.55 + z * 0.84) * 7.0 + _noise.get_noise_2d(x * 1.2, z * 1.2) * 9.0 + wobble * 1.5)
	return here * (0.07 * smoothstep(0.2, 0.9, wave) - 0.1 * smoothstep(-0.3, -0.95, wave))

## Bright lines pressed into the cover: a thick and a thin one along the rim, and a knot in each corner.
func _tooling(x: float, z: float, out: float, r: float) -> float:
	var inward := (1.0 - out) * r
	var line := maxf(smoothstep(0.13, 0.06, absf(inward - 0.95)), smoothstep(0.09, 0.03, absf(inward - 1.3)))
	var a := fposmod(atan2(x, z) - island.turn, PI / 2.0) - PI / 4.0
	var corner := Vector2(a * out * r, inward - 2.3)
	return maxf(line, maxf(smoothstep(0.1, 0.04, absf(corner.length() - 0.62)), smoothstep(0.3, 0.22, absf(corner.x) + absf(corner.y))))

## An atlas has land on it: 1 = land, 0 = sea.
func _land(x: float, z: float) -> float: return smoothstep(0.03, 0.07, _noise.get_noise_2d(x * 1.1 + 70.0, z * 1.1 - 30.0))

## The bright line along its coast, and a fainter net of degrees.
func _chart(x: float, z: float) -> float:
	var coast := smoothstep(0.035, 0.015, absf(_noise.get_noise_2d(x * 1.1 + 70.0, z * 1.1 - 30.0) - 0.05))
	var net := minf(absf(x - roundf(x / 3.2) * 3.2), absf(z - roundf(z / 3.2) * 3.2))
	return maxf(coast, 0.5 * smoothstep(0.09, 0.03, net))

const SQUARE := 2.6        ## one square of the "board" style; the middle of the island is a corner

## Every other square is darker. Near the rim a thin line frames the board, and nothing lies outside it.
func _square_tone(x: float, z: float, from_middle: float) -> float:
	var r: float = island.radius
	var edge := r * (0.93 if island.kind == "arena" else 0.86)
	var line := smoothstep(0.16, 0.08, absf(from_middle - edge - 0.2))
	if from_middle > edge:
		return line
	return maxf(0.8 if posmod(floori(x / SQUARE) + floori(z / SQUARE), 2) == 0 else 0.0, line)

const WEDGES := 9          ## pairs of stripes around an island of the "tent" style; the great ring has two more

## Two tones of canvas like the roof of a tent seen from above: wedges, a swept ring in the middle, a seam near the rim.
func _canvas_tone(x: float, z: float, out: float) -> float:
	var many := WEDGES + (2 if island.kind == "arena" else 0)
	var along := fposmod((atan2(x, z) - island.turn) / TAU * many, 1.0)
	var soft := 0.05 / maxf(out, 0.12)
	var wedge := smoothstep(0.25 - soft * 0.5, 0.25 + soft * 0.5, absf(along - 0.5))
	var seam := smoothstep(0.022, 0.01, absf(out - 0.9))
	var middle := 0.34 if island.kind == "arena" else 0.2
	return maxf(maxf(wedge * 0.8 * smoothstep(middle, middle + 0.015, out), seam), 0.9 * smoothstep(0.016, 0.006, absf(out - middle)))

const PLATE := 2.8         ## width of one floor plate, for the "panels" style

## How much this plate has the second colour. Whole plates only, like tiles from two boxes.
func _plate_tone(x: float, z: float) -> float:
	return 0.7 if _noise.get_noise_2d(floorf(x / PLATE) * 7.3 - 90.0, floorf(z / PLATE) * 7.3) > 0.12 else 0.0

func _seam(x: float, z: float) -> float:
	var near := minf(absf(x - roundf(x / PLATE) * PLATE), absf(z - roundf(z / PLATE) * PLATE))
	return smoothstep(0.13, 0.05, near)

## Stretches of seam that are lit: long runs with gaps, different on every seam.
func _circuit(x: float, z: float) -> float:
	var row := roundf(x / PLATE)
	var column := roundf(z / PLATE)
	var down := smoothstep(0.12, 0.04, absf(x - row * PLATE)) * float(_noise.get_noise_2d(row * 31.0, floorf(z / PLATE) * 5.0) > 0.2)
	var across := smoothstep(0.12, 0.04, absf(z - column * PLATE)) * float(_noise.get_noise_2d(floorf(x / PLATE) * 5.0, column * 31.0 + 500.0) > 0.2)
	return maxf(down, across)

func _shadow_spots() -> Array:
	var spots := []
	for s: Vector3 in island.solids:
		spots.append(Vector3(s.x, s.y, s.z * 1.5 + 0.35))
	for tree in island.trees:
		spots.append(Vector3(tree.pos.x, tree.pos.z, tree.size * 0.58))
	for bush in island.bushes:
		spots.append(Vector3(bush.pos.x, bush.pos.z, bush.size * 1.1))
	return spots

## Soft round spots, strongest in the middle: x, z, radius.
func _stamp(size: int, texel: float, spots: Array, strength: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(size * size)
	for spot: Vector3 in spots:
		var cx := spot.x / texel + size * 0.5
		var cy := spot.y / texel + size * 0.5
		var reach := spot.z / texel
		for y in range(maxi(int(cy - reach), 0), mini(int(cy + reach) + 1, size)):
			for x in range(maxi(int(cx - reach), 0), mini(int(cx + reach) + 1, size)):
				var d := 1.0 - Vector2(x + 0.5 - cx, y + 0.5 - cy).length() / reach
				if d > 0.0:
					out[y * size + x] = maxf(out[y * size + x], d * d * strength)
	return out

func _stamp_paths(size: int, texel: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(size * size)
	var reach := 1.9 / texel
	for path: PackedVector2Array in island.paths:
		for i in path.size() - 1:
			var a := path[i] / texel + Vector2.ONE * size * 0.5
			var b := path[i + 1] / texel + Vector2.ONE * size * 0.5
			for y in range(maxi(int(minf(a.y, b.y) - reach), 0), mini(int(maxf(a.y, b.y) + reach) + 1, size)):
				for x in range(maxi(int(minf(a.x, b.x) - reach), 0), mini(int(maxf(a.x, b.x) + reach) + 1, size)):
					var p := Vector2(x + 0.5, y + 0.5)
					var d := 1.0 - p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) / reach
					if d > 0.0:
						out[y * size + x] = maxf(out[y * size + x], minf(d * 1.9, 1.0))
	return out

## The clearing in the middle: a round square, or the painted stage of the arena.
func _stamp_motif(path: PackedFloat32Array, size: int, texel: float) -> void:
	var r: float = island.radius
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5 - size * 0.5, y + 0.5 - size * 0.5) * texel
			var d := p.length()
			var v := 0.0
			match island.kind:
				"arena" when _board: v = 1.2 - d / 3.4       # the squares are the picture; only a spot for the master of the house
				"arena":
					# A big star inside a ring, like the lid of a music box.
					var points := 0.5 + 0.5 * cos(p.angle() * 8.0)
					v = maxf(1.0 - absf(d - r * 0.68) * 0.8, 1.0 - 1.4 * (d / (r * lerpf(0.2, 0.52, points)) - 0.75))
				"home": v = 1.45 - d / 5.0
				"start": v = 1.5 - d / 3.6
				"rest": v = 1.5 - d / 3.4
				"side": v = 1.4 - d / 3.0
				_: v = 1.4 - d / (r * 0.27)
			if _panels and island.kind != "arena":
				v = 0.5 + (v - 0.5) * 3.4      # as sharp an edge as the paths have
			path[y * size + x] = maxf(path[y * size + x], clampf(v, 0.0, 1.0))
