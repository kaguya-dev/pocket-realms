class_name TableSky
extends LevelSky
## Game night: a warm lamp in a berry-red room. Folded cards flap about, and pawns go for a walk.

const WINGS := [["fff2d8", "3f5f94"], ["fff2d8", "8a4a86"], ["f0c85a", "fff2d8"], ["7fc4d8", "fff2d8"]]
const STEPS := [Vector3(0, 0, 0), Vector3(0.8, 0, 0), Vector3(0.8, 0, 0.8), Vector3(0, 0, 0.8)]

var _walkers: Array = []                # [node, home, phase]

func _process(delta: float) -> void:
	super(delta)
	for w in _walkers:
		_walk(w[0], w[1], _time + w[2])

# --- Small life ----------------------------------------------------------------------

func add_life(island: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in 1 if island.radius < 10.0 else 3:
		_add_card(island.center + LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.6, 0.95)), WINGS[rng.randi() % WINGS.size()], rng.randf() * 90.0)
	if island.kind in ["home", "arena"]:
		return
	for i in 2:
		var spot := LevelPlan.rim(island, rng.randf() * TAU, 0.86)
		if LevelPlan.is_clear(island, spot, 1.3):
			var pawn := _handmade("walker_" + "ab"[i], self, island.center + spot)
			if pawn == null:
				pawn = TableKit.pawn(LevelKit.new(), 0.5, TableKit.BRASS if i else TableKit.SKY, Vector3.ZERO, 8).node(self, island.center + spot, LevelKit.tinted(true))
			pawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_walkers.append([pawn, island.center + spot, rng.randf() * 90.0])

## The sculpted piece, or null while there is none.
static func _handmade(name: String, on: Node3D, at: Vector3) -> MeshInstance3D:
	if not (LookParts.crafted and CraftThings.has("scene_table_" + name)): return null
	var node := CraftThings.node("scene_table_" + name)
	node.position = at
	on.add_child(node)
	return node

## A card folded down the middle, whose halves are wings.
func _add_card(home: Vector3, paint: Array, phase: float) -> void:
	var root := Node3D.new()
	add_child(root)
	for side: float in [-1.0, 1.0]:
		var half := _handmade("wing", root, Vector3.ZERO)
		if half:
			if side < 0.0: half.mesh = CraftThings.mesh_at("scene_table_wing", Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
			half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var wing := LevelKit.new().box(Vector3(0.3, 0.012, 0.42), Vector3(side * 0.15, 0, 0), Color(paint[0]), 0.004).box(Vector3(0.2, 0.014, 0.3), Vector3(side * 0.15, 0.002, 0), Color(paint[1]), 0.004)
		wing.node(root).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_butterflies.append([root, home, phase])

## One square at a time, around and around, with a little hop.
func _walk(node: Node3D, home: Vector3, t: float) -> void:
	var beat := t * 0.55
	var here := int(beat) % 4
	var go := smoothstep(0.72, 1.0, fmod(beat, 1.0))
	node.position = home + (STEPS[here] as Vector3).lerp(STEPS[(here + 1) % 4], go) + Vector3.UP * sin(go * PI) * 0.35

# --- Sky and light -------------------------------------------------------------------

func light_up(with_clouds := true) -> void:
	super(with_clouds)
	var env: Environment = find_children("*", "WorldEnvironment", false, false)[0].environment
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/table_sky.gdshader")
	for paint in [["high", "5b2446"], ["low", "9a3f58"], ["lamp", "ffc070"], ["shelf", "4a2434"], ["box_a", "3f5f94"], ["box_b", "4b8a72"], ["box_c", "c98a3e"]]:
		sky_mat.set_shader_parameter(paint[0], Color(paint[1]))
	var view := Basis.from_euler(Vector3(GameCamera.PITCH, GameCamera.YAW, 0))
	sky_mat.set_shader_parameter("lamp_dir", (view * Vector3(-0.44, 0.24, -1.0)).normalized())
	env.sky.sky_material = sky_mat
	env.ambient_light_color = Color("a794d6")
	env.ambient_light_energy = 0.74
	env.glow_intensity = 0.45
	var lights := find_children("*", "DirectionalLight3D", false, false)
	lights[0].light_color = Color("ffd8a2")
	lights[0].light_energy = 1.02
	lights[0].rotation_degrees = Vector3(-44, -38, 0)
	lights[1].light_color = Color("ff9ab4")
	lights[1].light_energy = 0.34

func tones() -> Array: return [Color("5b2446"), Color("9a3f58"), 0.1, 0.62]

## The steam of somebody's cocoa.
func _add_clouds() -> void:
	super()
	for layer in find_children("*", "MultiMeshInstance3D", false, false):
		layer.multimesh.mesh.surface_get_material(0).set_shader_parameter("tint", Color("e8b4b0"))

## Dust in the lamp light.
func _floating_seeds() -> void:
	super()
	_seeds.amount = 50
	_seeds.mesh = Fx.ball(0.035, Toy.flat(Color("ffe2b0")))
