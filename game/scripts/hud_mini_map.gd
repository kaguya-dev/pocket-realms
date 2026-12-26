class_name HudMiniMap
extends Control
## A scrap of paper with the islands around you sewn onto it. The land is one drawing that only slides
## along; what moves is drawn on top a few times a second.

const SIZE := Vector2(180, 144)
const ZOOM := 2.5             ## pixels for a metre
const EVERY := 0.08           ## seconds between drawings; things move slowly at this size
const SIGN := 9.5             ## half the size of a sign
const INSET := 9.0            ## paper around the window
const IN_FIGHT := 0.8         ## it steps back while there is something better to look at

var map := {}:                ## see HudMap.flatten()
	set(value):
		var other: bool = value.get("sign", "") != map.get("sign", "")
		map = value
		if other: _land.queue_redraw()
var world: Node
var home := 1.0               ## its usual size
var shrunk := false           ## a fight is on
var _window := Control.new()
var _land := Control.new()
var _pawns := Control.new()
var _frame := Control.new()
var _wait := 0.0

func _init(the_world: Node) -> void:
	world = the_world
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	_window.clip_contents = true
	_window.position = Vector2.ONE * INSET
	_window.size = SIZE - Vector2.ONE * INSET * 2.0
	_land.draw.connect(func():
		if map.get("rooms"):
			# Its own corner is far off the screen in the last rooms, and then the engine leaves all of it out.
			RenderingServer.canvas_item_set_custom_rect(_land.get_canvas_item(), true, Rect2(-5000, -5000, 10000, 10000))
			HudMap.sea(_land, map, ZOOM)
			HudMap.land(_land, map, Transform2D(0.0, Vector2.ONE * ZOOM, 0.0, Vector2.ZERO), SIGN, false))
	_pawns.draw.connect(_draw_pawns)
	_frame.draw.connect(_draw_frame)
	for part: Control in [_window, _frame]: add_child(part)
	for part: Control in [_land, _pawns]: _window.add_child(part)
	for part: Control in [_window, _land, _pawns, _frame]: part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key := HudKeycap.new("map", 14)
	key.position = Vector2(SIZE.x / 2.0 - key.size.x / 2.0, SIZE.y - 14)
	add_child(key)

func _process(delta: float) -> void:
	var me: Player = world.local_player()
	if me == null or not is_visible_in_tree():
		return
	_land.position = (_window.size / 2.0 - HudMap.flat(me.global_position) * ZOOM).round()
	var want := home * (IN_FIGHT if shrunk else 1.0)
	if scale.x != want:
		scale = Vector2.ONE * move_toward(scale.x, want, delta * 1.2)
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		_pawns.queue_redraw()

## The paper: slightly crooked, with a hem.
func _draw() -> void:
	var ci := get_canvas_item()
	HudArt.begin(ci)
	var sheet := _sheet()
	var edge := HudArt.grown(sheet, 3.5)
	HudArt.fill(ci, HudArt.moved(edge, Vector2(0, 4)), UiKit.INK)
	HudArt.fill(ci, edge, UiKit.INK)
	HudArt.fill(ci, sheet, HudMap.PAPER)
	HudArt.fill(ci, HudArt.rounded(Rect2(Vector2.ONE * INSET, SIZE - Vector2.ONE * INSET * 2.0), 6.0), HudMap.SEA)
	HudArt.end()

func _sheet() -> PackedVector2Array:
	var w := SIZE.x
	var h := SIZE.y
	return PackedVector2Array([Vector2(7, 3), Vector2(w * 0.4, 5), Vector2(w - 9, 2), Vector2(w - 3, 8), Vector2(w - 5, h * 0.55), Vector2(w - 2, h - 9), Vector2(w - 8, h - 3),
		Vector2(w * 0.55, h - 5), Vector2(8, h - 2), Vector2(2, h - 8), Vector2(5, h * 0.45), Vector2(3, 9)])

## Over the land: a rim of paper that hides the straight cut, and the hem's stitches.
func _draw_frame() -> void:
	var ci := _frame.get_canvas_item()
	var inner := HudArt.rounded(Rect2(Vector2.ONE * (INSET + 1.0), SIZE - Vector2.ONE * (INSET + 1.0) * 2.0), 12.0)
	HudArt.begin(ci)
	var middle := SIZE / 2.0
	for i in inner.size():      # from the soft window out to just past the cut
		var a := inner[i]
		var b := inner[(i + 1) % inner.size()]
		var out_a := middle + (a - middle) * Vector2(1.022, 1.03)
		var out_b := middle + (b - middle) * Vector2(1.022, 1.03)
		if i % 7 != 6:           # a corner
			var corner := middle + (Vector2(signf(a.x - middle.x), signf(a.y - middle.y)) * (SIZE / 2.0 - Vector2.ONE * (INSET - 1.0)))
			HudArt.fill(ci, PackedVector2Array([a, b, corner]), HudMap.PAPER)
		HudArt.fill(ci, PackedVector2Array([a, b, out_b, out_a]), HudMap.PAPER)
	HudArt.stitches(ci, HudArt.closed(HudArt.rounded(Rect2(Vector2.ONE * 6.5, SIZE - Vector2.ONE * 13.0), 13.0)), 6.0, 4.5, 1.8, Color("b98a55"))
	HudArt.end()

func _draw_pawns() -> void:
	var me: Player = world.local_player()
	if me == null or not map.get("rooms"):
		return
	var ci := _pawns.get_canvas_item()
	var area := Rect2(Vector2.ZERO, _window.size)
	var c := area.get_center()
	var from := HudMap.flat(me.global_position)
	HudArt.begin(ci)
	var boss: Enemy = null
	for foe: Enemy in world.enemies.values():
		if foe.is_dead(): continue
		if foe.kind == world.realm.plan.world.boss:
			boss = foe
			continue
		var at := c + (HudMap.flat(foe.global_position) - from) * ZOOM
		if area.has_point(at):
			HudArt.fill(ci, HudArt.ellipse(at, 3.6, 3.6, 8), UiKit.INK)
			HudArt.fill(ci, HudArt.ellipse(at, 2.5, 2.5, 8), Color("e0566a"))
	if map.goal != null:
		var goal := _held(c + (map.goal - from) * ZOOM, area, 17.0, UiKit.GOLD, 11.0)
		HudMap.flag(ci, goal + Vector2(-3, 7), 7.5)
	for player: Player in world.players.values():
		if player != me:
			var color := GameData.SLOT_COLORS[player.slot]
			HudMap.pawn(ci, player, _held(c + (HudMap.flat(player.global_position) - from) * ZOOM, area, 13.0, HudArt.RED if player.is_down() else color, 7.0), 4.4)
	if boss:
		HudMap.crown(ci, _held(c + (HudMap.flat(boss.global_position) - from) * ZOOM, area, 17.0, UiKit.CORAL, 10.0), 9.0)
	HudMap.pawn(ci, me, c, 7.5)
	HudArt.end()

## Far things wait at the edge, with a tongue pointing on.
func _held(at: Vector2, area: Rect2, inset: float, color: Color, reach: float) -> Vector2:
	var box := area.grow(-inset)
	if box.has_point(at):
		return at
	var c := area.get_center()
	var way := at - c
	var by := minf(box.size.x / 2.0 / maxf(absf(way.x), 0.01), box.size.y / 2.0 / maxf(absf(way.y), 0.01))
	var spot := c + way * by
	HudMap.tongue(_pawns.get_canvas_item(), spot + way.normalized() * reach * 0.75, way, reach * 0.55, color)
	return spot
