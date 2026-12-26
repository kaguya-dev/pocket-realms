class_name CraftLobby
## The workshop between missions, handmade. The old scripts ask here for their stage, their stall and their animals;
## every one of them is the old class with other shapes in it, so what can be pressed and where things stand stays as it was.
## Pieces: tools/craft/sets/lobby_*.py. --lobby=old shows the old room, for comparisons.

static var on := not "--lobby=old" in OS.get_cmdline_user_args()

static func ready(piece: String) -> bool: return on and LookParts.crafted and CraftThings.has(piece)

static func _one(piece: String, made: String, old: GDScript) -> GDScript: return load("res://scripts/craft_%s.gd" % made) if ready(piece) else old

static func tic() -> ShopTic: return _one("prop_tic_body", "tic", ShopTic).new()
static func stage() -> LobbyStage: return _one("scene_lobby_wall", "stage", LobbyStage).new()
static func stall() -> ShopStall: return _one("scene_lobby_stall", "stall", ShopStall).new()
static func cat() -> GDScript: return _one("prop_lobby_cat_body", "cat", LobbyCat)
static func duck() -> GDScript: return _one("prop_lobby_duck", "duck", LobbyDuck)

## Things that never move, as one mesh.
static func still(names: Array, on_what: Node3D, shadow := true) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = CraftThings.mesh(names)
	out.material_override = Toy.craft()
	if not shadow: out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on_what.add_child(out)
	return out

## A piece whose nearly white parts take this colour, a little faded: everything here has been used for years.
static func dyed(piece: String, color: Color, on_what: Node3D, at := Vector3.ZERO, inked := false) -> MeshInstance3D:
	var out := CraftThings.node(piece, 0.0, color.lerp(Color("85797c"), 0.28))
	if inked:
		out.material_override = Toy.craft_own()
		out.material_override.set_shader_parameter("leaves", color)
		Toy.ink(out.material_override)
	out.position = at
	on_what.add_child(out)
	return out
