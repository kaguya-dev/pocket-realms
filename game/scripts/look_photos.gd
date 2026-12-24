class_name LookPhotos
extends Node
## Photographs cosmetics on a plain toy, one at a time, and keeps the pictures.

signal photo_taken(key: String)

const SIZE := 176
const FRAMES := {"hat": "hat", "horns": "hat", "hair": "head", "beard": "head", "face": "head", "eyes": "head", "mood": "head", "neck": "head", "top": "body", "legs": "legs"}
const BEHIND := ["cape", "back", "key"]

static var _photos := {}
static var _studio: LookPhotos
var _waiting: Array[String] = []

static func photo(part: String, choice: String) -> Texture2D: return _photos.get("%s:%s" % [part, choice])

## The studio, or null where nothing can be drawn.
static func open() -> LookPhotos:
	if DisplayServer.get_name() == "headless":
		return null
	if not is_instance_valid(_studio):
		_studio = LookPhotos.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_studio)
	return _studio

func order(part: String, choice: String) -> void:
	var key := "%s:%s" % [part, choice]
	if not key in _waiting and not _photos.has(key):
		_waiting.append(key)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	while true:
		await get_tree().process_frame
		if not _waiting.is_empty():
			await _shoot(_waiting[0])
			photo_taken.emit(_waiting.pop_front())

func _shoot(key: String) -> void:
	var part := key.get_slice(":", 0)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(SIZE, SIZE)
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var look := Loadout.default_look()
	look[part] = key.get_slice(":", 1)
	if part == "pet":
		var pet := PetLook.new(look.pet)
		view.add_child(pet)
		pet.rotation.y = 0.55
		if pet.moves == "fly":
			pet.position.y = -0.42
		pet.animate(0.01)
	else:
		var toy := CharacterVisual.new()
		view.add_child(toy)
		toy.setup_hero({"class": "guard", "look": look, "equip": {}}, 0.0)
		toy.loop("Idle")
		toy.rotation.y = PI * 0.86 if part in BEHIND else 0.3
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 30, 0)
	sun.light_color = Color("fff0d0")
	view.add_child(sun)
	var frame: Array = LobbyCamera.FRAMES[FRAMES.get(part, "whole")] if not part in BEHIND else [1.2, 4.2]
	if part == "pet":
		frame = [0.34, 1.75]
	var cam := Camera3D.new()
	cam.fov = 26.0
	cam.position = Vector3(0, frame[0], frame[1] * 0.62 / 2.0 / tan(deg_to_rad(13.0)))
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8aef0")
	env.ambient_light_energy = 0.75
	cam.environment = env
	view.add_child(cam)
	for i in 3:                # until the pose is right
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.generate_mipmaps()
	_photos[key] = ImageTexture.create_from_image(image)
	view.queue_free()
