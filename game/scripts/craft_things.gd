class_name CraftThings
## Handmade things that no player wears: scenery, enemies, props. Made by tools/craft/pack.py from every
## piece whose name is not one of LookParts. All of them share one material, see Toy.craft().

## As LookParts.FAR, for scenery: it stands further away and nobody studies it.
const FAR := [0.045, 0.16]

static var _all: LookParts
static var _meshes := {}
static var _skins := {}
static var _shades := {}
static var simple := true             ## false: every tree throws its own shadow, for comparisons
const COARSE := 0.14                  ## of the size of a thing: how close corners are one, in its shadow

static func all() -> LookParts:
	if _all == null:
		_all = load("res://assets/craft/things.res")
	return _all

static func has(name: String) -> bool: return all().has_piece(name)

## One mesh of one or more pieces, kept for good. bones: hangs on a skeleton, see skin().
static func mesh(names: Array, bones := false) -> ArrayMesh:
	var id := str(names, bones)
	if not _meshes.has(id):
		_meshes[id] = LookParts.joined(names.map(func(n): return all().piece(n)), names.map(func(_n): return null), bones, names.all(func(n): return all().piece(n).has("o")))
	return _meshes[id]

## One piece moved to another origin, kept for good. For parts that turn, see FoeLook.part().
static func mesh_at(name: String, to: Transform3D) -> ArrayMesh:
	var id := str(name, to)
	if not _meshes.has(id):
		_meshes[id] = LookParts.joined([all().piece(name)], [to], false, all().piece(name).has("o"))
	return _meshes[id]

## Shapes the old scripts throw or drop, that are part of a sculpted enemy: key -> [piece, where the hand holds it].
const HELD := {"pirate_anchor": ["boss_pirate_mallet", Vector3(-0.883, 1.049, 0)]}

## The sculpted stand-in for a shape that HauntedKit.once() or FutureToy.piece() would build: the piece `toy_KEY`, around the same
## origin. null: nobody has made it yet, so the old shape stays. This is how whole worlds of enemies are dressed, see WORLDS.md.
static func toy(key: String) -> Mesh:
	if not LookParts.crafted: return null
	var out: ArrayMesh
	if HELD.has(key) and has(HELD[key][0]):
		out = mesh_at(HELD[key][0], Transform3D(Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP).inverse(), Vector3.ZERO) * Transform3D(Basis(), -HELD[key][1]))
	elif has("toy_" + key):
		out = mesh(["toy_" + key])
	else:
		return null
	out.set_meta("handmade", true)
	return out

## A handmade material that lives beside an old one of the same toy and flashes with it; paint_for() finds it.
static func twin(old: ShaderMaterial, inked := true, glow := 0.0) -> ShaderMaterial:
	var out := Toy.craft_own()
	out.set_shader_parameter("glow", glow)
	if inked: Toy.ink(out)
	old.set_meta("handmade", out)
	return out

## How bright a toy shines, for its old material and the handmade twin alike.
static func shine(old: ShaderMaterial, strength: float) -> void:
	old.set_shader_parameter("glow", strength)
	if old.has_meta("handmade"): old.get_meta("handmade").set_shader_parameter("glow", strength)

## The colour of a handmade toy's lamps, whatever they were painted in. Its alpha is how much of that goes.
static func lamps(old: ShaderMaterial, color: Color) -> void:
	if old.has_meta("handmade"): old.get_meta("handmade").set_shader_parameter("glow_tint", color)

## What to paint a shape with: its old material, or for a sculpted one the twin of it.
static func paint_for(shape: Mesh, old: Material) -> Material:
	if shape == null or not shape.has_meta("handmade"): return old
	return old.get_meta("handmade") if old and old.has_meta("handmade") else Toy.craft_inked()

## Many pieces, each with its own place, as one mesh with this material inside. Not kept.
static func put_together(names: Array, where: Array, material: Material) -> ArrayMesh:
	var out := LookParts.joined(names.map(func(n): return all().piece(n)), where, false, false, FAR)
	out.surface_set_material(0, material)
	return out

## Pieces put together into one thing with an ink line that flies or falls through a fight. Kept for good; leaves: its dye.
static func thrown(names: Array, where: Array, leaves := Color(0, 0, 0, 0)) -> ArrayMesh:
	var id := str("thrown", names, where, leaves)
	if not _meshes.has(id):
		_meshes[id] = LookParts.joined(names.map(func(n): return all().piece(n)), where, false, true)
		var paint := Toy.craft_inked()
		if leaves.a > 0.0:
			paint = Toy.craft_own()
			paint.set_shader_parameter("leaves", leaves)
			Toy.ink(paint)
		_meshes[id].surface_set_material(0, paint)
	return _meshes[id]

