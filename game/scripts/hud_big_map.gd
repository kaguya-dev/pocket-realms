class_name HudBigMap
extends Control
## The whole mission on a crumpled treasure map. You can keep walking while you read it.

const LEGEND := 208.0
const ROW := 28.0
const BROWN := Color("8a5a3c")
var map := {}:
	set(value):
		map = value
		_layout()
		queue_redraw()
var world: Node
var _pawns := Control.new()          # redrawn every frame, the paper only when it changes
var _put := Transform2D.IDENTITY
var _names: Array[Rect2] = []        # room names, so player names keep off them
var _move: Tween
var unrolled := false                ## false already while it rolls itself up

func _init(the_world: Node) -> void:
	world = the_world
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_room()
	_pawns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pawns.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pawns.draw.connect(_draw_pawns)
	add_child(_pawns)
	resized.connect(_layout)

## Leaves the friends, boss bar, gold, toasts and your own corner free.
func set_room() -> void:
	offset_left = 236
	offset_right = -354
	offset_top = 96
	offset_bottom = -146

func open() -> void:
	visible = true
	unrolled = true
	z_index = 20 if InputMode.is_touch() else 0
	if InputMode.is_touch():      # thumbs can't walk and read, so the map gets the whole screen; any tap closes it
		offset_left = 14
		offset_top = 14
		offset_right = -14
		offset_bottom = -18
	Sound.play("map_open")
	pivot_offset = size / 2.0
	_unroll(Vector2(1.0, 0.05), Vector2.ONE, Tween.EASE_OUT)

func close() -> void:
	if unrolled:
		unrolled = false
		Sound.play("map_close")
		_unroll(scale, Vector2(1.0, 0.05), Tween.EASE_IN)
		_move.tween_callback(hide)

func _unroll(from: Vector2, to: Vector2, ease_as: Tween.EaseType) -> void:
	if _move:
		_move.kill()
	scale = from
	_move = create_tween()
	_move.tween_property(self, "scale", to, 0.22).set_trans(Tween.TRANS_BACK).set_ease(ease_as)

func _process(_delta: float) -> void:
	if visible:
		_pawns.queue_redraw()

## Fits every room into the space beside the legend.
func _layout() -> void:
	if map.is_empty() or map.rooms.is_empty():
		return
	var box := Rect2(map.rooms[0].at, Vector2.ZERO)
	for room in map.rooms:
		for p in room.shape:
			box = box.expand(p)
	var area := Rect2(24, 24, size.x - LEGEND - 40, size.y - 48)
	var zoom := minf(area.size.x / maxf(box.size.x, 1.0), area.size.y / maxf(box.size.y, 1.0))
	_put = Transform2D(0.0, Vector2.ONE * zoom, 0.0, area.get_center() - box.get_center() * zoom)

func _draw() -> void:
	var ci := get_canvas_item()
	_draw_paper(ci)
	if map.is_empty():
		return
	_draw_sea()
	for bridge in map.bridges:
		_draw_bridge(ci, _put * Vector2(bridge.from), _put * Vector2(bridge.to), bridge.open)
	for room in map.rooms:
		_draw_room(ci, room)
	for chest in map.chests:
		HudMap.chest(ci, _put * chest.at, 6.0, chest.opened)
	if map.goal != null:
		HudMap.cross(ci, _put * map.goal, 10.0)
	_names.clear()
	for room in map.rooms:
		_draw_name(room)
	_draw_legend(ci)

func _draw_paper(ci: RID) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var edge := PackedVector2Array()
	var corners := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	for side in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var steps := int(from.distance_to(to) / 26.0)
		for i in steps:
			edge.append(from.lerp(to, i / float(steps)) + (size / 2.0 - from.lerp(to, i / float(steps))).normalized() * rng.randf_range(0.0, 8.0))
	var ink := HudArt.grown(edge, 4.5)
	HudArt.fill(ci, HudArt.moved(ink, Vector2(0, 5)), UiKit.INK)
	HudArt.fill(ci, ink, UiKit.INK)
	HudArt.fill(ci, edge, Color("d9b271"))
	HudArt.fill(ci, HudArt.grown(edge, -7.0), Color("e8cb90"))
	HudArt.fill(ci, HudArt.grown(edge, -13.0), HudMap.PAPER)
	for x: float in [size.x / 3.0, size.x * 2.0 / 3.0]:      # where it was folded
		draw_line(Vector2(x, 14), Vector2(x, size.y - 14), Color(BROWN, 0.16), 3.0)

