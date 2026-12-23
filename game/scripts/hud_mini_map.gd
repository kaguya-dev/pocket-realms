class_name HudMiniMap
extends Control
## A pocket compass with the rooms around you on its face.

const SIZE := 164.0
const REACH := 40.0           ## metres from the middle to the rim
const EVERY := 0.07           ## seconds between drawings; things move slowly at this size
var map := {}                 ## see HudMap.flatten()
var world: Node
var _wait := 0.0

func _init(the_world: Node) -> void:
	world = the_world
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * SIZE
	size = custom_minimum_size
	var key := HudKeycap.new("map", 14)
	key.position = Vector2(SIZE / 2.0 - key.size.x / 2.0, SIZE - 15)
	add_child(key)

func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and is_visible_in_tree():
		_wait = EVERY
		queue_redraw()

func _draw() -> void:
	var ci := get_canvas_item()
	var c := size / 2.0
	var r := SIZE * 0.42
	HudArt.enamel(ci, HudArt.ellipse(c, SIZE * 0.475, SIZE * 0.475, 48), Color("d9973a"), 3.5, 4)
	HudArt.disc(ci, c, r + 3, UiKit.INK)
	var face := HudArt.ellipse(c, r, r, 40)
	HudArt.fill(ci, face, Color("8fc4d8"))
	var me: Player = world.local_player()
	if me == null or map.is_empty():
		return
	var middle := HudMap.flat(me.global_position)
	var zoom := r / REACH
	var put := Transform2D(0.0, Vector2.ONE * zoom, 0.0, c - middle * zoom)
	for bridge in map.bridges:
		for line in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([put * Vector2(bridge.from), put * Vector2(bridge.to)]), face):
			draw_polyline(line, UiKit.INK, 9.0)
			draw_polyline(line, Color("e8b070") if bridge.open else Color("a5546a"), 4.5)
	for room in map.rooms:
		for part in Geometry2D.intersect_polygons(put * room.shape, face):
			if Geometry2D.triangulate_polygon(part).is_empty():
				continue         # a sliver with no area
			HudArt.fill(ci, part, HudMap.COLORS[room.status])
			part.append(part[0])
			draw_polyline(part, UiKit.INK, 2.5, true)
	for room in map.rooms:
		var at: Vector2 = put * room.at
		if at.distance_to(c) < r - 10.0:
			HudMap.mark(self, room, at, 10.0)
	for chest in map.chests:
		var at: Vector2 = put * chest.at
		if at.distance_to(c) < r - 6.0:
			HudMap.chest(ci, at, 5.0, chest.opened)
	if map.goal != null:
		HudMap.cross(ci, _held(put * map.goal, c, r - 9.0), 7.0)
	for player: Player in world.players.values():
		if player != me:
			HudMap.pawn(ci, player, _held(put * HudMap.flat(player.global_position), c, r - 5.0), 4.5)
	HudMap.pawn(ci, me, c, 6.5)

## Far things wait at the rim.
func _held(at: Vector2, c: Vector2, reach: float) -> Vector2:
	return c + (at - c).limit_length(reach)
