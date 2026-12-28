class_name LevelSky
extends Node3D
## Sky, light, clouds, drifting specks and little creatures of a world. Other worlds extend this
## and replace what they need; a child of the Realm, at the origin.

var realm: Realm
var _butterflies: Array = []            # [node, home, phase]
var _seeds: CPUParticles3D
var _time := 0.0

var backdrop: Backdrop                 ## what fills the space below and behind the islands

func _process(delta: float) -> void:
	_time += delta
	for f in _butterflies:
		_fly(f[0], f[1], _time + f[2])
	var cam := get_viewport().get_camera_3d() as GameCamera
	if _seeds and cam:
		_seeds.global_position = cam._focus + Vector3.UP * 1.6

# --- Small life ----------------------------------------------------------------------

## Little creatures over one island.
func add_life(island: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in 2 if island.radius < 10.0 else 4:
		var color: Color = [Color("ff9ecb"), Color("ffd84a"), Color("9fe8e0"), Color("fff6df")][rng.randi() % 4]
		var root := Node3D.new()
		add_child(root)
		for side: float in [-1.0, 1.0]:
			var wing := LevelKit.new()
			wing.quad(Vector3.ZERO, Vector3(side * 0.2, 0, 0.2), Vector3(side * 0.27, 0, 0.02), Vector3(side * 0.12, 0, -0.18), color, Vector3.UP)
			wing.node(root).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_butterflies.append([root, island.center + LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.4, 0.8)), rng.randf() * 90.0])

func _fly(node: Node3D, home: Vector3, t: float) -> void:
	var here := home + Vector3(sin(t * 0.7) * 1.8 + sin(t * 1.9) * 0.5, 1.2 + sin(t * 2.3) * 0.35, cos(t * 0.55) * 1.8)
	var way := here - node.position
	if way.length_squared() > 0.000001:
		node.rotation.y = atan2(way.x, way.z)
	node.position = here
	var flap := sin(t * 16.0) * 0.9
	node.get_child(0).rotation.z = -flap
	node.get_child(1).rotation.z = flap

# --- Sky and light -------------------------------------------------------------------

## Everything in the sky. Without clouds it is only the light, for the menu and the workshop.
func light_up(with_clouds := true) -> void:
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
	sun.directional_shadow_max_distance = 48.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var dress := func(): Settings.dress_light(env, sun)
	dress.call()
	Settings.changed.connect(dress)
	tree_exited.connect(func(): Settings.changed.disconnect(dress), CONNECT_ONE_SHOT)

	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-25, 190, 0)
	back.light_color = Color("ff9ecb")
	back.light_energy = 0.3
	add_child(back)

	if with_clouds:
		_add_clouds()
		_floating_seeds()

## Everything below and behind the islands, once the light is there.
func fill_up() -> void:
	backdrop = Backdrop.new(realm)
	add_child(backdrop)

## For the backdrop, which fades into this sky: its colours behind the upper and the lower part of the picture, and how
## steeply (0 = level, 1 = straight down) the camera looks where one begins to turn into the other, and where that ends.
func tones() -> Array: return [Color("ffe0b8"), Color("9a86ea"), -0.3, 0.9]

const CLOUD_SQUARE := 40.0       ## metres

## Two layers of clouds under the islands, each drifting slowly as a whole.
func _add_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = realm.plan.rng.seed if realm.plan else 1
	var centers := realm.islands.map(func(island): return island.center) if realm.islands else [Vector3.ZERO]
	var made: Script = LevelDressing.of(realm.plan.world) if realm.plan else null
	for kind: String in ["big", "small"]:
		var mesh: Mesh
		if made and made.has_method("cloud_mesh"):
			mesh = made.cloud_mesh(kind)
		else:
			mesh = LevelKit.model("nature/cloud_" + kind, Color(0, 0, 0, 0), Color("ffe9dc")).duplicate()
			var mat: ShaderMaterial = mesh.surface_get_material(0).duplicate()
			mat.set_shader_parameter("bend", 0.4)
			mesh.surface_set_material(0, mat)
		var places := {}          # square of the map -> its clouds, so that only those in view are drawn
		for i in centers.size() * 5 + 6:
			var around: Vector3 = centers[i % centers.size()]
			var pos := around + LevelPlan.toward(rng.randf() * TAU) * rng.randf_range(14, 38) + Vector3.DOWN * rng.randf_range(12, 20)
			places.get_or_add(Vector2i((Vector2(pos.x, pos.z) / CLOUD_SQUARE).floor()), []).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(2.5, 5.0)), pos))
		var layer: Array[MultiMeshInstance3D] = []
		for list: Array in places.values():
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = mesh
			multi.instance_count = list.size()
			for i in list.size(): multi.set_instance_transform(i, list[i])
			var group := MultiMeshInstance3D.new()
			group.multimesh = multi
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.extra_cull_margin = 8.0      # the world bends them down, into view
			add_child(group)
			layer.append(group)
		var far := 7.0 if kind == "big" else -5.0
		var drift := func(x: float):
			for group in layer: group.position.x = x
		var tw := create_tween().set_loops()
		tw.tween_method(drift, 0.0, far, 30.0).set_trans(Tween.TRANS_SINE)
		tw.tween_method(drift, far, 0.0, 30.0).set_trans(Tween.TRANS_SINE)

func _floating_seeds() -> void:
	_seeds = CPUParticles3D.new()
	_seeds.amount = 70
	_seeds.lifetime = 10.0
	_seeds.preprocess = 10.0
	_seeds.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_seeds.emission_box_extents = Vector3(17, 1.4, 17)
	_seeds.gravity = Vector3(0.15, 0.03, 0.1)
	_seeds.initial_velocity_max = 0.5
	_seeds.spread = 180.0
	_seeds.position.y = 1.6
	_seeds.mesh = Fx.ball(0.045, Toy.flat(Color("fff3c4")))
	_seeds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_seeds)
