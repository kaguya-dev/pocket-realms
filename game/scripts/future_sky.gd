extends LevelSky
## Neon Skyworks at dusk: pink on the horizon, deep blue below, stars, a ringed planet,
## and little delivery drones that draw light trails.

const D := preload("res://scripts/future_dressing.gd")
var _planet: Node3D

func _process(delta: float) -> void:
	super(delta)
	var cam := get_viewport().get_camera_3d() as GameCamera
	if _planet and cam:
		# Always equally far away, like something on the horizon.
		_planet.global_position = cam._focus

# --- Drones ----------------------------------------------------------------------------

func add_life(island: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in 2 if island.radius < 10.0 else 3:
		var color: Color = D.BULBS[rng.randi() % 4]
		if LookParts.crafted and CraftThings.has("scene_future_drone"):
			_flies(LevelKit.place(self, CraftFuture.bit("drone", 1.0, 0.0, color), Vector3.ZERO), island, rng)
			continue
		var kit := LevelKit.new()
		kit.ball(0.2, Vector3.ZERO, D.WHITE, 9, Vector3(1, 0.75, 1.15))
		kit.ball(0.09, Vector3(0, 0.0, 0.19), D.NAVY, 7).ball(0.04, Vector3(0.02, 0.03, 0.27), D.lit(D.CYAN), 5)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.24, 0.04, 0.06), Vector3(side * 0.25, 0.06, 0), D.GREY, 0.01)
			D._ring(kit, 0.13, 0.03, Vector3(side * 0.42, 0.08, 0), color, 10)
		# Its trail: beads of light, smaller and smaller.
		for bead in 4:
			kit.ball(0.085 - bead * 0.017, Vector3(0, 0.02, -0.42 - bead * 0.27), D.lit(color), 5)
		_flies(kit.node(self, Vector3.ZERO, D.plastic(false)), island, rng)

func _flies(node: GeometryInstance3D, island: Dictionary, rng: RandomNumberGenerator) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_butterflies.append([node, island.center + LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.6, 0.95)), rng.randf() * 90.0])

func _fly(node: Node3D, home: Vector3, t: float) -> void:
	var here := home + Vector3(sin(t * 0.5) * 2.6, 2.3 + sin(t * 1.3) * 0.25, cos(t * 0.5) * 2.0)
	var way := here - node.position
	if way.length_squared() > 0.000001:
		node.rotation = Vector3(0.12, atan2(way.x, way.z), -0.2)
	node.position = here

# --- Sky and light -------------------------------------------------------------------

func light_up(with_clouds := true) -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/neon_sky.gdshader")
	var env := Environment.new()
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8f98f4")
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssao_light_affect = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	# A soft peach sun going down, and a cool light from behind.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_color = Color("ffe2c4")
	sun.light_energy = 0.98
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
	back.light_color = Color("6fd6ff")
	back.light_energy = 0.32
	add_child(back)

	if with_clouds:
		_add_clouds()
		_hanging_stars()
		_add_planet()
		_floating_seeds()
		_seeds.mesh = Fx.ball(0.035, Toy.flat(Color("bff2ff")))
		_seeds.amount = 45

func tones() -> Array: return [Color(0.50, 0.42, 0.86), Color(0.17, 0.20, 0.53), 0.3, 0.8]

## Fewer and bluer clouds than over the forest, so the night shows between them.
func _add_clouds() -> void:
	super()
	for node in find_children("*", "MultiMeshInstance3D", false, false):
		var multi: MultiMesh = node.multimesh
		multi.visible_instance_count = ceili(multi.instance_count * 0.4)
		for m in multi.mesh.get_surface_count():
			multi.mesh.surface_get_material(m).set_shader_parameter("tint", Color("a99cf6"))

## Gold and white stars hung between the islands, like a mobile over a cot.
func _hanging_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = realm.plan.rng.seed if realm.plan else 1
	var centers := realm.islands.map(func(island): return island.center) if realm.islands else [Vector3.ZERO]
	var kit := LevelKit.new()
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var p := Vector3(sin(a), cos(a), 0) * (1.0 if i % 2 == 0 else 0.48)
		var q := Vector3(sin(b), cos(b), 0) * (0.48 if i % 2 == 0 else 1.0)
		for side: float in [-0.3, 0.3]:
			kit.tri(Vector3(0, 0, side), p, q, D.lit(Color("ffe08a")), Vector3(0, 0, side))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = CraftFuture.bit("star") if LookParts.crafted and CraftThings.has("scene_future_star") else kit.mesh(D.plastic(false))
	multi.instance_count = centers.size() * 7
	for i in multi.instance_count:
		var pos: Vector3 = centers[i % centers.size()] + LevelPlan.toward(rng.randf() * TAU) * rng.randf_range(19, 34) + Vector3.DOWN * rng.randf_range(7, 20)
		multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, GameCamera.YAW + rng.randf_range(-0.6, 0.6)).scaled(Vector3.ONE * rng.randf_range(0.35, 0.9)), pos))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _add_planet() -> void:
	_planet = Node3D.new()
	add_child(_planet)
	if LookParts.crafted and CraftThings.has("scene_future_planet"):
		_sculpted_planet()
		return
	var mat := ShaderMaterial.new()
	mat.shader = D.NEON
	mat.set_shader_parameter("bend", 0.0)
	mat.set_shader_parameter("glow", 0.35)
	var ahead := LevelPlan.toward(LevelPlan.UP)
	var right := ahead.cross(Vector3.UP)
	var body := LevelKit.new()
	var stripes := [Color("ffb08a"), Color("ff8fb0"), Color("ffd0a0"), Color("f078b8"), Color("ffb08a"), Color("ff9ec4")]
	var rows := []
	for i in 13:
		var a := PI * i / 12.0 - PI / 2.0
		rows.append([cos(a) * 13.0, sin(a) * 13.0, D.lit(stripes[i % 6])])
	body.lathe(rows, 28)
	for ring in [[17.5, 20.0, Color("ffe6b0")], [20.6, 22.6, Color("9fe6ff")]]:
		body.lathe([[ring[1], 0.0, D.lit(ring[2])], [ring[0], 0.0, D.lit(ring[2])]], 36)
	var node := body.node(_planet, ahead * 112.0 - right * 50.0 + Vector3.DOWN * 52.0, mat)
	node.rotation = Vector3(0.45, 0.0, 0.35)
	var moon := LevelKit.new().ball(4.5, Vector3.ZERO, D.lit(Color("bff0e0")), 16).node(_planet, ahead * 115.0 + right * 52.0 + Vector3.DOWN * 40.0, mat)
	for part: GeometryInstance3D in [node, moon]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = 200.0

## A stuffed ball with cardboard rings, and a pincushion for a moon. They shine a little by themselves, as it is night.
func _sculpted_planet() -> void:
	var ahead := LevelPlan.toward(LevelPlan.UP)
	var right := ahead.cross(Vector3.UP)
	var paint := Toy.craft_own(0.0, 0.0)
	paint.set_shader_parameter("glow", 0.3)
	for info: Array in [["planet", 13.0, ahead * 112.0 - right * 50.0 + Vector3.DOWN * 52.0, Vector3(0.45, 0.0, 0.35)], ["moon", 4.5, ahead * 115.0 + right * 52.0 + Vector3.DOWN * 40.0, Vector3(0.7, 0.0, 0.2)]]:
		var node := MeshInstance3D.new()
		node.mesh = CraftThings.mesh(["scene_future_" + info[0]])
		node.material_override = paint
		node.position = info[2]
		node.rotation = info[3]
		node.scale = Vector3.ONE * float(info[1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 200.0
		_planet.add_child(node)