## Little waves wherever there is no land.
func _draw_sea() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var rooms: Array = map.rooms.map(func(r): return HudArt.grown(_put * r.shape, 16.0))
	for y in range(40, int(size.y) - 30, 44):
		for x in range(36, int(size.x - LEGEND) - 40, 62):
			var at := Vector2(x + rng.randf_range(-14, 14), y + rng.randf_range(-10, 10))
			if rooms.any(func(shape): return Geometry2D.is_point_in_polygon(at, shape)):
				continue
			for i in 2:
				draw_arc(at + Vector2(i * 13, 0), 6.5, PI * 1.1, PI * 1.9, 8, Color(BROWN, 0.35), 2.0, true)

func _draw_bridge(ci: RID, from: Vector2, to: Vector2, open: bool) -> void:
	draw_dashed_line(from, to, BROWN if open else Color(BROWN, 0.55), 5.0, 8.0)
	if not open:
		var at := from.lerp(to, 0.5)
		var across := (to - from).normalized().orthogonal() * 10.0
		draw_line(at - across, at + across, UiKit.INK, 9.0, true)
		draw_line(at - across * 0.85, at + across * 0.85, Color("d9546a"), 4.5, true)

func _draw_room(ci: RID, room: Dictionary) -> void:
	var shape: PackedVector2Array = _put * room.shape
	HudArt.fill(ci, HudArt.moved(shape, Vector2(0, 4)), Color(BROWN, 0.55))
	HudArt.fill(ci, shape, HudMap.COLORS[room.status])
	var line := shape.duplicate()
	line.append(line[0])
	if room.status == "unknown":
		for i in range(0, line.size() - 1, 2):
			draw_line(line[i], line[i + 1], BROWN, 2.5, true)
	else:
		draw_polyline(line, UiKit.INK, 3.0, true)
		draw_polyline(HudArt.moved(line, Vector2(1.5, -1.0)), Color(UiKit.INK, 0.3), 1.5, true)      # an unsteady second stroke
	if room.status == "here":
		draw_polyline(HudArt.grown(shape, 5.0), UiKit.CORAL, 2.5, true)
	HudMap.mark(self, room, _put * room.at, 12.0)

## Room names stand beside their island, wherever no other island or name is in the way.
func _draw_name(room: Dictionary) -> void:
	if room.status == "unknown" or room.name == "":
		return
	var words := _wrap(tr(room.name), 150.0, 16)
	var wide := 0.0
	for line in words:
		wide = maxf(wide, _width(line, 16))
	var area := Vector2(wide, words.size() * 18.0)
	var box := _box_of(room)
	var middle := box.get_center() - area / 2.0
	var beside := [Vector2(box.end.x + 9, middle.y), Vector2(box.position.x - 9 - wide, middle.y), Vector2(middle.x, box.end.y + 5), Vector2(middle.x, box.position.y - 5 - area.y)]
	if box.get_center().x > (size.x - LEGEND) / 2.0:
		beside = [beside[1], beside[0], beside[2], beside[3]]
	for i in range(1, 6):
		for by in [i * 14.0, i * -14.0]:
			beside.append(beside[0] + Vector2(0, by))
			beside.append(beside[1] + Vector2(0, by))
	var taken: Array = map.rooms.filter(func(r): return r != room).map(_box_of) + _names
	var paper := Rect2(16, 16, size.x - LEGEND - 28, size.y - 32)
	var free := beside.filter(func(at): return paper.encloses(Rect2(at, area)) and not taken.any(func(r): return r.intersects(Rect2(at, area))))
	var at: Vector2 = free[0] if free else beside[0]
	for i in words.size():
		var w := _width(words[i], 16)
		# Lines lean against their island.
		var indent := wide - w if is_equal_approx(at.x, box.position.x - 9 - wide) else 0.0
		_write(self, words[i], Rect2(at + Vector2(indent, i * 18.0), Vector2(w, 18)), 16, UiKit.INK)
	_names.append(Rect2(at, area))

func _box_of(room: Dictionary) -> Rect2:
	var shape: PackedVector2Array = _put * room.shape
	var box := Rect2(shape[0], Vector2.ZERO)
	for p in shape:
		box = box.expand(p)
	return box

func _width(words: String, font_size: int) -> float:
	return UiKit.title_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

func _wrap(words: String, wide: float, font_size: int) -> Array[String]:
	var lines: Array[String] = [""]
	for word in words.split(" "):
		var longer := word if lines[-1] == "" else lines[-1] + " " + word
		if lines[-1] != "" and _width(longer, font_size) > wide:
			lines.append(word)
		else:
			lines[-1] = longer
	return lines

