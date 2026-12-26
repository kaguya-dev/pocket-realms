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

static var _plain := {}

## What stands behind the party, as one mesh: no weave, the plain paint of Toy.TOY, so the toys in front stand out and a phone
## has less to draw. Colours and soft shadows are laid into its points; nearly white parts with a dye take `color`. Kept for good.
static func plain(names: Array, color := Color.WHITE) -> ArrayMesh:
	var id := str(names, color)
	if not _plain.has(id):
		var from := CraftThings.mesh(names).surface_get_arrays(0)
		var colors: PackedColorArray = from[Mesh.ARRAY_COLOR]
		var shade: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
		for i in colors.size():
			var c := colors[i] * (color if colors[i].a8 > 0 else Color.WHITE) * lerpf(0.55, 0.87, shade[i].x)
			colors[i] = Color(c.r, c.g, c.b)
		var kinds: PackedByteArray = from[Mesh.ARRAY_CUSTOM1]
		var index := PackedInt32Array()
		for i in range(0, from[Mesh.ARRAY_INDEX].size(), 3):      # this paint shows both sides by itself, see CraftBacks
			if kinds[from[Mesh.ARRAY_INDEX][i] * 4 + 3] <= 127: index.append_array(from[Mesh.ARRAY_INDEX].slice(i, i + 3))
		from[Mesh.ARRAY_INDEX] = index
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for what in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
			arrays[what] = from[what]
		arrays[Mesh.ARRAY_COLOR] = colors
		_plain[id] = ArrayMesh.new()
		_plain[id].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_plain[id].surface_set_material(0, LevelKit.tinted(false, 0.0, 0.0, 0.12))
	return _plain[id]

static func still(names: Array, on_what: Node3D, shadow := true, color := Color.WHITE) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = plain(names, color)
	if not shadow: out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on_what.add_child(out)
	return out

## The same in a colour, a little faded: everything here has been used for years.
static func dyed(piece: String, color: Color, on_what: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var out := still([piece], on_what, true, color.lerp(Color("85797c"), 0.28))
	out.position = at
	return out
