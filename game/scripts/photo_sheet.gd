class_name PhotoSheet
extends Control
## What lies on top of a photo: a frame, and stickers that can be moved, sized and turned.

const PAINT := {"heart": Color("ff5f7e"), "star": Color("ffc53d"), "crown": Color("ffb02e"), "note": Color("9a63d8"), "key": Color("2bb8ae"), "cog": Color("7f8fb0"), "bolt": Color("ff8a3d"),
	"tick": Color("fff6df"), "tock": Color("ffe08a")}
const WORDS := {"tick": "TICK!", "tock": "TOCK!"}

var frame := 0:
	set(value): frame = value; queue_redraw()
var stickers: Array = []       ## [kind, position, size, turn]
var _held := -1

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func active() -> bool: return _held != -1

func add(kind: String) -> void:
	if stickers.size() >= PhotoMode.MOST:
		return
	stickers.append([kind, size * 0.5 + Vector2(randf_range(-60, 60), randf_range(-80, 0)), 46.0, randf_range(-0.2, 0.2)])
	_held = stickers.size() - 1
	queue_redraw()

## Lets go of the one in the hand.
func drop() -> void:
	_held = -1
	queue_redraw()

func undo() -> void:
	stickers.pop_back()
	drop()

func _at(spot: Vector2) -> int:
	for i in range(stickers.size() - 1, -1, -1):
		if stickers[i][1].distance_to(spot) < stickers[i][2] * 1.3:
			return i
	return -1

func pick(spot: Vector2) -> void:
	_held = _at(spot)
	queue_redraw()

func remove(spot: Vector2) -> void:
	var which := _at(spot)
	if which != -1:
		stickers.remove_at(which)
		drop()

func move(by: Vector2, grow: float, turn: float) -> void:
	if not active():
		return
	var one: Array = stickers[_held]
	one[1] = (one[1] + by).clamp(Vector2.ZERO, size)
	one[2] = clampf(one[2] * grow, 18.0, 170.0)
	one[3] += turn
	queue_redraw()

func _draw() -> void:
	match frame:
		1: _paper()
		2: _cloth()
		3: _globe()
		4: _film()
	for i in stickers.size():
		var one: Array = stickers[i]
		if i == _held:
			draw_arc(one[1], one[2] * 1.45, 0, TAU, 40, Color(UiKit.CREAM, 0.9), 3.0, true)
		sticker(self, one[0], one[1], one[2], one[3])

## Cut out of paper: a white edge around the picture.
static func sticker(on: CanvasItem, kind: String, at: Vector2, r: float, turn: float) -> void:
	on.draw_set_transform(at, turn)
	if WORDS.has(kind):
		var font := UiKit.title_font()
		var px := maxi(int(r * 0.82), 8)
		var wide := font.get_string_size(WORDS[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var box := Rect2(-wide / 2.0 - r * 0.3, -r * 0.62, wide + r * 0.6, r * 1.15)
		var tail := PackedVector2Array([Vector2(-r * 0.35, r * 0.4), Vector2(r * 0.1, r * 0.4), Vector2(-r * 0.5, r * 1.0)])
		var ci := on.get_canvas_item()
		for layer in [[r * 0.11, UiKit.INK], [0.0, PAINT[kind]]]:
			HudArt.fill(ci, HudArt.rounded(box.grow(layer[0]), r * 0.4), layer[1])
			HudArt.fill(ci, HudArt.grown(tail, layer[0]) if layer[0] > 0.0 else tail, layer[1])
		on.draw_string(font, Vector2(-wide / 2.0, r * 0.26), WORDS[kind], HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiKit.INK)
	else:
		for layer in [[1.18, UiKit.INK], [1.08, Color.WHITE]]:
			on.draw_circle(Vector2.ZERO, r * layer[0], layer[1], true, -1, true)
		on.draw_circle(Vector2.ZERO, r * 0.95, PAINT[kind].lightened(0.55), true, -1, true)
		LobbyGlyph.paint(on, kind, Rect2(-Vector2.ONE * r * 0.68, Vector2.ONE * r * 1.36), PAINT[kind].darkened(0.08))
	on.draw_set_transform(Vector2.ZERO)

## Everything outside `hole`.
func _around(hole: Rect2, color: Color) -> void:
	draw_rect(Rect2(0, 0, size.x, hole.position.y), color)
	draw_rect(Rect2(0, hole.end.y, size.x, size.y - hole.end.y), color)
	draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), color)
	draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), color)

func _caption() -> String:
	var where := tr(GameData.world(Net.mission.world).name) if Net.world else tr("The workshop")
	var day := Time.get_date_dict_from_system()
	return "%s, %02d.%02d.%d" % [where, day.day, day.month, day.year]

func _paper() -> void:
	var edge := size.y * 0.045
	var hole := Rect2(edge, edge, size.x - edge * 2.0, size.y * 0.83)
	_around(hole, Color("fffaf0"))
	draw_rect(hole.grow(1.5), Color(UiKit.INK, 0.35), false, 3.0)
	var px := int(size.y * 0.055)
	var words := _caption()
	var wide := UiKit.title_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(UiKit.title_font(), Vector2((size.x - wide) / 2.0, hole.end.y + (size.y - hole.end.y) * 0.5 + px * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiKit.INK)

func _cloth() -> void:
	var edge := size.y * 0.055
	var hole := Rect2(Vector2.ONE * edge, size - Vector2.ONE * edge * 2.0)
	_around(hole, UiKit.CORAL)
	draw_rect(hole.grow(2.0), UiKit.INK, false, 4.0)
	var seam := hole.grow(edge * 0.5)
	var long := edge * 0.55
	var step := edge * 0.95
	for y: float in [seam.position.y, seam.end.y]:
		var x := seam.position.x
		while x < seam.end.x:
			draw_line(Vector2(x, y), Vector2(minf(x + long, seam.end.x), y), UiKit.CREAM, edge * 0.11, true)
			x += step
	for x: float in [seam.position.x, seam.end.x]:
		var y := seam.position.y
		while y < seam.end.y:
			draw_line(Vector2(x, y), Vector2(x, minf(y + long, seam.end.y)), UiKit.CREAM, edge * 0.11, true)
			y += step
	for corner in [hole.position, Vector2(hole.end.x, hole.position.y), hole.end, Vector2(hole.position.x, hole.end.y)]:
		draw_circle(corner, edge * 0.55, UiKit.INK, true, -1, true)
		draw_circle(corner, edge * 0.46, UiKit.GOLD, true, -1, true)
		for dot: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			draw_circle(corner + dot * edge * 0.13, edge * 0.07, UiKit.INK, true, -1, true)

func _globe() -> void:
	var r := size.y * 0.455
	var c := Vector2(size.x / 2.0, size.y * 0.465)
	GlobeIris.outside(self, c, r, Color("2a1838"))
	GlobeIris.foot(self, c, r, "", 1.0)
	GlobeIris.glass(self, c, r, 1.0)

func _film() -> void:
	var edge := size.y * 0.105
	for y: float in [0.0, size.y - edge]:
		draw_rect(Rect2(0, y, size.x, edge), Color("1a1220"))
		var hole := Vector2(edge * 0.42, edge * 0.5)
		var x := edge * 0.3
		while x < size.x:
			HudArt.fill(get_canvas_item(), HudArt.rounded(Rect2(Vector2(x, y + (edge - hole.y) / 2.0), hole), edge * 0.1), Color("f3e2bd"))
			x += edge * 0.9
