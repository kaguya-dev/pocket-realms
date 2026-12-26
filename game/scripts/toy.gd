class_name Toy
## Materials and props that give the game its toy-diorama look.

const TOY := preload("res://shaders/toy.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")
const FLAT := preload("res://shaders/flat.gdshader")
const LOOK := preload("res://shaders/look.gdshader")
const LOOK_OUTLINE := preload("res://shaders/look_outline.gdshader")
const CRAFT_TOY := preload("res://shaders/craft_toy.gdshader")
const CRAFT_INK := preload("res://shaders/craft_ink.gdshader")
const CRAFT := preload("res://shaders/craft.gdshader")
const STUFFS := preload("res://assets/craft/stuffs.png")
const PICTURES := preload("res://assets/craft/pictures.png")
const INK_WIDTH := 0.020            ## the same around everything; craft_ink.gdshader makes it a width on the screen
const BEND := 0.0042
## The mobile renderer paints solid things in the order of their shaders, near or far, without looking first what will be covered. So
## the order is ours: players (FIRST), enemies, props, scenery, then the ground and all else at 0. Nobody sees a difference.
const FIRST := -40

static var _shared := {}
static var _flats := {}
static var _scenes := {}
static var world_bends := false      ## for a film to put back what it found

## An imported model, kept in memory for good. Plain load() forgets a model once nobody uses it,
## and reading it from disk again takes long enough to notice when an enemy appears.
static func scene(path: String) -> PackedScene: return kept(path)

## Any other file that must not be read twice.
static func kept(path: String) -> Resource:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path]

static func solid(color: Color, rim := 0.55) -> ShaderMaterial:
	var key := "%s/%s" % [color.to_html(), rim]
	if not _shared.has(key):
		var m := ShaderMaterial.new()
		m.shader = TOY
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("rim", rim)
		_shared[key] = m
	return _shared[key]

