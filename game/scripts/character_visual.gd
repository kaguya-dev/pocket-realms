class_name CharacterVisual
extends Node3D
## A toy character: animations, held items, wind-up key, waddle, squash and hit flash.

var anim: AnimationPlayer
var key: Node3D
var waddle := 0.0          ## 0 = still, 1 = full waddle
var key_speed := 1.0

var _body := Node3D.new()  # squashes and waddles; this node itself only turns
var _materials: Array[ShaderMaterial] = []
var _held: Array[Node] = []
var _loop := ""
var _busy := false
var _flash_tween: Tween
var _squash := 0.0
var _squash_speed := 0.0
var _step := 0.0
var _sway := 0.0

func setup(scene_path: String, show_items: Array = [], key_color := Color("ffc53d"), bend := 1.0) -> void:
	add_child(_body)
	var model: Node3D = Toy.scene(scene_path).instantiate()
	_body.add_child(model)
	anim = model.find_child("AnimationPlayer", true, false)
	anim.animation_finished.connect(func(_n): _end_one_shot())
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if str(mesh.get_parent().name).to_lower().contains("handslot"):
			mesh.visible = str(mesh.name) in show_items
	_materials = Toy.paint(model, 0.026, bend)
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false)
	if skeleton and bend > 0.0:
		var back := BoneAttachment3D.new()
		back.bone_name = "chest"
		skeleton.add_child(back)
		key = Toy.wind_up_key(key_color)
		key.position = Vector3(0, 0.12, -0.72)
		back.add_child(key)

## Builds a player's toy from mixed parts, and puts their weapon in its hand.
func setup_hero(loadout: Dictionary, bend := 1.0) -> void:
	var kits := ["knight", "barbarian", "mage", "rogue"]
	var named: Dictionary = loadout.look
	var look := {"body": kits.find(named.top), "legs": kits.find(named.legs), "head": kits.find(named.top), "hat": kits.find(named.hat), "cape": kits.find(named.cape)}
	var heroes := GameData.heroes()
	setup(heroes[look.body].scene, [], GameData.look_color("key", named.key_color), bend)
	var skeleton: Skeleton3D = find_child("Skeleton3D", true, false)
	_swap_part(skeleton, look.head, look.body, ["Head"], bend)
	_swap_part(skeleton, look.legs, look.body, ["LegLeft", "LegRight"], bend)
	_swap_extra(skeleton, look.hat, look.body, ["Hat", "Helmet"], "head", bend)
	_swap_extra(skeleton, look.cape, look.body, ["Cape"], "chest", bend)
	hold(loadout.equip.get("weapon", {}), bend)

func _matches(node: Node, endings: Array) -> bool:
	return endings.any(func(e): return str(node.name).ends_with(e))

func _parts(root: Node, endings: Array) -> Array:
	return root.find_children("*", "MeshInstance3D", true, false).filter(func(m): return _matches(m, endings))

## All heroes share one skeleton, so a skinned part fits any of them.
func _swap_part(skeleton: Skeleton3D, from: int, body: int, endings: Array, bend: float) -> void:
	if from == body:
		return
	for old in _parts(self, endings):
		old.get_parent().remove_child(old)
		old.queue_free()
	var donor: Node = Toy.scene(GameData.heroes()[from].scene).instantiate()
	for part: MeshInstance3D in _parts(donor, endings):
		part.get_parent().remove_child(part)
		part.owner = null
		skeleton.add_child(part)
		part.skeleton = NodePath("..")
		_adopt(part, bend)
	donor.free()

func _swap_extra(skeleton: Skeleton3D, from: int, body: int, endings: Array, bone: String, bend: float) -> void:
	if from == body:
		return
	for old in _parts(self, endings):
		old.get_parent().remove_child(old)
		old.queue_free()
	if from < 0:
		return
	var donor: Node = Toy.scene(GameData.heroes()[from].scene).instantiate()
	for part: MeshInstance3D in _parts(donor, endings):
		var spot := part.transform
		part.get_parent().remove_child(part)
		part.owner = null
		var holder := BoneAttachment3D.new()
		holder.bone_name = bone
		skeleton.add_child(holder)
		holder.add_child(part)
		part.transform = spot
		if bone == "head":
			part.scale *= 1.13      # roomy enough for somebody else's hair
			part.position.y += 0.03
		_adopt(part, bend)
	donor.free()

