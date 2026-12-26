class_name CraftStage
extends LobbyStage
## The workbench, handmade. LobbyStage still decides where everything stands; its plain boxes and cylinders are not built,
## and the room, the bench and what lies on it come from tools/craft/sets/lobby_room.py and lobby_things.py.

const GLOBE_FOOT := Vector3(-0.5, 0, -4.3)
const LAMP := Vector3(-11.4, 0, -5.8)       ## left of the close picture of a toy

var _nothing := MeshInstance3D.new()      # stands in for every box that is not built
var _bulb: ShaderMaterial
var _shines := -1.0

func _ready() -> void:
	add_child(_nothing)
	super()

func _box(_size: Vector3, _pos: Vector3, _color: Color) -> MeshInstance3D: return _nothing
func _cylinder(_top: float, _bottom: float, _height: float, _pos: Vector3, _color: Color, _parent: Node3D = self) -> MeshInstance3D: return _nothing

func _build_room() -> void:
	super()
	for node in get_children():
		if node.scene_file_path.begins_with("res://assets/items/"):      # the tools on their pegs hang on the new wall
			node.free()
	CraftLobby.still(["scene_lobby_wall"], self, false)
	CraftLobby.still(["scene_lobby_window", "scene_lobby_shelf"], self)

func _build_bench() -> void:
	super()
	CraftLobby.still(["scene_lobby_bench"], self, false)
	var lamp := CraftLobby.still(["scene_lobby_lamp"], self)
	lamp.position = LAMP
	var bulb := CraftThings.node("scene_lobby_bulb")
	bulb.position = Vector3(1.30, 4.52, 0.35)
	bulb.rotation_degrees = Vector3(-14, 0, 24)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bulb = Toy.craft_own()
	bulb.material_override = _bulb
	lamp.add_child(bulb)
	life.add(bulb, 0.0, 0.8, func(_n): day.lamps_on = not day.lamps_on)

func _build_globe() -> void:
	super()
	CraftThings.prop("lobby_globe_foot", self, GLOBE_FOOT)

func _build_stand(slot: int) -> void:
	var stand := _group(spot(slot))
	_stands.append(stand)
	stand.visible = has_stand(slot)
	CraftThings.prop("lobby_stand", stand)
	var ring := MeshInstance3D.new()          # thread in the colour of whoever stands there, see show_party()
	ring.mesh = CraftThings.mesh(["prop_lobby_stand_thread"])
	stand.add_child(ring)
	_rings.append(ring)
	stand.add_child(_ghost())

func _ghost() -> Node3D:
	var key := MeshInstance3D.new()
	key.mesh = CraftThings.mesh(["prop_tic_key"])
	key.material_override = Toy.craft_own()
	key.material_override.set_shader_parameter("vertex_tint", false)
	key.material_override.set_shader_parameter("tint", EMPTY.lightened(0.05))
	key.rotation = Vector3(PI / 2.0, 0.35, 0)
	key.position.y = STAND + 0.6
	_ghosts.append(key)
	return key

func _spool(pos: Vector3, color: Color, size: float) -> void:
	var root := _group(pos)
	root.scale = Vector3.ONE * size
	CraftLobby.dyed("scene_lobby_spool", color, root)
	life.add(root, 1.2 * size, size, life.spin)

func _paint_pot(pos: Vector3, color: Color) -> void:
	life.add(CraftLobby.dyed("scene_lobby_pot", color, self, pos), 0.45, 0.5, life.bounce)

func _blocks(pos: Vector3, letters: String) -> void:
	var colors := [Color("ff8a65"), Color("ffd45e"), Color("6fc3ff"), Color("aed581")]
	for i in letters.length():
		var cube := CraftLobby.dyed("scene_lobby_block", colors[i % 4], self, pos + Vector3(i * 1.28, 0.55, 0))
		cube.rotation.y = [0.2, -0.15, 0.1][i % 3]
		var face := Label3D.new()
		face.text = letters[i]
		face.font = UiKit.title_font()
		face.font_size = 150
		face.modulate = Color("6b4038")
		face.outline_size = 0
		face.pixel_size = 0.005
		face.position.z = 0.565
		cube.add_child(face)
		life.add(cube, 0.0, 0.62, life.flip)

func _pencil_tin(pos: Vector3) -> void:
	var tin := CraftLobby.still(["scene_lobby_tin"], self)
	tin.position = pos
	life.add(tin, 1.6, 1.0, life.rattle)

func _button(pos: Vector3, color: Color) -> void:
	life.add(CraftLobby.dyed("scene_lobby_button", color, self, pos), 0.0, 0.45, life.flip)

func _process(delta: float) -> void:
	super(delta)
	if day.lamps != _shines:
		_shines = day.lamps
		_bulb.set_shader_parameter("glow", 0.1 + 1.2 * _shines)
