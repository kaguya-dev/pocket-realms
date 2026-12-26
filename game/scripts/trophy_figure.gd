class_name TrophyFigure
## Small figures of the bosses for the trophy shelf. Each is the real boss, standing still, melted into
## a single mesh: twenty of them on a shelf cost no more than twenty boxes. Made once per boss.

const TALL := 0.70               ## of a figure on the shelf
const WIDE := 0.74
const GOLDS := [Color("a8691c"), Color("e8a426"), Color("ffd25a"), Color("fff0b4")]
const POSE := 0.35               ## seconds into the idle animation

static var _made := {}           # boss, or boss + "/gold" -> Mesh

## `golden`: beaten on the highest difficulty.
static func of(boss: String, golden := false) -> Mesh:
	var id := boss + ("/gold" if golden else "")
	if not _made.has(id):
		_made[id] = _melt(boss, golden)
	return _made[id]

static func is_made(boss: String, golden: bool) -> bool: return _made.has(boss + ("/gold" if golden else ""))

static func _melt(boss: String, golden: bool) -> Mesh:
	return _melted(boss, golden)

static func _melted(boss: String, golden: bool) -> Mesh:
	var data: Dictionary = GameData.enemies()[boss]
	var visual := CharacterVisual.new()
	visual.process_mode = Node.PROCESS_MODE_DISABLED
	visual.visible = false
	(Engine.get_main_loop() as SceneTree).root.add_child(visual)
	visual.setup(data.scene, [], Color(data.look.key))
	FoeLook.dress(visual, data.look, boss)
	if data.has("dress"):
		var _look: Object = Toy.kept(data.dress).new(visual)
	elif boss == "boss":
		var _look := BossLook.new(visual)
	visual.anim.play("Idle_Combat" if visual.anim.has_animation("Idle_Combat") else visual.anim.get_animation_list()[0])
	visual.anim.seek(POSE, true)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for node: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if node.mesh == null or not _shown(node, visual):
			continue
		var to := _place(node, visual)
		for i in node.mesh.get_surface_count():
			_pour(node, i, to, verts, normals, colors, index)
	visual.free()
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
	var size := minf(TALL / box.size.y, WIDE / maxf(box.size.x, box.size.z * 0.85))
	var middle := box.get_center()
	verts = Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(-middle.x, -box.position.y, -middle.z) * size) * verts
	if golden:
		for i in colors.size():
			var light := clampf(colors[i].get_luminance(), 0.0, 1.0) * 2.99
			colors[i] = GOLDS[int(light)].lerp(GOLDS[mini(int(light) + 1, 3)], light - int(light))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	if LookParts.crafted:      # sculpted bosses have many corners: lighter versions for a shelf that is looked at from afar
		var whole := ImporterMesh.new()
		whole.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		whole.generate_lods(45.0, 60.0, [])
		return whole.get_mesh()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

static func _shown(node: Node3D, visual: Node3D) -> bool:
	var at: Node = node
	while at != visual:
		if at is Node3D and not at.visible:
			return false
		at = at.get_parent()
	return true

## Where a piece sits inside the toy. Bones are asked directly: what hangs on them only follows a frame later.
static func _place(node: Node3D, visual: Node3D) -> Transform3D:
	var to := Transform3D()
	var at: Node = node
	while at != visual:
		if at is BoneAttachment3D:
			var skeleton: Skeleton3D = at.get_parent()
			to = skeleton.get_bone_global_pose(skeleton.find_bone(at.bone_name)) * to
		elif at is Node3D:
			to = at.transform * to
		at = at.get_parent()
	return to

## Adds one surface, in the pose and the colours it has right now.
static func _pour(node: MeshInstance3D, surface: int, to: Transform3D, verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, index: PackedInt32Array) -> void:
	var paint := node.material_override if node.material_override else node.get_surface_override_material(surface) if node.get_surface_override_material(surface) else node.mesh.surface_get_material(surface)
	if paint is ShaderMaterial and paint.shader == Toy.OUTLINE:
		return
	var a := node.mesh.surface_get_arrays(surface)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	if node.skin and a[Mesh.ARRAY_BONES] != null:
		var skeleton: Skeleton3D = node.get_node(node.skeleton)
		var bones: Array[Transform3D] = []
		for i in node.skin.get_bind_count():
			var bone := node.skin.get_bind_bone(i)
			bones.append(skeleton.get_bone_global_pose(bone if bone >= 0 else skeleton.find_bone(node.skin.get_bind_name(i))) * node.skin.get_bind_pose(i))
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var each := b.size() / v.size()
		for i in v.size():
			var best := i * each
			for k in range(i * each + 1, i * each + each):
				if w[k] > w[best]:
					best = k
			v[i] = bones[b[best]] * v[i]
			n[i] = bones[b[best]].basis * n[i]
	var first := verts.size()
	var tilt := to.basis.inverse().transposed()
	verts.append_array(to * v)
	for one in n:
		normals.append((tilt * one).normalized())
	colors.append_array(_colors(paint as ShaderMaterial, a, v.size()))
	if a[Mesh.ARRAY_INDEX] != null:
		for i: int in a[Mesh.ARRAY_INDEX]:
			index.append(first + i)
	else:
		index.append_array(PackedInt32Array(range(first, first + v.size())))

static func _colors(paint: ShaderMaterial, a: Array, many: int) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(many)
	var tint: Variant = paint.get_shader_parameter("tint") if paint else null
	out.fill(tint if tint is Color else Color("bfe8ff") if paint and paint.shader.resource_path.ends_with("ice.gdshader") else Color("37a9c2"))      # screens are switched on
	if a[Mesh.ARRAY_COLOR] != null and (paint == null or paint.get_shader_parameter("vertex_tint") == true or not tint is Color):
		out = (a[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
		if paint and paint.get_shader_parameter("stuffs") != null:      # sculpted: its alpha names a dye, and soft shadows are kept beside the colours
			var soft: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			for i in many:
				out[i] = Color(out[i] * soft[i].x, 1.0)
	elif paint and paint.get_shader_parameter("has_texture") == true and a[Mesh.ARRAY_TEX_UV] != null:
		var picture := _picture(paint.get_shader_parameter("albedo_tex"))
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		for i in many:
			var at := Vector2i((uv[i] * Vector2(picture.get_size())).posmodv(Vector2(picture.get_size())))
			out[i] *= picture.get_pixelv(at)
	return out

static var _pictures := {}
static func _picture(from: Texture2D) -> Image:
	if not _pictures.has(from):
		var image := from.get_image()
		if image.is_compressed():
			image.decompress()
		_pictures[from] = image
	return _pictures[from]

## The boss as a node with an ink line.
static func node(boss: String, golden := false) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = of(boss, golden)
	out.material_override = _paint(golden)
	return out

static var _paints := {}
static func _paint(golden: bool) -> ShaderMaterial:
	if not _paints.has(golden):
		var paint: ShaderMaterial = LevelKit.tinted(false, 0.0, 0.22 if golden else 0.06, 1.2 if golden else 0.7).duplicate()
		paint.next_pass = FutureToy._ink(0.012)
		_paints[golden] = paint
	return _paints[golden]
