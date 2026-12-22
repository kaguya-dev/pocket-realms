class_name Realm
extends Node3D
## Builds the Floating Forest from a seed. Every player gets the same seed, so nothing
## about the level itself needs to be sent over the network.

const TREES := ["tree_single_A", "tree_single_B"]
const LEAVES := [Color("ff7fa6"), Color("ffb02e"), Color("2fc49a"), Color("2fc49a"), Color("8ed13f"), Color("ff8a5c")]
const ROCKS := ["rock_single_A", "rock_single_B", "rock_single_C", "rock_single_D"]

var rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var islands: Array = []     # {center, radius, wobble, exits: [angle]}

func build(realm_seed: int, only_main := false) -> void:
	rng.seed = realm_seed
	_noise.seed = realm_seed
	_noise.frequency = 0.09
	islands = [{"center": Vector3.ZERO, "radius": 13.0}]
	if not only_main:
		islands.append({"center": Vector3(-25, 0, 7), "radius": 8.0})
		islands.append({"center": Vector3(7, 0, -24), "radius": 7.5})
	for island in islands:
		island.wobble = [rng.randf() * TAU, rng.randf() * TAU]
		island.exits = []
	for i in range(1, islands.size()):
		_bridge(islands[0], islands[i])
	for island in islands:
		island.blobs = []
		_decorate(island)
		_ground(island)

func edge(island: Dictionary, angle: float) -> float:
	return island.radius * (1.0 + 0.06 * sin(angle * 3.0 + island.wobble[0]) + 0.04 * sin(angle * 7.0 + island.wobble[1]))

func _on_edge(island: Dictionary, angle: float, scale_by := 1.0) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle)) * edge(island, angle) * scale_by

# --- Ground --------------------------------------------------------------------------

func _ground(island: Dictionary) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 48
	# Grass top, in rings so each triangle can have its own shade.
	var fractions := [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
	for r in fractions.size() - 1:
		for s in seg:
			var a0 := TAU * s / seg
			var a1 := TAU * (s + 1) / seg
			_quad(st, _on_edge(island, a0, fractions[r]), _on_edge(island, a1, fractions[r]),
				_on_edge(island, a0, fractions[r + 1]), _on_edge(island, a1, fractions[r + 1]),
				Vector3.UP, Color("84cc48"), 0.03, island.radius)
	# Sides: grass lip, soil, then rock tapering to a point.
	var layers := [[0.0, 1.0, "a6dd4a"], [-0.55, 1.035, "7fbd38"], [-0.75, 0.97, "c98a4e"], [-1.8, 0.93, "b8743f"],
		[-3.2, 0.8, "a9677a"], [-5.5, 0.58, "8a5a86"], [-8.0, 0.32, "6c4c86"], [-11.0, 0.04, "513f7a"]]
	var depth: float = island.radius / 13.0
	var points := []
	for l in layers.size():
		var row := []
		for s in seg:
			var a := TAU * s / seg
			var jitter: float = 1.0 if l < 2 else 1.0 + rng.randf_range(-0.07, 0.07)
			var p := _on_edge(island, a, layers[l][1] * jitter)
			p.y = layers[l][0] * (depth if l > 2 else 1.0) + (rng.randf_range(-0.35, 0.35) if l > 3 else 0.0)
			row.append(p)
		points.append(row)
	for l in layers.size() - 1:
		for s in seg:
			var n := (s + 1) % seg
			var out: Vector3 = points[l][s] + points[l][n]
			out.y = 0
			_quad(st, points[l][s], points[l][n], points[l + 1][s], points[l + 1][n], out, Color(layers[l + 1][2]), 0.04)
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = Toy.TOY
	mat.set_shader_parameter("vertex_tint", true)
	mat.set_shader_parameter("rim", 0.15)
	mat.set_shader_parameter("has_baked", true)
	mat.set_shader_parameter("baked", _bake_light(island))
	mesh.material_override = mat
	mesh.position = island.center
	add_child(mesh)
	mesh.create_trimesh_collision()

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, color: Color, vary: float, baked_radius := 0.0) -> void:
	for tri in [[a, b, c], [b, d, c]]:
		var normal := Plane(tri[0], tri[1], tri[2]).normal
		if normal == Vector3.ZERO:
			continue
		if normal.dot(out) < 0.0:
			tri = [tri[0], tri[2], tri[1]]
			normal = -normal
		var shade := rng.randf_range(-vary, vary)
		var tinted := color.lightened(shade) if shade > 0 else color.darkened(-shade)
		for v in tri:
			st.set_normal(normal)
			st.set_color(tinted)
			# Only the top reads the baked light; -1 tells the shader to skip it.
			st.set_uv(Vector2(v.x, v.z) / (baked_radius * 2.4) + Vector2.ONE * 0.5 if baked_radius > 0.0 else Vector2(-1, -1))
			st.add_vertex(v)

