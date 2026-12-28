class_name FrozenSky
extends LevelSky
## Inside the velvet-blue lid: northern lights, falling snow and robins. The brass wheels deep below, which keep the
## whole world playing, are in BackdropThings.

var _notes: Array = []                  ## [node, home, phase]

func _process(delta: float) -> void:
	super(delta)
	for n in _notes:
		var t: float = _time * 0.45 + n[2]
		n[0].position = n[1] + Vector3(sin(t) * 0.9, 1.5 + sin(t * 1.9) * 0.4, cos(t * 0.8) * 0.9)
		n[0].rotation.z = sin(t * 2.3) * 0.25

# --- Small life ----------------------------------------------------------------------

func add_life(island: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in 2 if island.radius < 10.0 else 4:
		var home: Vector3 = island.center + LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.55, 0.92))
		if i % 2 == 0:
			_add_robin(home, rng.randf() * 90.0)
		else:
			_add_note(home, rng.randf() * 90.0, i % 4 == 1)

func _add_robin(home: Vector3, phase: float) -> void:
	var root := Node3D.new()
	add_child(root)
	var brown := Color("8a6f6a")
	for side: float in [-1.0, 1.0]:
		var wing := LevelKit.new()
		wing.quad(Vector3(0, 0, 0.08), Vector3(side * 0.2, 0, 0.1), Vector3(side * 0.36, 0, -0.08), Vector3(side * 0.06, 0, -0.12), brown.lightened(0.1), Vector3.UP)
		wing.node(root)
	var body := LevelKit.new().ball(0.13, Vector3.ZERO, brown, 8, Vector3(0.9, 0.9, 1.25))
	body.ball(0.105, Vector3(0, -0.02, 0.07), Color("ff6a45"), 8).ball(0.09, Vector3(0, 0.07, 0.12), brown.lightened(0.05), 7)
	body.lathe([[0.025, 0.0, Color("ffc53d")], [0.0, 0.07, Color("ffc53d")]], 4, Vector3(0, 0.03, 0.2))
	body.quad(Vector3(-0.05, 0.02, -0.14), Vector3(0.05, 0.02, -0.14), Vector3(0.07, 0.04, -0.32), Vector3(-0.07, 0.04, -0.32), brown.darkened(0.15), Vector3.UP)
	body.node(root)
	for part: GeometryInstance3D in root.get_children():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_butterflies.append([root, home, phase])

## A brass note that floats about by itself.
func _add_note(home: Vector3, phase: float, double: bool) -> void:
	var kit := LevelKit.new()
	for x: float in ([-0.13, 0.13] if double else [0.0]):
		kit.ball(0.085, Vector3(x, 0, 0), Color("ffd98a"), 7, Vector3(1.2, 0.85, 0.7)).box(Vector3(0.025, 0.36, 0.025), Vector3(x + 0.08, 0.18, 0), Color("ffd98a"), 0.0)
	if double:
		kit.box(Vector3(0.29, 0.06, 0.03), Vector3(0.08, 0.36, 0), Color("ffd98a"), 0.0)
	var node := kit.node(self, home, LevelKit.tinted(false, 0.0, 0.5))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.rotation.y = GameCamera.YAW
	_notes.append([node, home, phase])

# --- Sky and light -------------------------------------------------------------------

func light_up(with_clouds := true) -> void:
	super(with_clouds)
	var env: Environment = find_children("*", "WorldEnvironment", false, false)[0].environment
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/aurora_sky.gdshader")
	mat.set_shader_parameter("ahead", LevelPlan.toward(LevelPlan.UP))
	env.sky.sky_material = mat
	env.ambient_light_color = Color("8fb2ee")
	env.ambient_light_energy = 0.72
	env.glow_intensity = 0.55
	env.adjustment_saturation = 1.12
	var lights := find_children("*", "DirectionalLight3D", false, false)
	lights[0].light_color = Color("f2f0ff")      # a cold, clear winter noon
	lights[0].light_energy = 0.86
	lights[1].light_color = Color("ffb070")
	lights[1].light_energy = 0.42

func tones() -> Array: return [Color(0.30, 0.52, 0.78), Color(0.07, 0.13, 0.36), 0.18, 0.85]

func _add_clouds() -> void:
	super()
	for node in find_children("*", "MultiMeshInstance3D", false, false):
		var multi: MultiMesh = node.multimesh
		multi.visible_instance_count = (multi.instance_count + 1) / 2
		for m in multi.mesh.get_surface_count():
			multi.mesh.surface_get_material(m).set_shader_parameter("tint", Color("7fa4dc"))

## Snow, falling slowly and a little sideways.
func _floating_seeds() -> void:
	super()
	_seeds.amount = 110
	_seeds.lifetime = 7.0
	_seeds.preprocess = 7.0
	_seeds.emission_box_extents = Vector3(17, 3.0, 17)
	_seeds.gravity = Vector3(0.05, -0.16, 0.03)
	_seeds.initial_velocity_max = 0.35
	_seeds.position.y = 4.0
	_seeds.mesh = Fx.ball(0.05, Toy.flat(Color("ffffff", 0.9)))