func _write(on: CanvasItem, words: String, spot: Rect2, font_size: int, color: Color) -> void:
	var font := UiKit.title_font()
	var base := spot.position + Vector2(0, spot.size.y * 0.5 + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5)
	on.draw_string_outline(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 7, HudMap.PAPER if color == UiKit.INK else UiKit.INK)
	on.draw_string(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _title() -> Array[String]: return _wrap(tr(world.realm.plan.world.name), LEGEND - 40.0, UiKit.BUTTON)

func _legend_top() -> float: return 60.0 + _title().size() * 25.0

## Only what is on this map right now. Friends come first and are drawn with the pawns.
func _draw_legend(ci: RID) -> void:
	var x := size.x - LEGEND
	draw_dashed_line(Vector2(x - 6, 26), Vector2(x - 6, size.y - 26), Color(BROWN, 0.6), 2.5, 7.0)
	var title := _title()
	for i in title.size():
		HudArt.text(self, title[i], Vector2(x + LEGEND / 2.0 - 12, 42 + i * 25), UiKit.BUTTON, UiKit.GOLD)
	var y: float = _legend_top() + world.players.size() * ROW + 8.0
	var there := func(status): return map.rooms.any(func(r): return r.status == status)
	var rows := []
	if map.goal != null: rows.append(["goal", "Next goal"])
	if map.chests: rows.append(["chest", "Treasure"])
	if map.rooms.any(func(r): return r.kind == "arena" and r.status in ["open", "here"]): rows.append(["boss", "Boss"])
	for row in [["locked", "Locked"], ["beaten", "Cleared"], ["open", "Way is open"], ["unknown", "Not found yet"]]:
		if there.call(row[0]): rows.append(row)
	for row in rows:
		if y > size.y - 34.0:
			return
		var at := Vector2(x + 20, y)
		match row[0]:
			"goal": HudMap.cross(ci, at, 9.0)
			"chest": HudMap.chest(ci, at, 9.0, false)
			"boss": HudMap.crown(ci, at, 9.0)
			_:
				var stone := HudArt.ellipse(at, 12, 10, 14)
				HudArt.fill(ci, HudArt.grown(stone, 2.5), UiKit.INK)
				HudArt.fill(ci, stone, HudMap.COLORS[row[0]])
				HudMap.mark(self, {"status": row[0], "kind": ""}, at, 7.0)
		_legend_text(self, tr(row[1]), y)
		y += ROW
	if size.y - y > 80.0:
		_draw_compass(ci, Vector2(x + LEGEND / 2.0 - 12, size.y - 56))

func _legend_text(on: CanvasItem, words: String, y: float) -> void:
	var room := LEGEND - 58.0
	while _width(words, UiKit.SMALL) > room and words.length() > 4:
		words = words.trim_suffix("…").left(-1) + "…"
	_write(on, words, Rect2(size.x - LEGEND + 42, y - 9.0, 0, 18), UiKit.SMALL, UiKit.INK)

func _draw_compass(ci: RID, at: Vector2) -> void:
	HudArt.fill(ci, HudArt.wavy(at, 34, 4, 0.3, true), UiKit.INK)
	HudArt.fill(ci, HudArt.wavy(at, 28, 4, 0.28, true), UiKit.CORAL)
	HudArt.disc(ci, at, 7, UiKit.INK)
	HudArt.disc(ci, at, 4.5, UiKit.GOLD)

# --- Players --------------------------------------------------------------------------

## Friends are dots with their first letter; the legend has the whole names.
func _draw_pawns() -> void:
	if map.is_empty():
		return
	var ci := _pawns.get_canvas_item()
	var me: Player = world.local_player()
	var y := _legend_top()
	var all: Array = world.players.values()
	all.sort_custom(func(a, b): return a.is_local and not b.is_local)
	for player: Player in all:
		var side := Vector2(size.x - LEGEND + 20, y)
		if player.is_local:
			HudMap.pawn(ci, player, side, 8.0)
		else:
			_draw_friend(player, side)
			_draw_friend(player, _put * HudMap.flat(player.global_position))
		_legend_text(_pawns, tr("You") if player.is_local else str(Net.players.get(player.id, {}).get("name", "")), y)
		y += ROW
	if me:
		HudMap.pawn(ci, me, _put * HudMap.flat(me.global_position), 9.0)
	if InputMode.is_touch():
		HudArt.disc(ci, Vector2(30, 30), 24, UiKit.INK)
		HudArt.disc(ci, Vector2(30, 30), 20, UiKit.CORAL)
		LobbyGlyph.paint(_pawns, "cross", Rect2(18, 18, 24, 24), Color.WHITE)

func _draw_friend(player: Player, at: Vector2) -> void:
	HudMap.pawn(_pawns.get_canvas_item(), player, at, 9.0)
	HudArt.text(_pawns, str(Net.players.get(player.id, {}).get("name", "?")).left(1).to_upper(), at, UiKit.SMALL)
