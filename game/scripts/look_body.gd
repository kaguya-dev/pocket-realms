class_name LookBody
## Body sizes: height, weight ("shape") and head, five steps each from -2 to 2, all in data/body.json.
## A look keeps the word of a step ("short", "regular", "tall"...), as old saves do. Every step also trades
## one strength for another, see Stats.of_body.
## The sizes live in the skin (how the mesh hangs on the bones), so every animation works unchanged,
## feet stay on the ground and hands keep holding things.

const PARTS := ["height", "shape", "head_size"]
const MOST := 2

static var _skins := {}

# --- Steps ---------------------------------------------------------------------------

## -2..2. Anything unknown or missing is 0, the regular size.
static func step(look: Dictionary, part: String) -> int:
	var steps: Array = GameData.body()[part].steps
	for i in steps.size():
		if look.get(part) is String and steps[i].id == look[part]:
			return i - MOST
	return 0

static func set_step(look: Dictionary, part: String, to: int) -> void:
	look[part] = GameData.body()[part].steps[clampi(to, -MOST, MOST) + MOST].id

## What the whole body changes: {stat: amount}. "max_hp" is a share of the health here, 0.1 is a tenth more.
static func stats(look: Dictionary) -> Dictionary:
	var out := {}
	for part in PARTS:
		var gives: Dictionary = _step_of(look, part).stats
		for stat in gives:
			out[stat] = out.get(stat, 0.0) + gives[stat]
	for stat in out.keys():
		if absf(out[stat]) < 0.0001:      # tall and light on its feet
			out.erase(stat)
	return out

## The same in words, what helps first: [{text, good}, ...], translated.
static func stat_lines(look: Dictionary) -> Array:
	var gives := stats(look)
	var out := []
	for good in [true, false]:
		for stat in Stats.NAMES:
			if gives.has(stat) and (gives[stat] > 0.0) == good:
				var share := String.num(absf(gives[stat]) * 100.0, 1).trim_suffix(".0")
				if TranslationServer.get_locale().begins_with("pt"):
					share = share.replace(".", ",")
				out.append({"text": "%s%s%% %s" % ["+" if good else "-", share, TranslationServer.translate(GameData.item_rules().stats[stat].name)], "good": good})
	return out

static func _step_of(look: Dictionary, part: String) -> Dictionary: return GameData.body()[part].steps[step(look, part) + MOST]

# --- Sizes ---------------------------------------------------------------------------

static func tall(look: Dictionary) -> float: return _step_of(look, "height").size
static func wide(look: Dictionary) -> float: return _step_of(look, "shape").size[0]

static func skin(look: Dictionary, skeleton: Skeleton3D) -> Skin:
	var id := "%d/%d/%d" % PARTS.map(func(part): return step(look, part))
	if not _skins.has(id):
		_skins[id] = _make(look, skeleton)
	return _skins[id]

static func _make(look: Dictionary, skeleton: Skeleton3D) -> Skin:
	var out := Skin.new()
	var shape: Array = _step_of(look, "shape").size      # torso, arms, legs
	var head := head_size(look)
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
		out.add_named_bind(bone, Transform3D(Basis.from_scale(size), Vector3.ZERO) * rest.affine_inverse())
	return out

## Head scale, also for things that ride on the head bone without the skin. A short toy keeps most of its
## head size, like a child does.
static func head_size(look: Dictionary) -> float:
	return _step_of(look, "head_size").size * pow(tall(look), -0.6)