func _adopt(part: Node3D, bend: float) -> void:
	var box := Node3D.new()      # paint() looks at children
	var home := part.get_parent()
	home.remove_child(part)
	box.add_child(part)
	_materials.append_array(Toy.paint(box, 0.026, bend))
	box.remove_child(part)
	home.add_child(part)
	box.free()

## Shifts the colours of clothes, never of the face.
func _dye(shift: float) -> void:
	if shift == 0.0:
		return
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var mat := mesh.get_surface_override_material(0) as ShaderMaterial
		if mat and not _matches(mesh, ["Head"]) and (_matches(mesh, ["Cape", "Hat", "Helmet", "Body", "ArmLeft", "ArmRight", "LegLeft", "LegRight"])):
			var own: ShaderMaterial = mat.duplicate()
			own.set_shader_parameter("dye", shift)
			mesh.set_surface_override_material(0, own)
			_materials.append(own)

## Shows the weapon's model in the right hand (and the other one, for pairs).
func hold(item: Dictionary, bend := 1.0) -> void:
	for old in _held:
		old.queue_free()
	_held.clear()
	if item.is_empty():
		return
	var kind: Dictionary = GameData.items()[item.id]
	var skeleton: Skeleton3D = find_child("Skeleton3D", true, false)
	for pair in [["model", "handslot.r"], ["offhand", "handslot.l"]]:
		if kind.has(pair[0]):
			var holder := BoneAttachment3D.new()
			holder.bone_name = pair[1]
			skeleton.add_child(holder)
			var model: Node3D = Toy.scene("res://assets/items/%s.gltf" % kind[pair[0]]).instantiate()
			holder.add_child(model)
			var mats := Toy.paint(holder, 0.02, bend, 0.0, Color.WHITE.lerp(Color(GameData.rarity(item.rarity).color), 0.35 if item.rarity > 0 else 0.0))
			for mat in mats:
				mat.set_shader_parameter("glow", 0.3)      # blades stay readable in shade
			_materials.append_array(mats)
			_held.append(holder)

func _process(delta: float) -> void:
	# A springy scale: squash on impact, then wobble back.
	_squash_speed += (-_squash * 420.0 - _squash_speed * 17.0) * minf(delta, 0.03)
	_squash += _squash_speed * minf(delta, 0.03)
	var s := clampf(_squash, -0.45, 0.45)
	_body.scale = Vector3(1.0 + s * 0.6, 1.0 - s, 1.0 + s * 0.6)
	_sway = lerpf(_sway, waddle, 1.0 - exp(-12.0 * delta))
	_step += delta * 13.0
	_body.position.y = absf(sin(_step)) * 0.16 * _sway
	_body.rotation.z = sin(_step) * 0.10 * _sway
	if key:
		key.rotation.z += delta * (1.2 + 9.0 * _sway) * key_speed

func squash(amount: float) -> void:
	_squash_speed += amount * 22.0

## Freezes the animation for a few frames so hits feel solid.
func hit_stop(time := 0.06) -> void:
	anim.speed_scale = 0.05
	await get_tree().create_timer(time).timeout
	anim.speed_scale = 1.0

## Looping base animation. Ignored while a one-shot plays, then picked up again.
func loop(animation: String, speed := 1.0) -> void:
	if _loop == animation:
		return
	_loop = animation
	if not _busy:
		_play_loop(speed)

func _play_loop(speed := 1.0) -> void:
	if _loop == "":
		return
	anim.get_animation(_loop).loop_mode = Animation.LOOP_LINEAR
	anim.play(_loop, 0.12, speed)

## Plays once, squeezed or stretched to last `seconds`.
func once(animation: String, seconds: float, hold := false) -> void:
	_busy = true
	anim.stop(true)
	anim.play(animation, 0.05, anim.get_animation(animation).length / seconds)
	if hold:
		_loop = ""

func _end_one_shot() -> void:
	if _busy and _loop != "":
		_busy = false
		_play_loop()

func flash(color := Color.WHITE, time := 0.16) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(a: float):
		for m in _materials:
			m.set_shader_parameter("flash", Color(color, a)), 0.9, 0.0, time)