## Round, bulky scenery: a shape with a third of the corners throws the same soft shadow.
static func casts_simply(name: String) -> bool:
	return simple and (name.begins_with("scene_") and ["_tree_", "_bush", "_rock_"].any(func(kind): return kind in name) or name in ["scene_forest_windmill", "scene_forest_mushrooms", "scene_forest_tower"])

## The lighter shape that throws the shadow of a mesh, kept for good: corners that lie close together become one of them, so the wind
## and the curve of the world move it like the thing itself. null when that would save little.
static func shade(whole: ArrayMesh) -> ArrayMesh:
	if not _shades.has(whole):
		var arrays := whole.surface_get_arrays(0)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var many: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var cell := whole.get_aabb().get_longest_axis_size() * COARSE
		var first := {}
		for i in v.size():
			var box := Vector3i((v[i] / cell).round())
			# Of the corners in a box the one furthest out stays, so nothing shrinks.
			if not first.has(box) or v[i].length_squared() > v[first[box]].length_squared(): first[box] = i
		var few := PackedInt32Array()
		var seen := {}
		var to := PackedInt32Array()
		to.resize(v.size())
		for i in v.size(): to[i] = first[Vector3i((v[i] / cell).round())]
		var kinds: Variant = arrays[Mesh.ARRAY_CUSTOM1]
		var before := 0
		var after := 0
		for i in range(0, many.size(), 3):
			if kinds is PackedByteArray and kinds[many[i] * 4 + 3] > 127: continue       # a second side, see CraftBacks
			before += 1
			var a := to[many[i]]
			var b := to[many[i + 1]]
			var c := to[many[i + 2]]
			if a == b or b == c or a == c: continue
			var low := mini(a, mini(b, c))
			var id := Vector3i(a, b, c) if low == a else Vector3i(b, c, a) if low == b else Vector3i(c, a, b)
			if seen.has(id): continue
			seen[id] = true
			few.append_array([a, b, c])
			after += 1
			# So coarse a shape has holes: it throws its shadow with both sides.
			var back := Vector3i(low, id.z, id.y)
			if not seen.has(back):
				seen[back] = true
				few.append_array([back.x, back.y, back.z])
		var out: ArrayMesh = null
		if after < before * 0.7:
			arrays[Mesh.ARRAY_INDEX] = few
			out = ArrayMesh.new()
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, whole.surface_get_format(0) & ~0x1fff)
			out.surface_set_material(0, whole.surface_get_material(0))
		_shades[whole] = out
	return _shades[whole]

## A thing in its place whose shadow is thrown by the lighter shape, if it has one.
static func cast_simply(node: MeshInstance3D) -> void:
	var light: ArrayMesh = shade(node.mesh) if casts_simply(node.mesh.resource_name) else null
	if light == null: return
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var below := MeshInstance3D.new()
	below.mesh = light
	below.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	node.add_child(below)

## A piece that only stands there. The same mesh and material every time, so many of them are cheap.
static func node(name: String, sway := 0.0, leaves := Color(0, 0, 0, 0)) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh([name])
	out.material_override = Toy.craft(sway, 1.0, leaves)
	return out

## Something to pick up, open or smash, with the ink line around it. Shares one material with all the others.
static func prop(name: String, on: Node3D, at := Vector3.ZERO) -> MeshInstance3D: return prop_of("prop_" + name, on, at)

static func prop_of(name: String, on: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh([name])
	out.material_override = Toy.craft_inked()
	out.position = at
	out.lod_bias = 0.5
	on.add_child(out)
	return out

## Dresses a skeleton with pieces, in one mesh with one material, which is returned so it can flash.
static func wear(names: Array, skeleton: Skeleton3D, bend := 1.0) -> ShaderMaterial:
	var out := MeshInstance3D.new()
	out.mesh = mesh(names, true)
	out.material_override = Toy.craft_own(0.0, bend)
	if names.all(func(n): return all().piece(n).has("o")): Toy.ink(out.material_override, Toy.INK_WIDTH, bend)
	out.extra_cull_margin = 0.6
	out.lod_bias = 0.5
	skeleton.add_child(out)
	out.skin = skin(skeleton)
	out.skeleton = NodePath("..")
	return out.material_override

static func skin(skeleton: Skeleton3D) -> Skin:
	var id := skeleton.get_concatenated_bone_names()
	if not _skins.has(id):
		var out := Skin.new()
		for bone in all().bones:
			var at := skeleton.find_bone(bone)
			# A skeleton without that bone keeps the list in order; nothing may hang on it.
			out.add_named_bind(bone, skeleton.get_bone_global_rest(at).affine_inverse() if at >= 0 else Transform3D())
		_skins[id] = out
	return _skins[id]
