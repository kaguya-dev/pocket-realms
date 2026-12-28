class_name DesertSky
extends LevelSky
## A warm, late sun over paper dunes, with kites on the wind and wind-up crabs on the sand.

const KITES := [["22a99c", "fff0d2"], ["f2694a", "ffc53d"], ["ffc53d", "22a99c"], ["ff8fc0", "fff0d2"]]

var _crabs: Array = []                  # [node, home, phase]

func _process(delta: float) -> void:
	super(delta)
	for c in _crabs:
		_scuttle(c[0], c[1], _time + c[2])

# --- Small life ----------------------------------------------------------------------

func add_life(island: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in 1 if island.radius < 10.0 else 2:
		_add_kite(island.center + LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.75, 1.0)), KITES[rng.randi() % KITES.size()], rng.randf() * 90.0)
	if island.kind in ["home", "arena"]:
		return
	for i in 2:
		var spot := LevelPlan.rim(island, rng.randf() * TAU, 0.88)
		if LevelPlan.is_clear(island, spot, 1.0):
			var crab := _crab(Color("ff8a5c") if i else Color("36b8a8")).node(self, island.center + spot, LevelKit.tinted(true))
			crab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_crabs.append([crab, island.center + spot, rng.randf() * 90.0])

## A diamond of paper with a cross behind it and a tail of bows.
func _add_kite(home: Vector3, paint: Array, phase: float) -> void:
	var one := Color(paint[0])
	var two := Color(paint[1])
	var root := Node3D.new()
	add_child(root)
	var kit := LevelKit.new()
	var tips := [Vector3(0, 0, 0.62), Vector3(0.42, 0.05, 0.12), Vector3(0, 0, -0.6), Vector3(-0.42, 0.05, 0.12)]
	for i in 4:
		kit.tri(Vector3(0, 0.06, 0.12), tips[i], tips[(i + 1) % 4], one if i % 2 else two, Vector3.UP)
	kit.box(Vector3(0.03, 0.03, 1.2), Vector3(0, -0.01, 0), DesertKit.WOOD, 0.005).box(Vector3(0.82, 0.03, 0.03), Vector3(0, 0.0, 0.12), DesertKit.WOOD, 0.005)
	kit.node(root)
	var tail := LevelKit.new()
	for i in 5:
		var at := Vector3(sin(i * 1.3) * 0.1, 0, -0.32 - i * 0.3)
		for side: float in [-1.0, 1.0]:
			tail.tri(at, at + Vector3(side * 0.15, 0, 0.07), at + Vector3(side * 0.15, 0, -0.07), two if i % 2 else one, Vector3.UP)
		tail.box(Vector3(0.015, 0.015, 0.3), at + Vector3(0, 0, 0.15), DesertKit.CREAM, 0.002)
	tail.node(root, Vector3(0, 0, -0.3))
	for part: GeometryInstance3D in root.get_children():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_butterflies.append([root, home, phase])

func _fly(node: Node3D, home: Vector3, t: float) -> void:
	node.position = home + Vector3(sin(t * 0.5) * 2.2 + sin(t * 1.3) * 0.4, 3.6 + sin(t * 0.8) * 0.5, cos(t * 0.4) * 1.8)
	node.rotation = Vector3(-0.55 + sin(t * 1.1) * 0.12, GameCamera.YAW + PI + sin(t * 0.5) * 0.5, sin(t * 1.7) * 0.22)
	node.get_child(1).rotation.y = sin(t * 2.6) * 0.35

func _crab(color: Color) -> LevelKit:
	var kit := LevelKit.new().ball(0.17, Vector3(0, 0.14, 0), color, 8, Vector3(1.25, 0.7, 1.0))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.08, Vector3(side * 0.23, 0.17, 0.13), color.lightened(0.1), 6)
		kit.ball(0.035, Vector3(side * 0.07, 0.29, 0.1), Color.WHITE, 5).ball(0.018, Vector3(side * 0.07, 0.295, 0.13), DesertKit.INK, 4)
		for i in 3:
			kit.box(Vector3(0.14, 0.03, 0.03), Vector3(side * 0.24, 0.05, 0.06 - i * 0.07), color.darkened(0.15), 0.005)
	return kit

## Runs a little to one side, stops, waits, and runs back.
func _scuttle(node: Node3D, home: Vector3, t: float) -> void:
	var beat := fmod(t * 0.22, 1.0)
	var way := smoothstep(0.1, 0.22, beat) - smoothstep(0.6, 0.72, beat)
	var runs := (beat > 0.1 and beat < 0.22) or (beat > 0.6 and beat < 0.72)
	node.position = home + Vector3(way * 0.9, absf(sin(t * 22.0)) * 0.04 if runs else 0.0, way * 0.4)
	node.rotation.y = GameCamera.YAW + (sin(t * 30.0) * 0.12 if runs else 0.0)

# --- Sky and light -------------------------------------------------------------------

func light_up(with_clouds := true) -> void:
	super(with_clouds)
	var env: Environment = find_children("*", "WorldEnvironment", false, false)[0].environment
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sand_sky.gdshader")
	sky_mat.set_shader_parameter("high", Color("4fc4bd"))
	sky_mat.set_shader_parameter("middle", Color("a8e0c8"))
	sky_mat.set_shader_parameter("low", Color("ffd9a0"))
	sky_mat.set_shader_parameter("sun", Color("ffe08a"))
	sky_mat.set_shader_parameter("dune_far", Color("f3b98a"))
	sky_mat.set_shader_parameter("dune_near", Color("b8604c"))
	var view := Basis.from_euler(Vector3(GameCamera.PITCH, GameCamera.YAW, 0))
	sky_mat.set_shader_parameter("sun_dir", (view * Vector3(-0.44, 0.27, -1.0)).normalized())
	env.sky.sky_material = sky_mat
	env.ambient_light_color = Color("b0a8dc")
	env.ambient_light_energy = 0.72
	env.glow_intensity = 0.45
	env.adjustment_saturation = 1.06
	var lights := find_children("*", "DirectionalLight3D", false, false)
	lights[0].light_color = Color("ffdca4")
	lights[0].light_energy = 1.0
	lights[0].rotation_degrees = Vector3(-34, -40, 0)      # long shadows
	lights[1].light_color = Color("7fe6da")
	lights[1].light_energy = 0.32

func tones() -> Array: return [Color("a8e0c8"), Color("e8a880"), 0.46, 0.6]

func _add_clouds() -> void:
	super()
	for layer in find_children("*", "MultiMeshInstance3D", false, false):
		layer.multimesh.mesh.surface_get_material(0).set_shader_parameter("tint", Color("ffe6bc"))

## Grains of sand, carried along by the wind.
func _floating_seeds() -> void:
	super()
	_seeds.amount = 60
	_seeds.lifetime = 6.0
	_seeds.gravity = Vector3(0.7, 0.02, 0.25)
	_seeds.mesh = Fx.ball(0.035, Toy.flat(Color("fff0c0")))