## Paints soft light into the ground once, while the level loads: cool contact shade under
## trees and rocks, warm pools of light, a bright rim, and worn paths between the bridges.
## Levels come from a seed, so this replaces lightmap files made in the editor.
func _bake_light(island: Dictionary) -> ImageTexture:
	var size := 144
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r: float = island.radius
	var ends := []
	for angle: float in island.exits:
		ends.append(_on_edge(island, angle))
	for y in size:
		for x in size:
			var p := (Vector2(x + 0.5, y + 0.5) / size - Vector2.ONE * 0.5) * r * 2.4
			var from_center := p.length()
			if from_center > r * 1.15:
				image.set_pixel(x, y, Color(0.5, 0.5, 0.5, 0.0))
				continue
			var wobble := _noise.get_noise_2d(p.x * 3.0, p.y * 3.0)
			var warm := smoothstep(-0.15, 0.35, _noise.get_noise_2d(p.x * 0.8 + 40.0, p.y * 0.8))
			var light := Color(0.80, 0.90, 0.98).lerp(Color(1.12, 1.05, 0.86), warm)
			light = light.lerp(Color(1.18, 1.14, 0.90), smoothstep(0.9, 1.0, from_center / edge(island, atan2(p.x, p.y))) * 0.7)
			var shade := 0.0
			for blob: Vector3 in island.blobs:
				var d := p.distance_to(Vector2(blob.x, blob.y)) / blob.z
				if d < 1.0:
					shade = maxf(shade, (1.0 - d) * (1.0 - d) * 0.9)
			light = light.lerp(Color(0.34, 0.36, 0.66), shade)
			var path := 0.0
			for end: Vector3 in ends:
				var near := Geometry2D.get_closest_point_to_segment(p, Vector2.ZERO, Vector2(end.x, end.z))
				path = maxf(path, 1.0 - smoothstep(0.95, 1.45, p.distance_to(near) + wobble * 1.1))
			if r > 10.0:
				path = maxf(path, 1.0 - smoothstep(2.9, 3.4, from_center + wobble * 1.4))
			image.set_pixel(x, y, Color(light.r * 0.5, light.g * 0.5, light.b * 0.5, path * 0.92))
	return ImageTexture.create_from_image(image)

# --- Bridges -------------------------------------------------------------------------

func _bridge(a: Dictionary, b: Dictionary) -> void:
	var dir: Vector3 = (b.center - a.center).normalized()
	var angle := atan2(dir.x, dir.z)
	a.exits.append(angle)
	b.exits.append(wrapf(angle + PI, -PI, PI))
	var from: Vector3 = a.center + dir * (edge(a, angle) - 0.8)
	var to: Vector3 = b.center - dir * (edge(b, angle + PI) - 0.8)
	var length := from.distance_to(to)
	var root := Node3D.new()
	root.position = (from + to) / 2.0
	root.rotation.y = angle
	add_child(root)

	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.2, 0.4, length)
	shape.shape = box
	shape.position.y = -0.17
	body.add_child(shape)
	root.add_child(body)

	var wood := _solid(Color("f0a04b"))
	var dark := _solid(Color("d9573f"))
	var planks := int(length / 0.62)
	for i in planks:
		var z := -length / 2.0 + (i + 0.5) * length / planks
		var plank := _box(root, Vector3(3.2 + rng.randf_range(-0.2, 0.2), 0.16, 0.5), Vector3(0, -0.05, z), wood)
		plank.rotation.y = rng.randf_range(-0.04, 0.04)
	for side: float in [-1.6, 1.6]:
		_box(root, Vector3(0.12, 0.12, length), Vector3(side, 0.85, 0), dark)
		var rail := CollisionShape3D.new()
		var rail_box := BoxShape3D.new()
		rail_box.size = Vector3(0.2, 2.0, length - 0.8)
		rail.shape = rail_box
		rail.position = Vector3(side, 1.0, 0)
		body.add_child(rail)
		for i in 4:
			_box(root, Vector3(0.22, 1.3, 0.22), Vector3(side, 0.35, lerpf(-length / 2.0 + 0.2, length / 2.0 - 0.2, i / 3.0)), dark)

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	parent.add_child(node)
	return node

func _solid(color: Color) -> ShaderMaterial:
	return Toy.solid(color)

# --- Trees, rocks, grass -------------------------------------------------------------

func _decorate(island: Dictionary) -> void:
	var count := int(island.radius * 1.9)
	for i in count:
		var angle := wrapf(TAU * i / count + rng.randf_range(-0.12, 0.12), -PI, PI)
		if island.exits.any(func(e): return absf(angle_difference(e, angle)) < 3.2 / island.radius):
			continue
		# The camera looks from +X+Z, so keep that rim low to avoid hiding the action.
		var toward_camera := cos(angle - GameCamera.YAW)
		var pos := _on_edge(island, angle, rng.randf_range(0.84, 0.92))
		if toward_camera > 0.15:
			if rng.randf() < 0.45:
				_prop(island, ROCKS, pos, rng.randf_range(3.5, 6.0), 0.0)
		elif rng.randf() < 0.82:
			_prop(island, TREES, pos, rng.randf_range(3.6, 5.2), 0.45)
			if rng.randf() < 0.5:
				_prop(island, ROCKS, pos * 0.9 + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), rng.randf_range(3.0, 5.0), 0.0)
	_scatter(island, _tuft_mesh(), int(island.radius * island.radius * 2.2))
	_scatter(island, _flower_mesh(Color("fff3b0")), int(island.radius * 2.5))
	_scatter(island, _flower_mesh(Color("ff7eb0")), int(island.radius * 2.0))

