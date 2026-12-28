class_name LibrarySky
extends LevelSky
## After closing time: tall dark shelves, a round window with the moon in it, warm lamps. Little books have
## slipped off their shelves and flutter about, and paper stars hang on long threads.

const COVERS := ["3f9a7a", "4a78b8", "3f98a0", "e0b04a"]

func add_life(island: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in 1 if island.radius < 10.0 else 3:
		_add_book(island.center + LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.6, 0.95)), Color(COVERS[rng.randi() % 4]), rng.randf() * 90.0)
	# The threads end high above the picture, so nobody asks who holds them.
	for i in 2:
		var at := LevelPlan.rim(island, LevelPlan.UP + rng.randf_range(-1.2, 1.2), rng.randf_range(1.12, 1.3))
		var made := CraftThings.toy("l_star%d" % i)
		if made:
			var hung := HauntedKit.put(self, made, null, island.center + at + Vector3.UP * rng.randf_range(2.2, 4.0), false)
			hung.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
			continue
		var kit := LevelKit.new().box(Vector3(0.025, 9.0, 0.025), Vector3(0, 4.9, 0), LibraryKit.EDGE, 0.002)
		LibraryKit.star(kit, 0.5, Vector3.ZERO, Basis.IDENTITY, LibraryKit.GLOW if i else LibraryKit.PAPER)
		var star := kit.node(self, island.center + at + Vector3.UP * rng.randf_range(2.2, 4.0))
		star.rotation.y = GameCamera.YAW + rng.randf_range(-0.5, 0.5)
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A book whose covers are wings.
func _add_book(home: Vector3, color: Color, phase: float) -> void:
	var root := Node3D.new()
	add_child(root)
	for side: float in [-1.0, 1.0]:
		var made := CraftThings.toy("l_fly%d_%d" % [COVERS.find(color.to_html(false)), side])
		if made:
			HauntedKit.put(root, made, null, Vector3.ZERO, false)
			continue
		var wing := LevelKit.new().box(Vector3(0.32, 0.025, 0.46), Vector3(side * 0.17, -0.02, 0), color, 0.008).box(Vector3(0.28, 0.05, 0.4), Vector3(side * 0.15, 0.012, 0), LibraryKit.PAPER, 0.008)
		wing.node(root).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_butterflies.append([root, home + Vector3.UP * 0.4, phase])

func light_up(with_clouds := true) -> void:
	super(with_clouds)
	var env: Environment = find_children("*", "WorldEnvironment", false, false)[0].environment
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/library_sky.gdshader")
	for paint in [["high", "0d2436"], ["low", "17464e"], ["wood", "26404a"], ["lamp", "ffcf7a"], ["night", "142a5a"], ["moon", "f4f0d0"], ["book_a", "2f7a62"], ["book_b", "35568c"], ["book_c", "a8873f"]]:
		sky_mat.set_shader_parameter(paint[0], Color(paint[1]))
	var view := Basis.from_euler(Vector3(GameCamera.PITCH, GameCamera.YAW, 0))
	sky_mat.set_shader_parameter("moon_dir", (view * Vector3(0.46, 0.2, -1.0)).normalized())
	env.sky.sky_material = sky_mat
	env.ambient_light_color = Color("86a6d8")
	env.ambient_light_energy = 0.78
	env.glow_intensity = 0.55
	var lights := find_children("*", "DirectionalLight3D", false, false)
	lights[0].light_color = Color("ffdca4")
	lights[0].light_energy = 0.95
	lights[0].rotation_degrees = Vector3(-46, -36, 0)
	lights[1].light_color = Color("8fc4ff")
	lights[1].light_energy = 0.4

func tones() -> Array: return [Color("123040"), Color("1f525a"), 0.1, 0.8]

## Dust that nobody has disturbed for years.
func _add_clouds() -> void:
	super()
	for layer in find_children("*", "MultiMeshInstance3D", false, false):
		layer.multimesh.mesh.surface_get_material(0).set_shader_parameter("tint", Color("5f8c9c"))

func _floating_seeds() -> void:
	super()
	_seeds.amount = 50
	_seeds.mesh = Fx.ball(0.035, Toy.flat(Color("ffe6a8")))
