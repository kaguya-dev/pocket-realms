class_name LookPhotos
extends Node
## Photographs cosmetics, each thing by itself, large and well lit. Up to twenty stand side by side in front of
## one camera, so a whole shelf costs one picture. Keeps what it took.

signal photo_taken(key: String)

const COLUMNS := 5
const ROWS := 4
const CELL := 256                  ## pixels of one place in the picture
const FULL := 0.92                 ## how much of its place a thing fills
const BUILD_TIME := 4000           ## microseconds a frame for building, so that the page keeps gliding
## From where each kind is seen: turned to the side, tipped towards us.
const VIEWS := {"hat": [0.45, 0.16], "horns": [0.35, 0.10], "hair": [0.55, 0.08], "beard": [0.35, 0.0], "eyes": [0.12, 0.0], "mood": [0.12, 0.0],
	"face": [0.42, 0.08], "neck": [0.35, 0.30], "top": [0.35, 0.06], "legs": [0.5, 0.18], "cape": [PI - 0.5, 0.06], "back": [PI - 0.6, 0.10], "key": [PI - 0.7, 0.12], "pet": [0.55, 0.12], "foe": [0.4, 0.06],
	"height": [0.3, 0.04], "shape": [0.3, 0.04], "head_size": [0.3, 0.04]}
## Faces and clothes are framed by hand: a box on the toy, in its own size.
const BOXES := {"eyes": [Vector3(-0.42, 1.32, 0), Vector3(0.84, 0.62, 0)], "mood": [Vector3(-0.42, 1.20, 0), Vector3(0.84, 0.74, 0)],
	"top": [Vector3(-0.66, 0.28, -0.35), Vector3(1.32, 1.10, 0.7)], "legs": [Vector3(-0.42, -0.06, -0.24), Vector3(0.84, 0.66, 0.60)],
	"height": BODY, "shape": BODY, "head_size": BODY}
const BODY := [Vector3(-1.25, -0.05, -0.1), Vector3(2.5, 2.75, 0.2)]      ## the same for every size, so that small stays small
const DUMMY := Color("d8b48e")     ## the head of plain wood that shows hair and beards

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

## What was asked for last is wanted first: somebody is looking at it.
func order(part: String, choice: String) -> void:
	var key := "%s:%s" % [part, choice]
	if not key in _waiting and not _photos.has(key):
		_waiting.append(key)

func busy() -> bool: return not _waiting.is_empty()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	while true:
		await get_tree().process_frame
		if not _waiting.is_empty():
			var now := _waiting.slice(0, COLUMNS * ROWS)
			await _shoot(now)
			for key in now:
				_waiting.erase(key)
				photo_taken.emit(key)

func _shoot(keys: Array) -> void:
	var rows := ceili(keys.size() / float(COLUMNS))
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(COLUMNS, rows) * CELL
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	_light(view, rows)
	var began := Time.get_ticks_usec()
	for i in keys.size():
		var at := Vector3(i % COLUMNS - (COLUMNS - 1) / 2.0, (rows - 1) / 2.0 - i / COLUMNS, 0)
		_place(view, keys[i].get_slice(":", 0), keys[i].get_slice(":", 1), at)
		if Time.get_ticks_usec() - began > BUILD_TIME:
			await get_tree().process_frame
			began = Time.get_ticks_usec()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 2:                # until the poses are right
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	view.queue_free()
	var smaller := WorkerThreadPool.add_task(image.generate_mipmaps)      # takes longer than a frame has
	while not WorkerThreadPool.is_task_completed(smaller):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(smaller)
	var sheet := ImageTexture.create_from_image(image)
	for i in keys.size():
		var one := AtlasTexture.new()
		one.atlas = sheet
		one.region = Rect2(i % COLUMNS * CELL, i / COLUMNS * CELL, CELL, CELL)
		if keys[i].get_slice(":", 0) in ["eyes", "mood"]:      # only the face, without the head around it
			one.region = one.region.grow(-CELL * 0.18)
		_photos[keys[i]] = one

