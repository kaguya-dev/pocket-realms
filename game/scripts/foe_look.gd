class_name FoeLook
## Dresses enemies: weapons, coloured cloth and small animation helpers.

const CLOTH := ["Cloak", "Hood", "Cape", "Hat", "Helmet"]

## look: {cloth: colour, right/left: model names in assets/enemies}
static func dress(visual: CharacterVisual, look: Dictionary) -> void:
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if CLOTH.any(func(e): return str(mesh.name).ends_with(e)):
			var mat: ShaderMaterial = mesh.get_surface_override_material(0).duplicate()
			mat.set_shader_parameter("has_texture", false)
			mat.set_shader_parameter("tint", Color(look.cloth))
			mesh.set_surface_override_material(0, mat)
			visual._materials.append(mat)
	for hand in [["right", "handslot.r"], ["left", "handslot.l"]]:
		if look.has(hand[0]):
			var model: Node3D = Toy.scene("res://assets/enemies/%s.gltf" % look[hand[0]]).instantiate()
			on_bone(visual, hand[1]).add_child(model)
			visual._materials.append_array(Toy.paint(model.get_parent(), 0.024))

static func on_bone(visual: CharacterVisual, bone: String) -> BoneAttachment3D:
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	visual.find_child("Skeleton3D", true, false).add_child(holder)
	return holder

## Slowly winds up to the pose just before the blow, waits there, then strikes so the blow
## lands exactly after `seconds`. pose and hit are places in the animation, 0..1.
static func strike(visual: CharacterVisual, animation: String, seconds: float, pose: float, hit: float) -> void:
	var length := visual.anim.get_animation(animation).length
	var fast := (hit - pose) * length / 1.5
	visual.once(animation, seconds)
	visual.anim.play(animation, 0.1, pose * length / (seconds - fast))
	visual.squash(0.5)
	await visual.get_tree().create_timer(seconds - fast).timeout
	if is_instance_valid(visual) and visual.anim.current_animation == animation:
		visual.anim.play(animation, 0.1, 1.5)
		visual.squash(-0.9)

## Little stars circling over a dizzy head.
static func dizzy(foe: Node3D, seconds: float, height: float) -> void:
	var ring := Node3D.new()
	ring.position.y = height
	foe.add_child(ring)
	var size := 0.5 + height * 0.09
	for i in 4:
		var star := MeshInstance3D.new()
		star.mesh = Fx.ball(size * 0.24, Toy.solid(Color("ffd23f") if i % 2 else Color("fff6df"), 0.9))
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.position = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 4) * size * 1.3
		ring.add_child(star)
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "rotation:y", seconds * 5.5, seconds)
	tw.tween_property(ring, "scale", Vector3.ONE * 0.05, 0.2).set_delay(seconds - 0.2)
	tw.chain().tween_callback(ring.queue_free)
