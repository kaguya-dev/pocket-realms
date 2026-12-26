class_name CraftThings
## Handmade things that no player wears: scenery, enemies, props. Made by tools/craft/pack.py from every
## piece whose name is not one of LookParts. All of them share one material, see Toy.craft().

static var _all: LookParts
static var _meshes := {}
static var _skins := {}

static func all() -> LookParts:
	if _all == null:
		_all = load("res://assets/craft/things.res")
	return _all

static func has(name: String) -> bool: return all().models.has(name)

## One mesh of one or more pieces, kept for good. bones: hangs on a skeleton, see skin().
static func mesh(names: Array, bones := false) -> ArrayMesh:
	var id := str(names, bones)
	if not _meshes.has(id):
		_meshes[id] = LookParts.joined(names.map(func(n): return all().models[n]), names.map(func(_n): return null), bones, names.all(func(n): return all().models[n].has("o")))
	return _meshes[id]

## Many pieces, each with its own place, as one mesh with this material inside. Not kept.
static func put_together(names: Array, where: Array, material: Material) -> ArrayMesh:
	var out := LookParts.joined(names.map(func(n): return all().models[n]), where, false, false)
	out.surface_set_material(0, material)
	return out

## A piece that only stands there. The same mesh and material every time, so many of them are cheap.
static func node(name: String, tall := false, sway := 0.0, leaves := Color(0, 0, 0, 0)) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh([name])
	out.material_override = Toy.craft(tall, sway, 1.0, leaves)
	return out

## Something to pick up, open or smash, with the ink line around it. Shares one material with all the others.
static func prop(name: String, on: Node3D, at := Vector3.ZERO) -> MeshInstance3D: return prop_of("prop_" + name, on, at)

static func prop_of(name: String, on: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh([name])
	out.material_override = Toy.craft_inked()
	out.position = at
	on.add_child(out)
	return out

## Dresses a skeleton with pieces, in one mesh with one material, which is returned so it can flash.
static func wear(names: Array, skeleton: Skeleton3D, bend := 1.0) -> ShaderMaterial:
	var out := MeshInstance3D.new()
	out.mesh = mesh(names, true)
	out.material_override = Toy.craft_own(false, 0.0, bend)
	if names.all(func(n): return all().models[n].has("o")): Toy.ink(out.material_override, Toy.INK_WIDTH, bend)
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