static func flat(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FLAT
	m.set_shader_parameter("tint", color)
	return m

## The same, shared by everything of this colour. Don't change what you get.
static func shared_flat(color: Color) -> ShaderMaterial:
	if not _flats.has(color):
		_flats[color] = flat(color)
	return _flats[color]

## Repaints an imported model. Returns the new materials so callers can animate them.
static func paint(root: Node, outline := 0.0, bend := 1.0, sway := 0.0, tint := Color.WHITE) -> Array[ShaderMaterial]:
	var made := {}
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var old := mesh.get_active_material(i) as BaseMaterial3D
			if old == null:
				continue
			if not made.has(old):
				var m := ShaderMaterial.new()
				m.shader = TOY
				m.set_shader_parameter("tint", old.albedo_color * tint)
				m.set_shader_parameter("bend", bend)
				m.set_shader_parameter("sway", sway)
				m.set_shader_parameter("flash", Color(1, 1, 1, 0))
				if old.albedo_texture:
					m.set_shader_parameter("albedo_tex", old.albedo_texture)
					m.set_shader_parameter("has_texture", true)
				if old.emission_enabled:
					m.set_shader_parameter("tint", Color("ff9a3d"))
					m.set_shader_parameter("glow", 2.0)
				if outline > 0.0:
					var line := ShaderMaterial.new()
					line.shader = OUTLINE
					line.set_shader_parameter("width", outline)
					line.set_shader_parameter("bend", bend)
					m.next_pass = line
				made[old] = m
			mesh.set_surface_override_material(i, made[old])
	var out: Array[ShaderMaterial] = []
	out.assign(made.values())
	return out

## The material of a toy built from LookParts. dyes: see LookPlan.palette().
static func look(dyes: PackedColorArray, bend := 1.0, outline := 0.026) -> ShaderMaterial:
	if LookParts.crafted:
		var made := _crafted(CRAFT_TOY, bend, FIRST)
		made.set_shader_parameter("dyes", dyes)
		if outline > 0.0:
			ink(made, INK_WIDTH, bend, dyes)
		return made
	var line := ShaderMaterial.new()
	line.shader = LOOK_OUTLINE
	line.set_shader_parameter("width", outline)
	line.set_shader_parameter("bend", bend)
	line.set_shader_parameter("dyes", dyes)
	var m := ShaderMaterial.new()
	m.shader = LOOK
	m.set_shader_parameter("dyes", dyes)
	m.set_shader_parameter("bend", bend)
	m.next_pass = line
	return m

## Draws a thin brown-violet line around a handmade material. Its mesh needs LookParts' "o".
static func ink(around: ShaderMaterial, width := INK_WIDTH, bend := 1.0, dyes := PackedColorArray()) -> void:
	var line := ShaderMaterial.new()
	line.shader = CRAFT_INK
	line.set_shader_parameter("width", width)
	line.set_shader_parameter("bend", bend)
	line.set_shader_parameter("dyes", dyes if dyes else LookPlan.palette())
	line.render_priority = around.render_priority + 1
	around.next_pass = line

static func _crafted(shader: Shader, bend: float, order: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.render_priority = order
	m.set_shader_parameter("stuffs", STUFFS)
	m.set_shader_parameter("pictures", PICTURES)
	m.set_shader_parameter("bend", bend)
	return m

## The one material of all handmade scenery, enemies and weapons; every point knows what it is made of. See CraftThings.
## sway: leaves in the wind. leaves: their colour, for white
## foliage; in a MultiMesh put it into the custom data instead, and one material does for all colours. Don't change what you get.
static func craft(sway := 0.0, bend := 1.0, leaves := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var key := "craft/%s/%s/%s" % [sway, bend, leaves.to_html()]
	if not _shared.has(key):
		_shared[key] = craft_own(sway, bend, FIRST + 30)
		_shared[key].set_shader_parameter("leaves", leaves)
	return _shared[key]

## The same with the ink line, for things that matter in play: chests, crates, loot. The mesh needs LookParts' "o".
static func craft_inked() -> ShaderMaterial:
	if not _shared.has("craft_inked"):
		var m := craft_own(0.0, 1.0, FIRST + 20)
		ink(m)
		_shared["craft_inked"] = m
	return _shared["craft_inked"]

## The same for one thing alone, which may flash, glow or take another tint.
static func craft_own(sway := 0.0, bend := 1.0, order := FIRST + 10) -> ShaderMaterial:
	var m := _crafted(CRAFT, bend, order)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("flash", Color(1, 1, 1, 0))
	return m

## A few slow sparkles, for toys that wear a masterwork.
static func twinkle() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 5
	p.local_coords = true
	p.lifetime = 1.3
	p.preprocess = 1.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = 0.72
	p.direction = Vector3.UP
	p.spread = 20.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.35
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	p.position.y = 1.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pulse := Curve.new()
	for spot in [Vector2(0, 0), Vector2(0.35, 1), Vector2(1, 0)]:
		pulse.add_point(spot)
	p.scale_amount_curve = pulse
	if not _shared.has("twinkle"):
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 0.26
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/twinkle.gdshader")
		quad.material = m
		_shared["twinkle"] = quad
	p.mesh = _shared["twinkle"]
	return p

static func set_world_bend(on: bool) -> void:
	world_bends = on
	RenderingServer.global_shader_parameter_set("bend_amount", BEND if on else 0.0)

## How far the curved world has dropped at this spot. For things drawn without our shaders.
static func drop(pos: Vector3, center: Vector3) -> float:
	var d := Vector2(pos.x - center.x, pos.z - center.z)
	return d.length_squared() * BEND

## The wind-up key every toy carries on its back.
static func wind_up_key(color: Color) -> Node3D:
	var key := Node3D.new()
	var sculpted := CraftThings.dyed("toy_windup_key", color)
	if sculpted:
		var one := MeshInstance3D.new()
		one.mesh = sculpted
		key.add_child(one)
		return key
	var mat := solid(color, 0.9)
	var shaft := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.06
	rod.bottom_radius = 0.06
	rod.height = 0.45
	shaft.mesh = rod
	shaft.material_override = mat
	shaft.rotation.x = PI / 2
	shaft.position.z = 0.22
	key.add_child(shaft)
	for side: float in [-1.0, 1.0]:
		var lobe := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.09
		ring.outer_radius = 0.22
		ring.rings = 16
		ring.ring_segments = 8
		lobe.mesh = ring
		lobe.material_override = mat
		lobe.rotation.x = PI / 2
		lobe.position = Vector3(side * 0.2, 0, -0.02)
		key.add_child(lobe)
	return key
