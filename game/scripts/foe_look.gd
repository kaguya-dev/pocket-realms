class_name FoeLook
## Dresses enemies: weapons, coloured cloth and small animation helpers.

const CLOTH := ["Cloak", "Hood", "Cape", "Hat", "Helmet"]

## Where the keys of the handmade ones turn, in the rest pose. See tools/craft/sets/foes_forest_pivots.md.
const KEYS := {"minion": 0.88, "rogue": 0.90, "mage": 0.90, "warrior": 0.86}

## look: {cloth: colour, right/left: model names in assets/enemies}. kind: its name in enemies.json, for those that are handmade.
static func dress(visual: CharacterVisual, look: Dictionary, kind := "") -> void:
	if LookParts.crafted and KEYS.has(kind) and CraftThings.has("foe_" + kind):
		_handmade(visual, "foe_" + kind)
		return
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

## The sculpted enemy on the skeleton, animations and hit flashes it always had: one mesh for body and weapons, one for its key.
static func _handmade(visual: CharacterVisual, piece: String) -> void:
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		mesh.visible = false
	var bones: Skeleton3D = visual.find_child("Skeleton3D", true, false)
	var names := [piece] + ["_weapon", "_weapon_left", "_shield"].map(func(more): return piece + more).filter(CraftThings.has)
	visual._materials.assign([CraftThings.wear(names, bones)])
	if visual.key:
		new_key(visual, piece, Vector3(0, KEYS[piece.trim_prefix("foe_")], 0), visual._materials[0])

## The sculpted key instead of the usual one. on: what it rides on, if not the chest.
static func new_key(visual: CharacterVisual, piece: String, middle: Vector3, paint: Material, on: Node3D = null) -> void:
	var old := visual.key
	visual.key = part_on(on, piece + "_key", middle, middle, paint) if on else part(visual, piece + "_key", "chest", middle, paint)
	old.queue_free()

## One sculpted part that moves by itself and rides on a bone. Pieces lie in place in the rest pose; pivot is the spot in there
## that it turns around (tools/craft/sets/foes_forest_pivots.md). What comes back turns in the bone's own directions.
static func part(visual: CharacterVisual, piece: String, bone: String, pivot: Vector3, paint: Material) -> MeshInstance3D:
	var bones: Skeleton3D = visual.find_child("Skeleton3D", true, false)
	var rest := bones.get_bone_global_rest(bones.find_bone(bone))
	return part_on(on_bone(visual, bone), piece, pivot, rest.affine_inverse() * pivot, paint, rest.basis.orthonormalized().inverse())

static func part_on(on: Node3D, piece: String, pivot: Vector3, at: Vector3, paint: Material, turn := Basis()) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = CraftThings.mesh_at(piece, Transform3D(turn, Vector3.ZERO) * Transform3D(Basis(), -pivot))
	out.material_override = paint
	out.position = at
	out.lod_bias = 0.5
	on.add_child(out)
	return out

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
