class_name Realm
extends Node3D
## Builds the Floating Forest from a seed. Every player gets the same seed, so nothing
## about the level itself needs to be sent over the network. LevelPlan decides what goes where.

var plan: LevelPlan
var islands: Array:                     ## see LevelPlan
	get: return plan.islands if plan else []

var _spinners: Array = []               # [node, axis, speed]
var _bobbers: Array = []                # [node, height, how far, phase]
var _butterflies: Array = []            # [node, home, phase]
var _seeds: CPUParticles3D
var _time := 0.0

func build(realm_seed: int, only_main := false) -> void:
	plan = LevelPlan.new(realm_seed, only_main)
	# Painting the ground is slow arithmetic, so every island gets its own worker thread.
	var grounds := islands.map(func(island): return LevelGround.new(island, realm_seed))
	var job := WorkerThreadPool.add_group_task(func(i: int): grounds[i].compute(), grounds.size(), -1, true)
	var dressing := LevelDressing.new(self, realm_seed)
	for island in islands:
		dressing.dress(island)
		_add_butterflies(island, dressing.rng)
	for info in plan.bridges:
		dressing.bridge(info)
	if not only_main:
		_add_islets(dressing)
	WorkerThreadPool.wait_for_group_task_completion(job)
	for ground: LevelGround in grounds:
		ground.add_to(self)

## Keeps a node turning. Cheaper than a script on every windmill and pinwheel.
func spin(node: Node3D, axis: Vector3, speed: float) -> void:
	_spinners.append([node, axis, speed])

func bob(node: Node3D, amount: float) -> void:
	_bobbers.append([node, node.position.y, amount, randf() * TAU])

func _process(delta: float) -> void:
	_time += delta
	for s in _spinners:
		s[0].rotate_object_local(s[1], s[2] * delta)
	for b in _bobbers:
		b[0].position.y = b[1] + sin(_time * 0.7 + b[3]) * b[2]
	for f in _butterflies:
		_fly(f[0], f[1], _time + f[2])
	var cam := get_viewport().get_camera_3d() as GameCamera
	if _seeds and cam:
		_seeds.global_position = cam._focus + Vector3.UP * 1.6

# --- Small life ----------------------------------------------------------------------

func _add_butterflies(island: Dictionary, rng: RandomNumberGenerator) -> void:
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

## Tiny islands floating lower down beside the path, so the sky never looks empty.
func _add_islets(dressing: LevelDressing) -> void:
	var rng := dressing.rng
	for island in islands:
		for i in 9:
			var pos: Vector3 = island.center + LevelPlan.toward(rng.randf() * TAU) * (island.radius * 1.2 + rng.randf_range(5.0, 11.0))
			if _is_open_sky(pos, 5.0):
				dressing.islet(pos + Vector3.DOWN * rng.randf_range(2.5, 6.0), LevelPlan.PALETTES[island.palette])
				break

func _is_open_sky(pos: Vector3, room: float) -> bool:
	for island in islands:
		if island.center.distance_to(pos) < island.radius * 1.2 + room:
			return false
	for info in plan.bridges:
		if Geometry3D.get_closest_point_to_segment(pos, info.from, info.to).distance_to(pos) < room + 1.0:
			return false
	return true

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

## Two layers of clouds under the islands, each one MultiMesh drifting slowly as a whole.
func _add_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = plan.rng.seed if plan else 1
	var centers := islands.map(func(island): return island.center) if islands else [Vector3.ZERO]
	for kind: String in ["big", "small"]:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = LevelKit.model("nature/cloud_" + kind, Color(0, 0, 0, 0), Color("ffe9dc")).duplicate()
		var mat: ShaderMaterial = multi.mesh.surface_get_material(0).duplicate()
		mat.set_shader_parameter("bend", 0.4)
		multi.mesh.surface_set_material(0, mat)
		multi.instance_count = centers.size() * 5 + 6
		for i in multi.instance_count:
			var around: Vector3 = centers[i % centers.size()]
			var pos := around + LevelPlan.toward(rng.randf() * TAU) * rng.randf_range(14, 38) + Vector3.DOWN * rng.randf_range(12, 20)
			multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(2.5, 5.0)), pos))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var far := 7.0 if kind == "big" else -5.0
		var tw := node.create_tween().set_loops()
		tw.tween_property(node, "position:x", far, 30.0).set_trans(Tween.TRANS_SINE)
		tw.tween_property(node, "position:x", 0.0, 30.0).set_trans(Tween.TRANS_SINE)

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
