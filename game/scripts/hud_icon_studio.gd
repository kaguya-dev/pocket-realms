class_name HudIconStudio
extends Node
## Photographs weapon models once, one per frame, and keeps the pictures for every icon.

signal photo_taken(id: String)

const SIZE := 192
## Some items share a model; a tint keeps them apart.
const TINTS := {"squire_blade": Color("ffd27a"), "crayon_staff": Color("ffb0d8"), "ruler_greatsword": Color("ffe9a0")}

static var _photos := {}
static var _studio: HudIconStudio
var _waiting: Array[String] = []

static func photo(id: String) -> Texture2D:
	return _photos.get(id)

## The studio itself, or null where nothing can be rendered.
static func open() -> HudIconStudio:
	if DisplayServer.get_name() == "headless":
		return null
	if not is_instance_valid(_studio):
		_studio = HudIconStudio.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_studio)
	return _studio

## Photographs every weapon now, so that loot in the middle of a fight costs nothing.
static func prepare() -> void:
	var studio := open()
	for id in GameData.items():
		if studio and GameData.items()[id].slot == "weapon" and photo(id) == null:
			studio.order(id)

func order(id: String) -> void:
	if not id in _waiting:
		_waiting.append(id)

func busy() -> bool: return not _waiting.is_empty()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	while true:
		if _waiting.is_empty():
			await get_tree().process_frame
		else:
			await _shoot(_waiting[0])
			photo_taken.emit(_waiting.pop_front())

func _shoot(id: String) -> void:
	await get_tree().process_frame      # later in a frame, the camera would not be in place yet
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(SIZE, SIZE)
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var kind: Dictionary = GameData.items()[id]
	if kind.moves == "bow":
		_place_bow(view, id)
	elif kind.has("offhand"):
		_place(view, kind.model, id, 0.62, Vector3(0, 0, 0.5), 0.86)
		_place(view, kind.offhand, id, -0.62, Vector3(0, 0, -0.5), 0.86)
	else:
		_place(view, kind.model, id, -PI / 4, Vector3.ZERO, 1.15)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_color = Color("fff0d0")
	sun.light_energy = 1.25
	view.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.0
	cam.position = Vector3(0, 0, 6)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4b8f0")
	env.ambient_light_energy = 0.8
	cam.environment = env
	view.add_child(cam)
	add_child(view)
	await RenderingServer.frame_post_draw
	var inked := _ink(view.get_texture())
	await RenderingServer.frame_post_draw
	var image := inked.get_texture().get_image()
	image.generate_mipmaps()
	_photos[id] = ImageTexture.create_from_image(image)
	view.queue_free()
	inked.queue_free()

func _ink(picture: Texture2D) -> SubViewport:
	var view := SubViewport.new()
	view.transparent_bg = true
	view.disable_3d = true
	view.size = Vector2i(SIZE, SIZE)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var rect := TextureRect.new()
	rect.texture = picture
	rect.material = ShaderMaterial.new()
	rect.material.shader = preload("res://shaders/hud_outline.gdshader")
	view.add_child(rect)
	add_child(view)
	return view

## Bows are sculpted, so there is no file to take a picture of.
func _place_bow(view: SubViewport, id: String) -> void:
	var item := {"id": id, "rarity": 0}
	var plan := LookPlan.weapon(item)
	var bow := MeshInstance3D.new()
	bow.mesh = LookParts.mesh(plan.left, {}, false)
	bow.material_override = Toy.look(plan.dyes, 0.0, 0.0)
	view.add_child(bow)
	bow.add_child(ArcherBow.new(item, null, 0.0))
	# Limbs from the lower left to the upper right, the band on the lower right.
	bow.transform = Transform3D(Basis(Vector3.BACK, -PI / 4.0) * Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)).rotated(Vector3.UP, 0.0), Vector3(-0.12, 0.08, 0)).scaled_local(Vector3.ONE * 1.12)

## Fits a model into the frame, so short and long things end up about as big.
func _place(view: SubViewport, model: String, id: String, turn: float, at: Vector3, fit: float) -> void:
	var tilt := Node3D.new()
	var file := "res://assets/items/%s.gltf" % model
	var sculpted := not ResourceLoader.exists(file)
	var thing: Node3D = _sculpted(id) if sculpted else Toy.scene(file).instantiate()
	tilt.add_child(thing)
	var mesh: MeshInstance3D = thing if sculpted else tilt.find_children("*", "MeshInstance3D", true, false)[0]
	var box := mesh.get_aabb()
	var zoom := fit * 2.0 / maxf(box.size.y + maxf(box.size.x - 0.4, 0.0) * 0.7, 1.0)
	thing.position = -box.get_center()
	tilt.rotation = Vector3(0, 0.3, turn)
	tilt.position = at
	tilt.scale = Vector3.ONE * zoom
	view.add_child(tilt)
	if not sculpted:
		Toy.paint(tilt, 0.0, 0.0, 0.0, TINTS.get(id, Color.WHITE))

## Weapons we made ourselves have no model file, only the parts your toy holds.
func _sculpted(id: String) -> MeshInstance3D:
	var plan := LookPlan.weapon({"id": id, "rarity": 0})
	var node := MeshInstance3D.new()
	node.mesh = LookParts.mesh(plan.right, {}, false)
	node.material_override = Toy.look(plan.dyes, 0.0, 0.0)
	return node
