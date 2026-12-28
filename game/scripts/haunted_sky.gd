class_name HauntedSky
extends LevelSky
## A clear Halloween night: a huge moon, cool light with a pumpkin-orange edge, bats and wisps.

var _wisps: Array = []                  # [node, home, phase]

func _process(delta: float) -> void:
	super(delta)
	for w in _wisps:
		var t: float = _time * 0.5 + w[2]
		w[0].position = w[1] + Vector3(sin(t) * 1.6 + sin(t * 2.7) * 0.3, 1.1 + sin(t * 1.7) * 0.4, cos(t * 0.8) * 1.6)

# --- Small life ----------------------------------------------------------------------

func add_life(island: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in 2 if island.radius < 10.0 else 4:
		var home: Vector3 = island.center + LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.55, 0.92))
		if i % 2 == 0:
			_add_bat(home, rng.randf() * 90.0)
		else:
			_add_wisp(home, rng.randf() * 90.0, i % 4 == 1)

func _add_bat(home: Vector3, phase: float) -> void:
	var root := Node3D.new()
	add_child(root)
	var fur := Color("57407f")
	for side: float in [-1.0, 1.0]:
		var wing := LevelKit.new()
		# Two scalloped fingers of skin on each side.
		wing.quad(Vector3.ZERO, Vector3(side * 0.24, 0, 0.17), Vector3(side * 0.27, 0, -0.1), Vector3(side * 0.08, 0, -0.1), fur, Vector3.UP)
		wing.tri(Vector3(side * 0.24, 0, 0.17), Vector3(side * 0.56, 0, 0.04), Vector3(side * 0.27, 0, -0.06), fur.lightened(0.1), Vector3.UP)
		wing.tri(Vector3(side * 0.5, 0, 0.06), Vector3(side * 0.56, 0, -0.16), Vector3(side * 0.36, 0, 0.0), fur.lightened(0.1), Vector3.UP)
		wing.node(root)
	var body := LevelKit.new().ball(0.11, Vector3.ZERO, fur.lightened(0.12), 7, Vector3(1, 1, 1.25))
	for side: float in [-1.0, 1.0]:
		body.lathe([[0.04, 0.0, fur], [0.0, 0.12, fur]], 4, Vector3(side * 0.06, 0.06, 0.07))
		body.ball(0.025, Vector3(side * 0.045, 0.05, 0.13), Color("ffd84a"), 4)
	body.node(root)
	for part: GeometryInstance3D in root.get_children():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_butterflies.append([root, home, phase])

func _add_wisp(home: Vector3, phase: float, green: bool) -> void:
	var color := Color("8dffc0") if green else Color("8fd0ff")
	var root := Node3D.new()
	add_child(root)
	for part in [LevelKit.new().lathe([[0.0, -0.12, color], [0.12, 0.0, color], [0.09, 0.1, color], [0.0, 0.32, color]], 6).node(root, Vector3.ZERO, LevelKit.tinted(false, 0.0, 1.2)),
			LevelKit.place(root, HauntedDressing.haze(color, 0.55, true))]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.get_child(1).scale = Vector3.ONE * 0.75
	_wisps.append([root, home, phase])

## Bats swing in wide, higher rounds than butterflies.
func _fly(node: Node3D, home: Vector3, t: float) -> void:
	var here := home + Vector3(sin(t * 0.9) * 3.0 + sin(t * 2.1) * 0.6, 2.9 + sin(t * 1.7) * 0.5, cos(t * 0.75) * 3.0)
	var way := here - node.position
	if way.length_squared() > 0.000001:
		node.rotation.y = atan2(way.x, way.z)
	node.position = here
	var flap := sin(t * 13.0) * 0.75
	node.get_child(0).rotation.z = -flap
	node.get_child(1).rotation.z = flap

# --- Sky and light -------------------------------------------------------------------

func light_up(with_clouds := true) -> void:
	super(with_clouds)
	var env: Environment = find_children("*", "WorldEnvironment", false, false)[0].environment
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/moon_sky.gdshader")
	sky_mat.set_shader_parameter("high", Color("5c4a9c"))
	sky_mat.set_shader_parameter("low", Color("231d54"))
	sky_mat.set_shader_parameter("moon", Color("fff0b8"))
	sky_mat.set_shader_parameter("crater", Color("e6c287"))
	var view := Basis.from_euler(Vector3(GameCamera.PITCH, GameCamera.YAW, 0))
	sky_mat.set_shader_parameter("moon_dir", (view * Vector3(-0.42, 0.24, -1.0)).normalized())
	env.sky.sky_material = sky_mat
	env.ambient_light_color = Color("a8a2dc")
	env.ambient_light_energy = 0.8
	env.glow_intensity = 0.6
	var lights := find_children("*", "DirectionalLight3D", false, false)
	lights[0].light_color = Color("e8e8ff")
	lights[0].light_energy = 1.08
	lights[1].light_color = Color("ff9a5c")
	lights[1].light_energy = 0.45

func tones() -> Array: return [Color("5c4a9c"), Color("231d54"), 0.25, 0.9]

func _add_clouds() -> void:
	super()
	if LookParts.crafted and realm.plan and realm.plan.world.scripts.has("craft"): return      # sculpted in the night's colours
	for layer in find_children("*", "MultiMeshInstance3D", false, false):
		layer.multimesh.mesh.surface_get_material(0).set_shader_parameter("tint", Color("5f5a9c"))

func _floating_seeds() -> void:
	super()
	_seeds.amount = 45
	_seeds.mesh = Fx.ball(0.045, Toy.flat(Color("d8ff8a")))
