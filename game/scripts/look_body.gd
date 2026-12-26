class_name LookBody
## Body sizes. The sizes live in the skin (how the mesh hangs on the bones), so every
## animation works unchanged, feet stay on the ground and hands keep holding things.

const HEIGHTS := {"short": 0.87, "regular": 1.0, "tall": 1.12}
const SHAPES := {"slim": [0.86, 0.88, 0.90], "regular": [1.0, 1.0, 1.0], "chunky": [1.20, 1.14, 1.12]}   ## torso, arms, legs
const HEADS := {"small": 0.89, "regular": 1.0, "big": 1.13}

static var _skins := {}

static func tall(look: Dictionary) -> float: return HEIGHTS[look.height] * LookStyle.now().tall
static func wide(look: Dictionary) -> float: return SHAPES[look.shape][0]

static func skin(look: Dictionary, skeleton: Skeleton3D) -> Skin:
	var id := "%s/%s/%s/%s" % [look.height, look.shape, look.head_size, LookStyle.id()]
	if not _skins.has(id):
		_skins[id] = _make(look, skeleton)
	return _skins[id]

static func _make(look: Dictionary, skeleton: Skeleton3D) -> Skin:
	var out := Skin.new()
	var shape: Array = SHAPES[look.shape]
	# A short toy keeps most of its head size, like a child does.
	var head: float = HEADS[look.head_size] * pow(HEIGHTS[look.height], -0.6)
	for bone in LookParts.all().bones:
		var size := Vector3.ONE
		if bone in ["hips", "spine", "chest"]:
			size = Vector3(shape[0], 1.0, shape[0])
		elif bone.begins_with("upperarm") or bone.begins_with("lowerarm"):
			size = Vector3(shape[1], 1.0, shape[1])
		elif bone.begins_with("upperleg") or bone.begins_with("lowerleg"):
			size = Vector3(shape[2], 1.0, shape[2])
		elif bone == "head":
			size = Vector3.ONE * head
		var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
		out.add_named_bind(bone, Transform3D(Basis.from_scale(size), Vector3.ZERO) * rest.affine_inverse() * LookStyle.shape(bone, rest))
	return out

## Head scale, for things that ride on the head bone without the skin.
static func head_size(look: Dictionary) -> float:
	return HEADS[look.head_size] * pow(HEIGHTS[look.height], -0.6) * LookStyle.now().head
