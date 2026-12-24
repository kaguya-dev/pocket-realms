class_name StickerArt
extends Control
## One sticker on paper: the drawing with a white cut edge, or only the shape of a missing one.

var id := ""
var shown := true

func _init(the_id: String, size_px := 96.0, is_found := true) -> void:
	id = the_id
	shown = is_found
	custom_minimum_size = Vector2.ONE * size_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var s := minf(size.x, size.y)
	var middle := size / 2.0
	var ci := get_canvas_item()
	var turn := ((id.hash() % 100) / 100.0 - 0.5) * 0.16      # stuck on by hand
	var parts := StickerDrawings.of(id).map(func(p): return [HudArt.moved(p[0], middle, s * 0.41, turn), p[1]])
	if not shown:
		for p in parts:
			HudArt.fill(ci, HudArt.grown(p[0], s * 0.012), Color("cdb48e"))
		return
	for p in parts:
		HudArt.fill(ci, HudArt.moved(HudArt.grown(p[0], s * 0.045), Vector2(0, s * 0.02)), Color(UiKit.INK.lerp(Color("cdb48e"), 0.55)))
	for p in parts:
		HudArt.fill(ci, HudArt.grown(p[0], s * 0.045), Color.WHITE)
	for p in parts:
		HudArt.fill(ci, p[0], p[1])