func _light(view: SubViewport, rows: int) -> void:
	for entry in [[Vector3(-34, 32, 0), Color("fff2dc"), 1.05], [Vector3(-10, -60, 0), Color("cfd8ff"), 0.35]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = entry[0]
		lamp.light_color = entry[1]
		lamp.light_energy = entry[2]
		view.add_child(lamp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows
	cam.position = Vector3(0, 0, 8)
	cam.far = 20.0
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d8ccf2")
	env.ambient_light_energy = 0.8
	cam.environment = env
	view.add_child(cam)

## Puts one thing at its place, turned to its good side and as large as fits.
func _place(view: Node, part: String, choice: String, at: Vector3) -> void:
	var holder := Node3D.new()
	view.add_child(holder)
	var seen: Array = VIEWS.get(part, [0.4, 0.1])
	var turned := Basis(Vector3.RIGHT, seen[1]) * Basis(Vector3.UP, seen[0])
	var thing := foe(choice, holder) if part == "foe" else _thing(part, choice)
	if thing == null:
		return
	if part != "foe":
		holder.add_child(thing)
	var box := AABB(BOXES[part][0], BOXES[part][1]) if BOXES.has(part) else _around(thing, thing.transform)
	if thing is PetLook:
		thing.animate(0.01)
		box = _around(thing, Transform3D.IDENTITY)
	var shown := Transform3D(turned, Vector3.ZERO) * box
	var zoom := FULL / maxf(maxf(shown.size.x, shown.size.y), 0.1)
	if part in ["eyes", "mood"]:
		zoom *= 0.64 / FULL
	holder.transform = Transform3D(turned.scaled(Vector3.ONE * zoom), at - shown.get_center() * zoom)
	for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false) + ([thing] if thing is MeshInstance3D else []):
		mesh.lod_bias = 8.0

## The strings and the cross high over a puppet would make it tiny in its picture.
static func foe(id: String, on: Node) -> CharacterVisual:
	var out := FoeModel.make(id, on)
	var dress: Object = out.get_meta("look") if out.has_meta("look") else null
	if dress and dress.has_method("show_strings"):
		dress.show_strings(false)
	return out

func _around(node: Node3D, to: Transform3D) -> AABB:
	var out := AABB()
	if node is MeshInstance3D and node.visible and node.mesh:
		out = to * node.mesh.get_aabb()
	for child in node.get_children():
		if child is Node3D and child.visible:
			var more := _around(child, to * child.transform)
			if more.size != Vector3.ZERO:
				out = out.merge(more) if out.size != Vector3.ZERO else more
	return out

func _thing(part: String, choice: String) -> Node3D:
	if part == "pet":
		return PetLook.new(choice)
	var look := Loadout.default_look()
	if part in LookBody.PARTS:
		look[part] = choice
		var whole := CharacterVisual.new()
		whole.setup_hero({"class": "guard", "look": look, "equip": {}}, 0.0)
		whole.loop("Idle")
		return whole
	look.hair = "none"
	look[part] = choice
	var plan := LookPlan.new({"look": look, "equip": {}})
	if part in ["top", "legs"]:
		return _dressed(look, plan.parts.filter(func(p): return p.begins_with("top_") or p.begins_with("arm_") if part == "top" else p.begins_with("leg_")))
	var dyes := plan.dyes
	var parts: Array = plan.parts.filter(func(p): return p.begins_with(part + "_"))
	var moved := plan.moved
	if part == "key":
		dyes[9] = GameData.look_color("key", look.key_color)
		parts = ["key_" + choice]
	elif part in ["hair", "beard", "eyes", "mood"]:
		parts.append("head")
		if part in ["hair", "beard"]:
			dyes[1] = DUMMY
	if plan.spins:
		parts.append("spin_cap")
		moved["spin_cap"] = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-10.2)), Vector3(0, 2.50, -0.125))
	var out := MeshInstance3D.new()
	out.mesh = LookParts.mesh(parts, moved, false)
	out.material_override = Toy.look(dyes, 0.0, 0.02 * clampf(out.mesh.get_aabb().size.length() / 2.0, 0.35, 1.2))
	var paint: ShaderMaterial = out.material_override
	paint.set_shader_parameter("glass", plan.glass)
	if part in ["hair", "beard"]:      # a head without a face of its own
		paint.set_shader_parameter("lids", Vector4(1, 1, 0, 0))
		paint.set_shader_parameter("brow_l", Vector4(9, 9, 0, 0))
		paint.set_shader_parameter("brow_r", Vector4(9, 9, 0, 0))
		paint.set_shader_parameter("mouth", Vector4(0, 9, 0.01, 0))
		paint.set_shader_parameter("blush", 0.0)
		paint.set_shader_parameter("stubble", 1.0 if choice == "stubble" else 0.0)
	elif part in ["eyes", "mood"]:
		var face: Array = LookLife.FACES[look.mood]
		for i in LookLife.GROUPS.size():
			paint.set_shader_parameter(LookLife.GROUPS[i], Vector4(face[i * 4], face[i * 4 + 1], face[i * 4 + 2], face[i * 4 + 3]))
		if look.eyes == "sleepy":
			paint.set_shader_parameter("lids", Vector4(0.44, 0.44, 0, 0))
		elif look.eyes == "sharp":
			paint.set_shader_parameter("lids", Vector4(0, 0, 0, 0.34))
		paint.set_shader_parameter("blush", face[20])
		paint.set_shader_parameter("eye_kind", LookLife.EYES.find(look.eyes))
	return out

## Clothes with nobody in them, hanging as they do on a toy that stands at ease.
func _dressed(look: Dictionary, parts: Array) -> Node3D:
	var toy := CharacterVisual.new()
	toy.setup_hero({"class": "guard", "look": look, "equip": {}}, 0.0)
	toy.loop("Idle")
	toy.key.visible = false
	for child in toy._skeleton.get_children():
		if child is MeshInstance3D:
			child.mesh = LookParts.mesh(parts)
	return toy
