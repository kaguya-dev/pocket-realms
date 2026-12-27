class_name HiddenLine
extends Node
## A clean line around the part of a toy that stands behind something: a boss, a house, a tree.
##   HiddenLine.attach(visual, color, true)      your own toy: a clear line. false: a friend's, thinner and quieter
## It uses only `material_overlay` of the toy's meshes, so the toy's own materials don't know about it. The shader finds out by itself
## what is covered; may_hide() only spares the graphics card the work while nothing big stands between the toy and the camera.

const SHADER := preload("res://shaders/hidden_line.gdshader")
const SHADER_INK := preload("res://shaders/hidden_line_ink.gdshader")      ## for meshes with an ink line, which keep its normals as tangents
const INK := Color("1d1030")
## Whose -> [how far it reaches in 720ths of the picture's height, its strength], for the toy itself, the line and its dark edge.
## The first reaches a little out of the toy too: that fills small notches, so the line runs smoothly past frills and fingers.
const LOOKS := {"mine": [[1.6, 0.06], [4.5, 1.0], [6.0, 0.97]], "friend": [[1.2, 0.02], [3.2, 0.85], [4.3, 0.8]]}
const ORDER := {"mine": [0, 1, 2], "friend": [2, 3, 4]}      ## yours first, so a crowd doesn't cut it up; numbers and names come last
const LOOK_EVERY := 0.1       ## seconds; the area it looks at is wide enough for a sprint in between
const KEEP := 0.4             ## seconds without anything big before it rests
const DEEP := 12.0            ## metres toward the camera: what is 10 m high hides this much ground
const THIN := 0.32            ## the radius of lamps and posts: they hide nobody
const BODY_GAP := Vector2(1.5, 2.0)                           ## a toy's own sword or hat is never this far in front of it

var visual: CharacterVisual
var color := Color.WHITE
var mine := false
var _paints := {}            ## how a mesh is made -> its three materials
var _dressed: Array[MeshInstance3D] = []
var _held: Array = []
var _on := false
var _loud := false
var _next := 0.0
var _awake := 0.0
static var _area: PhysicsShapeQueryParameters3D

static func attach(to: CharacterVisual, its_color: Color, is_mine: bool) -> HiddenLine:
	var line := HiddenLine.new()
	line.visual = to
	line.color = its_color
	line.mine = is_mine
	to.add_child(line)
	return line

func _physics_process(delta: float) -> void:
	_next -= delta
	_awake -= delta
	if _next <= 0.0:
		_next = LOOK_EVERY
		if may_hide():
			_awake = KEEP

## Is there anything big on the camera's side of the toy? Says yes too often rather than too rarely.
func may_hide() -> bool:
	var world: Node = Net.world
	if world == null:
		return true
	var toward := LevelPlan.toward(GameCamera.YAW)
	var at := visual.global_position
	for foe: Enemy in world.enemies.values():
		if _is_before(foe, at, toward, 1.5 + foe.body_radius * 2.0):
			return true
	for thing: Node3D in get_tree().get_nodes_in_group("foe_things"):
		if not (thing is FoeMark or thing is FoeWave or thing is FoeVolley) and _is_before(thing, at, toward, DEEP):
			return true
	if not get_tree().get_nodes_in_group("ult_props").is_empty():
		return true
	if _area == null:
		_area = PhysicsShapeQueryParameters3D.new()
		_area.shape = BoxShape3D.new()
		_area.shape.size = Vector3(5.0, 1.8, DEEP)
		_area.collision_mask = 1
	_area.transform = Transform3D(Basis(Vector3.UP, GameCamera.YAW), at + toward * (DEEP / 2.0) + Vector3.UP * 1.6)      # above the ground
	for hit in visual.get_world_3d().direct_space_state.intersect_shape(_area, 12):
		var body: CollisionObject3D = hit.collider
		var post := body.shape_owner_get_shape(body.shape_find_owner(hit.shape), 0) as CylinderShape3D
		if post == null or post.radius > THIN:
			return true
	return false

static func _is_before(thing: Node3D, at: Vector3, toward: Vector3, wide: float) -> bool:
	var to := (thing.global_position - at) * Vector3(1, 0, 1)
	return to.dot(toward) > -2.0 and to.dot(toward) < DEEP and absf(to.cross(toward).y) < wide

func _process(_delta: float) -> void:
	# Films and photos have cameras of their own, and nobody to lose sight of.
	var on: bool = _awake > 0.0 and Settings.get_value("hidden_line") and visual.is_visible_in_tree() and not Cinema.is_on() and get_viewport().get_camera_3d() is GameCamera
	if on != _on or on and visual._held != _held:
		_on = on
		_dress()
	if not on:
		return
	var lies := visual.life != null and visual.life.lying
	if (mine or lies) != _loud:      # a friend who fell must be found
		_loud = not _loud
		_mix()
	for three in _paints.values():
		for paint: ShaderMaterial in three:
			paint.set_shader_parameter(&"spot", visual.global_position)
			paint.set_shader_parameter(&"tall", visual.top() * (0.3 if lies else 0.85))
			paint.set_shader_parameter(&"drag", visual._drag)

func _dress() -> void:
	for mesh in _dressed:
		if is_instance_valid(mesh):
			mesh.material_overlay = null
	_dressed.clear()
	_held = visual._held.duplicate()
	if not _on:
		return
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh is ArrayMesh or mesh.is_queued_for_deletion():      # the string of a bow is too thin to matter
			continue
		mesh.material_overlay = _paint(_make(mesh.mesh))[0]
		_dressed.append(mesh)
	_mix()

## How the mesh stores its loose cloth and its smooth normals. See LookParts.
static func _make(mesh: Mesh) -> int:
	if not mesh is ArrayMesh or mesh.get_surface_count() == 0:
		return 0
	var format := (mesh as ArrayMesh).surface_get_format(0)
	if format & Mesh.ARRAY_FORMAT_CUSTOM1:
		return 2
	return 1 if format & Mesh.ARRAY_FORMAT_CUSTOM0 and format & Mesh.ARRAY_FORMAT_TANGENT else 0

func _paint(make: int) -> Array:
	if not _paints.has(make):
		var three := []
		for i in 3:
			var paint := ShaderMaterial.new()
			paint.shader = SHADER_INK if make == 1 else SHADER
			paint.set_shader_parameter("make", make)
			if i == 0:
				paint.set_shader_parameter("gap", BODY_GAP)
			else:
				three[i - 1].next_pass = paint
			three.append(paint)
		_paints[make] = three
	return _paints[make]

func _mix() -> void:
	var whose := "mine" if _loud else "friend"
	var bright := color.lerp(Color.WHITE, 0.3) if _loud else color      # a blue line has to read on a blue boss, too
	for three in _paints.values():
		for i in 3:
			var paint: ShaderMaterial = three[i]
			paint.render_priority = ORDER[whose][i]
			paint.set_shader_parameter("grow", LOOKS[whose][i][0])
			paint.set_shader_parameter("paint", Color(INK if i == 2 else bright, LOOKS[whose][i][1]))

## One of each, drawn once while the iris is shut, for the graphics driver. See Warmup.
static func warm(stage: Node3D) -> void:
	for shader: Shader in [SHADER, SHADER_INK]:
		var ball := MeshInstance3D.new()
		ball.mesh = Fx.ball(0.2, Toy.solid(Color.WHITE))
		ball.material_overlay = ShaderMaterial.new()
		ball.material_overlay.shader = shader
		stage.add_child(ball)
