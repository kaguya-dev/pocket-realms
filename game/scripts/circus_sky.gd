class_name CircusSky
extends LevelSky
## An evening under canvas: striped cloth far below, strings of bulbs, wandering spotlights. Balloons that nobody holds any more
## drift past, and paper bow ties flutter about.

const TIES := ["dc4640", "2ca59c", "f5b83c", "f083ab"]

func add_life(island: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in 1 if island.radius < 10.0 else 3:
		_add_tie(island.center + LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.6, 0.95)), Color(TIES[rng.randi() % 4]), rng.randf() * 90.0)
	for i in 2:
		var at := LevelPlan.rim(island, LevelPlan.UP + rng.randf_range(-1.2, 1.2), rng.randf_range(1.14, 1.34))
		var balloon := LevelKit.place(self, _balloon(rng.randi() % 4), island.center + at + Vector3.UP * rng.randf_range(0.6, 2.2))
		balloon.rotation.y = rng.randf() * TAU
		balloon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		realm.bob(balloon, rng.randf_range(0.3, 0.6))

static var _made := {}

static func _balloon(look: int) -> Mesh:
	if not _made.has(look):
		var color := Color(TIES[look])
		_made[look] = LevelKit.new().ball(0.5, Vector3.ZERO, color, 12, Vector3(1, 1.16, 1)).ball(0.1, Vector3(0.16, 0.26, 0.38), Color.WHITE, 6, Vector3(1, 1.4, 0.5)) \
			.lathe([[0.1, -0.7, color], [0.0, -0.56, color]], 6).box(Vector3(0.025, 1.5, 0.025), Vector3(0, -1.42, 0), CircusKit.CREAM, 0.002).mesh()
	return _made[look]

## A bow tie has two wings anyway.
func _add_tie(home: Vector3, color: Color, phase: float) -> void:
	var root := Node3D.new()
	add_child(root)
	for side: float in [-1.0, 1.0]:
		var wing := LevelKit.new()
		wing.quad(Vector3(0, 0, 0.04), Vector3(side * 0.3, 0, 0.17), Vector3(side * 0.3, 0, -0.17), Vector3(0, 0, -0.04), color, Vector3.UP)
		wing.ball(0.055, Vector3.ZERO, CircusKit.CREAM, 6).ball(0.035, Vector3(side * 0.18, 0.01, 0), CircusKit.CREAM, 5, Vector3(1, 0.4, 1))
		wing.node(root).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_butterflies.append([root, home + Vector3.UP * 0.4, phase])

func light_up(with_clouds := true) -> void:
	super(with_clouds)
	var env: Environment = find_children("*", "WorldEnvironment", false, false)[0].environment
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/circus_sky.gdshader")
	for paint in [["high", "35224f"], ["low", "6d2a55"], ["stripe", "93485f"], ["bulb", "ffdc92"], ["spot", "fff0c8"]]:
		sky_mat.set_shader_parameter(paint[0], Color(paint[1]))
	env.sky.sky_material = sky_mat
	env.ambient_light_color = Color("a898e0")
	env.ambient_light_energy = 0.7
	env.glow_intensity = 0.42
	var lights := find_children("*", "DirectionalLight3D", false, false)
	lights[0].light_color = Color("ffe0ae")
	lights[0].light_energy = 0.96
	lights[0].rotation_degrees = Vector3(-48, -34, 0)
	lights[1].light_color = Color("ff8fc0")
	lights[1].light_energy = 0.4

## For what stands behind the islands, see LevelSky.tones().
func tones() -> Array: return [Color("35224f"), Color("6d2a55"), 0.05, 0.75]

## Smoke of the last fireworks.
func _add_clouds() -> void:
	super()
	for layer in find_children("*", "MultiMeshInstance3D", false, false):
		layer.multimesh.mesh.surface_get_material(0).set_shader_parameter("tint", Color("b98ac4"))

## Confetti that has not come down yet.
func _floating_seeds() -> void:
	super()
	_seeds.amount = 60
	_seeds.mesh = Fx.ball(0.045, Toy.flat(Color("ffdc92")))