func _prop(island: Dictionary, names: Array, pos: Vector3, size: float, solid_radius: float) -> void:
	var node: Node3D = load("res://assets/nature/%s.gltf" % names[rng.randi() % names.size()]).instantiate()
	node.position = island.center + pos
	node.scale = Vector3.ONE * size
	node.rotation.y = rng.randf() * TAU
	add_child(node)
	var is_tree := solid_radius > 0.0
	var leaves: Color = LEAVES[rng.randi() % LEAVES.size()]
	for m in Toy.paint(node, 0.0, 1.0, 0.09 if is_tree else 0.0, Color.WHITE if is_tree else Color("e0c4e8")):
		if is_tree:
			m.set_shader_parameter("leaves", leaves)
			m.set_shader_parameter("see_through", true)
	island.blobs.append(Vector3(pos.x, pos.z, size * (0.62 if is_tree else 0.36)))
	if is_tree:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = solid_radius
		cylinder.height = 4.0
		shape.shape = cylinder
		body.add_child(shape)
		body.position = island.center + pos + Vector3.UP * 2.0
		add_child(body)

func _scatter(island: Dictionary, mesh: Mesh, amount: int) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = amount
	for i in amount:
		var pos := _on_edge(island, rng.randf() * TAU, sqrt(rng.randf()) * 0.96)
		var turned := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
		multi.set_instance_transform(i, Transform3D(turned, island.center + pos))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _tuft_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var side := Vector3(cos(i * 1.9), 0, sin(i * 1.9))
		var across := side.cross(Vector3.UP) * 0.07
		for v: Vector3 in [side * 0.08 - across, side * 0.08 + across, side * 0.2 + Vector3.UP * 0.42]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mesh := st.commit()
	var mat: ShaderMaterial = _solid(Color("b4e052")).duplicate()
	mat.set_shader_parameter("sway", 1.0)
	mesh.surface_set_material(0, mat)
	return mesh

func _flower_mesh(color: Color) -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = 0.13
	mesh.height = 0.36
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = _solid(color)
	return mesh

# --- Sky and light -------------------------------------------------------------------

func add_atmosphere(with_clouds := true) -> void:
	# Late-afternoon light: a warm low sun, violet shade, and a pink light from behind
	# that gives every toy a bright edge.
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("ff9fae")
	sky_mat.sky_horizon_color = Color("ffe0b8")
	sky_mat.ground_horizon_color = Color("ffe0b8")
	sky_mat.ground_bottom_color = Color("9a86ea")
	sky_mat.sky_curve = 0.25
	sky_mat.ground_curve = 0.35
	sky_mat.sun_angle_max = 0.0
	var env := Environment.new()
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9c93ea")
	env.ambient_light_energy = 0.8
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssao_light_affect = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -32, 0)
	sun.light_color = Color("ffd9a0")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.shadow_opacity = 0.9
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-25, 190, 0)
	back.light_color = Color("ff9ecb")
	back.light_energy = 0.3
	add_child(back)

	if with_clouds:
		for i in 18:
			var cloud: Node3D = load("res://assets/nature/cloud_%s.gltf" % ["big", "small"][i % 2]).instantiate()
			var a := TAU * i / 18.0 + rng.randf()
			cloud.position = Vector3(-6, rng.randf_range(-20, -12), -6) + Vector3(sin(a), 0, cos(a)) * rng.randf_range(16, 44)
			cloud.scale = Vector3.ONE * rng.randf_range(2.5, 5.0)
			cloud.rotation.y = rng.randf() * TAU
			add_child(cloud)
			Toy.paint(cloud, 0.0, 0.4, 0.0, Color("ffe9dc"))
			for part: MeshInstance3D in cloud.find_children("*", "MeshInstance3D", true, false):
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tw := cloud.create_tween().set_loops()
			tw.tween_property(cloud, "position:x", cloud.position.x + 6.0, 24.0).set_trans(Tween.TRANS_SINE)
			tw.tween_property(cloud, "position:x", cloud.position.x, 24.0).set_trans(Tween.TRANS_SINE)
		_floating_seeds()

func _floating_seeds() -> void:
	var seeds := CPUParticles3D.new()
	seeds.amount = 90
	seeds.lifetime = 10.0
	seeds.preprocess = 10.0
	seeds.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	seeds.emission_box_extents = Vector3(24, 1.4, 24)
	seeds.position = Vector3(-6, 1.6, -6)
	seeds.gravity = Vector3(0.15, 0.03, 0.1)
	seeds.initial_velocity_max = 0.5
	seeds.spread = 180.0
	seeds.mesh = Fx.ball(0.045, Toy.flat(Color("fff3c4")))
	seeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seeds)
