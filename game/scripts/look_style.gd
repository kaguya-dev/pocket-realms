class_name LookStyle
## How far the handmade toys are pushed towards a cartoon. All of it sits in the skin and the shader, so animations,
## clothes, hats and things in hands follow by themselves. Three variants to choose from, `--style=a|b|c`.
## tall: the whole toy. head, hands, feet: sizes of those. belly, chest, arms, legs: how thick. eyes: middle (x, y) and size.

const ALL := {
	"a": {"tall": 1.0, "head": 1.0, "belly": 1.0, "chest": 1.0, "arms": 1.0, "legs": 1.0, "hands": 1.0, "feet": 1.0, "eyes": Vector3(0.150, 1.525, 1.18), "flat": 0.0, "ink": 1.0},
	"b": {"tall": 0.90, "head": 1.27, "belly": 1.20, "chest": 1.08, "arms": 1.16, "legs": 1.14, "hands": 1.32, "feet": 1.28, "eyes": Vector3(0.152, 1.515, 1.26), "flat": 0.25, "ink": 1.12},
	"c": {"tall": 0.84, "head": 1.46, "belly": 1.30, "chest": 1.12, "arms": 1.24, "legs": 1.20, "hands": 1.48, "feet": 1.42, "eyes": Vector3(0.166, 1.505, 1.48), "flat": 1.0, "ink": 1.3}}
const PLAIN := {"tall": 1.0, "head": 1.0, "belly": 1.0, "chest": 1.0, "arms": 1.0, "legs": 1.0, "hands": 1.0, "feet": 1.0, "eyes": Vector3(0.185, 1.625, 1.0), "flat": 0.0, "ink": 1.0}
## Things before the eyes were made for these places, so eyes behind them stay there.
const BEHIND_GLASS := Vector3(0.188, 1.545, 1.0)

static var chosen := _asked()

static func _asked() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--style=") and ALL.has(arg.get_slice("=", 1)): return arg.get_slice("=", 1)
	return "b"

static func now() -> Dictionary: return ALL[chosen] if LookParts.crafted else PLAIN

## Part of the names under which skins and spaces are remembered.
static func id() -> String: return chosen if LookParts.crafted else ""

## What a bone does to everything that hangs on it, in the space of the skeleton at rest.
static func shape(bone: String, rest: Transform3D) -> Transform3D:
	var s := now()
	var by := Vector3.ONE
	var from := rest.origin
	if bone == "head": by *= s.head
	elif bone in ["hips", "spine"]: by = Vector3(s.belly, 1.0, s.belly)
	elif bone == "chest": by = Vector3(s.chest, 1.0, s.chest)
	elif bone.begins_with("upperarm") or bone.begins_with("lowerarm"): by = Vector3(1.0, s.arms, s.arms)
	elif bone.begins_with("wrist") or bone.begins_with("hand"):
		by *= s.hands
		from = Vector3(0.70 * signf(rest.origin.x), 1.107, 0.0)          # grows out of the cuff
	elif bone.begins_with("upperleg") or bone.begins_with("lowerleg"): by = Vector3(s.legs, 1.0, s.legs)
	elif bone.begins_with("foot") or bone.begins_with("toes"):
		by = Vector3(s.feet, lerpf(1.0, s.feet, 0.6), s.feet)
		from = Vector3(0.175 * signf(rest.origin.x), 0.0, -0.02)          # the sole stays on the ground
	return Transform3D(Basis.from_scale(by), from - by * from)
