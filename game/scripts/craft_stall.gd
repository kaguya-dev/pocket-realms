class_name CraftStall
extends ShopStall
## Tic's stall and her mirror, handmade. Places, camera, goods and the crate are ShopStall's; see tools/craft/sets/lobby_room.py.

func _build_stall() -> void:
	CraftLobby.still(["scene_lobby_stall_wall"], self, false)
	CraftLobby.still(["scene_lobby_stall"], self)
	_sign(Vector3(-1.86, 3.58, 0.1))
	_things_on_the_counter()
	for i in 3:                         # cushions for the offers
		CraftLobby.dyed("prop_lobby_cushion", [Color("c9564a"), Color("3f8f7c"), Color("7a5aa8")][i], self, spot_of("low", i) + Vector3(0, 0.07, 0), true)
	_crate = ShopGoods.crate()
	add_child(_crate)
	_crate.position = CRATE

## Everything as before, then other shapes in the same places. What only the mirror sees (layer 4) and its picture stay.
func _build_mirror() -> void:
	super()
	var corner: Node3D = _pad.get_parent()
	var glass: Node3D
	for node in corner.find_children("*", "MeshInstance3D", true, false):
		if node.mesh is QuadMesh:
			glass = node.get_parent()
	for node in corner.find_children("*", "MeshInstance3D", true, false):
		if is_instance_valid(node) and not node.mesh is QuadMesh and node.layers != 4:
			node.free()
	CraftLobby.still(["scene_lobby_corner_wall"], corner, false).layers = 2        # it would stand between the mirror's eye and the toy
	CraftLobby.still(["scene_lobby_corner"], corner)
	CraftThings.prop("lobby_pad", _pad)
	CraftThings.prop("lobby_mirror", glass).layers = 2
